import XCTest

@testable import macscore

final class ScoreV2Tests: XCTestCase {
    let passed = Dictionary(uniqueKeysWithValues: Inspection.allCases.map { ($0, true) })

    private var sample: Facts {
        Facts(
            modelID: "Mac14,2", capacity: 93, capacitySource: .macOS, cycles: 300, condition: .normal,
            smart: .verified, recentPanics: 0, sip: .yes, mdm: .no, ade: .no, lock: .no,
            diagnostics: Diagnostics(nvme: .init(used: 0)),
            load: LoadResult(
                mode: .full, seconds: 180, rounds: 500, cpuRate: 200, gpuRate: 400, memoryMiB: 128,
                thermal: 0, drop: 3))
    }

    func testBatteryDoesNotBecomeHealthierWhenAddingSuccessfulTests() {
        var f = sample
        XCTAssertEqual(Assessment.build(f).coverage, 72)
        XCTAssertEqual(Assessment.build(f).score, 95)
        let full = Assessment.build(f, answers: passed)
        XCTAssertEqual(full.score, 95)
        XCTAssertEqual(full.coverage, 100)
        XCTAssertEqual(full.earned, 95)
        f.load = nil
        XCTAssertEqual(Assessment.build(f).score, 95)
        XCTAssertEqual(Assessment.build(f).coverage, 42)
        f.diagnostics = nil
        let partial = Assessment.build(f)
        XCTAssertEqual(partial.coverage, 37)
        XCTAssertEqual(partial.scoreTitle, "Ön puan")
        XCTAssertEqual(partial.score, 95)
    }

    func testCapacityCurveAndOverlappingSignals() {
        var f = sample
        let curve = [100: 100, 98: 99, 95: 97, 93: 95, 90: 92, 85: 87, 80: 81, 79: 79]
        for (capacity, target) in curve {
            f.capacity = capacity
            XCTAssertEqual(Assessment.build(f, answers: passed).score, target, "capacity \(capacity)")
        }
        f.capacity = 93
        f.cycles = 1000
        XCTAssertEqual(Assessment.build(f, answers: passed).score, 90)
        f.recentPanics = 2
        XCTAssertEqual(Assessment.build(f, answers: passed).score, 88)
        f.capacity = 85
        XCTAssertEqual(Assessment.build(f, answers: passed).score, 85)
        f.condition = .service
        XCTAssertEqual(Assessment.build(f, answers: passed).score, 79)
    }

    func testLossesExplainEveryPointAndOnlyApplyTheLowestCap() throws {
        var f = sample
        f.load?.drop = 40
        f.diagnostics?.nvme?.used = 70
        let score = Assessment.build(f, answers: passed)
        XCTAssertEqual(score.score, 88)
        XCTAssertEqual(score.deductions.map(\.points), [5, 4, 3])
        f.physical = ["display": false, "chassis": false, "mic": false]
        let faults = Assessment.build(f)
        XCTAssertTrue(faults.deductions.first { $0.id == "media" }?.reason.contains("Mikrofon") == true)
        XCTAssertEqual(faults.score, 69)
        XCTAssertFalse(faults.deductions.contains { $0.id == "limit" })
        f.diagnostics?.nvme?.errors = 1
        let capped = Assessment.build(f)
        XCTAssertEqual(capped.decision, .stop)
        XCTAssertEqual(capped.score, 39)
        XCTAssertEqual(capped.deductions.filter { $0.id == "limit" }.count, 1)
        XCTAssertEqual(capped.deductions.reduce(0) { $0 + $1.points }, 61)
        XCTAssertTrue(capped.explanation.contains("39 puan"))
        let copy = try InspectionRecord.read(Data(capped.json().utf8)).report
        XCTAssertEqual(copy.explanation, capped.explanation)
    }

    func testEverySubsetBalancesInAllModes() {
        var f = sample
        for mode in Mode.allCases {
            f.load =
                mode == .quick
                ? nil
                : LoadResult(
                    mode: mode, seconds: mode.duration, rounds: 500,
                    cpuRate: 200, gpuRate: 300, memoryMiB: 128, thermal: 0, drop: 20)
            for mask in 0..<243 {
                var answers = [Inspection: Bool]()
                var remaining = mask
                for group in Inspection.allCases {
                    if remaining % 3 != 0 { answers[group] = remaining % 3 == 1 }
                    remaining /= 3
                }
                let r = Assessment.build(f, answers: answers)
                XCTAssertEqual(r.score, 100 - r.deductions.reduce(0) { $0 + $1.points })
                XCTAssertTrue((0...100).contains(r.coverage))
                XCTAssertEqual(
                    r.earned, r.coverage - r.deductions.filter { $0.id != "limit" }.reduce(0) { $0 + $1.points })
                XCTAssertEqual(r.pendingChecks.isEmpty, r.coverage == 100)
            }
        }
    }

    func testUnknownOrIncompleteInputCannotBecomeAPerfectScore() {
        var f = sample
        f.load?.seconds = 1
        XCTAssertNil(Assessment.build(f, answers: passed).score)
        f.load = nil
        f.condition = .unknown
        let missing = Assessment.build(f, answers: passed)
        XCTAssertNil(missing.score)
        XCTAssertTrue(missing.deductions.isEmpty)
        XCTAssertTrue(missing.explanation.contains("Pil durumu"))
    }

    func testPreviousVersionKeepsOriginalWeights() throws {
        let old = Assessment.build(sample, answers: passed, rules: "1.0.0-rc.2")
        XCTAssertEqual(old.score, 99)
        XCTAssertEqual(try InspectionRecord.read(Data(old.json().utf8)).report.score, 99)
        var f = sample
        f.smart = .unknown
        XCTAssertNil(Assessment.build(f, answers: passed, rules: "1.0.0-rc.2").score)
    }
}
