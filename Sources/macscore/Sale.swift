import Foundation

#if canImport(CryptoKit)
    import CryptoKit
#elseif canImport(Crypto)
    import Crypto
#endif

/// A receipt pins one snapshot, not a trusted appraisal or the owner's identity.
struct SaleReceipt: Codable {
    let code: String
    let salt: String
    let device: String

    static func ageNotice(_ date: Date, now: Date = Date()) -> String? {
        let age = now.timeIntervalSince(date)
        if age < -300 { return L("Tarama zamanı gelecekte görünüyor. Saati kontrol edin.") }
        if age > 7 * 86400 { return L("Tarama 7 günden eski. Yeni bir rapor isteyin.") }
        return nil
    }

    func matchesCode(_ input: String) -> Bool {
        let compact = input.uppercased().filter { $0 != "-" && !$0.isWhitespace }
        return compact == code.filter { $0 != "-" }
    }

    static func normalize(_ value: String) -> String? {
        let serial = value.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard (8...16).contains(serial.utf8.count),
            serial.utf8.allSatisfy({
                (65...90).contains($0) || (48...57).contains($0)
            })
        else { return nil }
        return serial
    }

    #if canImport(CryptoKit) || canImport(Crypto)
        static func deviceHash(_ serial: String, salt: String) -> String {
            let message = Data("MacScore.device.v1|\(salt)|\(serial)".utf8)
            return SHA256.hash(data: message).map { String(format: "%02x", $0) }.joined()
        }

        func matchesSerial(_ serial: String) -> Bool {
            guard let value = Self.normalize(serial) else { return false }
            return Self.deviceHash(value, salt: salt) == device
        }
    #endif
}

enum SaleFile {
    enum Failure: LocalizedError {
        case unsupported, invalid, missing, version, code
        var errorDescription: String? {
            switch self {
            case .unsupported: return L("Bu derlemede imza desteği yok. MacScore doğrulayıcısını kullanın.")
            case .invalid: return L("Satış raporu doğrulanamadı. Değişmemiş orijinal dosyayı isteyin.")
            case .missing: return L("Satış raporu için model, seri numarası ve yeterli ölçüm gerekiyor.")
            case .version: return L("Bu rapor sürümü desteklenmiyor.")
            case .code: return L("Dosya ilandaki rapor koduyla eşleşmiyor.")
            }
        }
    }

    #if canImport(CryptoKit) || canImport(Crypto)
        private struct Snapshot: Codable {
            let version: String
            let createdAt: Date
            let demo: Bool
            let facts: Facts
            let answers: [String: Bool]
            let score: Int
            let coverage: Int
            let decision: Decision
            let salt: String
            let device: String
        }

        private struct Envelope: Codable {
            let format: String
            let key: Data
            let payload: Data
            let signature: Data
        }

        private static let domain = Data("MacScore.sale.v1\n".utf8)
        private static let format = "MacScore-Sale-1"
        private static func encode<T: Encodable>(_ value: T) throws -> Data {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            return try encoder.encode(value)
        }

        static func code(_ data: Data) -> String {
            let hex = SHA256.hash(data: data).prefix(16).map { String(format: "%02X", $0) }
            return "MS-"
                + stride(from: 0, to: hex.count, by: 4).map { hex[$0..<$0 + 4].joined() }.joined(separator: "-")
        }

        static func create(_ report: Report, serial: String) throws -> Data {
            guard !report.demo, let score = report.score,
                let serial = SaleReceipt.normalize(serial), report.facts.modelID?.isEmpty == false,
                report.facts.capacitySource != .manual
            else { throw Failure.missing }
            let salt = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
            var answers = [String: Bool]()
            for row in report.manual where row.state == .pass || row.state == .warning {
                answers[row.id] = row.state == .pass
            }
            let snapshot = Snapshot(
                version: report.version, createdAt: report.createdAt, demo: false,
                facts: report.facts, answers: answers, score: score, coverage: report.coverage,
                decision: report.decision, salt: salt, device: SaleReceipt.deviceHash(serial, salt: salt))
            let bytes = try encode(snapshot)
            let key = P256.Signing.PrivateKey()
            let signature = try key.signature(for: domain + bytes)
            let data = try encode(
                Envelope(
                    format: format, key: key.publicKey.x963Representation,
                    payload: bytes, signature: signature.rawRepresentation))
            _ = try open(data)
            return data
        }
    #endif

    static func open(_ bytes: Data) throws -> InspectionRecord {
        #if canImport(CryptoKit) || canImport(Crypto)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            guard bytes.count <= 32768,
                let envelope = try? decoder.decode(Envelope.self, from: bytes),
                envelope.format == format, (try? encode(envelope)) == bytes,
                envelope.key.count == 65, envelope.key.first == 4, envelope.signature.count == 64,
                let key = try? P256.Signing.PublicKey(x963Representation: envelope.key),
                let signature = try? P256.Signing.ECDSASignature(rawRepresentation: envelope.signature),
                key.isValidSignature(signature, for: domain + envelope.payload),
                let snapshot = try? decoder.decode(Snapshot.self, from: envelope.payload)
            else { throw Failure.invalid }
            guard Assessment.supported.contains(snapshot.version) else { throw Failure.version }
            guard !snapshot.demo else { throw InspectionRecord.Failure.demo }
            let hex = CharacterSet(charactersIn: "0123456789abcdef")
            guard snapshot.device.utf8.count == 64, snapshot.salt.utf8.count == 32,
                (snapshot.salt + snapshot.device).rangeOfCharacter(from: hex.inverted) == nil,
                snapshot.facts.modelID?.isEmpty == false, snapshot.facts.capacitySource != .manual,
                snapshot.createdAt.timeIntervalSince1970 >= 0
            else { throw Failure.invalid }
            try InspectionRecord.validate(snapshot.facts)
            var manual = [Inspection: Bool]()
            for (id, answer) in snapshot.answers {
                guard let item = Inspection(rawValue: id) else { throw Failure.invalid }
                manual[item] = answer
            }
            let f = snapshot.facts
            if let detail = f.physical, PhysicalStep.results(detail) != manual { throw Failure.invalid }
            let record = InspectionRecord(
                title: f.modelID.flatMap(Catalog.model) ?? f.model ?? f.modelID ?? "MacBook",
                date: snapshot.createdAt, facts: f, manual: manual, source: L("Satıcı imzası · Kimlik doğrulanmadı"),
                receipt: SaleReceipt(code: code(bytes), salt: snapshot.salt, device: snapshot.device),
                rules: snapshot.version)
            let computed = record.report
            guard snapshot.score == computed.score, snapshot.coverage == computed.coverage,
                snapshot.decision == computed.decision
            else { throw Failure.invalid }
            return record
        #else
            throw Failure.unsupported
        #endif
    }
}
