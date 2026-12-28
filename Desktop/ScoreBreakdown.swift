import SwiftUI

/// Uses the same deductions as the saved report, including only the extra effect of a cap.
struct ScoreBreakdown: View {
    let report: Report

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text(L("Puan dökümü")).roundText(20, .bold)
                Spacer()
                if let score = report.score {
                    Text("\(report.scoreTitle)  \(score)/100").roundText(17, .bold).monospacedDigit()
                        .foregroundStyle(Art.mint)
                }
            }
            if report.score == nil {
                Label(report.explanation, systemImage: "exclamationmark.circle")
                    .foregroundStyle(Art.tint(.warning))
            } else {
                let losses = report.deductions
                if losses.isEmpty {
                    Label(L("Ölçülen kontrollerde puan kaybı yok."), systemImage: "checkmark.circle")
                }
                ForEach(losses) { item in
                    Divider()
                    HStack(alignment: .firstTextBaseline, spacing: 18) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name).roundText(15, .semibold)
                            Text(item.reason).roundText(14, .medium).foregroundStyle(Art.ink.opacity(0.86))
                        }
                        Spacer(minLength: 0)
                        Text(L("−{0} puan", item.points)).roundText(16, .bold).monospacedDigit()
                            .foregroundStyle(Art.tint(.warning)).fixedSize()
                    }.accessibilityElement(children: .combine)
                }
            }
        }.fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20).glass(20, dark: true)
    }
}

struct SpeedComparison: View {
    let report: Report
    @State private var note = L("Kayıtlı ölçümler kontrol ediliyor…")

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if !note.isEmpty {
                Text(L("Aynı modelle hız karşılaştırması")).roundText(15, .bold)
                Text(note).roundText(14, .medium)
            }
        }.task(id: report.createdAt) {
            let snapshot = report
            let store = DesktopArchive()
            let summary = await Task.detached(priority: .utility) {
                guard let entries = try? store.load().entries else { return L("Tarama geçmişi okunamadı.") }
                let pool = entries.filter { $0.local || $0.record.receipt != nil }.map(\.record)
                let lines = History.localComparison(snapshot, others: pool)
                if lines.isEmpty {
                    return ""
                }
                return lines.joined(separator: " ")
                    + L(" Aynı cihazdan kayıtlar olabilir. Karşılaştırma puanı etkilemez.")
            }.value
            if !Task.isCancelled { note = summary }
        }
    }
}
