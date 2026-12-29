import SwiftUI

// Native adaptation of Doku UI's gallery/neu.js, src/surfaces.js and src/neumorphism.css.
// Resolve the Buz and Grafit tokens in the current window, including modal sheets.
enum Art {
    static let sidebarTests = PhysicalTestEntry.summary
    static let issueLimit = 1
    static let scrollGutter: CGFloat = 13
    static let name = "MacScore Neo"
    static let classicKey = "classicTheme"
    static var classic: Bool { UserDefaults.standard.bool(forKey: classicKey) }
    static let dusk = image("Dusk")
    static let surface = pair(0xe5eaf1, 0x292e38)
    private static let neoInk = pair(0x273751, 0xe3e9f7)
    private static let neoAccent = pair(0x305fde, 0x8ab5ff)
    private static let neoOnAccent = pair(0xffffff, 0x0d1c38)
    static var ink: Color { classic ? .white : neoInk }
    static var mint: Color { classic ? Color(red: 0.56, green: 0.98, blue: 0.77) : neoAccent }
    static let shadow = pair(0xadbacc, 0x10131b)
    static let light = pair(0xffffff, 0x424955)
    static var onAccent: Color { classic ? .black : neoOnAccent }
    static var control: Color { classic ? .white : mint }
    static var soft: Color { ink.opacity(classic ? 0.86 : 0.78) }

    private static func pair(_ ice: Int, _ graphite: Int) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                let rgb = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? graphite : ice
                return NSColor(
                    srgbRed: CGFloat(rgb >> 16) / 255,
                    green: CGFloat(rgb >> 8 & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: 1)
            })
    }

    static func tint(_ state: CheckState) -> Color {
        switch state {
        case .critical: return pair(0xaf293b, 0xff9798)
        case .warning: return pair(0x8e4d0e, 0xffc57c)
        case .pass: return classic ? mint : pair(0x08705c, 0x76e5bd)
        case .info: return classic ? Color(red: 0.57, green: 0.82, blue: 1) : mint
        default: return soft
        }
    }
}

enum DokuSurface {
    case raised, detail, inset, paint, pressed
}

struct DokuFace: View {
    let style: DokuSurface
    let radius: CGFloat
    var depth: CGFloat = 9
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: Art.classic || radius > 50 ? .circular : .continuous)
        let inside = style == .inset || style == .pressed
        let painted = style == .paint || style == .pressed
        if Art.classic {
            ZStack {
                if painted {
                    shape.fill(Art.mint)
                } else {
                    shape.fill(.ultraThinMaterial).opacity(0.42)
                    shape.fill(Color(red: 0.16, green: 0.10, blue: 0.21).opacity(style == .raised ? 0.46 : 0.22))
                    if inside { shape.fill(Art.mint.opacity(0.12)) }
                }
                shape.strokeBorder(inside ? Art.mint : .white.opacity(contrast == .increased ? 0.65 : 0.24),
                                   lineWidth: inside ? 1.6 : 1)
            }.allowsHitTesting(false)
        } else {
            relief(shape, inside: inside, painted: painted)
        }
    }

    private func relief(_ shape: RoundedRectangle, inside: Bool, painted: Bool) -> some View {
        // Doku's 135° light, 9 pt relief, 18 pt CSS blur (Gaussian radius 9).
        let offset = depth / sqrt(2)
        let x = offset * (style == .detail ? 0.56 : 1)
        let blur = depth * (style == .detail ? 0.54 : 1)
        let face = painted ? Art.mint : Art.surface
        let high = painted ? Color.white.opacity(0.25) : Art.light.opacity(0.48)
        let low = painted ? Color.black.opacity(0.12) : Art.shadow.opacity(0.24)
        let glint = painted ? Color.white.opacity(0.37) : Art.light.opacity(0.62)
        let shade = painted ? Color.black.opacity(0.17) : Art.shadow.opacity(0.26)
        return ZStack {
            if inside {
                shape.fill(
                    face
                        .shadow(
                            .inner(
                                color: painted ? .black.opacity(0.35) : Art.shadow.opacity(0.82),
                                radius: depth * 0.54, x: offset * 0.56, y: offset * 0.56)
                        )
                        .shadow(
                            .inner(
                                color: painted ? .white.opacity(0.2) : Art.light.opacity(0.87),
                                radius: depth * 0.54, x: -offset * 0.56, y: -offset * 0.56)))
                if !painted { shape.fill(Art.shadow.opacity(0.07)) }
            } else {
                shape.fill(face)
                    .shadow(
                        color: painted ? Art.mint.opacity(0.28) : Art.shadow.opacity(0.82),
                        radius: blur, x: x, y: x
                    )
                    .shadow(color: Art.light.opacity(0.87), radius: blur, x: -x, y: -x)
                shape.fill(
                    LinearGradient(
                        stops: [
                            .init(color: high, location: 0),
                            .init(color: .clear, location: painted ? 0.65 : 0.57),
                            .init(color: low, location: 1),
                        ], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            shape.strokeBorder(
                LinearGradient(
                    colors: inside ? [shade, glint] : [glint, shade],
                    startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
            if contrast == .increased {
                shape.strokeBorder(Art.ink.opacity(0.55), lineWidth: 1.3)
            }
        }.allowsHitTesting(false)
    }
}

struct DokuButton: ButtonStyle {
    var style: DokuSurface = .detail
    var radius: CGFloat = 14
    var depth: CGFloat = 8
    var padded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let painted = style == .paint
        let pressed = configuration.isPressed
        return configuration.label
            .padding(.horizontal, padded ? 11 : 0).padding(.vertical, padded ? 7 : 0)
            .foregroundStyle(painted ? Art.onAccent : style == .inset ? Art.mint : Art.ink)
            .background(
                DokuFace(style: pressed ? (painted ? .pressed : .inset) : style, radius: radius, depth: depth)
            )
            .contentShape(RoundedRectangle(cornerRadius: radius, style: Art.classic || radius > 50 ? .circular : .continuous))
            .opacity(enabled ? 1 : 0.5)
            .scaleEffect(pressed && !reduceMotion ? 0.965 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.13), value: pressed)
    }
}

private struct DokuAppearance: ViewModifier {
    @AppStorage(Art.classicKey) private var classic = false
    @AppStorage("graphite") private var graphite = false

    func body(content: Content) -> some View {
        content.foregroundStyle(Art.ink).tint(Art.mint)
            .buttonStyle(DokuButton(radius: 10, depth: 5, padded: true))
            .preferredColorScheme(classic || graphite ? .dark : .light)
    }
}

// Interface used by the shared reports, test tools and navigation.
extension View {
    func actionBackground() -> some View {
        background(DokuFace(style: .paint, radius: 20, depth: 7)).contentShape(Capsule())
    }
    func testSelection(_ active: Bool, group: Bool) -> some View {
        foregroundStyle(active ? Art.mint : Art.ink)
            .background(DokuFace(style: active ? .inset : .detail, radius: group ? 13 : 10, depth: 5))
    }
    func desktopAppearance() -> some View { modifier(DokuAppearance()) }
    func glass(_ radius: CGFloat = 24, dark: Bool = false) -> some View {
        background(DokuFace(style: dark ? .raised : .detail, radius: radius))
    }
}

struct IconControl: View {
    let symbol: String
    let label: String
    var active = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).frame(width: 40, height: 40)
        }.buttonStyle(DokuButton(style: active ? .inset : .detail, radius: 20, depth: 6))
            .help(label).accessibilityLabel(Text(label)).accessibilityAddTraits(active ? .isSelected : [])
    }
}

struct Sunset: View {
    let shade: Double
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color(red: 0.16, green: 0.12, blue: 0.26)
                if let image = Art.dusk {
                    Image(nsImage: image).resizable().scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped().saturation(0.59)
                        .opacity(1 - shade)
                }
            }
        }.ignoresSafeArea()
    }
}

struct DesktopBackground: View {
    @AppStorage("backgroundShade") private var shade = 0.32
    var history = false
    var body: some View {
        if Art.classic {
            Sunset(shade: history ? max(shade, 0.48) : shade)
        } else {
            Art.surface.ignoresSafeArea()
        }
    }
}

struct DesktopBar: View {
    @AppStorage(AppLanguage.key) private var language = ""
    var canChangeSettings = true
    @AppStorage(Art.classicKey) private var classic = false
    @AppStorage("backgroundShade") private var shade = 0.32
    @State private var shading = false
    @AppStorage("graphite") private var graphite = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "waveform.path.ecg").font(.system(size: 21, weight: .bold)).foregroundStyle(Art.mint)
            Text("MacScore").roundText(17, .bold)
            Text("Neo").roundText(17, .heavy).foregroundStyle(Art.mint).padding(.leading, -5)
            Spacer()
            Circle().fill(Art.tint(.pass)).frame(width: 7, height: 7)
            Text(L("Çevrimdışı")).roundText(12).foregroundStyle(Art.soft)
            Divider().frame(height: 18).padding(.horizontal, 8)
            Menu {
                Picker(L("Dil"), selection: $language) {
                    Text(L("Sistem dili")).tag("")
                    ForEach(AppLanguage.languages, id: \.0) { code, name in
                        Text(verbatim: name).tag(code)
                    }
                }.pickerStyle(.inline)
            } label: {
                Label(AppLanguage.code.prefix(2).uppercased(), systemImage: "globe").roundText(12)
            }.menuStyle(.borderlessButton).fixedSize().disabled(!canChangeSettings)
                .accessibilityLabel(L("Dil")).help(L("Dil")).padding(.trailing, 8)
            Menu {
                Picker(L("Tema"), selection: $classic) {
                    Text("Neo").tag(false)
                    Text(L("Klasik")).tag(true)
                }.pickerStyle(.inline)
            } label: {
                Label(classic ? L("Klasik") : "Neo", systemImage: "paintpalette").roundText(12)
            }.menuStyle(.borderlessButton).fixedSize().disabled(!canChangeSettings)
                .accessibilityLabel(L("Tema")).help(L("Tema")).padding(.trailing, 8)
            if classic {
                Button {
                    shading.toggle()
                } label: {
                    Image(systemName: "circle.lefthalf.filled").frame(width: 32, height: 32)
                }.buttonStyle(DokuButton(radius: 16, depth: 5))
                    .help(L("Arka planı koyulaştır")).accessibilityLabel(L("Arka planı koyulaştır"))
                    .popover(isPresented: $shading) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(L("Arka planı koyulaştır")).bold()
                            Slider(value: $shade, in: 0.18...0.78).accessibilityLabel(L("Arka planı koyulaştır"))
                            Button(L("Varsayılana dön")) { shade = 0.32 }.buttonStyle(.bordered)
                        }.frame(width: 220).padding()
                    }
            } else {
                Button {
                    graphite.toggle()
                } label: {
                    Image(systemName: graphite ? "sun.max" : "moon").font(.system(size: 15, weight: .semibold))
                        .frame(width: 32, height: 32)
                }.buttonStyle(DokuButton(radius: 16, depth: 5))
                    .help(graphite ? L("Açık görünüm · Buz") : L("Koyu görünüm · Grafit"))
                    .accessibilityLabel(graphite ? L("Buz paletine geç") : L("Grafit paletine geç"))
            }
        }.padding(.leading, 70).padding(.top, 5)
    }
}
