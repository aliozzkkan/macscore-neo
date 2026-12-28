import SwiftUI

struct LoadRequest: Identifiable {
    let mode: Mode
    let disk: Bool
    var id: Mode { mode }

    init(mode: Mode, disk: Bool) {
        self.mode = mode
        self.disk = mode != .quick && disk
    }
}

struct LoadConfirmation: View {
    let mode: Mode
    let disk: Bool
    let cancel: () -> Void
    let start: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label(L("Yük testinden önce"), systemImage: "shield.checkered").roundText(24, .bold)
            Text(L("{0} · İşlemci, grafik ve bellek yük altında çalışacak.", mode.title))
                .roundText(15, .semibold)
            VStack(alignment: .leading, spacing: 14) {
                Label(
                    L("Mac’i sert ve düz bir yüzeye koyun. Hava girişlerini açık bırakın."),
                    systemImage: "laptopcomputer")
                Label(
                    L("Pilde şişme, kasada hasar veya olağan dışı ısınma varsa testi başlatmayın."),
                    systemImage: "exclamationmark.triangle")
                Label(
                    L("Açık dosyalarınızı kaydedin. Testi istediğiniz an Durdur veya Esc ile bitirebilirsiniz."),
                    systemImage: "stop.circle")
                if disk {
                    Label(
                        L("Disk testi açık. Geçici bir dosyaya 32 MiB yazılıp okunacak."),
                        systemImage: "internaldrive")
                }
            }.roundText(14, .medium).fixedSize(horizontal: false, vertical: true)
                .padding(18).frame(maxWidth: .infinity, alignment: .leading).glass(18, dark: true)
            Text(
                L("Ciddi ısınmada veya pilde çalışırken şarj %{0} ve altına düşerse test durur.", Benchmark.minimumBattery)
            )
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 18) {
                Spacer()
                Button(L("Vazgeç"), action: cancel).keyboardShortcut(.cancelAction)
                Button(action: start) {
                    Label(L("Koşullar uygun, başlat"), systemImage: "play.fill")
                        .roundText(14, .bold).foregroundStyle(Art.onAccent)
                        .padding(.horizontal, 18).frame(height: 40).actionBackground()
                }.buttonStyle(.plain)
            }
        }.padding(28).frame(width: 480).background(DesktopBackground(history: true)).desktopAppearance()
    }
}
