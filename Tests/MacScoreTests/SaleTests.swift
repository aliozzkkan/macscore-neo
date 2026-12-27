import XCTest

@testable import macscore

final class SaleTests: XCTestCase {
    let serial = "TEST99887766"
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    var report: Report {
        let f = Facts(
            modelID: "Mac14,5", chip: "Apple M2 Pro", memory: "16 GB", capacity: 89, capacitySource: .macOS,
            cycles: 423, condition: .normal, diskBytes: 500_277_790_720, solidState: true, smart: .verified,
            recentPanics: 0, sip: .yes, mdm: .no, ade: .no, lock: .no)
        return Assessment.build(f, answers: [.input: true, .display: false], now: now)
    }

    #if canImport(CryptoKit) || canImport(Crypto)
        func testSignedDesktopDetails() throws {
            var f = report.facts
            f.physical = Dictionary(uniqueKeysWithValues: PhysicalStep.allCases.map { ($0.id, $0 != .mic) })
            let r = Assessment.build(f)
            let bytes = try SaleFile.create(r, serial: serial)
            let copy = try SaleFile.open(bytes)
            XCTAssertEqual(copy.report.facts.physical, f.physical)
            XCTAssertEqual(copy.report.decision, .review)
            XCTAssertEqual(copy.report.score, r.score)
            XCTAssertLessThanOrEqual(bytes.count, 2331)
        }

        func testLegacyReceiptRetainsItsScoringRules() throws {
            var f = report.facts
            f.smart = .unknown
            f.capacity = 100
            let old = Assessment.build(f, answers: [.display: true], rules: "1.0.0-rc.1")
            XCTAssertEqual(old.score, 100)
            let bytes = try SaleFile.create(old, serial: serial)
            XCTAssertEqual(try SaleFile.open(bytes).report.score, 100)
            XCTAssertNil(Assessment.build(f, answers: [.display: true]).score)
        }
    #endif

    func testSerialRestrictedToOptIn() throws {
        let data = try JSONSerialization.data(withJSONObject: ["SPHardwareDataType": [["serial_number": serial]]])
        XCTAssertEqual(Parse.serial(data), serial)
        XCTAssertNil(Parse.serial(nil))
        XCTAssertNil(SaleReceipt.normalize("UNKNOWN"))
        XCTAssertNil(SaleReceipt.normalize("TEST/998877"))
        let raw = try Assessment.build(Parse.hardware(data, registry: nil)).json()
        XCTAssertFalse(raw.contains(serial))
    }

    func testFreshnessWarningDoesNotAlterScore() {
        XCTAssertNil(SaleReceipt.ageNotice(now, now: now))
        XCTAssertNotNil(SaleReceipt.ageNotice(now.addingTimeInterval(-8 * 86400), now: now))
        XCTAssertNotNil(SaleReceipt.ageNotice(now.addingTimeInterval(600), now: now))
    }

    func testRejectsBadEnvelopes() throws {
        for bytes in [Data(), Data("{}".utf8), Data(repeating: 0, count: 32769), try Data(report.json().utf8)] {
            XCTAssertThrowsError(try SaleFile.open(bytes))
        }
        var plain = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(report.json().utf8)) as? [String: Any])
        plain["signature"] = "broken"
        XCTAssertThrowsError(try InspectionRecord.read(JSONSerialization.data(withJSONObject: plain)))
    }

    #if canImport(CryptoKit) || canImport(Crypto)
        func testSignedRoundTrip() throws {
            let data = try SaleFile.create(report, serial: serial)
            let record = try InspectionRecord.read(data)
            XCTAssertEqual(record.report.score, report.score)
            XCTAssertEqual(record.report.decision, .review)
            XCTAssertEqual(record.manual, [.display: false, .input: true])
            XCTAssertEqual(record.date, now)
            let receipt = try XCTUnwrap(record.receipt)
            XCTAssertTrue(receipt.matchesSerial(serial.lowercased()))
            XCTAssertFalse(receipt.matchesSerial("TEST00000000"))
            XCTAssertTrue(receipt.matchesCode(SaleFile.code(data).lowercased()))
            let envelope = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: String])
            let payload = try XCTUnwrap(Data(base64Encoded: envelope["payload"] ?? ""))
            XCTAssertFalse(String(decoding: payload, as: UTF8.self).contains(serial))
            XCTAssertEqual(Set(envelope.keys), ["key", "format", "payload", "signature"])
            let another = try SaleFile.create(report, serial: serial)
            XCTAssertFalse(receipt.matchesCode(SaleFile.code(another)))
            XCTAssertNotEqual(try SaleFile.open(another).receipt?.device, receipt.device)
            if let path = ProcessInfo.processInfo.environment["MACSCORE_INTEROP_OUT"] {
                try data.write(to: URL(fileURLWithPath: path), options: .withoutOverwriting)
            }
        }

        func testDetectChanges() throws {
            let data = try SaleFile.create(report, serial: serial)
            var envelope = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: String])
            let original = envelope
            for key in ["format", "signature", "payload", "key"] {
                envelope = original
                envelope[key] = Data("changed".utf8).base64EncodedString()
                let changed = try JSONSerialization.data(
                    withJSONObject: envelope, options: [.sortedKeys, .withoutEscapingSlashes])
                XCTAssertThrowsError(try SaleFile.open(changed))
            }
            let payload = try XCTUnwrap(Data(base64Encoded: original["payload"]!))
            var object = try XCTUnwrap(JSONSerialization.jsonObject(with: payload) as? [String: Any])
            object["score"] = 100
            envelope = original
            envelope["payload"] = try JSONSerialization.data(withJSONObject: object).base64EncodedString()
            XCTAssertThrowsError(
                try SaleFile.open(
                    JSONSerialization.data(
                        withJSONObject: envelope, options: [.sortedKeys, .withoutEscapingSlashes])))
            XCTAssertThrowsError(try SaleFile.open(data + Data("\n".utf8)))
        }

        func testDoesNotIssueDemoOrUnmeasuredData() {
            XCTAssertThrowsError(try SaleFile.create(Assessment.build(report.facts, demo: true), serial: serial))
            XCTAssertThrowsError(try SaleFile.create(Assessment.build(Facts()), serial: serial))
            XCTAssertThrowsError(try SaleFile.create(report, serial: ""))
            var f = report.facts
            f.capacitySource = .manual
            XCTAssertThrowsError(try SaleFile.create(Assessment.build(f), serial: serial))
        }
    #endif
}
