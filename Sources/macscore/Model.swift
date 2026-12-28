import Foundation

enum CheckState: String, Codable {
    case pass, warning, critical, unknown, skipped, info

    var label: String {
        switch self {
        case .pass: return L("Uygun")
        case .warning: return L("Dikkat")
        case .critical: return L("Kritik")
        case .unknown: return L("Belirsiz")
        case .skipped: return L("Atlandı")
        case .info: return L("Bilgi")
        }
    }
}

enum Flag: String, Codable, CaseIterable { case yes, no, unknown }
enum Condition: String, Codable, CaseIterable { case normal, service, unknown }
enum SMART: String, Codable, CaseIterable { case verified, failing, unknown }
enum CapacitySource: String, Codable { case macOS, estimated, manual, unknown }

/// Only selected diagnostic fields cross the boundary into a report.
struct Facts: Codable {
    var modelID: String?
    var model: String?
    var chip: String?
    var memory: String?
    var os: String?
    var capacity: Int?
    var capacitySource: CapacitySource = .unknown
    var cycles: Int?
    var condition: Condition = .unknown
    var diskBytes: Int64?
    var solidState: Bool?
    var smart: SMART = .unknown
    var recentPanics: Int?
    var sip: Flag = .unknown
    var mdm: Flag = .unknown
    var ade: Flag = .unknown
    var lock: Flag = .unknown
    var diagnostics: Diagnostics?
    var load: LoadResult?
    var physical: [String: Bool]?
}

struct Check: Codable {
    let id: String
    let name: String
    let state: CheckState
    let detail: String
    let weight: Int
    let points: Int?

    init(
        _ id: String, _ name: String, _ state: CheckState, _ detail: String,
        _ weight: Int = 0, _ points: Int? = nil
    ) {
        self.id = id
        self.name = name
        self.state = state
        self.detail = detail
        self.weight = weight
        self.points = points
    }
}

enum Inspection: String, CaseIterable, Codable {
    case display, input, chassis, ports, media

    var name: String {
        switch self {
        case .display: return L("Ekran")
        case .input: return L("Klavye ve izleme paneli")
        case .chassis: return L("Kasa ve menteşe")
        case .ports: return L("Bağlantılar ve şarj")
        case .media: return L("Kamera ve ses")
        }
    }

    var prompt: String {
        switch self {
        case .display: return L("Açık ve koyu zeminde ekran lekesiz ve çizgisiz mi? Ölü piksel kontrolü geçti mi?")
        case .input: return L("Bir metin editöründe tüm tuşlar, tıklama ve iki parmakla kaydırma çalışıyor mu?")
        case .chassis: return L("Kasa düz, menteşe sağlam ve alt kapak şişme belirtisi olmadan kapalı mı?")
        case .ports: return L("Şarjı ve her bağlantı noktasını uygun kabloyla denediniz mi? Hepsi çalışıyor mu?")
        case .media: return L("Kamera görüntüsü, mikrofon kaydı ve iki hoparlörden ses düzgün mü?")
        }
    }

    var weight: Int {
        switch self {
        case .display: return 12
        case .input: return 7
        case .chassis: return 6
        case .ports, .media: return 5
        }
    }
}

enum Decision: String, Codable, CaseIterable {
    case stop, review, verify, handover
    var title: String {
        switch self {
        case .stop: return L("Satın almayı durdurun")
        case .review: return L("Ödeme öncesi inceleme gerekli")
        case .verify: return L("Kritik kontroller eksik")
        case .handover: return L("Devir işlemini doğrulayın")
        }
    }
}

struct Report: Codable {
    let schemaVersion: Int
    let version: String
    let createdAt: Date
    let demo: Bool
    let facts: Facts
    let health: [Check]
    let security: [Check]
    let manual: [Check]
    let coverage: Int
    let earned: Int
    let score: Int?
    let decision: Decision
    let explanation: String
    let handover: String
}

/// Detailed desktop observations use the five existing score groups.
enum PhysicalStep: String, CaseIterable, Identifiable {
    case display, keyboard, trackpad, touch, chassis, usb, charge, wifi, bluetooth, camera, mic, left, right
    var id: String { rawValue }
    var group: Inspection {
        switch self {
        case .display: return .display
        case .keyboard, .trackpad, .touch: return .input
        case .chassis: return .chassis
        case .usb, .charge, .wifi, .bluetooth: return .ports
        case .camera, .mic, .left, .right: return .media
        }
    }
    var name: String {
        switch self {
        case .display: return L("Ekran")
        case .keyboard: return L("Klavye")
        case .trackpad: return L("İzleme paneli")
        case .touch: return "Touch ID"
        case .chassis: return L("Kasa ve menteşe")
        case .usb: return L("USB ve bağlantılar")
        case .charge: return L("Şarj")
        case .wifi: return "Wi-Fi"
        case .bluetooth: return "Bluetooth"
        case .camera: return L("Kamera")
        case .mic: return L("Mikrofon")
        case .left: return L("Sol hoparlör")
        case .right: return L("Sağ hoparlör")
        }
    }
    static func results(_ observations: [String: Bool]) -> [Inspection: Bool] {
        var results = [Inspection: Bool]()
        for group in Inspection.allCases {
            let steps = allCases.filter { $0.group == group }
            if steps.contains(where: { observations[$0.id] == false }) {
                results[group] = false
            } else if steps.allSatisfy({ $0 == .touch || observations[$0.id] == true }) {
                results[group] = true
            }
        }
        return results
    }
    static func details(_ observations: [String: Bool], group: Inspection) -> String {
        allCases.filter { $0.group == group }.map {
            $0.name + " · " + (observations[$0.id].map { $0 ? L("sorunsuz") : L("sorun var") } ?? L("denenmedi"))
        }.joined(separator: "  /  ")
    }
}
