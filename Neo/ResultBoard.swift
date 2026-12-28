import SwiftUI

struct ScoreSummary: View {
    let report: Report
    let measurements: () -> Void

    var body: some View {
        Button(action: measurements) {
            HStack(spacing: 12) {
                DokuDial(size: 112, score: report.score) {
                    VStack(spacing: 0) {
                        Text(report.score.map(String.init) ?? "–").roundText(31, .bold).monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.74)
                        if report.score != nil {
                            Text("/ 100").roundText(11).foregroundStyle(Art.soft)
                        }
                    }.frame(width: 75, height: 75).background(DokuFace(style: .detail, radius: 38))
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(report.score == nil ? L("Puan yok") : report.scoreTitle).roundText(16, .bold)
                    if let capacity = report.facts.capacity {
                        Text(L("Pil %{0}", capacity)).roundText(13, .semibold)
                    }
                    Text(report.modeName).roundText(13, .medium).foregroundStyle(Art.soft)
                    Text(L("Puan dökümü ›")).roundText(13, .bold).lineLimit(1).minimumScaleFactor(0.77).foregroundStyle(Art.mint)
                }.lineLimit(2).minimumScaleFactor(0.84).frame(width: 126, alignment: .leading)
            }.fixedSize(horizontal: false, vertical: true).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(
            report.score != nil && report.coverage < 100
                ? L("Ön puan, testler tamamlandığında düşebilir. Puan dökümünü aç.")
                : L("Puan dökümünü göster"))
    }
}

struct ResultBoard: View {
    let items: [BoardItem]
    @Binding var layout: ResultLayout
    let open: (BoardItem) -> Void
    let measurements: () -> Void

    private var toolbar: some View {
        HStack(spacing: 14) {
            Text(L("Donanım")).roundText(20, .bold)
            Button(L("Tüm ölçümler ›"), action: measurements).buttonStyle(.plain)
                .roundText(13).foregroundStyle(Art.mint)
            Spacer()
            HStack(spacing: 4) {
                ForEach(ResultLayout.allCases, id: \.self) { choice in
                    let selected = layout == choice
                    Button {
                        layout = choice
                    } label: {
                        Label(L(choice.rawValue), systemImage: choice.symbol).roundText(13)
                            .foregroundStyle(selected ? Art.mint : Art.soft)
                            .padding(.horizontal, 13).frame(height: 32)
                            .background {
                                if selected { DokuFace(style: .detail, radius: 13, depth: 5) }
                            }.contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
                }
            }.padding(5).background(DokuFace(style: .inset, radius: 17, depth: 7))
        }
    }

    private func row(_ item: BoardItem) -> some View {
        HStack(spacing: 14) {
            HardwareImage(item: item).frame(width: 60, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).roundText(15, .bold)
                Text(item.name).roundText(12, .medium).foregroundStyle(Art.soft)
            }.frame(width: 158, alignment: .leading)
            Text(item.details).roundText(14).frame(maxWidth: .infinity, alignment: .leading)
            Text(item.footer).roundText(13, .medium).foregroundStyle(Art.soft)
            ResultStatus(state: item.state)
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Art.soft)
        }.multilineTextAlignment(.leading).padding(.horizontal, 18).padding(.vertical, 3)
    }

    private func tile(_ item: BoardItem) -> some View {
        let large = layout == .widgets
        return VStack(spacing: 6) {
            if large {
                HStack {
                    Text(item.name).roundText(13)
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption)
                }.foregroundStyle(Art.soft)
            }
            HardwareImage(item: item).frame(height: large ? 90 : 71)
                .overlay(alignment: .topTrailing) { ResultStatus(state: item.state) }
            Text(item.title).roundText(large ? 17 : 14, .bold)
            Text(item.details).roundText(large ? 14 : 13).foregroundStyle(Art.soft)
            if large {
                Label(item.footer, systemImage: item.icon).roundText(12, .medium)
                    .foregroundStyle(Art.soft)
            } else {
                Text(item.state == .skipped ? L("Test edilmedi") : item.state.label)
                    .roundText(12).foregroundStyle(Art.tint(item.state))
            }
        }.multilineTextAlignment(.center).padding(large ? 16 : 12)
            .frame(maxWidth: .infinity, minHeight: large ? 218 : 166)
    }

    var body: some View {
        VStack(spacing: 4) {
            toolbar
            GeometryReader { geo in
                let count = layout.columns(for: geo.size.width)
                let columns = Array(repeating: GridItem(.flexible(), spacing: 17), count: count)
                ScrollView {
                    LazyVGrid(columns: columns, spacing: layout == .list ? 11 : 18) {
                        ForEach(items) { item in
                            Button {
                                open(item)
                            } label: {
                                Group {
                                    if layout == .list { row(item) } else { tile(item) }
                                }.fixedSize(horizontal: false, vertical: true)
                            }.buttonStyle(DokuButton(radius: 16, depth: 7))
                                .help(item.title + " · " + item.details + " · " + item.footer)
                        }
                    }.padding(12)
                }.padding(.horizontal, -12).id(layout)
            }
        }
    }
}
