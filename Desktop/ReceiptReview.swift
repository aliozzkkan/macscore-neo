import SwiftUI

/// Reviewing a signed file never adds it to the buyer's local history.
struct ReceiptReview: View {
    let record: InspectionRecord
    let receipt: SaleReceipt
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var serial = ""

    var body: some View {
        let report = record.report
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L("Satıcı raporu doğrula")).roundText(22, .bold)
                Spacer()
                Button(L("Kapat")) { dismiss() }.keyboardShortcut(.cancelAction)
            }
            Text(record.title).roundText(18, .bold)
            Text(report.specs)
            Text(record.date.formatted()).foregroundStyle(Art.soft)
            if let warning = SaleReceipt.ageNotice(record.date) {
                Text(warning).foregroundStyle(Art.tint(.warning))
            }
            Text(report.scoreTitle + "  " + report.headline + "  ·  " + report.decision.title)
                .roundText(16, .bold).foregroundStyle(Art.tint(report.decisionState))
            Text(L("Rapor kodunu dosyayla karşılaştırın."))
            Text(receipt.code).monospaced().textSelection(.enabled)
            HStack {
                TextField("MS-…", text: $code)
                if !code.isEmpty { ResultStatus(state: receipt.matchesCode(code) ? .pass : .critical) }
            }
            HStack {
                SecureField(L("Seri numarası"), text: $serial)
                if !serial.isEmpty { ResultStatus(state: receipt.matchesSerial(serial) ? .pass : .critical) }
            }
            Text(L("Kodu ilanda ayrıca paylaşın. İmza satıcıyı veya ölçümlerin doğruluğunu garanti etmez."))
                .foregroundStyle(Art.soft).fixedSize(horizontal: false, vertical: true)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(report.security + report.health + report.manual, id: \.id) { check in
                        HStack(alignment: .top) {
                            ResultStatus(state: check.state)
                            VStack(alignment: .leading) {
                                Text(check.name).bold()
                                Text(check.detail).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }.padding(25).frame(width: 620, height: 570).background(DesktopBackground(history: true)).desktopAppearance()
    }
}
