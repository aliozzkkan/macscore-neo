import CoreFoundation
import Foundation

enum Parse {
    typealias Object = [String: Any]

    static func plist(_ data: Data?) -> Any? {
        guard let data else { return nil }
        return try? PropertyListSerialization.propertyList(from: data, format: nil)
    }

    static func integer(_ value: Any?) -> Int? {
        if let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
            return Int(number.stringValue)
        }
        return (value as? String).flatMap(Int.init)
    }

    static func text(_ value: Any?) -> String? {
        guard let raw = value as? String else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 96,
            trimmed.rangeOfCharacter(from: .controlCharacters) == nil
        else { return nil }
        return trimmed
    }

    static func serial(_ data: Data?) -> String? {
        guard let data, let root = try? JSONSerialization.jsonObject(with: data) as? Object,
            let hw = (root["SPHardwareDataType"] as? [Object])?.first
        else { return nil }
        return (text(hw["serial_number"]) ?? text(hw["serial_number_system"])).flatMap(SaleReceipt.normalize)
    }

    static func hardware(_ data: Data?, registry: Data?) -> Facts {
        let root = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? Object }
        let hw = (root?["SPHardwareDataType"] as? [Object])?.first ?? [:]
        var f = Facts()
        f.modelID = text(hw["machine_model"])
        f.model = f.modelID.flatMap(Catalog.model) ?? text(hw["machine_name"])
        f.chip = text(hw["chip_type"]) ?? text(hw["cpu_type"])
        f.memory = text(hw["physical_memory"])
        switch text(hw["activation_lock_status"])?.lowercased() {
        case "activation_lock_enabled", "enabled": f.lock = .yes
        case "activation_lock_disabled", "disabled": f.lock = .no
        default: break
        }

        let powers = root?["SPPowerDataType"] as? [Object] ?? []
        let health = powers.compactMap { $0["sppower_battery_health_info"] as? Object }.first ?? [:]
        let battery = (plist(registry) as? [Object])?.first ?? [:]
        let nested = battery["BatteryData"] as? Object
        if let cycles = integer(health["sppower_battery_cycle_count"]) ?? integer(battery["CycleCount"]),
            (0...100_000).contains(cycles)
        {
            f.cycles = cycles
        }

        let raw = health["sppower_battery_health_maximum_capacity"]
        let value = text(raw).map { $0.hasSuffix("%") ? String($0.dropLast()) : $0 }
        if let percent = integer(value ?? raw), (1...100).contains(percent) {
            f.capacity = percent
            f.capacitySource = .macOS
        } else if let full = integer(battery["AppleRawMaxCapacity"]) ?? integer(battery["NominalChargeCapacity"]),
            let design = integer(battery["DesignCapacity"]) ?? integer(nested?["DesignCapacity"]),
            (500...30_000).contains(design), (100...30_000).contains(full), full * 100 <= design * 115
        {
            // Apple Silicon's MaxCapacity can be a percentage, not mAh.
            f.capacity = min(100, (100 * full + design / 2) / design)
            f.capacitySource = .estimated
        }
        switch text(health["sppower_battery_health"])?.lowercased() {
        case "good", "normal": f.condition = .normal
        case "service recommended", "service battery", "replace now", "replace soon",
            "check battery", "poor", "fair", "service_recommended":
            f.condition = .service
        default: break
        }
        f.diagnostics = batteryDetails(battery, f)
        return f
    }

    static func diskID(_ data: Data?) -> String? {
        guard let list = plist(data) as? Object, let disks = list["WholeDisks"] as? [String],
            disks.count == 1, let id = disks.first,
            id.range(of: #"^disk[0-9]{1,5}$"#, options: .regularExpression) != nil
        else { return nil }
        return id
    }

    static func disk(_ data: Data?, id: String, into f: inout Facts) {
        guard let disk = plist(data) as? Object, disk["Internal"] as? Bool == true,
            disk["DeviceIdentifier"] as? String == id
        else { return }
        f.solidState = disk["SolidState"] as? Bool
        if let bytes = integer(disk["TotalSize"]) ?? integer(disk["Size"]), bytes > 0 {
            f.diskBytes = Int64(bytes)
        }
        switch text(disk["SMARTStatus"])?.lowercased() {
        case "verified": f.smart = .verified
        case "failing", "failed": f.smart = .failing
        default: break
        }
    }

    static func enrollment(_ output: String, label: String) -> Flag {
        let values = output.lowercased().split(whereSeparator: \.isNewline).compactMap { line -> String? in
            let parts = line.split(separator: ":", maxSplits: 1)
            guard parts.count == 2, parts[0].trimmingCharacters(in: .whitespaces) == label else { return nil }
            return parts[1].trimmingCharacters(in: .whitespaces)
        }
        if values.contains(where: { $0 == "yes" || $0.hasPrefix("yes (") }) { return .yes }
        return values == ["no"] ? .no : .unknown
    }

    static func sip(_ output: String) -> Flag {
        switch output.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "system integrity protection status: enabled.": return .yes
        case "system integrity protection status: disabled.": return .no
        default: return .unknown
        }
    }

    static func panicCount(in directory: URL, now: Date) -> Int? {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .isRegularFileKey, .isSymbolicLinkKey]
        guard
            let files = try? FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles)
        else { return nil }
        var count = 0
        for file in files {
            let name = file.lastPathComponent.lowercased()
            guard name.hasSuffix(".panic") || (name.hasPrefix("panic-full") && name.hasSuffix(".ips")) else {
                continue
            }
            guard let metadata = try? file.resourceValues(forKeys: keys),
                let date = metadata.contentModificationDate
            else { return nil }
            if metadata.isRegularFile == true, metadata.isSymbolicLink != true,
                (0...30 * 86400).contains(now.timeIntervalSince(date))
            {
                count += 1
            }
        }
        return count
    }
}
