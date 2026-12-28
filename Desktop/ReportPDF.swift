import AppKit

/// Paginated A4 report. Text stays selectable and never leaves the Mac.
@MainActor
enum ReportPDF {
    private static let ink = NSColor(srgbRed: 0.15, green: 0.11, blue: 0.22, alpha: 1)
    private static let muted = NSColor(srgbRed: 0.35, green: 0.33, blue: 0.4, alpha: 1)
    private static let light = NSColor(srgbRed: 0.94, green: 0.93, blue: 0.96, alpha: 1)
    private static let mint = NSColor(srgbRed: 0.56, green: 0.98, blue: 0.77, alpha: 1)
    private static func color(_ state: CheckState) -> NSColor {
        switch state {
        case .critical: return NSColor(srgbRed: 0.73, green: 0.10, blue: 0.14, alpha: 1)
        case .warning: return NSColor(srgbRed: 0.61, green: 0.29, blue: 0.04, alpha: 1)
        case .pass: return NSColor(srgbRed: 0.02, green: 0.38, blue: 0.28, alpha: 1)
        default: return muted
        }
    }

    static func data(_ r: Report) throws -> Data {
        let data = NSMutableData()
        var page = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard let consumer = CGDataConsumer(data: data),
            let pdf = CGContext(consumer: consumer, mediaBox: &page, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        let attributes: NSString.DrawingOptions = [.usesLineFragmentOrigin, .usesFontLeading]
        func line(_ text: String, _ size: CGFloat, _ weight: NSFont.Weight = .regular, _ color: NSColor? = nil)
            -> NSAttributedString
        {
            NSAttributedString(
                string: text,
                attributes: [
                    .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color ?? ink,
                ])
        }
        func height(_ value: NSAttributedString, _ w: CGFloat) -> CGFloat {
            ceil(value.boundingRect(with: CGSize(width: w, height: 2000), options: attributes).height) + 2
        }
        func draw(_ value: NSAttributedString, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat) {
            value.draw(with: CGRect(x: x, y: y, width: width, height: height(value, width)), options: attributes)
        }
        func box(
            _ x: CGFloat, _ top: CGFloat, _ width: CGFloat, _ h: CGFloat, _ color: NSColor, _ radius: CGFloat = 0
        ) {
            color.setFill()
            NSBezierPath(
                roundedRect: CGRect(x: x, y: top, width: width, height: h), xRadius: radius, yRadius: radius
            ).fill()
        }

        var y: CGFloat = 0
        var number = 0
        func endPage() {
            NSGraphicsContext.restoreGraphicsState()
            pdf.endPDFPage()
        }
        func startPage() {
            if number > 0 { endPage() }
            number += 1
            pdf.beginPDFPage(nil)
            pdf.translateBy(x: 0, y: page.height)
            pdf.scaleBy(x: 1, y: -1)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: pdf, flipped: true)
            box(0, 0, page.width, 66, ink)
            draw(line("MacScore", 20, .bold, .white), 36, 20, 135)
            draw(line(r.demo ? L("ÖRNEK RAPOR") : L("DONANIM RAPORU"), 10, .bold, mint), 175, 27, 170)
            draw(
                line(
                    r.createdAt.formatted(
                        .dateTime.locale(Locale(identifier: AppLanguage.code)).day().month().year().hour().minute()), 10,
                    .medium, .white), 390, 27,
                175)
            box(36, 794, 523, 1, light)
            draw(
                line(
                    "MacScore  ·  " + r.version
                        + L("    /    Yerel rapor   ·   Mülkiyet veya servis belgesi değildir."), 9, .regular, muted),
                36, 804, 465)
            draw(line(L("s. ") + String(number), 10, .semibold), 522, 804, 42)
            y = 86
        }
        func paragraph(_ value: NSAttributedString, gap: CGFloat = 6) {
            let h = height(value, 523)
            if y + h > 780 { startPage() }
            draw(value, 36, y, 523)
            y += h + gap
        }
        startPage()
        paragraph(line(r.device, 20, .bold), gap: 3)
        paragraph(line(r.specs, 10, .medium, muted), gap: 15)
        box(36, y, 523, 84, light, 12)
        draw(line(r.scoreTitle, 10, .semibold, muted), 50, y + 12, 152)
        draw(line(r.score == nil ? "—" : "\(r.displayScore) / 100", 24, .bold), 50, y + 28, 146)
        draw(line(L("{0}  ·  Kapsam %{1}", r.modeName, r.coverage), 9, .medium, muted), 50, y + 62, 164)
        draw(line(r.decision.title, 14, .bold, color(r.decisionState)), 221, y + 12, 328)
        draw(
            line(
                r.priorities.first?.action
                    ?? L("Ödeme öncesinde internetle kurulum ve devir kontrolünü birlikte tamamlayın."), 10, .medium),
            221, y + 36, 316)
        y += 97
        paragraph(line(r.explanation, 10, .medium, muted))
        paragraph(line(r.hint, 10, .regular, muted))
        for (section, rows) in r.sections {
            var fresh = true
            for check in rows.sorted(by: { $0.state == .critical && $1.state != .critical }) {
                let title = line(check.name, 11, .semibold)
                let detail = line(check.detail, 10, .regular, muted)
                let tip = check.action.flatMap {
                    $0 == check.detail ? nil : line($0, 10, .medium, color(check.state))
                }
                let titleH = max(height(title, 320), 16)
                let rowH = titleH + height(detail, 523) + (tip.map { height($0, 523) } ?? 0) + 13
                let reserve: CGFloat = check.id == r.manual.last?.id ? 90 : 0
                if y + rowH + (fresh ? 36 : 0) + reserve > 780 {
                    startPage()
                    fresh = true
                }
                if fresh {
                    y += 10
                    draw(line(section, 14, .bold), 36, y, 430)
                    y += 26
                    fresh = false
                }
                box(36, y, 523, 0.7, light)
                y += 7
                draw(title, 36, y, 320)
                let state = check.state == .skipped ? L("Denenmedi") : check.state.label
                draw(line(state, 10, .semibold, color(check.state)), 368, y, 104)
                if check.weight > 0 {
                    draw(
                        line("\(check.points.map(String.init) ?? "–") / \(check.weight)", 10, .semibold), 495, y,
                        65)
                }
                y += titleH
                draw(detail, 36, y, 523)
                y += height(detail, 523)
                if let tip {
                    draw(tip, 36, y, 523)
                    y += height(tip, 523)
                }
                y += 6
            }
        }
        if y + 90 > 780 { startPage() }
        y += 10
        paragraph(line(L("Ödeme öncesi"), 14, .bold))
        paragraph(line(r.handover, 10, .regular, muted))
        endPage()
        pdf.closePDF()
        return data as Data
    }
}
