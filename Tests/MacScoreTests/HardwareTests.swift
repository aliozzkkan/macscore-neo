import XCTest

@testable import macscore

final class HardwareTests: XCTestCase {
    func testNVMe() throws {
        let log = Data(
            #"{"smart_status":{"passed":true},"nvme_smart_health_information_log":{"percentage_used":101,"available_spare":6,"available_spare_threshold":10,"data_units_written":1000000,"media_errors":0}}"#
                .utf8)
        let nvme = Parse.nvme(log)
        XCTAssertEqual(nvme.writtenGB, 512)
        XCTAssertTrue(nvme.danger)
        let f = Facts(capacity: 96, condition: .normal, smart: .verified, diagnostics: Diagnostics(nvme: nvme))
        XCTAssertEqual(Assessment.build(f).score, 39)
        XCTAssertEqual(Assessment.build(f).decision, .stop)
        XCTAssertNil(Parse.nvme(nil).used)
        XCTAssertFalse(Diagnostics.NVMe(used: 300).valid)
        XCTAssertTrue(Diagnostics.NVMe(errors: 1).danger)
    }
    func testInconsistentPack() {
        let f = Facts(capacity: 95, capacitySource: .macOS, cycles: 42)
        let d = Parse.batteryDetails(
            ["AppleRawMaxCapacity": 4100, "DesignCapacity": 5000, "CycleCount": 50, "Serial": "SECRET"], f)
        XCTAssertEqual(d.rawPercent, 82)
        XCTAssertEqual(d.checks(f).filter { $0.state == .warning }.count, 2)
        XCTAssertNil(Parse.batteryDetails(["ManufactureDate": -1], f).packYear)
    }
}
