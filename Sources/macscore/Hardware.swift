import Foundation

extension Parse {
    static func batteryDetails(_ battery: Object, _ f: Facts) -> Diagnostics {
        var d = Diagnostics()
        let nested = battery["BatteryData"] as? Object
        if let full = integer(battery["AppleRawMaxCapacity"]) ?? integer(battery["NominalChargeCapacity"]),
            let design = integer(battery["DesignCapacity"]) ?? integer(nested?["DesignCapacity"]),
            (500...30000).contains(design), (100...30000).contains(full), full * 100 <= design * 115
        {
            d.designMAh = design
            d.fullMAh = full
            d.rawPercent = min(100, (100 * full + design / 2) / design)
        }
        if let a = f.cycles, let b = integer(battery["CycleCount"]), (0...100000).contains(b) {
            d.cycleDelta = abs(a - b)
        }
        // Only accept the documented packed Smart Battery date, not vendor-specific identifiers.
        if let packed = integer(battery["ManufactureDate"]), (1...65535).contains(packed) {
            let year = 1980 + (packed >> 9)
            let month = (packed >> 5) & 15
            let day = packed & 31
            if (2005...Calendar.current.component(.year, from: Date())).contains(year),
                (1...12).contains(month), (1...31).contains(day)
            {
                d.packYear = year
            }
        }
        if let adapter = battery["AdapterDetails"] as? Object, let w = integer(adapter["Watts"]),
            (1...500).contains(w)
        {
            d.watts = w
        }
        return d
    }

    static func nvme(_ bytes: Data?) -> Diagnostics.NVMe {
        var n = Diagnostics.NVMe()
        guard let bytes, let root = try? JSONSerialization.jsonObject(with: bytes) as? Object else { return n }
        if let passed = (root["smart_status"] as? Object)?["passed"] as? Bool { n.failed = !passed }
        let log = root["nvme_smart_health_information_log"] as? Object ?? [:]
        func count(_ field: String, _ max: Int = 9_007_199_254_740_991) -> Int? {
            guard let value = integer(log[field]), (0...max).contains(value) else { return nil }
            return value
        }
        n.critical = count("critical_warning", 255)
        n.used = count("percentage_used", 255)
        n.spare = count("available_spare", 100)
        n.threshold = count("available_spare_threshold", 100)
        n.errors = count("media_errors")
        n.unsafeShutdowns = count("unsafe_shutdowns")
        n.hours = count("power_on_hours")
        if let units = count("data_units_written") { n.writtenGB = Int(Double(units) * 512000 / 1e9) }
        return n
    }
}
