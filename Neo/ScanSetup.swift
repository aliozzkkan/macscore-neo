import SwiftUI

/// Doku's graduated dial. Only a measured score draws a progress arc.
struct DokuDial<Hub: View>: View {
    let size: CGFloat
    var score: Int?
    var scanner = false
    @ViewBuilder let hub: () -> Hub

    var body: some View {
        let fraction = CGFloat(min(100, max(0, score ?? 0))) / 100
        let well = size * 0.86
        let ring = size * 0.80
        ZStack {
            DokuFace(style: .inset, radius: well / 2, depth: scanner ? 13 : 7)
                .frame(width: well, height: well)
            Canvas { context, bounds in
                let count = scanner ? 60 : 30
                context.translateBy(x: bounds.width / 2, y: bounds.height / 2)
                if !scanner { context.rotate(by: .degrees(-135)) }
                for tick in 0...(scanner ? count - 1 : count) {
                    let major = tick.isMultiple(of: 5)
                    let active = scanner ? major : score != nil && CGFloat(tick) / CGFloat(count) <= fraction
                    let rect = CGRect(
                        x: major ? -1.1 : -0.75, y: -bounds.height / 2,
                        width: major ? 2.2 : 1.5, height: size * (major ? 0.047 : 0.027))
                    context.fill(
                        Path(roundedRect: rect, cornerRadius: 1),
                        with: .color(active ? Art.mint : Art.ink.opacity(0.35)))
                    context.rotate(by: .degrees(scanner ? 6 : 9))
                }
            }.accessibilityHidden(true)
            if !scanner {
                Circle().trim(from: 0, to: 0.75 * fraction)
                    .stroke(Art.mint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(135)).frame(width: ring, height: ring)
            }
            hub()
        }.frame(width: size, height: size)
    }
}

struct ScanHub: View {
    var size: CGFloat
    let start: () -> Void

    var body: some View {
        DokuDial(size: size, scanner: true) {
            Button(action: start) {
                VStack(spacing: size * 0.046) {
                    Image(systemName: "viewfinder").font(.system(size: size * 0.19, weight: .medium))
                        .overlay(
                            Image(systemName: "waveform.path.ecg").font(.system(size: size * 0.105, weight: .bold))
                        )
                    Text("Tara").roundText(size * 0.116, .bold)
                }.frame(width: size * 0.67, height: size * 0.67)
            }.buttonStyle(DokuButton(style: .paint, radius: size / 2, depth: 12))
                .keyboardShortcut(.defaultAction).accessibilityLabel("Tara")
        }
    }
}

struct ScanSetup: View {
    @Binding var mode: Mode
    @Binding var extended: Bool
    @Binding var disk: Bool
    @Binding var selling: Bool
    let hasReport: Bool
    let start: () -> Void
    let back: () -> Void
    let verify: () -> Void
    let tools: () -> Void
    let history: () -> Void
    @State private var expanded = false

    private func choice(_ option: Mode, _ title: String, _ symbol: String, _ detail: String) -> some View {
        let selected = mode == option
        return Button {
            mode = option
        } label: {
            HStack(spacing: 15) {
                Image(systemName: symbol).font(.system(size: 21, weight: .semibold)).frame(width: 32)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 10) {
                        Text(title).roundText(18, .bold)
                        Text(option == .quick ? "Birkaç saniye" : "\(option.duration / 60) dk")
                            .roundText(12).foregroundStyle(Art.soft)
                    }
                    Text(detail).roundText(14, .medium).foregroundStyle(Art.soft)
                        .fixedSize(horizontal: false, vertical: true)
                }.frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(selected ? Art.mint : Art.ink.opacity(0.46))
            }.multilineTextAlignment(.leading).padding(.horizontal, 21).padding(.vertical, 14)
                .frame(maxWidth: .infinity, minHeight: 78)
        }.buttonStyle(DokuButton(style: selected ? .inset : .detail, radius: 21))
            .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var options: some View {
        let summary = [
            extended ? "NVMe" : nil, disk && mode != .quick ? "Disk testi" : nil,
            selling ? "Satış raporu" : nil,
        ].compactMap { $0 }.joined(separator: " · ")
        return VStack(alignment: .leading, spacing: 12) {
            Button {
                expanded.toggle()
            } label: {
                HStack(spacing: 10) {
                    Label("Ek seçenekler", systemImage: "slider.horizontal.3").roundText(14, .bold)
                    Text(summary).roundText(12).foregroundStyle(Art.mint)
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down").font(.callout)
                }.padding(.horizontal, 14).frame(minHeight: 36).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityValue(expanded ? "Açık" : "Kapalı")
            if expanded {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle("Ek donanım ve NVMe kontrolleri", isOn: $extended)
                    if extended { Text("Varsa smartctl ile disk ayrıntıları okunur.").font(.callout) }
                    if mode != .quick {
                        Toggle("Diske 32 MiB geçici veri yazıp okuma hızını ölç", isOn: $disk)
                    }
                    Toggle("Satış için imzalı rapor hazırla", isOn: $selling)
                    if selling {
                        Text("Seri numarasının bu rapora özel özeti kullanılır.").font(.callout)
                    }
                }.toggleStyle(.switch).controlSize(.small).padding(.horizontal, 14)
            }
        }
    }

    private func shortcut(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol).font(.system(size: 17, weight: .medium)).foregroundStyle(Art.mint)
                Text(title).roundText(14)
            }.frame(maxWidth: .infinity, minHeight: 52)
        }.buttonStyle(DokuButton(radius: 17))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            VStack(alignment: .leading, spacing: 7) {
                Text(hasReport ? "Yeni tarama" : "Bu Mac’i tara").roundText(36, .bold)
                Text("Donanım puanını ve olası sorunları görmek için tarama türünü seçin.")
                    .roundText(16, .medium).foregroundStyle(Art.soft)
            }
            HStack(alignment: .top, spacing: 44) {
                VStack(spacing: 17) {
                    choice(.quick, "Hızlı", "bolt.fill", "Pil, disk ve devir güvenliğini kontrol eder.")
                    choice(.full, "Tam", "speedometer", "İşlemci, grafik ve belleği de yük altında sınar.")
                    choice(
                        .deep, "Derin", "waveform.path.ecg",
                        "Isınma ve performans düşüşünü uzun yük altında inceler.")
                    options
                }.frame(maxWidth: .infinity)
                VStack(spacing: 18) {
                    ScanHub(size: 242, start: start)
                    if mode == .quick {
                        Label("Yalnızca sahibinin izniyle tarayın.", systemImage: "lock")
                            .roundText(13).foregroundStyle(Art.soft)
                    } else {
                        Label(
                            "Sahibinin izniyle sert zeminde test edin. Pilde şişme varsa testi başlatmayın.",
                            systemImage: "exclamationmark.triangle"
                        )
                        .roundText(13).foregroundStyle(Art.tint(.warning))
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }.frame(width: 286).padding(.top, 4)
            }
            Divider()
            if hasReport {
                HStack(spacing: 24) {
                    Button(action: back) {
                        Label("Sonuçlara dön", systemImage: "chevron.left").roundText(14)
                            .frame(width: 184, height: 48)
                    }.buttonStyle(DokuButton()).keyboardShortcut(.cancelAction)
                    Text("Yeni tarama kaydedilmemiş sonuçların yerini alır.").foregroundStyle(Art.soft)
                }
            } else {
                HStack(spacing: 22) {
                    shortcut("Fiziksel testleri başlat", "checklist", action: tools)
                    shortcut("Tarama geçmişi", "clock.arrow.circlepath", action: history)
                    shortcut("Satıcı raporu doğrula", "qrcode.viewfinder", action: verify)
                }
            }
        }.frame(maxWidth: 924).padding(.horizontal, 22).padding(.vertical, 20)
    }
}
