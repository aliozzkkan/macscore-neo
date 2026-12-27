import XCTest

@testable import macscore

private func plist(_ object: Any) -> Data {
    try! PropertyListSerialization.data(fromPropertyList: object, format: .xml, options: 0)
}

private let appleSilicon = Data(
    """
    {
      "SPHardwareDataType": [{
        "machine_model":"Mac14,2", "machine_name":"MacBook Air", "chip_type":"Apple M2",
        "physical_memory":"16 GB", "activation_lock_status":"activation_lock_disabled",
        "serial_number":"PRIVATE_SERIAL", "platform_UUID":"PRIVATE_UUID"
      }],
      "SPPowerDataType": [{"_name":"power_settings"}, {"sppower_battery_health_info":{
        "sppower_battery_cycle_count":423, "sppower_battery_health":"Good",
        "sppower_battery_health_maximum_capacity":"89%"
      }}]
    }
    """.utf8)

final class ScannerTests: XCTestCase {
    func testCollectedDataAndPrivacy() throws {
        let scanner = Scanner(
            run: { path, args, timeout in
                XCTAssertGreaterThan(timeout, 0)
                switch path {
                case "/usr/sbin/system_profiler": return appleSilicon
                case "/usr/sbin/ioreg":
                    return plist([["CycleCount": 100, "AppleRawMaxCapacity": 4100, "DesignCapacity": 5000]])
                case "/usr/bin/sw_vers": return Data("15.5\n".utf8)
                case "/usr/sbin/diskutil":
                    if args.first == "list" {
                        XCTAssertEqual(args, ["list", "-plist", "internal", "physical"])
                        return plist(["WholeDisks": ["disk2"]])
                    }
                    XCTAssertEqual(args, ["info", "-plist", "disk2"])
                    return plist([
                        "Internal": true, "DeviceIdentifier": "disk2", "SMARTStatus": "Verified",
                        "TotalSize": 500_277_790_720, "SolidState": true, "VolumeName": "PRIVATE_VOLUME",
                    ])
                case "/usr/bin/profiles":
                    return Data(
                        "Enrolled via DEP: No\nMDM enrollment: Yes (User Approved)\nMDM server: PRIVATE_SERVER"
                            .utf8)
                case "/usr/bin/csrutil": return Data("System Integrity Protection status: enabled.\n".utf8)
                default:
                    XCTFail("Unexpected probe \(path)")
                    return nil
                }
            }, panicDirectory: URL(fileURLWithPath: "/nonexistent-macscore-tests"))
        let f = scanner.collect(now: Date())
        XCTAssertEqual(f.model, "MacBook Air 13″ · 2022")
        XCTAssertEqual(f.capacity, 89)
        XCTAssertEqual(f.capacitySource, .macOS)
        XCTAssertEqual(f.cycles, 423)
        XCTAssertEqual(f.os, "15.5")
        XCTAssertEqual(f.smart, .verified)
        XCTAssertEqual(f.diskBytes, 500_277_790_720)
        XCTAssertEqual(f.lock, .no)
        XCTAssertEqual(f.sip, .yes)
        XCTAssertEqual(f.ade, .no)
        XCTAssertEqual(f.mdm, .yes)
        XCTAssertNil(f.recentPanics)
        let report = Assessment.build(f)
        XCTAssertEqual(report.score, 92)
        XCTAssertEqual(report.decision, .stop)
        for output in [try report.json(), report.html(), report.terminal(color: false)] {
            XCTAssertFalse(output.contains("PRIVATE_"))
        }
    }

    func testIntelAndServiceCondition() {
        let data = Data(
            """
            {"SPHardwareDataType":[{"machine_model":"MacBookPro16,2", "cpu_type":"Intel Core i5",
            "activation_lock_status":"activation_lock_enabled"}],
            "SPPowerDataType":[{"sppower_battery_health_info":{"sppower_battery_health":"Check Battery"}}]}
            """.utf8)
        let f = Parse.hardware(
            data, registry: plist([["CycleCount": 0, "AppleRawMaxCapacity": 4000, "DesignCapacity": 5000]]))
        XCTAssertEqual(f.chip, "Intel Core i5")
        XCTAssertEqual(f.lock, .yes)
        XCTAssertEqual(f.cycles, 0)
        XCTAssertEqual(f.capacity, 80)
        XCTAssertEqual(f.capacitySource, .estimated)
        XCTAssertEqual(f.condition, .service)
    }

    func testInvalidOrMissingDataNotAssumedHealthy() {
        let f = Parse.hardware(
            Data("invalid".utf8),
            registry: plist([["CycleCount": -1, "MaxCapacity": 100, "DesignCapacity": 4000]]))
        XCTAssertNil(f.capacity)
        XCTAssertNil(f.cycles)
        XCTAssertEqual(f.lock, .unknown)
        XCTAssertNil(
            Parse.hardware(nil, registry: plist([["DesignCapacity": 0, "AppleRawMaxCapacity": 3000]])).capacity)
        XCTAssertEqual(Parse.enrollment("MDM enrollment: No response", label: "mdm enrollment"), .unknown)
        XCTAssertEqual(Parse.enrollment("MDM enrollment: No\nMDM enrollment: Yes", label: "mdm enrollment"), .yes)
        XCTAssertEqual(Parse.enrollment("MDM kaydı: Hayır", label: "mdm enrollment"), .unknown)
        XCTAssertEqual(Parse.sip("System Integrity Protection status: unknown (Custom Configuration)."), .unknown)
        XCTAssertEqual(Parse.sip("System Integrity Protection status: disabled."), .no)
        XCTAssertNil(Parse.text("A\u{1b}[31m"))
    }

    func testDiskSelectionAndFailure() {
        XCTAssertNil(Parse.diskID(plist(["WholeDisks": ["disk1", "disk2"]])))
        XCTAssertNil(Parse.diskID(plist(["WholeDisks": ["disk1s1"]])))
        var f = Facts()
        Parse.disk(
            plist(["DeviceIdentifier": "disk1", "Internal": false, "SMARTStatus": "Verified"]), id: "disk1",
            into: &f)
        XCTAssertEqual(f.smart, .unknown)
        Parse.disk(
            plist(["DeviceIdentifier": "disk1", "Internal": true, "SMARTStatus": "Not Supported"]), id: "disk1",
            into: &f)
        XCTAssertEqual(f.smart, .unknown)
        Parse.disk(
            plist(["DeviceIdentifier": "disk1", "Internal": true, "SMARTStatus": "Failing"]), id: "disk1", into: &f
        )
        XCTAssertEqual(f.smart, .failing)
    }

    func testSystemFallbackWhenProfilerUnavailable() {
        let scanner = Scanner(
            run: { _, args, _ in
                switch args.last {
                case "hw.model": return Data("Mac14,2\n".utf8)
                case "hw.memsize": return Data("17179869184".utf8)
                case "machdep.cpu.brand_string": return Data("Apple M2".utf8)
                default: return nil
                }
            }, panicDirectory: URL(fileURLWithPath: "/nonexistent-macscore-tests"))
        let f = scanner.collect(now: Date())
        XCTAssertEqual(f.memory, "16 GB")
        XCTAssertEqual(f.chip, "Apple M2")
        XCTAssertEqual(f.model, Catalog.model("Mac14,2"))
        XCTAssertNil(Assessment.build(f).score)
    }

    func testOnlyRecentPanicReportMetadata() throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }
        let now = Date()
        for (name, days) in [
            ("panic-full-test.ips", 1), ("kernel.panic", 4), ("old.panic", 31), ("Safari.ips", 0),
            (".hidden.panic", 1), ("future.panic", -1),
        ] {
            let file = dir.appendingPathComponent(name)
            try Data().write(to: file)
            try fm.setAttributes(
                [.modificationDate: now.addingTimeInterval(Double(-days * 86400))], ofItemAtPath: file.path)
        }
        XCTAssertEqual(Parse.panicCount(in: dir, now: now), 2)
    }

    func testProcessSuccessFailureTimeout() {
        XCTAssertEqual(Scanner.execute("/bin/echo", ["ok"], 2), Data("ok\n".utf8))
        XCTAssertNil(Scanner.execute("/does/not/exist", [], 1))
        XCTAssertNil(Scanner.execute("/bin/sh", ["-c", "echo fake; exit 1"], 2))
        XCTAssertNil(Scanner.execute("/bin/sleep", ["3"], 0.1))
    }
}
