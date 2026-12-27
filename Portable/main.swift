import Foundation

// Build the offline UI with the CLI's own scoring tables, questions and catalog.
// No server, remote dependencies or Swift runtime needed on the inspected Mac.
func check(_ id: String, _ f: Facts) -> Check {
    let r = Assessment.build(f, rules: Assessment.previous)
    return (r.security + r.health).first { $0.id == id }!
}

func choices<T: RawRepresentable>(_ all: [T], _ make: (T) -> Check) -> [String: Check] where T.RawValue == String {
    Dictionary(uniqueKeysWithValues: all.map { ($0.rawValue, make($0)) })
}

struct Rules: Encodable {
    let supported = Assessment.supported
    let version = Assessment.version
    let previous = Assessment.previous
    let weights = ScoreV2.weights
    let limits = ScoreV2.limits
    let wearLoss = (0...100).map(ScoreV2.capacityLoss)
    let cycleLoss = (0...1080).map(ScoreV2.cycleLoss)
    let diskLoss = (0...255).map(ScoreV2.diskLoss)
    let dropLoss = (0...100).map(ScoreV2.dropLoss)
    let serviceLoss = ScoreV2.serviceLoss
    let handover = Assessment.handover
    let butterfly = Catalog.butterfly
    let models = Catalog.models
    let minimum = Assessment.minimumCoverage
    let dropThreshold = Assessment.dropThreshold
    let storageCap = Assessment.storageCap
    let batteryCap = Assessment.batteryCap
    let threshold = Assessment.batteryThreshold
    let decision = Dictionary(uniqueKeysWithValues: Decision.allCases.map { ($0.rawValue, $0.title) })
    let capacity = (0...100).map { check("capacity", Facts(capacity: $0 == 0 ? nil : $0, capacitySource: .macOS)) }
    let condition = choices(Condition.allCases) { check("condition", Facts(condition: $0)) }
    let smart = choices(SMART.allCases) { check("smart", Facts(smart: $0)) }
    let lock = choices(Flag.allCases) { check("lock", Facts(lock: $0)) }
    let mdm = choices(Flag.allCases) { check("mdm", Facts(mdm: $0)) }
    let ade = choices(Flag.allCases) { check("ade", Facts(ade: $0)) }
    let sip = choices(Flag.allCases) { check("sip", Facts(sip: $0)) }
    let steps = PhysicalStep.allCases.map { ["id": $0.id, "name": $0.name, "group": $0.group.rawValue] }
    let prompts = Inspection.allCases.map(\.prompt)
    let skipped = Assessment.build(Facts(), rules: Assessment.previous).manual
    let passed = Assessment.build(
        Facts(), answers: Dictionary(uniqueKeysWithValues: Inspection.allCases.map { ($0, true) }),
        rules: Assessment.previous
    ).manual
    let failed = Assessment.build(
        Facts(), answers: Dictionary(uniqueKeysWithValues: Inspection.allCases.map { ($0, false) }),
        rules: Assessment.previous
    ).manual
}

let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys]
let json = String(decoding: try encoder.encode(Rules()), as: UTF8.self)
func source(_ file: String) throws -> String {
    try String(contentsOfFile: "Portable/" + file, encoding: .utf8)
}
let page = try source("buyer.html")
let script = ["shared.js", "sale.js", "buyer.js"]
func imageURL(_ name: String) throws -> String {
    let url = URL(fileURLWithPath: "Artwork/" + name + ".png")
    return "data:image/png;base64," + (try Data(contentsOf: url)).base64EncodedString()
}
let css = try source("dusk.css")
    .replacingOccurrences(of: "DUSK_IMAGE", with: imageURL("Dusk"))
    .replacingOccurrences(of: "HARDWARE_IMAGE", with: "")
print(
    page.replacingOccurrences(of: "/*SCRIPT*/", with: try script.map(source).joined(separator: "\n"))
        .replacingOccurrences(
            of: "/*EXAMPLE*/",
            with: try Data(contentsOf: URL(fileURLWithPath: "Portable/example.json")).base64EncodedString()
        )
        .replacingOccurrences(of: "/*RULES*/", with: json.replacingOccurrences(of: "<", with: "\\u003c"))
        .replacingOccurrences(of: "/*DUSK_STYLE*/", with: css))
