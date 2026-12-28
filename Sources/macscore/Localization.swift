import Foundation

/// The command-line utility and portable verifier keep their original language.
/// Only the app bundle opts into catalog loading. Machine identifiers are never translated.
enum AppLanguage {
    static let key = "interfaceLanguage"
    static let languages = [
        ("tr", "Türkçe"), ("en", "English"), ("de", "Deutsch"), ("fr", "Français"),
        ("es", "Español"), ("it", "Italiano"), ("pt-BR", "Português (Brasil)"),
        ("ja", "日本語"), ("ko", "한국어"), ("zh-Hans", "简体中文"), ("ru", "Русский"),
    ]

    static func resolve(_ choice: String, preferred: [String]) -> String {
        if languages.contains(where: { $0.0 == choice }) { return choice }
        for locale in preferred {
            let prefix = locale.prefix(2).lowercased()
            if let match = languages.first(where: { $0.0.prefix(2) == prefix }) { return match.0 }
        }
        return "en"
    }

    #if MACSCORE_APP
        private static let system = resolve("", preferred: Locale.preferredLanguages)
        static var code: String {
            let choice = UserDefaults.standard.string(forKey: key) ?? ""
            return choice.isEmpty ? system : resolve(choice, preferred: [system])
        }

        private static let catalogs: [String: [String: String]] = {
            func read(_ language: String) -> [String: String] {
                guard let url = Bundle.main.url(forResource: language, withExtension: "json", subdirectory: "Locales"),
                    let data = try? Data(contentsOf: url),
                    let catalog = try? JSONDecoder().decode([String: String].self, from: data)
                else { return [:] }
                return catalog
            }
            let original = read("tr")
            var tables = [String: [String: String]]()
            for (language, _) in languages where language != "tr" {
                let entries = read(language)
                for (key, text) in original {
                    tables[language, default: [:]][text] = entries[key]
                }
            }
            return tables
        }()

        static func localized(_ source: String) -> String { catalogs[code]?[source] ?? source }
    #else
        static let code = "tr"
        static func localized(_ source: String) -> String { source }
    #endif
}

/// Use numbered arguments so translators can change their order. Never interpret
/// a measured string as a format specifier or expand placeholders inside it.
func L(_ source: String, _ values: Any...) -> String {
    let template = AppLanguage.localized(source)
    guard !values.isEmpty else { return template }
    var rest = template[...]
    var result = ""
    while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}"),
        let index = Int(rest[rest.index(after: open)..<close]), values.indices.contains(index)
    {
        result += rest[..<open] + String(describing: values[index])
        rest = rest[rest.index(after: close)...]
    }
    return result + rest
}
