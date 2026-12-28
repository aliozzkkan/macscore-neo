import Foundation

/// Validate translations before packaging and localize the system permission prompts.
@main
struct Catalogs {
    static func main() throws {
        let resources = URL(fileURLWithPath: CommandLine.arguments[1])
        let directory = resources.appendingPathComponent("Locales")
        let fm = FileManager.default
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        func catalog(_ code: String) throws -> [String: String] {
            let url = URL(fileURLWithPath: "Locales/\(code).json")
            let data = try Data(contentsOf: url)
            try data.write(to: directory.appendingPathComponent(url.lastPathComponent))
            return try JSONDecoder().decode([String: String].self, from: data)
        }
        let original = try catalog("tr")
        precondition(Set(original.values).count == original.count, "Duplicate source strings")
        func slots(_ text: String) -> [String] {
            text.matches(of: #/\{[0-9]+\}/#).map { String($0.output) }.sorted()
        }
        for (code, _) in AppLanguage.languages {
            let table = try catalog(code)
            precondition(table.keys == original.keys, "Incorrect keys in \(code)")
            for (id, source) in original {
                let value = table[id]!
                precondition(!value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    && slots(source) == slots(value), "Invalid translation \(code) \(id)")
            }
            let prompts = [
                "NSCameraUsageDescription": table["574"]!,
                "NSMicrophoneUsageDescription": table["575"]!,
            ]
            let localized = resources.appendingPathComponent(code + ".lproj")
            try fm.createDirectory(at: localized, withIntermediateDirectories: true)
            let plist = try PropertyListSerialization.data(fromPropertyList: prompts, format: .binary, options: 0)
            try plist.write(to: localized.appendingPathComponent("InfoPlist.strings"))
        }
        print("Validated \(AppLanguage.languages.count) languages × \(original.count) strings")
    }
}
