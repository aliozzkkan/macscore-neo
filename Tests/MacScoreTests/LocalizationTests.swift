import XCTest

@testable import macscore

final class LocalizationTests: XCTestCase {
    func testSystemSelectionAndOverride() {
        XCTAssertEqual(AppLanguage.languages.count, 11)
        XCTAssertEqual(AppLanguage.resolve("", preferred: ["sv-SE", "pt-PT"]), "pt-BR")
        XCTAssertEqual(AppLanguage.resolve("", preferred: ["zh-Hans-CN"]), "zh-Hans")
        XCTAssertEqual(AppLanguage.resolve("de", preferred: ["tr"]), "de")
        XCTAssertEqual(AppLanguage.resolve("invalid", preferred: []), "en")
    }

    func testInterpolationDoesNotInterpretValues() {
        XCTAssertEqual(L("{1} %{0}", 93, "{0}%"), "{0}% %93")
        XCTAssertEqual(L("Pil %{0}", 93), "Pil %93")
    }
}
