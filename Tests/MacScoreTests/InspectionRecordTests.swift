import XCTest

@testable import macscore

final class InspectionRecordTests: XCTestCase {
    func testRecomputesUntrustedReport() throws {
        let facts = Facts(
            modelID: "Mac14,2", capacity: 89, capacitySource: .macOS, condition: .normal,
            smart: .verified, sip: .yes, mdm: .yes, ade: .no, lock: .no)
        let report = Assessment.build(facts, answers: [.ports: false, .media: true])
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(report.json().utf8)) as? [String: Any])
        object["score"] = 100
        object["decision"] = "handover"
        object["security"] = []
        let record = try InspectionRecord.read(JSONSerialization.data(withJSONObject: object))
        XCTAssertEqual(record.report.score, 88)
        XCTAssertEqual(record.report.decision, .stop)
        XCTAssertEqual(record.manual, [.ports: false, .media: true])
        XCTAssertEqual(record.title, Catalog.model("Mac14,2"))
    }

    func testRejectsUnsupportedFilesAndDemo() throws {
        for report in [
            Assessment.build(Facts(), demo: true), Assessment.build(Facts(capacity: 101)),
            Assessment.build(Facts(cycles: -2)),
        ] {
            let data = try Data(report.json().utf8)
            XCTAssertThrowsError(try InspectionRecord.read(data))
        }
        XCTAssertThrowsError(try InspectionRecord.read(Data(repeating: 0, count: 262145)))
        XCTAssertThrowsError(try InspectionRecord.read(Data("{}".utf8)))
    }

    func testPreservesLocalAnswers() throws {
        let original = InspectionRecord(
            title: "İkinci Mac", facts: Facts(capacity: 74, capacitySource: .manual, smart: .verified),
            manual: [.display: true], source: "Elle")
        let copy = try JSONDecoder().decode(InspectionRecord.self, from: JSONEncoder().encode(original))
        XCTAssertEqual(copy.id, original.id)
        XCTAssertEqual(copy.report.score, original.report.score)
        XCTAssertEqual(copy.manual[.display], true)
        XCTAssertNil(copy.manual[.input])
    }
}
