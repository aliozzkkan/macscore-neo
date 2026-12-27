import XCTest

@testable import macscore

final class HistoryTests: XCTestCase {
    func testLocalMedianDeduplicatesResavedScans() {
        func sample(_ second: Int, _ rate: Int) -> InspectionRecord {
            InspectionRecord(
                title: "Örnek", date: Date(timeIntervalSince1970: Double(second)),
                facts: Facts(
                    modelID: "Mac14,2", chip: "M2", memory: "8 GB",
                    load: LoadResult(mode: .full, seconds: 180, rounds: 50, cpuRate: rate, memoryMiB: 128)),
                manual: [:], source: "test")
        }
        let r = sample(10, 120).report
        let others = [sample(10, 120), sample(1, 40), sample(2, 60), sample(2, 60)]
        XCTAssertTrue(History.localComparison(r, others: others).isEmpty)
        XCTAssertTrue(History.localComparison(r, others: others + [sample(3, 80)]).first?.contains("%200") == true)
    }
    func testSamples() {
        func item(_ i: Int, _ model: String = "Mac14,5") -> InspectionRecord {
            let facts = Facts(
                modelID: model, chip: "M2 Pro", memory: "16 GB",
                load: LoadResult(mode: .full, seconds: 180, rounds: 400, cpuRate: i * 10))
            let receipt = SaleReceipt(code: "\(i)", salt: "", device: "")
            return InspectionRecord(title: "test", facts: facts, manual: [:], source: "test", receipt: receipt)
        }
        let samples = [item(1), item(1), item(2), item(3, "Other")]
        XCTAssertTrue(History.comparison(item(4), others: samples).isEmpty)
        let result = History.comparison(item(4), others: samples + [item(5)])
        XCTAssertTrue(result.first?.contains("%200") == true)
        XCTAssertEqual(
            History.changes(from: Facts(capacity: 68, cycles: 700), to: Facts(capacity: 95, cycles: 5)).count, 2)
    }
    #if canImport(CryptoKit) || canImport(Crypto)
        func testSaltedHistory() throws {
            let seller = SaleTestsFixture()
            func record(_ time: Double, _ serial: String = "TEST99887766") throws -> InspectionRecord {
                let scan = Assessment.build(seller.facts, now: Date(timeIntervalSince1970: time))
                return try SaleFile.open(SaleFile.create(scan, serial: serial))
            }
            let a = try record(500)
            let b = try record(700)
            let other = try record(900, "TEST77777777")
            XCTAssertNotEqual(a.receipt?.device, b.receipt?.device)
            XCTAssertEqual(History.timeline([b, other, a, a], serial: "TEST99887766").map(\.id), [a.id, b.id])
        }
        struct SaleTestsFixture {
            let facts = Facts(
                modelID: "Mac14,5", capacity: 87, capacitySource: .macOS, condition: .normal, smart: .verified)
        }
    #endif
}
