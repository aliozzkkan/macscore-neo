import XCTest

@testable import macscore

final class BenchmarkTests: XCTestCase {
    func testProbesAndBreakers() {
        XCTAssertEqual(Benchmark.cpu(123), 3_180_753_854)
        var ram = [UInt32](repeating: 0, count: 1000)
        Benchmark.fill(&ram, 123)
        XCTAssertTrue(Benchmark.verify(ram, 123))
        ram[42] = 77
        XCTAssertFalse(Benchmark.verify(ram, 123))
        XCTAssertNil(Benchmark.run(.quick))
        XCTAssertEqual(Benchmark.run(.deep, cancelled: { true }, charge: { nil })?.fault, "cancelled")
        XCTAssertEqual(Benchmark.run(.deep, thermal: { 2 }, charge: { nil })?.fault, "thermal")
        XCTAssertEqual(Benchmark.run(.full, thermal: { 0 }, charge: { (12, true) })?.fault, "battery")
    }
    func testFullScale() {
        var f = Facts(
            capacity: 100, condition: .normal, smart: .verified, recentPanics: 0,
            diagnostics: Diagnostics(nvme: .init(used: 0)),
            load: LoadResult(
                mode: .full, seconds: 180, rounds: 100, cpuRate: 10, gpuRate: 10, memoryMiB: 32, thermal: 1))
        XCTAssertTrue(f.load!.valid)
        let answers = Dictionary(uniqueKeysWithValues: Inspection.allCases.map { ($0, true) })
        XCTAssertEqual(Assessment.build(f, answers: answers).score, 100)
        XCTAssertEqual(Assessment.build(f, answers: answers).coverage, 100)
        f.load?.gpuRate = nil
        XCTAssertEqual(Assessment.build(f, answers: answers).coverage, 95)
        f.load?.fault = "ram"
        XCTAssertEqual(Assessment.build(f).decision, .stop)
        f.load?.thermal = 4
        XCTAssertThrowsError(try InspectionRecord.validate(f))
    }
    func testWorkingSetLimits() {
        XCTAssertEqual(Benchmark.workingSet(.full, bytes: 16 << 30), 128)
        XCTAssertEqual(Benchmark.workingSet(.deep, bytes: 8 << 30), 256)
        XCTAssertEqual(Benchmark.workingSet(.deep, bytes: 128 << 30), 512)
    }
    func testMissingSafetyReadingsNeverStartLoadOrDisk() {
        for mode in [Mode.full, .deep] {
            for thermal in [nil, -1, 4] as [Int?] {
                let r = Benchmark.run(mode, thermal: { thermal }, charge: { (80, true) }, duration: 1)
                XCTAssertEqual(r?.fault, "monitor")
                XCTAssertEqual(r?.rounds, 0)
            }
            let unavailable = Benchmark.run(mode, thermal: { 0 }, charge: { nil }, duration: 1)
            XCTAssertEqual(unavailable?.fault, "monitor")
            XCTAssertEqual(unavailable?.rounds, 0)
            let low = Benchmark.run(mode, thermal: { 0 }, charge: { (20, true) }, duration: 1)
            XCTAssertEqual(low?.fault, "battery")
            XCTAssertEqual(low?.rounds, 0)
        }
    }
    func testPowerReadingsMustIdentifyInternalBatteryAndSource() {
        let line = " -InternalBattery-0 (id=7) 42%; discharging; present: true"
        let plugged = "Now drawing from 'AC Power'\n"
        XCTAssertEqual(Benchmark.powerReading(plugged + line)?.1, true)
        let charging = line.replacingOccurrences(of: "discharging", with: "charging")
        XCTAssertEqual(Benchmark.powerReading(plugged + charging)?.1, false)
        XCTAssertEqual(Benchmark.powerReading("Now drawing from 'Battery Power'\n" + line)?.0, 42)
        XCTAssertNil(Benchmark.powerReading("Unknown\n" + line))
        XCTAssertNil(Benchmark.powerReading(plugged + line.replacingOccurrences(of: "42%", with: "142%")))
        XCTAssertNil(Benchmark.powerReading(plugged + line.replacingOccurrences(of: "true", with: "false")))
    }

    func testPreflightProtectsBatteryAndStorage() {
        var f = Facts(condition: .normal, smart: .verified)
        XCTAssertNil(Benchmark.preflight(f, mode: .deep, disk: true))
        f.smart = .unknown
        XCTAssertNil(Benchmark.preflight(f, mode: .full, disk: false))
        XCTAssertNotNil(Benchmark.preflight(f, mode: .full, disk: true))
        f.smart = .failing
        XCTAssertNotNil(Benchmark.preflight(f, mode: .deep, disk: false))
        f.smart = .verified
        f.diagnostics = Diagnostics(nvme: .init(errors: 1))
        XCTAssertNotNil(Benchmark.preflight(f, mode: .full, disk: false))
        f.diagnostics = nil
        for state in [Condition.service, .unknown] {
            f.condition = state
            XCTAssertNotNil(Benchmark.preflight(f, mode: .full, disk: false))
            XCTAssertNil(Benchmark.preflight(f, mode: .quick, disk: false))
        }
    }

    func testMonitorDuringUnpluggingHeatAndLossOfReadings() {
        var m = Benchmark.Monitor()
        XCTAssertNil(m.check(elapsed: 0, level: 0, charge: { (20, false) }))
        XCTAssertNil(m.check(elapsed: 1, level: 1, charge: { nil }))
        XCTAssertTrue(m.warm)
        XCTAssertEqual(m.check(elapsed: 2, level: 0, charge: { (20, true) }), "battery")
        XCTAssertFalse(m.warm)
        XCTAssertNil(m.drain)
        XCTAssertEqual(m.check(elapsed: 4, level: 0, charge: { nil }), "monitor")
        XCTAssertEqual(m.check(elapsed: 5, level: 3, charge: { nil }), "thermal")
        XCTAssertEqual(m.thermal, 3)
        var drain = Benchmark.Monitor()
        XCTAssertNil(drain.check(elapsed: 0, level: 0, charge: { (70, true) }))
        XCTAssertNil(drain.check(elapsed: 2, level: 0, charge: { (69, true) }))
        XCTAssertEqual(drain.drain, 1)
    }

    func testInterruptionDoesNotDiagnoseFailureOrAwardScore() throws {
        for cause in ["monitor", "pressure", "timeout", "busy", "thermal", "battery"] {
            let r = LoadResult(mode: .deep, seconds: 123, rounds: 20, fault: cause)
            let f = Facts(capacity: 100, condition: .normal, smart: .verified, load: r)
            try InspectionRecord.validate(f)
            let report = Assessment.build(f)
            XCTAssertNil(report.score)
            XCTAssertFalse(report.health.contains { $0.state == .critical })
            XCTAssertTrue(report.explanation.contains(try XCTUnwrap(r.stopReason)))
        }
        XCTAssertFalse(LoadResult(mode: .full, fault: "bogus").valid)
    }

    func testStopBeforeDiskAndBetweenMemoryBlocks() {
        var calls = 0
        let blocked = Benchmark.run(.full, disk: true, thermal: { 3 }, charge: { (91, false) }, duration: 1)
        XCTAssertEqual(blocked?.fault, "thermal")
        XCTAssertNil(blocked?.diskRequested)
        var ram = [UInt32](repeating: 0, count: 1_048_577)
        XCTAssertFalse(
            Benchmark.fill(&ram, 42) {
                calls += 1
                return calls == 2
            })
        XCTAssertEqual(ram.first, 42)
        XCTAssertEqual(ram.last, 0)
        XCTAssertFalse(Benchmark.verify(ram, 42, stop: { true }))
    }

    #if os(macOS)
        func testOtherMacScoreInstanceCannotStartLoad() throws {
            let active = try XCTUnwrap(LoadSession())
            withExtendedLifetime(active) {
                let blocked = Benchmark.run(
                    .deep, disk: true, thermal: { 0 }, charge: { (99, false) }, duration: 1)
                XCTAssertEqual(blocked?.fault, "busy")
                XCTAssertNil(blocked?.diskRequested)
                XCTAssertNil(Benchmark.run(.quick))
            }
        }
    #endif

    func testLiveCancellationAndHeatCutoff() {
        var stop = false
        let cancelled = Benchmark.run(
            .deep, disk: true, cancelled: { stop }, thermal: { 0 },
            charge: {
                stop = true
                return (63, true)
            }, duration: 1)
        XCTAssertEqual(cancelled?.fault, "cancelled")
        XCTAssertNil(cancelled?.diskRequested)

        var hot = false
        let result = Benchmark.run(
            .full,
            progress: { status in
                XCTAssertTrue(status.warm)
                XCTAssertEqual(status.percent, 78)
                hot = true
            },
            thermal: { hot ? 2 : 1 }, charge: { (78, true) }, duration: 1)
        XCTAssertEqual(result?.fault, "thermal")
        XCTAssertEqual(result?.thermal, 2)
        XCTAssertEqual(result?.blockedBeforeFirstRound, true)
    }

    func testShortRun() {
        let result = Benchmark.run(.full, thermal: { 0 }, charge: { (80, true) }, duration: 1)
        XCTAssertGreaterThan(result?.rounds ?? 0, 0)
        XCTAssertGreaterThan(result?.parallelRate ?? 0, 0)
        XCTAssertEqual(result?.valid, false)
    }
}
