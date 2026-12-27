import AppKit
import SwiftUI

enum WorkspacePage: String, CaseIterable, Identifiable {
    case overview, measurements, tests, transfer, export, preferences
    var id: Self { self }
    var title: String {
        switch self {
        case .overview: return "Tarama sonuçları"
        case .measurements: return "Ölçümler"
        case .tests: return "Fiziksel testler"
        case .transfer: return "Devir güvenliği"
        case .export: return "Raporlar"
        case .preferences: return "Tarama ayarları"
        }
    }
    var symbol: String {
        switch self {
        case .overview: return "house"
        case .measurements: return "chart.bar"
        case .tests: return "checklist"
        case .transfer: return "lock.shield"
        case .export: return "doc.text"
        case .preferences: return "slider.horizontal.3"
        }
    }
}

extension Art {
    static func image(_ name: String) -> NSImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png") else { return nil }
        return NSImage(contentsOf: url)
    }
    static let hardware = image("Hardware")
}

extension View {
    func roundText(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> some View {
        font(.system(size: size, weight: weight, design: .rounded))
    }
}

struct BoardItem: Identifiable {
    let id: Int
    let name: String
    let title: String
    let details: String
    let footer: String
    let icon: String
    let state: CheckState
    let section: WorkspacePage
    let checks: [String]
    static func items(_ report: Report) -> [BoardItem] {
        let f = report.facts
        let rows = report.security + report.health
        func card(
            _ id: Int, _ name: String, _ title: String, _ details: String, _ footer: String,
            _ icon: String, _ keys: [String], known: Bool, section: WorkspacePage = .measurements
        ) -> BoardItem {
            BoardItem(
                id: id, name: name, title: title, details: details, footer: footer, icon: icon,
                state: (id == 3 || id == 4) && f.load == nil && known && state(keys, known: known) == .info
                    ? .skipped : state(keys, known: known), section: section, checks: keys)
        }
        func state(_ keys: [String], known: Bool) -> CheckState {
            let subset = rows.filter { keys.contains($0.id) }
            if subset.contains(where: { $0.state == .critical }) { return .critical }
            if subset.contains(where: { $0.state == .warning }) { return .warning }
            if !known
                || subset.contains(where: { $0.state == .unknown && ($0.weight > 0 || $0.id == "condition") })
            {
                return .unknown
            }
            if subset.contains(where: { $0.state == .pass }) { return .pass }
            return .info
        }
        let waiting = "Okunamadı"
        let disk = f.diskBytes.map { "\(Int((Double($0) / 1e9).rounded())) GB" }
        let lockKnown = report.security.allSatisfy { $0.state != .unknown }
        let security = report.security.map(\.id)
        let lockState = state(security, known: lockKnown)
        let identity = f.model?.components(separatedBy: " · ").first
        let load = f.load
        return [
            card(
                0, "Bu Mac", identity ?? "MacBook", f.modelID ?? waiting,
                f.os.map { "macOS " + $0 } ?? "Sistem bilgileri",
                "laptopcomputer", ["identity", "panics", "keyboardModel"], known: f.modelID != nil),
            card(
                1, "Enerji", "Pil sağlığı", f.capacity.map { "%\($0) kapasite" } ?? waiting,
                f.cycles.map { "\($0) döngü" } ?? "Döngü bilinmiyor", "battery.75",
                [
                    "capacity", "condition", "cycles", "cycleMismatch", "pack", "packYear", "charger", "drain",
                    "low",
                ],
                known: f.capacity != nil),
            card(
                2, "Depolama", f.solidState == true ? "Dahili SSD" : "Dahili disk", disk ?? waiting,
                f.smart == .verified
                    ? "SMART doğrulandı" : f.smart == .failing ? "Arıza uyarısı" : "SMART belirsiz",
                "internaldrive", ["smart", "nvme", "disk"], known: f.diskBytes != nil),
            card(
                3, "Performans", "İşlemci", f.chip ?? waiting,
                load?.cpuRate.map { "\($0) M işlem/sn" } ?? "Yük testi yapılmadı",
                "cpu", ["cpu", "parallel", "gpu", "thermal", "stability", "protection"], known: f.chip != nil),
            card(
                4, "Donanım", "Bellek", f.memory ?? waiting,
                load?.memoryMiB.map { "\($0) MiB test alanı" } ?? "Bellek testi yapılmadı",
                "memorychip", ["identity", "ram"], known: f.memory != nil),
            card(
                5, "Güvenlik", "Devir kontrolü",
                lockState == .critical
                    ? "Devir engeli"
                    : lockState == .warning ? "İnceleyin" : lockKnown ? "Kontroller tamam" : "Kontrol eksik",
                "Kilit, MDM ve ADE", "lock.shield", security, known: lockKnown, section: .transfer),
        ]
    }
}

struct ResultStatus: View {
    let state: CheckState
    var body: some View {
        let symbol: String
        switch state {
        case .pass: symbol = "checkmark.circle.fill"
        case .warning, .critical: symbol = "exclamationmark.triangle.fill"
        case .unknown: symbol = "questionmark.circle"
        case .skipped: symbol = "minus.circle"
        case .info: symbol = "info.circle.fill"
        }
        return Image(systemName: symbol).font(.system(size: 14)).foregroundStyle(Art.tint(state))
            .frame(width: 16).accessibilityLabel(state.label).help(state.label)
    }
}

struct HardwareImage: View {
    let item: BoardItem

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width * 0.99, geo.size.height * 1.16)
            if let atlas = Art.hardware {
                Image(nsImage: atlas).resizable()
                    .frame(width: size * 3, height: size * 2)
                    .offset(x: -CGFloat(item.id % 3) * size, y: -CGFloat(item.id / 3) * size)
                    .frame(width: size, height: size, alignment: .topLeading).clipped()
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: item.icon).font(.system(size: min(54, geo.size.height * 0.7)))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }.clipped()
    }
}

enum ResultLayout: String, CaseIterable {
    case list = "Liste"
    case widgets = "Widget"
    case thumbnails = "Küçük resimler"

    var symbol: String {
        switch self {
        case .list: return "list.bullet"
        case .widgets: return "square.grid.2x2"
        case .thumbnails: return "square.grid.3x3"
        }
    }

    func columns(for width: CGFloat) -> Int {
        switch self {
        case .list: return 1
        case .widgets: return 3
        case .thumbnails: return width >= 990 ? 6 : 3
        }
    }
}
