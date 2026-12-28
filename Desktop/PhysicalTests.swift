import SwiftUI

extension PhysicalStep {
    var icon: String {
        switch self {
        case .display: return "display"
        case .keyboard: return "keyboard"
        case .trackpad: return "rectangle.and.hand.point.up.left"
        case .touch: return "touchid"
        case .chassis: return "laptopcomputer"
        case .usb: return "cable.connector"
        case .charge: return "bolt.fill"
        case .wifi: return "wifi"
        case .bluetooth: return "antenna.radiowaves.left.and.right"
        case .camera: return "video"
        case .mic: return "mic"
        case .left, .right: return "speaker.wave.2"
        }
    }
    var instruction: String {
        switch self {
        case .display:
            return L("Düz renklerde ölü piksel, leke veya çizgi görüyor musunuz? Görüntü temizse Sorunsuz’u seçin.")
        case .keyboard: return L("Her tuşa bir kez basın. Eksik veya takılan tuşları kontrol edin.")
        case .trackpad:
            return L("İmleci tüm kutularda gezdirin. Tıklamayı, sürüklemeyi ve iki parmakla kaydırmayı deneyin.")
        case .touch: return L("Cihaz sahibi kayıtlı parmağıyla deneyebilir. Bu özellik yoksa adımı atlayın.")
        case .chassis:
            return L("Düz zeminde kasayı ve kapak hareketini kontrol edin. Şişme varsa yük testi yapmayın.")
        case .usb:
            return L("Veri aktarabilen bir kablo kullanın. Varsa HDMI, kart okuyucu ve kulaklık çıkışını da deneyin.")
        case .charge:
            return
                L("Şarj kablosunu takın. Desteklenen girişleri tek tek deneyin. Gösterilen güç adaptörün bildirdiği değerdir.")
        case .wifi:
            return L("Bir ağa bağlanın. Sinyalin kararlı kaldığını doğrulayın. Bu kontrol internet hızını ölçmez.")
        case .bluetooth: return L("Bir aksesuar bağlayın ve Yenile’ye basın. Aksesuarın tepki verdiğini doğrulayın.")
        case .camera:
            return L("Görüntü net mi? Kamerayı açın, hareketi ve görüntüde leke olup olmadığını kontrol edin.")
        case .mic: return L("Mikrofonu açıp konuşun. Ses düzeyi göstergesinin tepki verdiğini kontrol edin.")
        case .left: return L("Ses yalnızca sol taraftan, cızırtısız geliyor mu?")
        case .right: return L("Ses yalnızca sağ taraftan, cızırtısız geliyor mu?")
        }
    }
}

@MainActor final class ScreenProbe: ObservableObject {
    private final class Panel: NSPanel {
        override var canBecomeKey: Bool { true }
        var finish: (() -> Void)?
        override func sendEvent(_ event: NSEvent) {
            if event.type == .keyDown && event.keyCode == 53 {
                finish?()
                return
            }
            super.sendEvent(event)
        }
    }
    private var panel: NSPanel?
    func start() {
        guard panel == nil, let screen = NSApp.keyWindow?.screen ?? NSScreen.main else { return }
        let window = Panel(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.finish = { [weak self] in self?.stop() }
        window.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 1)
        window.collectionBehavior = [.fullScreenAuxiliary, .canJoinAllSpaces]
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = true
        window.contentView = NSHostingView(rootView: DisplayTest { [weak self] in self?.stop() })
        window.setFrame(screen.frame, display: true)
        panel = window
        window.makeKeyAndOrderFront(nil)
    }
    func stop() {
        panel?.close()
        panel = nil
    }
}

private struct DisplayTest: View {
    let finish: () -> Void
    @State private var index = 0
    @State private var hideHelp = false
    private let colors: [Color] = [.white, .black, .red, .green, .blue, .gray]
    private func advance() {
        if index == colors.count + 1 {
            finish()
        } else {
            index += 1
            hideHelp = false
        }
    }
    var body: some View {
        ZStack {
            if index < colors.count {
                colors[index]
            } else if index == colors.count {
                LinearGradient(colors: [.black, .white], startPoint: .leading, endPoint: .trailing)
            } else {
                Canvas { ctx, size in
                    for x in stride(from: 0.0, to: size.width, by: 32) {
                        for y in stride(from: 0.0, to: size.height, by: 32)
                        where Int((x + y) / 32).isMultiple(of: 2) {
                            ctx.fill(Path(CGRect(x: x, y: y, width: 32, height: 32)), with: .color(.white))
                        }
                    }
                }.background(.black)
            }
            Button(action: advance) {
                Color.clear.contentShape(Rectangle()).frame(maxWidth: .infinity, maxHeight: .infinity)
            }.buttonStyle(.plain).keyboardShortcut(.defaultAction).accessibilityLabel(L("Sonraki desen"))
            VStack {
                if index.isMultiple(of: 2) { Spacer() }
                HStack(spacing: 16) {
                    Text(L("Ekran testi · {0}/8", index+1)).bold()
                    Text(L("İlerlemek için tıklayın. Çıkış için Esc."))
                    Button(L("Yönergeyi gizle")) { hideHelp = true }
                    Button(L("Testten çık"), action: finish)
                }.padding(16).background(.black.opacity(0.84), in: RoundedRectangle(cornerRadius: 18))
                    .opacity(hideHelp ? 0 : 1).allowsHitTesting(!hideHelp)
                if !index.isMultiple(of: 2) { Spacer() }
            }.padding(28)
        }.ignoresSafeArea().preferredColorScheme(.dark)
    }
}

enum PhysicalTestEntry {
    case summary, start

    func open(answers: [String: Bool], colors: () -> Void) -> PhysicalStep? {
        guard self == .start else { return nil }
        let first =
            PhysicalStep.allCases.first { $0 != .touch && answers[$0.id] == nil }
            ?? PhysicalStep.allCases.first { answers[$0.id] == nil }
        if first == .display { colors() }
        return first
    }
}

struct PhysicalTests: View {
    @Binding var current: PhysicalStep?
    let answers: [String: Bool]
    let record: (PhysicalStep, Bool?) -> Void
    let colors: () -> Void
    let touchID: () -> Void
    let touch: String
    let done: () -> Void
    let hasReport: Bool

    func next(_ item: PhysicalStep, result: Bool? = nil) {
        if let result { record(item, result) }
        current = PhysicalStep.allCases.drop(while: { $0 != item }).dropFirst().first { answers[$0.id] == nil }
    }

    private func groupButton(_ item: Inspection) -> some View {
        let children = PhysicalStep.allCases.filter { $0.group == item }
        let count = children.filter { answers[$0.id] != nil }.count
        let failed = children.contains { answers[$0.id] == false }
        let active = current?.group == item
        return Button {
            current = children.first { answers[$0.id] == nil } ?? children.first
        } label: {
            HStack(spacing: 10) {
                ResultStatus(state: failed ? .warning : count == children.count ? .pass : .skipped)
                Text(item.name).roundText(13).fixedSize(horizontal: false, vertical: true)
                Spacer()
                Text("\(count)/\(children.count)").font(.caption.monospacedDigit())
            }.padding(11).testSelection(active, group: true)
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(active ? .isSelected : [])
    }

    @ViewBuilder private func tool(_ item: PhysicalStep) -> some View {
        switch item {
        case .display:
            Button(
                Art.sidebarTests == .summary ? L("Tam ekran testini başlat") : L("Tam ekran testini tekrarla"),
                action: colors)
        case .keyboard: KeyboardTest()
        case .trackpad: TrackpadTest()
        case .touch:
            Button(L("Touch ID’yi dene"), action: touchID)
            if !touch.isEmpty { Text(touch).font(.callout) }
        case .chassis:
            HStack(spacing: 18) {
                ForEach(
                    [
                        ("laptopcomputer", L("Kapağı açıp kapatın")),
                        ("rectangle.compress.vertical", L("Alt kapağı inceleyin")), ("level", L("Dengeyi kontrol edin")),
                    ], id: \.0
                ) { icon, label in
                    VStack {
                        Image(systemName: icon).font(.title)
                        Text(label).font(.callout).fixedSize(horizontal: false, vertical: true)
                    }
                    .multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(12).glass(14)
                }
            }
        case .usb, .charge, .wifi, .bluetooth: ConnectionTest(step: item)
        case .camera, .mic: CaptureTest(video: item == .camera)
        case .left, .right: ChannelTest(left: item == .left)
        }
    }

    private func itemView(_ item: PhysicalStep) -> some View {
        let siblings = PhysicalStep.allCases.filter { $0.group == item.group }
        return VStack(alignment: .leading, spacing: 14) {
            if siblings.count > 1 {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: siblings.count),
                    alignment: .leading, spacing: 6
                ) {
                    ForEach(siblings) { step in
                        Button {
                            current = step
                        } label: {
                            HStack(spacing: 5) {
                                if let value = answers[step.id] { ResultStatus(state: value ? .pass : .warning) }
                                Text(step.name).roundText(12).fixedSize(horizontal: false, vertical: true)
                            }.padding(.horizontal, 4).frame(maxWidth: .infinity, minHeight: 36)
                                .testSelection(step == item, group: false)
                                .contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityAddTraits(step == item ? .isSelected : [])
                    }
                }
            }
            Label(item.name, systemImage: item.icon).roundText(22, .bold)
            Text(item.instruction).roundText(15, .medium).fixedSize(horizontal: false, vertical: true)
            tool(item).id(item.id)
            Divider()
            HStack(spacing: 9) {
                Button {
                    next(item, result: true)
                } label: {
                    Label(L("Sorunsuz"), systemImage: "checkmark.circle").roundText(14, .bold)
                        .foregroundStyle(Art.onAccent).padding(.horizontal, 16).frame(height: 34)
                        .actionBackground()
                }.buttonStyle(.plain)
                Button {
                    next(item, result: false)
                } label: {
                    Label(L("Sorun var"), systemImage: "exclamationmark.triangle")
                }
                Button(answers[item.id] == nil ? L("Atla") : L("Sonraki")) { next(item) }
            }.controlSize(.large)
            if let value = answers[item.id] {
                HStack {
                    Text(value ? L("Sorunsuz olarak işaretlendi") : L("Sorun bildirildi")).font(.callout)
                    Button(L("Yanıtı temizle")) { record(item, nil) }
                }
            }
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(alignment: .leading, spacing: 7) {
                Text(L("{0} / {1} tamamlandı", answers.count, PhysicalStep.allCases.count)).roundText(15, .bold)
                ProgressView(value: Double(answers.count), total: Double(PhysicalStep.allCases.count)).padding(
                    .bottom, 8)
                ForEach(Inspection.allCases, id: \.self) { groupButton($0) }
                Button(L("Test özeti")) { current = nil }.padding(.top, 6)
            }.frame(width: 236)
            Divider()
            VStack(alignment: .leading, spacing: 15) {
                if let current {
                    itemView(current)
                } else {
                    Text(L("Kontrollerin özeti")).roundText(23, .bold)
                    Text(
                        L("{0} sorunsuz · {1} sorunlu · {2} yanıtsız", answers.values.filter{$0}.count, answers.values.filter{!$0}.count, PhysicalStep.allCases.count-answers.count)
                    )
                    if Art.sidebarTests == .summary && answers.count < PhysicalStep.allCases.count {
                        Button {
                            current = PhysicalTestEntry.start.open(answers: answers, colors: colors)
                        } label: {
                            Label(
                                answers.isEmpty ? L("Fiziksel testleri başlat") : L("Testlere devam et"),
                                systemImage: "play.fill"
                            ).roundText(14, .bold).foregroundStyle(Art.onAccent)
                                .padding(.horizontal, 18).frame(height: 40).actionBackground()
                        }.buttonStyle(.plain)
                        if answers[PhysicalStep.display.id] == nil {
                            Text(L("İlk testte 8 desen tam ekran gösterilir. Esc ile çıkabilirsiniz."))
                                .font(.callout).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    ForEach(PhysicalStep.allCases.filter { answers[$0.id] != true }) { step in
                        Button {
                            current = step
                        } label: {
                            HStack {
                                ResultStatus(state: answers[step.id] == false ? .warning : .skipped)
                                Text(step.name)
                                Spacer()
                                Text(answers[step.id] == false ? L("Sorun var") : L("Denenmedi"))
                                Image(systemName: "chevron.right")
                            }.contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                    Button(hasReport ? L("Güncel puanı gör") : L("Taramaya dön"), action: done).controlSize(.large)
                }
                if !hasReport { Text(L("Deneme modu · Rapor için taramadan sonra testleri yapın.")).font(.callout) }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
