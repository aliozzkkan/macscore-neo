import XCTest

@testable import macscore

final class HardwareSummaryTests: XCTestCase {
    func testSummaryUsesActualComponents() {
        let facts = Facts(modelID: "Mac14,5", chip: "M2 Pro", memory: "16 GB",
            diskBytes: 501_050_102_501, solidState: true)
        XCTAssertEqual(facts.hardwareSummary, "Mac14,5 · M2 Pro · 16 GB RAM · 501 GB SSD")
        XCTAssertEqual(Facts().hardwareSummary, "Mac")
        XCTAssertEqual(Facts(diskBytes: 500_000_000_000).hardwareSummary, "Mac · 500 GB")
    }

    func testOwnerSeesHealthIssuesAndBuyerStillSeesLock() {
        var facts = Facts(capacity: 100, condition: .normal, smart: .verified, recentPanics: 0, lock: .yes)
        let clean = Assessment.build(facts)
        XCTAssertEqual(clean.decision, .stop)
        XCTAssertTrue(clean.hardwarePriorities.isEmpty)
        facts.smart = .failing
        let failed = Assessment.build(facts)
        XCTAssertEqual(failed.hardwarePriorities.first?.id, "smart")
        XCTAssertEqual(failed.decision, .stop)
    }
}
