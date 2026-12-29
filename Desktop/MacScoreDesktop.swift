import AppKit
import CoreImage.CIFilterBuiltins
import LocalAuthentication
import SwiftUI
import UniformTypeIdentifiers

@main
struct MacScoreDesktop: App {
    var body: some Scene {
        Window(Art.name, id: "inspection") {
            Dashboard().frame(minWidth: 910, minHeight: 650).tint(Art.mint)
        }.windowStyle(.hiddenTitleBar).defaultSize(width: 1280, height: 804)
    }
}

@MainActor private struct Dashboard: View {
    @AppStorage(Art.classicKey) private var classic = false
    @State private var optionsExpanded = false
    @AppStorage(AppLanguage.key) private var language = ""
    @State private var page = WorkspacePage.preferences
    @State private var component: BoardItem?
    @State private var layout = ResultLayout.list
    @State private var inspection: PhysicalStep?
    @StateObject private var screenProbe = ScreenProbe()
    @State private var search = ""
    @State private var history = false
    @State private var find = false
    @FocusState private var searching: Bool
    @State private var mode = Mode.quick
    @State private var extended = false
    @State private var disk = false
    @State private var selling = false
    @State private var buying = true
    @State private var facts: Facts?
    @State private var started = Date()
    @State private var answers = [String: Bool]()
    @State private var serial: String?
    @State private var task: Task<Void, Never>?
    @State private var stopping = false
    @State private var pendingLoad: LoadRequest?
    @State private var loadStatus: Benchmark.Status?
    @State private var message: String?
    @State private var issued: Data?
    @State private var touch = ""

    private var report: Report? {
        guard var f = facts else { return nil }
        f.physical = answers.isEmpty ? nil : answers
        return Assessment.build(f, now: started)
    }

    private func requestScan() {
        let request = LoadRequest(mode: mode, disk: disk)
        if mode == .quick { scan(request) } else { pendingLoad = request }
    }

    @MainActor private func scan(_ request: LoadRequest) {
        guard task == nil else { return }
        let selection = request.mode
        let extra = extended
        let write = request.disk
        let sale = selling
        loadStatus = nil
        let time = Date()
        task = Task {
            let worker = Task.detached(priority: .userInitiated) {
                () -> (facts: Facts, serial: String?, blocked: String?) in
                var identifier: String?
                var f = Scanner(extended: extra).collect(now: time) { if sale { identifier = $0 } }
                let blocked = Benchmark.preflight(f, mode: selection, disk: write)
                if blocked == nil && !Task.isCancelled {
                    f.load = Benchmark.run(
                        selection, disk: write, cancelled: { Task.isCancelled },
                        progress: { value in
                            DispatchQueue.main.async { self.loadStatus = value }
                        })
                }
                return (f, identifier, blocked)
            }
            let result = await withTaskCancellationHandler(
                operation: { await worker.value }, onCancel: { worker.cancel() })
            stopping = false
            task = nil
            guard !Task.isCancelled else { return }
            if let blocked = result.blocked {
                message = blocked
                return
            }
            if let load = result.facts.load, let reason = load.stopReason {
                message = L("Yük testi tamamlanmadı. ") + reason
                if load.blockedBeforeFirstRound {
                    return
                }
            }
            started = time
            answers = [:]
            issued = nil
            touch = ""
            layout = .list
            facts = result.facts
            navigate(.overview)
            serial = result.serial
        }
    }

    @State private var reviewed: InspectionRecord?
    @State private var showingReceipt = false

    private func reviewReceipt() {
        if AppLanguage.code == "tr" {
            resource("MacScore-Dogrula")
            return
        }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let file = try FileHandle(forReadingFrom: url)
            defer { try? file.close() }
            reviewed = try SaleFile.open(file.read(upToCount: 32769) ?? Data())
            showingReceipt = true
        } catch { message = error.localizedDescription }
    }

    private func resource(_ name: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "html"),
            NSWorkspace.shared.open(url)
        else {
            message = L("Yerel sayfa açılamadı.")
            return
        }
    }
    private func touchID() {
        let context = LAContext()
        context.localizedFallbackTitle = ""
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil),
            context.biometryType == .touchID
        else {
            touch = L("Touch ID kullanılamıyor veya kayıtlı parmak yok.")
            return
        }
        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: L("Cihaz sahibi Touch ID sensörünü deneyebilir.")
        ) { ok, _ in
            DispatchQueue.main.async {
                touch = ok ? L("Touch ID yanıt verdi.") : L("İşlem iptal edildi veya doğrulanamadı.")
            }
        }
    }
    private static func qr(_ data: Data) -> NSImage? {
        guard data.count <= 2331 else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = data
        filter.correctionLevel = "M"
        guard let image = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 5, y: 5)),
            let bitmap = CIContext().createCGImage(image, from: image.extent)
        else { return nil }
        return NSImage(cgImage: bitmap, size: .zero)
    }
    private func save(_ bytes: Data, _ name: String) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = Art.name + "." + name
        panel.allowedContentTypes = [name == "html" ? .html : name == "pdf" ? .pdf : .json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try bytes.write(to: url, options: .atomic) } catch { message = error.localizedDescription }
    }
    private func sign(_ value: Report) {
        do {
            if issued == nil { issued = try SaleFile.create(value, serial: serial ?? "") }
            if let issued { save(issued, "sale.json") }
        } catch { message = error.localizedDescription }
    }

    private func navigate(_ destination: WorkspacePage, tests: PhysicalTestEntry = .summary) {
        component = nil
        search = ""
        find = false
        page = destination
        if destination == .tests {
            inspection = tests.open(answers: answers) { screenProbe.start() }
        }
    }

    private var rail: some View {
        VStack(spacing: 9) {
            ForEach(WorkspacePage.allCases.filter { $0 != .preferences }) { entry in
                if entry == .transfer { Divider().padding(.horizontal, 8) }
                IconControl(symbol: entry.symbol, label: entry.title, active: page == entry) {
                    navigate(entry, tests: Art.sidebarTests)
                }
            }
            Spacer()
            IconControl(symbol: "qrcode.viewfinder", label: L("Satıcı raporu doğrula")) {
                reviewReceipt()
            }
            IconControl(symbol: "info.circle", label: L("{0} hakkında", Art.name)) {
                let version =
                    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                    ?? Assessment.version
                message =
                    L("{0} {1}\nTarama çevrimdışıdır. Görseller temsilidir. Sağlık puanı mülkiyeti veya tüm parçaların durumunu garanti etmez.", Art.name, version)
            }
        }.padding(8).frame(width: 58).glass(30)
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(component?.title ?? page.title).roundText(30, .heavy)
                Text(facts?.hardwareSummary ?? L("Bu Mac’in donanımı ve devir riskleri"))
                    .lineLimit(2).minimumScaleFactor(0.87)
                    .roundText(15, .medium).foregroundStyle(Art.ink.opacity(0.78))
            }
            Spacer()
            if page != .overview {
                Button {
                    navigate(.overview)
                } label: {
                    Label(L("Sonuçlara dön"), systemImage: "chevron.left")
                }
                .keyboardShortcut(.cancelAction)
            }
            if page == .overview {
                IconControl(symbol: "clock.arrow.circlepath", label: L("Geçmiş ve karşılaştırma")) { history = true }
                Button {
                    navigate(.export)
                } label: {
                    Label(L("Raporlar"), systemImage: "doc.text")
                }
                .buttonStyle(.plain).roundText(14)
            }
            IconControl(symbol: "magnifyingglass", label: L("Kontrol ara")) {
                navigate(.measurements)
                find = true
                searching = true
            }
            Button {
                navigate(.preferences)
            } label: {
                Label(L("Yeni tarama"), systemImage: "plus").roundText(14, .bold)
                    .padding(.horizontal, 16).frame(height: 40).glass(20)
            }.buttonStyle(.plain)
        }.padding(.bottom, 4)
    }

    private var scanning: some View {
        VStack(spacing: 20) {
            if stopping {
                ProgressView()
                Text(L("Tarama durduruluyor…")).roundText(22, .bold)
            } else {
                if let status = loadStatus {
                    let elapsed = status.elapsed
                    Text(status.warm ? L("Yük azaltıldı") : L("Yük testi sürüyor")).roundText(24, .bold)
                    Label(
                        status.warm ? L("Isı yükseldi. Test yavaşlatıldı.") : L("Isıl durum normal"),
                        systemImage: "thermometer.medium"
                    ).foregroundStyle(status.warm ? Art.tint(.warning) : Art.tint(.pass))
                    Label(
                        L("Şarj %{0} · ", status.percent) + (status.discharging ? L("Pilden çalışıyor") : L("Adaptör bağlı")),
                        systemImage: status.discharging ? "battery.50" : "powerplug")
                    ProgressView(value: Double(min(elapsed, mode.duration)), total: Double(max(1, mode.duration)))
                    Text(L("{0} / {1} saniye", elapsed, mode.duration)).monospacedDigit()
                } else {
                    ProgressView()
                    Text(L("Donanım okunuyor…")).roundText(24, .bold)
                }
                Button(L("Durdur"), role: .cancel) {
                    stopping = true
                    task?.cancel()
                }.keyboardShortcut(.cancelAction)
            }
        }.padding(36).frame(width: 440).glass(26, dark: true)
    }

    private func scorePanel(_ r: Report) -> some View {
        let issues = buying ? r.priorities : r.hardwarePriorities
        let total = PhysicalStep.allCases.count
        let action =
            answers.isEmpty
            ? L("Fiziksel testleri başlat") : answers.count == total ? L("Testleri incele") : L("Testlere devam et")
        return HStack(spacing: 20) {
            ScoreSummary(report: r) { navigate(.measurements) }
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                if buying {
                    Text(L("Satın alma değerlendirmesi")).roundText(12).foregroundStyle(Art.ink.opacity(0.78))
                    Text(r.decision.title).roundText(18, .bold).foregroundStyle(
                        r.decision == .handover ? Art.mint : Art.tint(r.decisionState))
                } else {
                    Text(L("Donanım durumu")).roundText(12).foregroundStyle(Art.soft)
                    Text(issues.first?.name ?? L("Ölçülen donanımda uyarı yok.")).roundText(17, .bold)
                        .foregroundStyle(issues.first.map { Art.tint($0.state) } ?? Art.mint)
                }
                if issues.isEmpty {
                    if buying {
                        if r.facts.load == nil {
                            Text(L("Hızlı tarama, yük altında performansı ölçmez.")).roundText(13, .medium)
                        }
                        Button(L("Devir kontrollerini incele")) { navigate(.transfer) }.buttonStyle(.plain)
                    } else {
                        Text(r.facts.load == nil ? L("Hızlı tarama, yük altında performansı ölçmez.")
                            : L("Devir güvenliğini satıştan önce kontrol edin.")).roundText(13, .medium)
                    }
                } else {
                    if let first = issues.first {
                        Text(buying ? (first.action ?? first.detail) : first.detail).roundText(13, .medium)
                            .fixedSize(horizontal: false, vertical: true).foregroundStyle(Art.ink.opacity(0.9))
                    }
                    HStack(spacing: 10) {
                        ForEach(issues.prefix(Art.issueLimit), id: \.id) { issue in
                            Button {
                                navigate(.measurements)
                                search = issue.name
                            } label: {
                                Text(issue.name + " ›").roundText(12, .bold)
                                    .fixedSize(horizontal: false, vertical: true).foregroundStyle(
                                        Art.tint(issue.state))
                            }.buttonStyle(.plain)
                        }
                        if issues.count > Art.issueLimit {
                            Button("+\(issues.count - Art.issueLimit)") { navigate(.measurements) }.buttonStyle(
                                .plain
                            )
                            .help(L("Tüm uyarıları incele"))
                        }
                    }
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            Divider()
            VStack(spacing: 10) {
                Button {
                    navigate(.tests, tests: .start)
                } label: {
                    Label(action, systemImage: answers.count == total ? "checklist" : "play.fill")
                        .roundText(14, .bold).foregroundStyle(Art.onAccent)
                        .lineLimit(1).minimumScaleFactor(0.77).padding(.horizontal, 6)
                        .frame(width: 218, height: 40)
                        .actionBackground()
                }.buttonStyle(.plain)
                Text(L("{0} / {1} tamamlandı", answers.count, total)).roundText(12, .medium)
            }
        }.fixedSize(horizontal: false, vertical: true).padding(.horizontal, 22).padding(.vertical, 16).glass(
            22, dark: true)
    }

    private func overview(_ r: Report) -> some View {
        VStack(spacing: 14) {
            scorePanel(r)
            ResultBoard(items: BoardItem.items(r), layout: $layout) { item in
                navigate(item.section)
                if item.section == .measurements { component = item }
            } measurements: {
                navigate(.measurements)
            }
        }
    }

    private func checks(_ title: String, _ rows: [Check]) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(title).roundText(19, .bold)
            ForEach(rows, id: \.id) { row in
                Divider()
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(row.name).roundText(15)
                        Text(row.detail).foregroundStyle(Art.ink.opacity(0.88))
                        if let action = row.action, action != row.detail {
                            Text(action).foregroundStyle(Art.tint(row.state)).fixedSize(
                                horizontal: false, vertical: true)
                        }
                    }
                    Spacer()
                    if row.weight > 0 {
                        Text("\(row.points.map(String.init) ?? "–") / \(row.weight)").monospacedDigit()
                    }
                    Text(row.state == .skipped ? L("Test edilmedi") : row.state.label).bold().foregroundStyle(
                        Art.tint(row.state))
                }
            }
        }.padding(22).glass(24, dark: true)
    }

    private func measurements(_ r: Report) -> some View {
        let ranked = r.priorities
        let urgentIDs = Set(ranked.map(\.id))
        let rows = ranked + (r.security + r.health + r.manual).filter { !urgentIDs.contains($0.id) }
        let matching = rows.filter {
            if let component { return component.checks.contains($0.id) }
            return $0.matches(search)
        }
        let specs = [
            r.facts.model, r.facts.modelID, r.facts.chip, r.facts.memory, r.facts.os.map { "macOS " + $0 },
        ]
        return VStack(alignment: .leading, spacing: 15) {
            Text(specs.compactMap { $0 }.joined(separator: " · ")).roundText(16)
            if let component {
                Text(component.details + " · " + component.footer).roundText(16, .bold)
                if !matching.isEmpty { checks(component.name, matching) }
                if r.facts.load == nil && (component.checks.contains("cpu") || component.checks.contains("ram")) {
                    Text(L("Performans ölçümü için Tam veya Derin taramayı seçin."))
                }
                Button(L("Tüm ölçümleri göster")) { navigate(.measurements) }
            } else {
                if search.isEmpty && !find {
                    ScoreBreakdown(report: r)
                    if r.facts.load?.fault == nil && r.facts.load != nil {
                        SpeedComparison(report: r)
                    }
                }
                TextField(L("Pil, SSD, kilit veya başka bir kontrol ara"), text: $search)
                    .textFieldStyle(.roundedBorder).focused($searching)
                    .onAppear { if find { searching = true } }
                if !search.isEmpty { Button(L("Aramayı temizle")) { search = "" } }
                if matching.isEmpty { Text(L("Eşleşen kontrol yok.")) } else { checks(L("Kontrol sonuçları"), matching) }
            }
        }
    }

    @ViewBuilder private func sharing(_ r: Report) -> some View {
        HStack {
            Text(r.decision.title).roundText(22, .bold)
            Spacer()
            Button {
                history = true
            } label: {
                Label(L("Geçmiş ve karşılaştırma"), systemImage: "clock.arrow.circlepath")
            }
        }
        if let score = r.score {
            Text("\(r.scoreTitle)  \(score)/100 · \(r.modeName)").roundText(16, .semibold)
        } else {
            Text(r.explanation)
        }
        HStack {
            Button {
                do { save(try ReportPDF.data(r), "pdf") } catch { message = error.localizedDescription }
            } label: {
                Label(L("PDF kaydet"), systemImage: "doc.richtext")
            }
            Button("HTML") { save(Data(r.html().utf8), "html") }
            Button("JSON") {
                do { save(Data(try r.json().utf8), "json") } catch { message = error.localizedDescription }
            }
            if serial != nil { Button(L("İmzalı dosya")) { sign(r) }.disabled(r.score == nil) }
        }
        if selling && serial == nil {
            Text(L("Satış için bu seçeneği açıp yeniden tarayın. Seri numarasının okunabilmesi gerekir."))
        }
        if let issued {
            if let image = Self.qr(issued) {
                Image(nsImage: image).interpolation(.none).resizable().scaledToFit().frame(width: 380, height: 380)
                    .padding(20).background(.white).accessibilityLabel(L("İmzalı rapor QR kodu"))
                Text(L("Rapor kodunu dosyayla karşılaştırın.")).font(.caption)
            } else {
                Text(L("QR boyutu aşıldı. İmzalı dosyayı paylaşın."))
            }
            Text(SaleFile.code(issued)).font(.system(.body, design: .monospaced)).textSelection(.enabled)
            Text(L("Kodu ilanda ayrıca paylaşın. İmza satıcıyı veya ölçümlerin doğruluğunu garanti etmez.")).font(
                .caption)
        }
    }

    private var physical: some View {
        PhysicalTests(
            current: $inspection, answers: answers,
            record: { item, value in
                if answers[item.id] != value {
                    answers[item.id] = value
                    issued = nil
                }
            }, colors: { screenProbe.start() },
            touchID: touchID, touch: touch, done: { navigate(facts == nil ? .preferences : .overview) },
            hasReport: facts != nil)
    }

    @ViewBuilder private func detail(_ report: Report) -> some View {
        switch page {
        case .overview, .preferences: EmptyView()
        case .tests: physical
        case .export:
            Button(L("Satıcı raporu doğrula")) { reviewReceipt() }
            sharing(report)
            Button(L("Satış taraması ayarları")) { navigate(.preferences) }
        case .transfer:
            checks(L("Kilit ve yönetim"), report.security)
            Text(Assessment.handover).roundText(15)
            Button(L("Satıcı raporu doğrula")) { reviewReceipt() }
        case .measurements: measurements(report)
        }
    }

    private func results(_ report: Report) -> some View {
        HStack(alignment: .top, spacing: 26) {
            rail
            VStack(alignment: .leading, spacing: 16) {
                header
                if page == .overview {
                    overview(report)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) { detail(report) }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(24).glass(26, dark: true).padding(Art.scrollGutter)
                    }.padding(-Art.scrollGutter).id(page == .tests ? (inspection?.id ?? "summary") : page.rawValue)
                }
            }
        }
    }

    var body: some View {
        workspace.id(language).id(classic).environment(\.locale, Locale(identifier: AppLanguage.code))
            .desktopAppearance()
            .onChange(of: language) { _ in
                search = ""
                if let selected = component, let report {
                    component = BoardItem.items(report).first { $0.id == selected.id }
                }
            }
            .sheet(item: $pendingLoad) { request in
                LoadConfirmation(mode: request.mode, disk: request.disk, cancel: { pendingLoad = nil }) {
                    pendingLoad = nil
                    scan(request)
                }
            }
            .sheet(isPresented: $showingReceipt, onDismiss: { reviewed = nil }) {
                if let reviewed, let receipt = reviewed.receipt {
                    ReceiptReview(record: reviewed, receipt: receipt)
                }
            }
            .sheet(isPresented: $history) { HistoryView(report: report, store: DesktopArchive()) }
            .onDisappear {
                task?.cancel()
                screenProbe.stop()
                serial = nil
            }
    }

    private var workspace: some View {
        VStack(spacing: 14) {
            DesktopBar(canChangeSettings: task == nil && (page != .tests || inspection == nil))
            if task != nil {
                scanning.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if page == .tests && facts == nil {
                HStack {
                    Text(L("Fiziksel testler")).roundText(30, .heavy)
                    Spacer()
                    Button(L("Taramaya dön")) { navigate(.preferences) }.keyboardShortcut(.cancelAction)
                }
                ScrollView {
                    physical.padding(24).glass(26, dark: true).frame(maxWidth: 1150).padding(Art.scrollGutter)
                }.padding(-Art.scrollGutter).id(inspection)
            } else if page == .preferences || facts == nil {
                GeometryReader { geo in
                    ScrollView {
                        ScanSetup(
                            mode: $mode, extended: $extended, disk: $disk, selling: $selling, buying: $buying,
                            expanded: $optionsExpanded, hasReport: facts != nil,
                            start: requestScan, back: { navigate(.overview) },
                            verify: { reviewReceipt() }, tools: { navigate(.tests, tests: .start) },
                            history: { history = true }
                        )
                        .frame(maxWidth: .infinity, minHeight: geo.size.height)
                    }
                }
            } else if let report {
                results(report).frame(maxWidth: 1250).frame(maxWidth: .infinity)
            }
        }.padding(.horizontal, 26).padding(.bottom, 24).padding(.top, 4)
            .background(DesktopBackground())
            .alert(Art.name, isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button(L("Tamam")) { message = nil }
            } message: {
                Text(message ?? "")
            }
    }
}
