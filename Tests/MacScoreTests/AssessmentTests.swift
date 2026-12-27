import XCTest

@testable import macscore

final class AssessmentTests: XCTestCase {
    private var good: Facts {
        Facts(
            modelID: "Mac14,2", capacity: 97, capacitySource: .macOS, cycles: 300,
            condition: .normal, smart: .verified, recentPanics: 0,
            sip: .yes, mdm: .no, ade: .no, lock: .no)
    }

    func testIssueOrderAndComponentSearch() throws {
        var f = good
        f.sip = .no
        f.capacity = 75
        f.smart = .failing
        let report = Assessment.build(f)
        XCTAssertEqual(report.priorities.map(\.id), ["smart", "sip", "capacity"])
        let disk = try XCTUnwrap(report.priorities.first)
        XCTAssertTrue(disk.matches(" SSD "))
        XCTAssertTrue(disk.matches("disk"))
        XCTAssertFalse(disk.matches("klavye"))
    }

    func testPhysicalResultsDoNotPassPartialGroups() throws {
        var f = good
        f.physical = ["keyboard": true, "camera": true, "mic": false]
        let r = Assessment.build(f)
        XCTAssertEqual(r.manual.first { $0.id == "input" }?.state, .skipped)
        XCTAssertEqual(r.manual.first { $0.id == "media" }?.state, .warning)
        XCTAssertEqual(PhysicalStep.results(["keyboard": true, "trackpad": true])[.input], true)
        XCTAssertEqual(PhysicalStep.results(["keyboard": true, "trackpad": true, "touch": false])[.input], false)
        let copy = try InspectionRecord.read(Data(r.json().utf8))
        XCTAssertEqual(copy.report.score, r.score)
        XCTAssertEqual(copy.report.facts.physical, f.physical)
        f.physical = ["junk": true]
        XCTAssertThrowsError(try InspectionRecord.validate(f))
    }

    func testNoEvidenceDoesNotScore() {
        let result = Assessment.build(Facts())
        XCTAssertNil(result.score)
        XCTAssertEqual(result.coverage, 0)
        XCTAssertEqual(result.decision, .verify)
        XCTAssertTrue(result.manual.allSatisfy { $0.state == .skipped && $0.points == nil })
    }

    func testQuickAndFullWeights() {
        let quick = Assessment.build(good)
        XCTAssertEqual(quick.coverage, 37)
        XCTAssertEqual(quick.score, 98)
        let answers = Dictionary(uniqueKeysWithValues: Inspection.allCases.map { ($0, true) })
        let full = Assessment.build(good, answers: answers)
        XCTAssertEqual(full.coverage, 65)
        XCTAssertEqual(full.earned, 63)
        XCTAssertEqual(full.decision, .handover)
        let rc2 = Assessment.build(good, rules: "1.0.0-rc.2")
        XCTAssertEqual(rc2.coverage, 65)
        XCTAssertEqual(rc2.score, 100)
        XCTAssertEqual(Assessment.build(good, answers: answers, rules: rc2.version).earned, 100)
    }

    func testManualFailureIsDifferentFromSkipping() {
        let report = Assessment.build(good, answers: [.display: false])
        XCTAssertEqual(report.coverage, 49)
        XCTAssertEqual(report.earned, 35)
        XCTAssertEqual(report.score, 84)
        XCTAssertEqual(report.decision, .review)
    }

    func testIndependentStopConditions() {
        for path in [\Facts.lock, \Facts.mdm, \Facts.ade] {
            var f = good
            f[keyPath: path] = .yes
            let report = Assessment.build(f)
            XCTAssertEqual(report.score, 98)
            XCTAssertEqual(report.decision, .stop)
            f[keyPath: path] = .unknown
            XCTAssertEqual(Assessment.build(f).decision, .verify)
        }
    }

    func testCriticalEvenWithInsufficientData() {
        let report = Assessment.build(Facts(smart: .failing))
        XCTAssertEqual(report.decision, .stop)
        XCTAssertNil(report.score)
        var f = good
        f.smart = .failing
        XCTAssertEqual(Assessment.build(f).score, 39)
    }

    func testThresholdRequiresCoverage() {
        var f = good
        f.smart = .unknown
        XCTAssertNil(Assessment.build(f).score)
        let report = Assessment.build(f, answers: [.ports: true, .media: true])
        XCTAssertEqual(report.coverage, 34)
        XCTAssertEqual(report.decision, .verify)
        XCTAssertNil(report.score)
        XCTAssertNil(Assessment.build(f, answers: [.display: true]).score)
        XCTAssertNil(
            Assessment.build(f, answers: Dictionary(uniqueKeysWithValues: Inspection.allCases.map { ($0, true) }))
                .score)
    }

    func testMissingBaseDataAndIncompleteLoad() {
        var f = good
        f.capacity = nil
        XCTAssertNil(Assessment.build(f, answers: [.input: true]).score)
        f = good
        f.load = LoadResult(mode: .full, seconds: 8, thermal: 2, fault: "thermal")
        XCTAssertNil(Assessment.build(f, answers: [.display: true, .input: true, .media: true]).score)
    }

    func testChassisAndLargeDropsCountInLoadMode() {
        var f = good
        f.load = LoadResult(
            mode: .full, seconds: 180, rounds: 20, cpuRate: 10, gpuRate: 20, memoryMiB: 32, thermal: 1)
        var a = Dictionary(uniqueKeysWithValues: Inspection.allCases.map { ($0, true) })
        a[.chassis] = false
        XCTAssertEqual(Assessment.build(f, answers: a).score, 79)
        a[.chassis] = true
        f.load?.drop = 90
        let slow = Assessment.build(f, answers: a)
        XCTAssertEqual(slow.decision, .review)
        XCTAssertEqual(slow.score, 94)
    }

    func testBatteryCurveIsMonotoneAndBounded() {
        var f = good
        var last = 0
        for percent in 1...100 {
            f.capacity = percent
            let result = Assessment.build(f)
            let score = result.score ?? -1
            XCTAssertTrue((last...100).contains(score))
            if percent < 80 { XCTAssertLessThanOrEqual(score, 79) }
            last = score
        }
        f.condition = .service
        XCTAssertEqual(Assessment.build(f).score, 79)
        XCTAssertEqual(Assessment.build(f).decision, .review)
    }

    func testOlderModelAndMoreRAMDoNotChangeHealth() {
        var f = good
        f.modelID = "MacBookAir7,2"
        f.memory = "8 GB"
        XCTAssertTrue(Catalog.model(f.modelID!)!.contains("2015 / 2017"))
        XCTAssertEqual(Assessment.build(f).score, Assessment.build(good).score)
    }

    func testHistoryAndCycleWarningsNotDoubleCounted() {
        var f = good
        f.recentPanics = 2
        f.cycles = 1000
        let report = Assessment.build(f)
        XCTAssertEqual(report.health.filter { $0.state == .warning }.map(\.id), ["cycles", "panics"])
        XCTAssertEqual(report.decision, .review)
        XCTAssertEqual(report.score, 88)
        f.modelID = "Mac99,99"
        XCTAssertEqual(Assessment.build(f).health.first { $0.id == "cycles" }?.state, .info)
    }

    func testSerializationEscapesAndMarksDemo() throws {
        var f = good
        f.chip = "<script>test & \"bad\"</script>"
        let report = Assessment.build(f, demo: true)
        XCTAssertTrue(report.html().contains("&lt;script&gt;"))
        XCTAssertFalse(report.html().contains("<script>"))
        XCTAssertTrue(report.html().contains("ÖRNEK RAPOR"))
        XCTAssertFalse(report.terminal(color: false).contains("\u{1B}"))
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(Report.self, from: Data(report.json().utf8))
        XCTAssertEqual(decoded.facts.chip, f.chip)
        XCTAssertEqual(decoded.score, report.score)
        XCTAssertTrue(decoded.demo)
    }
}
