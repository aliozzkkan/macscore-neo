import Foundation

extension Report {
    var device: String { facts.model ?? L("Okunamadı") }
    var specs: String {
        let disk = facts.diskBytes.map { bytes in
            let type = facts.solidState.map { $0 ? "SSD" : "HDD" } ?? "disk"
            return "\(Int((Double(bytes) / 1e9).rounded())) GB \(type)"
        }
        return [
            facts.modelID, facts.chip, facts.memory.map { "\($0) RAM" },
            disk ?? L("Okunamadı"), facts.os.map { "macOS \($0)" },
        ]
        .compactMap { $0 }.joined(separator: "  ·  ")
    }

    var sections: [(String, [Check])] {
        [(L("Devir güvenliği"), security), (L("Donanım durumu"), health), (L("Fiziksel testler"), manual)]
    }

    var decisionState: CheckState {
        switch decision {
        case .stop: return .critical
        case .review, .verify: return .warning
        case .handover: return .info
        }
    }

    var headline: String { score == nil ? L("Puan yok") : "\(displayScore)/100" }
    var timestamp: String { ISO8601DateFormatter().string(from: createdAt) }
    var hint: String {
        if AppLanguage.code != "tr" {
            return (facts.load == nil ? L("Hızlı tarama, yük altında performansı ölçmez.") + " " : "")
                + L("Bu sonuçlar yalnızca test edilen Mac için geçerli.")
        }
        return (facts.load == nil
            ? "Hızlı tarama işlemciyi, grafiği ve belleği sınamaz. "
            : "Yük testi belleğin yalnızca bir bölümünü sınar. ")
            + (manual.contains { $0.state == .skipped }
                ? "Atlanan fiziksel kontrolleri cihaz başında tamamlayın."
                : "Fiziksel bulgular kullanıcı beyanıdır.")
    }

    func terminal(color: Bool) -> String {
        func style(_ str: String, _ code: String) -> String {
            color ? "\u{1B}[\(code)m\(str)\u{1B}[0m" : str
        }
        let codes: [CheckState: String] = [
            .pass: "32", .warning: "33", .critical: "1;31",
            .unknown: "33", .info: "36", .skipped: "2",
        ]
        var lines = [style("MacScore  \(version)", "1;36") + "    " + timestamp]
        if demo { lines.append(style("ÖRNEK RAPOR  •  Gerçek cihaz taranmadı.", "1;33")) }
        lines += [
            "", style(device, "1"), specs, "",
            style(headline, "1") + "  Sağlık tahmini    ·    Kapsam %\(coverage)",
            explanation, style(decision.title, codes[decisionState] ?? "1"),
        ]
        for (title, rows) in sections {
            lines += ["", style(title, "1")]
            for row in rows {
                let badge = row.state.label.padding(toLength: 8, withPad: " ", startingAt: 0)
                let points = row.weight > 0 ? " [\(row.points.map(String.init) ?? "–")/\(row.weight)]" : ""
                lines.append(
                    "  " + style(badge, codes[row.state] ?? "0") + "  " + row.name + points + "  ·  " + row.detail)
            }
        }
        lines += ["", hint, "", style("Güvenli devir", "1"), handover]
        return lines.joined(separator: "\n")
    }

    func json() throws -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(self), as: UTF8.self)
    }

    func html() -> String {
        func escape(_ s: String) -> String {
            s.replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
                .replacingOccurrences(of: "\"", with: "&quot;")
                .replacingOccurrences(of: "'", with: "&#39;")
        }

        let blocks = sections.enumerated().map { index, pair in
            let rows = pair.1.map { row in
                let points = row.weight > 0 ? "\(row.points.map(String.init) ?? "–") / \(row.weight)" : ""
                return """
                    <li><strong>\(escape(row.name))</strong><span class="badge \(row.state.rawValue)">\(row.state.label)</span>
                    <span class="detail">\(escape(row.detail))</span><small>\(points)</small></li>
                    """
            }.joined()
            return "<section><h2><small>0\(index + 1)</small> \(pair.0)</h2><ul>\(rows)</ul></section>"
        }.joined(separator: "\n")

        return """
            <!doctype html>
            <html lang="\(AppLanguage.code)"><head><meta charset="utf-8">
            <meta name="viewport" content="width=device-width,initial-scale=1">
            <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'">
            <title>MacScore · \(demo ? "Örnek · " : "")\(escape(device))</title>
            <style>
            *{box-sizing:border-box}
            body{background:#f4f6f5;color:#102e30;font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;margin:0}
            main{max-width:980px;margin:auto;padding:32px}
            header,footer,.summary{display:flex;align-items:center;justify-content:space-between;gap:16px}
            header{padding:0 0 20px;font-size:22px;letter-spacing:-.7px}
            header b:before{content:"";display:inline-block;width:9px;height:18px;transform:skew(-20deg);background:#128267;box-shadow:11px 0 #58cfa9;margin:0 20px 0 4px}
            small,time{font:13px ui-monospace,monospace;color:#4e686b;letter-spacing:0}
            h1,h2,p,ul{margin:0}h1{font-size:clamp(23px,4vw,34px);line-height:1.2;letter-spacing:-1px}
            .hero{background:#103b3e;color:white;border-radius:18px;padding:30px}
            .hero p{color:#c6dbdc;margin-top:8px}
            .summary{margin-top:24px;border-top:1px solid #FFFFFF44;padding-top:18px}
            .summary b{font-size:36px;letter-spacing:-1px;line-height:1.2}
            .summary div{flex:1}.summary div:last-child{flex:2}
            .summary span{display:block;color:#a3ead7}
            .hero .note{font-size:13px}
            .banner,aside{padding:15px 20px;margin:14px 0;border-radius:12px}
            .pass{background:#def5e9;color:#076249}.warning,.unknown{background:#fff0ce;color:#824806}
            .critical{background:#ffe1df;color:#a9201d}.info,aside{background:#e2efef;color:#194e56}
            .skipped{background:#eaeef0;color:#54616a}
            section{margin:26px 0}h2{font-size:18px;margin-bottom:10px}
            h2 small{margin-right:8px}ul{background:white;border:1px solid #dce6e3;border-radius:12px;padding:0 18px}
            li{list-style:none;display:grid;grid-template-columns:1.4fr 85px 2.5fr 60px;gap:12px;align-items:center;padding:13px 0}
            li+li{border-top:1px solid #e5ece9}li small{text-align:right;white-space:nowrap}
            .detail{color:#425a5e}.badge{text-align:center;border-radius:6px;padding:3px 6px;font-size:13px;font-weight:600}
            footer{color:#50696d;font-size:13px}aside strong{display:block;margin-bottom:6px}
            @media(max-width:720px){
              main{padding:16px}.hero{padding:18px}time{font-size:11px}
              .summary{flex-wrap:wrap}.summary div:last-child{flex-basis:100%}
              li{grid-template-columns:1fr 78px;gap:5px}.detail{font-size:14px}
            }
            @media print{body{background:white;font-size:11px}main{padding:0}section{margin:12px 0}li{padding:5px 0}
              .hero,.hero p,.summary span{color:#102e30;background:white}.hero{padding:0}
              .summary{margin-top:4px;padding:0}h2{break-after:avoid}li,aside{break-inside:avoid}}
            </style></head><body><main>
            <header><b>MacScore</b><time>\(timestamp)</time></header>
            \(demo ? "<div class='banner warning'><b>ÖRNEK RAPOR</b> · Gerçek cihaz taranmadı.</div>" : "")
            <div class="hero"><h1>\(escape(device))</h1><p>\(escape(specs))</p>
            <div class="summary"><div><b>\(headline)</b><span>\(scoreTitle)</span></div>
            <div><b>\(escape(modeName))</b><span>\(L("Yöntem"))</span></div>
            <div>\(escape(explanation))</div></div><p class="note">\(hint)</p></div>
            <div class="banner \(decisionState.rawValue)"><strong>\(decision.title)</strong></div>
            \(blocks)
            <aside><strong>\(L("Devir güvenliği"))</strong>\(handover)</aside>
            <footer>MacScore v\(version)\(L("    /    Yerel rapor   ·   Mülkiyet veya servis belgesi değildir."))</footer>
            </main></body></html>
            """
    }
}
