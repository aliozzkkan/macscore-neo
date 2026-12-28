import AppKit
import SwiftUI

enum WorkspacePage: String, CaseIterable, Identifiable {
    case overview, measurements, tests, transfer, export, preferences
    var id: Self { self }
    var title: String {
        switch self {
        case .overview: return L("Tarama sonuçları")
        case .measurements: return L("Ölçümler")
        case .tests: return L("Fiziksel testler")
        case .transfer: return L("Devir güvenliği")
        case .export: return L("Raporlar")
        case .preferences: return L("Tarama ayarları")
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
        let waiting = L("Okunamadı")
        let disk = f.diskBytes.map { "\(Int((Double($0) / 1e9).rounded())) GB" }
        let lockKnown = report.security.allSatisfy { $0.state != .unknown }
        let security = report.security.map(\.id)
        let lockState = state(security, known: lockKnown)
        let identity = f.model?.components(separatedBy: " · ").first
        let load = f.load
        return [
            card(
                0, L("Bu Mac"), identity ?? "MacBook", f.modelID ?? waiting,
                f.os.map { "macOS " + $0 } ?? L("Sistem bilgileri"),
                "laptopcomputer", ["identity", "panics", "keyboardModel"], known: f.modelID != nil),
            card(
                1, L("Enerji"), L("Pil sağlığı"), f.capacity.map { L("%{0} kapasite", $0) } ?? waiting,
                f.cycles.map { L("{0} döngü", $0) } ?? L("Döngü bilinmiyor"), "battery.75",
                [
                    "capacity", "condition", "cycles", "cycleMismatch", "pack", "packYear", "charger", "drain",
                    "low",
                ],
                known: f.capacity != nil),
            card(
                2, L("Depolama"), f.solidState == true ? L("Dahili SSD") : L("Dahili disk"), disk ?? waiting,
                f.smart == .verified
                    ? L("SMART doğrulandı") : f.smart == .failing ? L("Arıza uyarısı") : L("SMART belirsiz"),
                "internaldrive", ["smart", "nvme", "disk"], known: f.diskBytes != nil),
            card(
                3, L("Performans"), L("İşlemci"), f.chip ?? waiting,
                load?.cpuRate.map { L("{0} M işlem/sn", $0) } ?? L("Yük testi yapılmadı"),
                "cpu", ["cpu", "parallel", "gpu", "thermal", "stability", "protection"], known: f.chip != nil),
            card(
                4, L("Donanım"), L("Bellek"), f.memory ?? waiting,
                load?.memoryMiB.map { L("{0} MiB test alanı", $0) } ?? L("Bellek testi yapılmadı"),
                "memorychip", ["identity", "ram"], known: f.memory != nil),
            card(
                5, L("Güvenlik"), L("Devir kontrolü"),
                lockState == .critical
                    ? L("Devir engeli")
                    : lockState == .warning ? L("İnceleyin") : lockKnown ? L("Kontroller tamam") : L("Kontrol eksik"),
                L("Kilit, MDM ve ADE"), "lock.shield", security, known: lockKnown, section: .transfer),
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
