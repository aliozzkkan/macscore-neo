import SwiftUI
import UniformTypeIdentifiers

/// Saving is explicit. Imported snapshots are parsed again on every load.
struct DesktopArchive {
    let folder: URL
    init(
        folder: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(Art.name + "/History", isDirectory: true)
    ) { self.folder = folder }

    struct Entry: Identifiable {
        let file: URL
        let record: InspectionRecord
        var id: String { file.lastPathComponent }
        var local: Bool { file.lastPathComponent.hasPrefix("scan-") }
        var source: String { local ? L("Bu Mac") : record.receipt == nil ? L("İmzasız dosya") : L("İmzalı dosya") }
        var label: String {
            record.title + " · "
                + record.date.formatted(
                    .dateTime.locale(Locale(identifier: AppLanguage.code)).day().month().hour().minute().second()) + " · "
                + source
        }
    }

    func read(_ url: URL) throws -> InspectionRecord {
        let meta = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
        guard meta.isRegularFile == true, meta.isSymbolicLink != true, let size = meta.fileSize, size <= 262144
        else {
            throw InspectionRecord.Failure.unexpected
        }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        return try InspectionRecord.read(try file.read(upToCount: 262145) ?? Data())
    }
    func load() throws -> (entries: [Entry], skipped: Int) {
        guard FileManager.default.fileExists(atPath: folder.path) else { return ([], 0) }
        let urls = try FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
        var skipped = 0
        let entries: [Entry] = urls.filter { $0.pathExtension == "json" }.compactMap { file in
            guard let r = try? read(file) else {
                skipped += 1
                return nil
            }
            return Entry(file: file, record: r)
        }
        return (entries.sorted { $0.record.date > $1.record.date }, skipped)
    }

    func add(_ data: Data, local: Bool) throws -> Entry {
        let record = try InspectionRecord.read(data)
        // Discard unknown fields on unsigned imports. Keep receipt bytes intact for reverification.
        let bytes = record.receipt == nil ? Data(try record.report.json().utf8) : data
        let file = folder.appendingPathComponent((local ? "scan-" : "import-") + UUID().uuidString + ".json")
        try FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try bytes.write(to: file, options: .atomic)
        return Entry(file: file, record: record)
    }

    func remove(_ entry: Entry) throws {
        guard entry.file.deletingLastPathComponent().standardizedFileURL.path == folder.standardizedFileURL.path
        else { throw CocoaError(.fileWriteNoPermission) }
        try FileManager.default.removeItem(at: entry.file)
    }
}

struct HistoryView: View {
    let report: Report?
    let store: DesktopArchive
    @Environment(\.dismiss) private var dismiss
    @State private var records: [DesktopArchive.Entry] = []
    @State private var primary: String?
    @State private var secondary: String?
    @State private var removing: DesktopArchive.Entry?
    @State private var message = ""
    @State private var skipped = 0
    @State private var error = false

    private var selected: DesktopArchive.Entry? { records.first { $0.id == primary } }
    private var current: Report? { selected?.record.report ?? report }
    private var other: Report? { records.first { $0.id == secondary }?.record.report }
    private func notice(_ text: String, failed: Bool = false) {
        message = text
        error = failed
    }
    private func reload() {
        do {
            (records, skipped) = try store.load()
            if report == nil && selected == nil { primary = records.first?.id }
            if secondary == primary || !records.contains(where: { $0.id == secondary }) { secondary = nil }
        } catch { notice(L("Geçmiş okunamadı. Klasör izinlerini kontrol edin."), failed: true) }
    }
    private func insert(_ data: Data, local: Bool) throws {
        let incoming = try InspectionRecord.read(data)
        if let old = records.first(where: {
            $0.record.date == incoming.date && $0.record.receipt?.code == incoming.receipt?.code
                && (try? $0.record.report.json()) == (try? incoming.report.json())
        }) {
            notice(L("Bu rapor zaten geçmişte."))
            if !local {
                primary = old.id
                secondary = nil
            }
            return
        }
        let first = records.isEmpty
        let entry = try store.add(data, local: local)
        reload()
        if !local {
            if report != nil || !first { secondary = entry.id } else { primary = entry.id }
        }
        notice(local ? L("Tarama bu Mac’e kaydedildi.") : L("Rapor geçmişe eklendi."))
    }
    private func importFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let f = try FileHandle(forReadingFrom: url)
            defer { try? f.close() }
            try insert(try f.read(upToCount: 262145) ?? Data(), local: false)
        } catch { notice(error.localizedDescription, failed: true) }
    }

    private func selector(_ title: String, selection: Binding<String?>, first: Bool) -> some View {
        HStack {
            Picker(title, selection: selection) {
                if !first || report != nil {
                    Text(first ? L("Geçerli tarama") : L("Karşılaştırma kapalı")).tag(nil as String?)
                }
                ForEach(records.filter { first || $0.id != primary }) { entry in
                    Text(entry.label).tag(Optional(entry.id))
                }
            }
            if first, let selected {
                Button {
                    removing = selected
                } label: {
                    Image(systemName: "trash")
                }.help(L("Geçmişten sil"))
            }
        }
    }

    private func compare(_ a: Report, _ b: Report?) -> some View {
        func row(_ label: String, _ extract: (Report) -> String) -> some View {
            HStack(alignment: .top, spacing: 16) {
                Text(label).frame(width: 137, alignment: .leading).foregroundStyle(Art.ink.opacity(0.8))
                Text(extract(a)).frame(maxWidth: .infinity, alignment: .leading)
                if let b { Text(extract(b)).frame(maxWidth: .infinity, alignment: .leading) }
            }.font(.system(size: 14, weight: .medium, design: .rounded)).fixedSize(
                horizontal: false, vertical: true)
        }
        return VStack(alignment: .leading, spacing: 11) {
            row(L("Cihaz")) { $0.device }
            row(L("Yöntem")) { $0.modeName + " · " + $0.version }
            row(L("Puan / Kapsam")) { $0.headline + " · %" + String($0.coverage) }
            row(L("Değerlendirme")) { $0.decision.title }
            row(L("Puan kayıpları")) { report in
                if report.version != Assessment.version || report.score == nil { return "–" }
                let losses = report.deductions
                return losses.isEmpty
                    ? L("Kayıp yok") : losses.map { "\($0.name) −\($0.points)" }.joined(separator: " · ")
            }
            row(L("Öncelikli bulgu")) { $0.priorities.first?.name ?? L("Uyarı yok") }
            Divider()
            row(L("İşlemci / RAM")) { [$0.facts.chip, $0.facts.memory].compactMap { $0 }.joined(separator: " · ") }
            row(L("Pil kapasitesi")) { $0.facts.capacity.map { "%\($0)" } ?? "–" }
            row(L("Döngü")) { $0.facts.cycles.map(String.init) ?? "–" }
            row(L("Depolama")) { $0.facts.diskBytes.map { "\($0/1_000_000_000) GB" } ?? "–" }
            row(L("Disk sağlığı")) { $0.health.first { $0.id == "smart" }?.state.label ?? "–" }
            row(L("İşlemci hızı")) { $0.facts.load?.cpuRate.map { L("{0} M işlem/sn", $0) } ?? "–" }
            row(L("Grafik hızı")) { $0.facts.load?.gpuRate.map { L("{0} bin öğe/sn", $0) } ?? "–" }
            row(L("Devir")) {
                $0.security.filter { $0.state != .pass }.map(\.name).joined(separator: ", ").nonEmpty
                    ?? L("Yerel engel görünmüyor")
            }
            Divider()
            ForEach(Inspection.allCases, id: \.self) { group in
                row(group.name) { $0.manual.first { $0.id == group.rawValue }?.state.label ?? "–" }
            }
            if let b,
                a.coverage != b.coverage || a.version != b.version || a.facts.load?.mode != b.facts.load?.mode
            {
                Label(
                    L("Test türü, kapsam veya sürüm farklı. Puanları doğrudan kıyaslamayın."),
                    systemImage: "exclamationmark.triangle"
                ).foregroundStyle(Art.tint(.warning))
            }
            if a.facts.load != nil {
                let pool = records.filter { $0.local || $0.record.receipt != nil }.map(\.record)
                let summary = History.localComparison(a, others: pool)
                Text(
                    summary.isEmpty
                        ? L("Hız karşılaştırması için aynı model, çip, bellek ve test türünde üç ayrı yerel veya imzalı ölçüm gerekir.")
                        : summary.joined(separator: " ") + L(" Aynı cihazdan farklı taramalar olabilir.")
                ).font(.callout)
            }
        }.padding(18).glass(18, dark: true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L("Tarama geçmişi")).roundText(24, .bold)
                Spacer()
                Button(L("Kapat")) { dismiss() }.keyboardShortcut(.cancelAction)
            }
            Text(L("Yalnızca eklediğiniz raporlar bu Mac’te saklanır. Satıcının cihazında kayıt için izin alın."))
            HStack {
                if let report {
                    Button(L("Geçerli taramayı kaydet")) {
                        do { try insert(Data(report.json().utf8), local: true) } catch {
                            notice(error.localizedDescription, failed: true)
                        }
                    }
                }
                Button(L("JSON raporu ekle"), action: importFile)
                if !message.isEmpty {
                    Text(message).foregroundStyle(error ? Art.tint(.warning) : Art.mint).font(.callout)
                }
            }
            if skipped > 0 { Text(L("{0} geçersiz kayıt açılmadı.", skipped)).foregroundStyle(Art.tint(.warning)) }
            if !records.isEmpty {
                selector(L("Rapor"), selection: $primary, first: true)
                selector(L("Karşılaştır"), selection: $secondary, first: false)
                ScrollView {
                    if let current { compare(current, other).padding(Art.scrollGutter) }
                }.padding(-Art.scrollGutter)
                Text(L("İmza dosyanın bütünlüğünü gösterir. Cihazın kimliğini ve ilan kodunu ayrıca doğrulayın."))
                    .font(.caption)
            } else {
                Spacer()
                Label(
                    L("Henüz kayıt yok. Bir tarama kaydedin veya rapor ekleyin."),
                    systemImage: "clock.arrow.circlepath"
                ).frame(maxWidth: .infinity)
                Spacer()
            }
        }.padding(26).frame(width: 730, height: 550)
            .background(DesktopBackground(history: true))
            .desktopAppearance()
            .onAppear(perform: reload)
            .onChange(of: primary) { value in if value == secondary { secondary = nil } }
            .alert(
                L("Bu kayıt geçmişten silinsin mi?"),
                isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                presenting: removing
            ) { entry in
                Button(L("İptal"), role: .cancel) {}
                Button(L("Sil"), role: .destructive) {
                    do {
                        try store.remove(entry)
                        primary = nil
                        reload()
                        notice(L("Kayıt silindi."))
                    } catch { notice(error.localizedDescription, failed: true) }
                }
            } message: { entry in
                Text(entry.label + L(" · İçe aktarılan asıl dosya korunur."))
            }
    }
}

extension String {
    fileprivate var nonEmpty: String? { isEmpty ? nil : self }
}
