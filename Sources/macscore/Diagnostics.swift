import Foundation

/// Typed measurements only. No raw registry, system profile or drive serials.
struct Diagnostics: Codable {
    var designMAh: Int?
    var fullMAh: Int?
    var rawPercent: Int?
    var cycleDelta: Int?
    var packYear: Int?
    var watts: Int?
    var modelMismatch: Bool?
    var memoryMismatch: Bool?
    var nvme: NVMe?

    struct NVMe: Codable {
        var used: Int?
        var spare: Int?
        var threshold: Int?
        var errors: Int?
        var hours: Int?
        var writtenGB: Int?
        var unsafeShutdowns: Int?
        var critical: Int?
        var failed: Bool?
        var danger: Bool {
            failed == true || (critical ?? 0) > 0 || (errors ?? 0) > 0 || (spare ?? 101) < (threshold ?? 0)
        }
        var valid: Bool {
            [used, spare, threshold, errors, hours, writtenGB, unsafeShutdowns, critical].compactMap { $0 }
                .allSatisfy { (0...9_007_199_254_740_991).contains($0) }
                && (used ?? 0) <= 255 && (spare ?? 0) <= 100 && (threshold ?? 0) <= 100 && (critical ?? 0) <= 255
        }
    }

    var valid: Bool {
        [designMAh, fullMAh, cycleDelta, watts, packYear, rawPercent].compactMap { $0 }.allSatisfy {
            (0...100000).contains($0)
        }
            && (rawPercent ?? 0) <= 100 && nvme?.valid != false
    }

    func checks(_ f: Facts) -> [Check] {
        var rows = [Check]()
        if let full = fullMAh, let design = designMAh, let raw = rawPercent {
            let mismatch = f.capacitySource == .macOS && abs((f.capacity ?? raw) - raw) >= 10
            rows.append(
                Check(
                    "pack", "Pil hücreleri", mismatch ? .warning : .info,
                    "\(full) / \(design) mAh · %\(raw)."
                        + (mismatch ? " macOS ile fark ≥10 puan. Servis kaydını inceleyin." : "")))
        }
        if let year = packYear {
            rows.append(
                Check(
                    "packYear", "Pil üretim yılı", .info,
                    "\(year) · Model yılıyla karşılaştırın. Tek başına değişim kanıtı değildir."))
        }
        if let w = watts { rows.append(Check("charger", "Adaptör", .info, "\(w) W · Bildirilen güç.")) }
        if (cycleDelta ?? 0) > 1 {
            rows.append(
                Check("cycleMismatch", "Pil döngüsü", .warning, "Kayıt defteri ve Sistem Bilgileri uyuşmuyor."))
        }
        if modelMismatch == true || memoryMismatch == true {
            rows.append(
                Check(
                    "identity", "Donanım tutarsızlığı", .warning,
                    "Model veya bellek iki sistem kaynağında farklı. İlanı doğrulayın."))
        }
        if let n = nvme {
            let detail = [
                n.used.map { "Kullanılan dayanıklılık %\($0)" }, n.spare.map { "yedek %\($0)" },
                n.errors.map { "medya hatası \($0)" }, n.hours.map { "\($0) saat" },
                n.writtenGB.map { "\($0) GB yazım" },
                n.unsafeShutdowns.map { "\($0) olağandışı kapanma" }, n.critical.map { "uyarı kodu \($0)" },
            ].compactMap { $0 }
            rows.append(
                Check(
                    "nvme", "NVMe sayaçları",
                    n.danger ? .critical : (n.used ?? 0) >= 90 ? .warning : detail.isEmpty ? .unknown : .info,
                    (detail.isEmpty
                        ? "Sayaçlar okunamadı. smartctl kurulu olmayabilir." : detail.joined(separator: " · "))
                        + (n.danger ? " Servis incelemesi gerekli." : "")))
        }
        return rows
    }
}

enum Mode: String, Codable, CaseIterable {
    case quick, full, deep
    var title: String {
        switch self {
        case .quick: return "Hızlı"
        case .full: return "Tam · 3 dk"
        case .deep: return "Derin · 15 dk"
        }
    }
    var duration: Int {
        switch self {
        case .quick: return 0
        case .full: return 180
        case .deep: return 900
        }
    }
}

struct LoadResult: Codable {
    let mode: Mode
    var seconds = 0
    var rounds = 0
    var cpuRate: Int?
    var gpuRate: Int?
    var memoryMiB: Int?
    var writeMBps: Int?
    var readMBps: Int?
    var thermal: Int?
    var drop: Int?
    var drain: Int?
    var fault: String?
    var workers: Int?
    var parallelRate: Int?
    var diskRequested: Bool?

    var stopReason: String? {
        switch fault {
        case "thermal": return "macOS ciddi ısınma bildirdi. Mac’i soğumaya bırakın."
        case "battery": return "Pil şarjı düşük. Güç adaptörünü bağlayın."
        case "monitor": return "Pil veya ısı durumu okunamadı. Hızlı taramayı kullanın."
        case "pressure": return "macOS bellek sıkışıklığı bildirdi. Diğer uygulamaları kapatın."
        case "timeout": return "Ölçüm zamanında yanıt vermedi. Bu durum tek başına arıza göstermez."
        case "busy":
            return "Test için kaynak ayrılamadı. Açık başka bir MacScore yük testi varsa bitmesini bekleyin."
        case "cancelled": return "Test kullanıcı tarafından durduruldu."
        case "cpu", "gpu", "ram", "disk": return "Veri doğrulamasında hata bulundu. İlgili ölçümü inceleyin."
        default: return nil
        }
    }

    var blockedBeforeFirstRound: Bool {
        rounds == 0 && ["busy", "battery", "monitor", "thermal", "pressure"].contains(fault ?? "")
    }

    var valid: Bool {
        mode != .quick && (0...86400).contains(seconds) && (0...100_000_000).contains(rounds)
            && (1...8).contains(workers ?? 1) && (workers == nil) == (parallelRate == nil)
            && [cpuRate, gpuRate, memoryMiB, writeMBps, readMBps, parallelRate].compactMap { $0 }.allSatisfy {
                (1...1_000_000_000).contains($0)
            }
            && (0...3).contains(thermal ?? 0) && (0...100).contains(drop ?? 0) && (0...100).contains(drain ?? 0)
            && (fault == nil || stopReason != nil)
            && (seconds >= mode.duration && rounds > 0 && cpuRate != nil && memoryMiB != nil
                || fault?.isEmpty == false)
    }
    func checks(legacy: Bool) -> [Check] {
        var rows = [Check]()
        let complete = fault == nil
        func add(_ id: String, _ title: String, _ weight: Int, _ detail: String?, warn: Bool = false) {
            let error = fault == id && ["cpu", "gpu", "ram", "disk"].contains(id)
            let known = detail != nil && (complete || warn)
            rows.append(
                Check(
                    id, title, error ? .critical : warn ? .warning : known ? .pass : .unknown,
                    error
                        ? "Veri doğrulaması başarısız. Tekrar test edin."
                        : (detail ?? "Ölçüm yok.") + (!complete ? " Test tamamlanmadı." : ""),
                    weight, error || warn ? 0 : known && weight > 0 ? weight : nil))
        }
        add("cpu", "İşlemci", 8, cpuRate.map { "\($0) milyon işlem/sn · tek iş parçacığı." })
        if let workers, let parallelRate, complete {
            rows.append(
                Check(
                    "parallel", "Çok çekirdekli işlem", .info,
                    "\(workers) iş parçacığında toplam \(parallelRate) milyon işlem/sn."))
        }
        add("gpu", "Metal GPU", 7, gpuRate.map { "\($0) bin öğe/sn · hesaplama testi." })
        add("ram", "Bellek", 10, memoryMiB.map { "\($0) MiB çalışma alanı · örüntü kontrolü." })
        let hot = (thermal ?? 0) >= 2 || fault == "thermal"
        add(
            "thermal", "Isıl durum", 10,
            thermal.map {
                ["Normal", "Hafif yükselmiş", "Ciddi", "Kritik"][min(3, max(0, $0))]
                    + (drop.map { " · CPU hız kaybı %\($0)" } ?? "")
            }, warn: hot)
        let problem = ["cpu", "gpu", "ram", "disk", "thermal"].contains(fault ?? "")
        let slowdown = !legacy && complete && (drop ?? 0) >= Assessment.dropThreshold
        let advice =
            slowdown
            ? " İşlemci hızı %\(drop ?? 0) düştü. Arka plandaki işleri kapatıp soğuyunca tekrarlayın." : ""
        add(
            "stability", "Kararlılık", 5, "\(mode.title) · \(seconds) sn · \(rounds) tur." + advice,
            warn: problem || slowdown)
        if fault == "battery" { rows.append(Check("low", "Pil", .warning, "Düşük şarj nedeniyle test durdu.")) }
        if ["monitor", "pressure", "timeout", "busy"].contains(fault ?? ""), let stopReason {
            rows.append(Check("protection", "Yük testi durdu", .warning, stopReason))
        }
        if fault == "cancelled" {
            rows.append(Check("cancelled", "İptal", .info, "Test kullanıcı tarafından durduruldu."))
        }
        if diskRequested == true || writeMBps != nil || readMBps != nil || fault == "disk" || legacy {
            add(
                "disk", "Geçici dosya", 0,
                writeMBps.flatMap { w in readMBps.map { "Yazma \(w), okuma \($0) MB/sn · 32 MiB." } })
        }
        if let drain {
            let estimate =
                drain >= 2 && seconds >= 120
                ? " Tam dolumdan bu yükte yaklaşık \(seconds*100/drain/60) dk. Kısa örneklem." : ""
            rows.append(Check("drain", "Yükte tüketim", .info, "\(seconds) sn · \(drain) yüzde puan.\(estimate)"))
        }
        return rows
    }
}
extension Check {
    func reweighted(legacy: Bool) -> Check {
        let weights = [
            "capacity": 15, "condition": 5, "smart": 15, "display": legacy ? 10 : 8, "input": 5,
            "chassis": legacy ? 0 : 4, "media": legacy ? 5 : 4, "ports": legacy ? 5 : 4,
        ]
        guard let w = weights[id], weight > 0 else { return self }
        return Check(id, name, state, detail, w, w == 0 ? nil : points.map { ($0 * w + weight / 2) / weight })
    }
}
