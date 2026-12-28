import Foundation

/// Shared with the phone. Imported HTML, scores, verdicts and free-form explanations
/// are never rendered. Rebuild a report from the typed observations only.
struct InspectionRecord: Identifiable, Codable {
    let id: UUID
    var title: String
    let date: Date
    let facts: Facts
    let manual: [Inspection: Bool]
    let source: String
    let receipt: SaleReceipt?

    // Older stored records predate the version field and used the original weights.
    let rules: String?
    var report: Report { Assessment.build(facts, answers: manual, now: date, rules: rules ?? "1.0.0-rc.1") }

    init(
        title: String, date: Date = Date(), facts: Facts, manual: [Inspection: Bool], source: String,
        receipt: SaleReceipt? = nil, rules: String = Assessment.version
    ) {
        id = UUID()
        self.title = String(title.prefix(64))
        self.date = date
        self.facts = facts
        self.manual = manual
        self.source = source
        self.receipt = receipt
        self.rules = rules
    }

    enum Failure: LocalizedError {
        case unexpected, demo, invalid
        var errorDescription: String? {
            switch self {
            case .unexpected: return L("MacScore JSON raporu tanınamadı.")
            case .demo: return L("Örnek raporlar gerçek cihazlarla karşılaştırılamaz.")
            case .invalid: return L("Ölçüm değerleri veya fiziksel test sonuçları geçersiz.")
            }
        }
    }

    static func validate(_ f: Facts) throws {
        let labels = [f.modelID, f.model, f.memory, f.os, f.chip].compactMap { $0 }
        guard f.physical?.keys.allSatisfy({ PhysicalStep(rawValue: $0) != nil }) != false, f.load?.valid != false,
            f.diagnostics?.valid != false,
            labels.allSatisfy({ $0.count <= 96 && $0.rangeOfCharacter(from: .controlCharacters) == nil }),
            (1...100).contains(f.capacity ?? 1), (0...100000).contains(f.cycles ?? 0),
            (f.diskBytes ?? 1) > 0, (f.recentPanics ?? 0) >= 0
        else { throw Failure.invalid }
    }

    static func read(_ data: Data) throws -> InspectionRecord {
        guard data.count <= 262144 else { throw Failure.unexpected }
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            obj["format"] != nil || obj["signature"] != nil || obj["payload"] != nil
        {
            return try SaleFile.open(data)
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let input = try? decoder.decode(Report.self, from: data), input.schemaVersion == 1
        else { throw Failure.unexpected }
        guard !input.demo else { throw Failure.demo }
        let f = input.facts
        try validate(f)
        var manual: [Inspection: Bool] = [:]
        var seen = Set<Inspection>()
        for row in input.manual {
            guard let item = Inspection(rawValue: row.id), seen.insert(item).inserted else {
                throw Failure.invalid
            }
            switch row.state {
            case .pass: manual[item] = true
            case .warning: manual[item] = false
            case .skipped, .unknown: break
            default: throw Failure.invalid
            }
        }
        if let detail = f.physical, PhysicalStep.results(detail) != manual { throw Failure.invalid }
        let name = f.modelID.flatMap(Catalog.model) ?? f.model ?? f.modelID ?? "MacBook"
        return InspectionRecord(
            title: name, date: input.createdAt, facts: f, manual: manual,
            source: f.capacitySource == .manual ? L("İmzasız · Elle girilen rapor") : L("İmzasız · İçe aktarılan rapor"),
            rules: Assessment.supported.contains(input.version) ? input.version : Assessment.version)
    }
}
