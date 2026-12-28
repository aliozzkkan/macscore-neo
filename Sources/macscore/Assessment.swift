import Foundation

enum Assessment {
    static let version = "2.0.0"
    static let previous = "1.0.0-rc.2"
    static let dropThreshold = 30
    static var supported: [String] { (3...9).map { "0.\($0).0" } + ["1.0.0-rc.1", previous, version] }
    static let minimumCoverage = 50
    static let storageCap = 39
    static let batteryCap = 79
    static let batteryThreshold = 80
    static var handover: String {
        L("Ödemeden önce satıcı Bul’u kapatıp hesabından çıksın ve Mac’i kendisi silsin. İnternete bağlı kurulumda eski sahibin hesabı veya Uzaktan Yönetim istenmediğini birlikte doğrulayın. Yerel tarama mülkiyeti ve gelecekteki kurumsal kaydı garanti etmez.")
    }

    static func build(
        _ f: Facts, answers: [Inspection: Bool] = [:],
        demo: Bool = false, now: Date = Date(), rules: String = version
    ) -> Report {
        var health =
            [battery(f), condition(f), cycles(f), storage(f), panics(f)] + (f.diagnostics?.checks(f) ?? [])
        if let id = f.modelID, Catalog.butterfly.contains(id) {
            health.append(
                Check(
                    "keyboardModel", L("Klavye kontrolü"), .info,
                    L("Bu seride kelebek mekanizma bulunur. Her tuşu tekrarlı basış ve çift yazma için deneyin.")))
        }
        let security = [
            transfer("lock", L("Etkinleştirme Kilidi"), f.lock, L("Açık. Satıcı Bul’u kapatıp kilidi kaldırmalı.")),
            transfer(
                "mdm", L("Kurumsal yönetim (MDM)"), f.mdm,
                L("Yönetim etkin. Kurumun cihazı serbest bıraktığını doğrulayın.")),
            transfer(
                "ade", L("Otomatik kayıt (ADE/DEP)"), f.ade,
                L("Kurumsal kayıt bulundu. Kuruluştan çıkarılmasını isteyin.")),
            sip(f),
        ]
        let groups = f.physical.map(PhysicalStep.results) ?? answers
        var manual = Inspection.allCases.map { item -> Check in
            let detail = f.physical.map { PhysicalStep.details($0, group: item) }
            guard let result = groups[item] else {
                return Check(
                    item.rawValue, item.name, .skipped, detail ?? L("Kullanıcı doğrulaması bekliyor."), item.weight)
            }
            return Check(
                item.rawValue, item.name, result ? .pass : .warning,
                detail ?? (result ? L("Kullanıcı onayladı.") : L("Kullanıcı sorun bildirdi. Yerinde inceleyin.")),
                item.weight, result ? item.weight : 0)
        }

        let v2 = rules == version
        let legacy = !v2 && rules != previous
        if v2 {
            health += f.load?.checks(legacy: false) ?? []
            health = health.map { ScoreV2.weigh($0, facts: f) }
            manual = manual.map { ScoreV2.weigh($0, facts: f) }
        } else if let load = f.load {
            health = health.map { $0.reweighted(legacy: legacy) } + load.checks(legacy: legacy)
            manual = manual.map { $0.reweighted(legacy: legacy) }
        }
        let measured = (health + manual).filter { $0.points != nil }
        let coverage = measured.reduce(0) { $0 + $1.weight }
        let earned = measured.compactMap(\.points).reduce(0, +)
        let score: Int?
        var notes = [L("{0}/{1} ağırlıklı puan.", earned, coverage)]
        let missing = health.filter { ($0.weight > 0 || $0.id == "condition") && $0.state == .unknown }.map(\.name)
        if !legacy && (!missing.isEmpty || f.load?.fault != nil) {
            score = nil
            notes = [
                f.load?.fault == nil
                    ? L("Puan için eksik ölçümler: {0}.", missing.joined(separator: ", "))
                    : L("Yük testi tamamlanmadı. ") + (f.load?.stopReason ?? L("Uyarıları inceleyin."))
            ]
        } else if v2 {
            if let run = f.load, !run.valid || (run.thermal ?? 0) >= 2 {
                score = nil
                notes = [L("Yük testi geçerli bir ölçüm üretmedi.")]
            } else {
                let result = ScoreV2.result(f, health + manual)
                score = result.score
                notes = [L("V2 · {0}/{1} puan doğrulandı.", earned, coverage)]
                if coverage < 100 {
                    notes.append(L("Ön puan üst sınırdır. {0} puanlık kontrol bekliyor.", 100 - coverage))
                }
                notes += result.losses.map { "\($0.name) −\($0.points) · \($0.reason)" }
            }
        } else if coverage >= minimumCoverage {
            var result = Int((100 * Double(earned) / Double(coverage)).rounded())
            if f.smart == .failing || f.diagnostics?.nvme?.danger == true || f.load?.fault == "disk" {
                result = min(storageCap, result)
                notes.append(L("Disk arızası uyarısında üst sınır {0}.", storageCap))
            }
            if f.condition == .service || (f.capacity ?? 100) < batteryThreshold {
                result = min(batteryCap, result)
                notes.append(L("Pil uyarısında üst sınır {0}.", batteryCap))
            }
            score = result
        } else {
            score = nil
            notes = [L("Puan için en az %{0} ağırlıklı kapsam gerekli. Eksik kontrolleri tamamlayın.", minimumCoverage)]
        }
        if !v2 && coverage < 100 && score != nil {
            notes.append(L("Ön puan yalnızca değerlendirilen alanları kapsar."))
        }
        let all = security + health + manual
        let decision: Decision
        if all.contains(where: { $0.state == .critical }) {
            decision = .stop
        } else if all.contains(where: { $0.state == .warning }) {
            decision = .review
        } else if security.contains(where: { $0.state == .unknown })
            || health.contains(where: { ($0.weight > 0 || $0.id == "condition") && $0.state == .unknown })
        {
            decision = .verify
        } else {
            decision = .handover
        }

        return Report(
            schemaVersion: 1, version: rules, createdAt: now, demo: demo, facts: f,
            health: health, security: security, manual: manual,
            coverage: coverage, earned: earned, score: score, decision: decision,
            explanation: notes.joined(separator: " "), handover: handover)
    }

    private static func battery(_ f: Facts) -> Check {
        let name = L("Pil kapasitesi")
        guard let p = f.capacity else { return Check("capacity", name, .unknown, L("Kapasite okunamadı."), 30) }
        let points: Int
        switch p {
        case 95...: points = 30
        case 90...: points = 27
        case 85...: points = 23
        case 80...: points = 18
        case 70...: points = 10
        default: points = 4
        }
        let source =
            f.capacitySource == .manual ? L("elle girildi") : (f.capacitySource == .estimated ? L("tahmini") : "macOS")
        let advice = p < batteryThreshold ? L(" Pil değişim maliyetini araştırın.") : ""
        return Check(
            "capacity", name, p < batteryThreshold ? .warning : .pass, L("%{0} · {1}.{2}", p, source, advice), 30, points)
    }

    private static func condition(_ f: Facts) -> Check {
        let name = L("Pil durumu")
        switch f.condition {
        case .normal: return Check("condition", name, .pass, L("macOS normal bildiriyor."), 10, 10)
        case .service: return Check("condition", name, .warning, L("Pil için servis değerlendirmesi alın."), 10, 0)
        case .unknown: return Check("condition", name, .unknown, L("Servis durumu okunamadı."), 10)
        }
    }

    private static func cycles(_ f: Facts) -> Check {
        let name = L("Pil döngüsü")
        guard let n = f.cycles else { return Check("cycles", name, .unknown, L("Döngü sayısı okunamadı.")) }
        guard f.modelID.flatMap(Catalog.model) != nil else {
            return Check("cycles", name, .info, L("{0} döngü. Model sınırı doğrulanamadı.", n))
        }
        return Check(
            "cycles", name, n >= 1000 ? .warning : .info,
            L("{0} / 1000 · Apple’ın model için belirttiği döngü sınırı.", n))
    }

    private static func storage(_ f: Facts) -> Check {
        let name = L("Disk SMART")
        switch f.smart {
        case .verified: return Check("smart", name, .pass, L("SMART arıza uyarısı yok."), 25, 25)
        case .failing:
            return Check("smart", name, .critical, L("Disk arıza bildiriyor. Servis incelemesi gerekli."), 25, 0)
        case .unknown:
            return Check("smart", name, .unknown, L("Tek dahili disk veya SMART durumu doğrulanamadı."), 25)
        }
    }

    private static func panics(_ f: Facts) -> Check {
        let name = L("Panik kayıtları")
        guard let n = f.recentPanics else { return Check("panics", name, .unknown, L("Tanı dizini okunamadı.")) }
        if n == 0 {
            return Check("panics", name, .info, L("Son 30 günde görünür kayıt yok. Geçmiş silinmiş olabilir."))
        }
        return Check("panics", name, .warning, L("Son 30 günde {0} kayıt. Apple Tanıları’nı çalıştırın.", n))
    }

    private static func transfer(_ id: String, _ name: String, _ flag: Flag, _ advice: String) -> Check {
        switch flag {
        case .yes: return Check(id, name, .critical, advice)
        case .no: return Check(id, name, .pass, id == "lock" ? L("Kapalı görünüyor.") : L("Yerel kayıtta görünmüyor."))
        case .unknown: return Check(id, name, .unknown, L("Durum okunamadı. İnternetle kurulumda doğrulayın."))
        }
    }

    private static func sip(_ f: Facts) -> Check {
        let name = L("Sistem koruması (SIP)")
        switch f.sip {
        case .yes: return Check("sip", name, .pass, L("Etkin."))
        case .no: return Check("sip", name, .warning, L("Kapalı. Nedeni ve sistem bütünlüğünü kontrol edin."))
        case .unknown: return Check("sip", name, .unknown, L("Standart koruma durumu doğrulanamadı."))
        }
    }
}

extension Report {
    // Stable within each severity, so a later hardware fault always precedes a warning.
    var priorities: [Check] {
        let all = security + health + manual
        return all.filter { $0.state == .critical } + all.filter { $0.state == .warning }
            + (security + health.filter { $0.weight > 0 || $0.id == "condition" }).filter { $0.state == .unknown }
    }

    var scoreTitle: String {
        if score == nil { return L("Puan hesaplanamadı") }
        return coverage < 100 ? L("Ön puan") : L("Donanım puanı")
    }

    var modeName: String { facts.load?.mode.title ?? L("Hızlı") }
}

extension Check {
    func matches(_ query: String) -> Bool {
        let aliases: [String: String] = [
            "smart": L("ssd depolama hdd disk"), "disk": L("ssd yazma okuma"), "nvme": L("ssd disk ömrü"),
            "ram": L("Bellek"), "cpu": L("işlemci"), "gpu": L("grafik ekran kartı"), "thermal": L("ısı sıcaklık"),
            "input": L("trackpad touchpad tuş"), "media": L("mikrofon hoparlör"), "ports": L("usb adaptör wifi bluetooth"),
            "lock": L("kilit bul icloud"), "panics": L("çökme donma kernel panic"),
            "capacity": L("batarya sağlık"), "mdm": L("şirket kurum"), "ade": L("şirket dep"),
        ]
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let value = [name, id, detail, aliases[id] ?? ""].joined(separator: " ")
        return term.isEmpty || value.range(of: term, options: [.caseInsensitive, .diacriticInsensitive]) != nil
    }

    var action: String? {
        guard state == .warning || state == .critical || state == .unknown else { return nil }
        if state == .unknown {
            switch id {
            case "smart": return L("Disk sağlığı okunamadı. Disk İzlencesi’nde dahili diski doğrulayın.")
            case "lock", "ade", "mdm":
                return L("İnternete bağlı kurulumda eski hesap veya şirket kaydı istenmediğini doğrulayın.")
            case "condition", "capacity": return L("Sistem Ayarları’nda Pil Sağlığı’nı kontrol edin.")
            case "disk": return L("Test için dahili diskte en az 1 GB boş alan ve yazma izni gerekir.")
            case "panics": return L("Geçmiş okunamadı. Satıcıya beklenmedik kapanmaları sorun.")
            default: return L("Bu kontrol doğrulanamadı. Tekrar deneyin veya yerinde kontrol edin.")
            }
        }
        switch id {
        case "lock": return L("Satıcı Bul’u kapatıp hesabından çıkana kadar ödeme yapmayın.")
        case "ade", "mdm": return L("Cihaz kuruma bağlı. Kurum kaydı kaldırılana kadar ödeme yapmayın.")
        case "smart", "disk", "nvme":
            return state == .critical
                ? L("Disk arızası riski var. Servis incelemesi olmadan satın almayın.")
                : L("Diskin kalan ömrünü ve değişim maliyetini araştırın.")
        case "condition", "capacity", "cycles", "cycleMismatch", "pack":
            return L("Pil sağlığını ve varsa değişim belgesini inceleyin.")
        case "panics": return L("Beklenmedik kapanmaları sorun. Tek başına kayıt sayısı arıza kanıtı değildir.")
        case "thermal", "stability": return L("Mac soğuyunca diğer uygulamaları kapatıp testi tekrarlayın.")
        case "cpu", "gpu", "ram": return L("Hesap veya veri hatası var. Tekrarlanırsa servis kontrolü isteyin.")
        case "chassis": return L("Şişme belirtisi varsa yük testi yapmayın. Servise danışın.")
        case "ports": return L("Başka bir kablo ve adaptörle sorunlu bağlantıyı tekrar deneyin.")
        case "input", "display", "media": return L("Sorunlu parçayı tekrar deneyin ve onarım maliyetini öğrenin.")
        case "low": return L("Şarj adaptörünü bağlayıp testi tekrarlayın.")
        case "sip": return L("Sistem koruması kapalı. Satıcıdan nedenini açıklamasını isteyin.")
        default: return detail
        }
    }
}
