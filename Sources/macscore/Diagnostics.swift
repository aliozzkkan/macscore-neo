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
                    "pack", L("Pil hücreleri"), mismatch ? .warning : .info,
                    L("{0} / {1} mAh · %{2}.", full, design, raw)
                        + (mismatch ? L(" macOS ile fark ≥10 puan. Servis kaydını inceleyin.") : "")))
        }
        if let year = packYear {
            rows.append(
                Check(
                    "packYear", L("Pil üretim yılı"), .info,
                    L("{0} · Model yılıyla karşılaştırın. Tek başına değişim kanıtı değildir.", year)))
        }
        if let w = watts { rows.append(Check("charger", L("Adaptör"), .info, L("{0} W · Bildirilen güç.", w))) }
        if (cycleDelta ?? 0) > 1 {
            rows.append(
                Check("cycleMismatch", L("Pil döngüsü"), .warning, L("Kayıt defteri ve Sistem Bilgileri uyuşmuyor.")))
        }
        if modelMismatch == true || memoryMismatch == true {
            rows.append(
                Check(
                    "identity", L("Donanım tutarsızlığı"), .warning,
                    L("Model veya bellek iki sistem kaynağında farklı. İlanı doğrulayın.")))
        }
        if let n = nvme {
            let detail = [
                n.used.map { L("Kullanılan dayanıklılık %{0}", $0) }, n.spare.map { L("yedek %{0}", $0) },
                n.errors.map { L("medya hatası {0}", $0) }, n.hours.map { L("{0} saat", $0) },
                n.writtenGB.map { L("{0} GB yazım", $0) },
                n.unsafeShutdowns.map { L("{0} olağandışı kapanma", $0) }, n.critical.map { L("uyarı kodu {0}", $0) },
            ].compactMap { $0 }
            rows.append(
                Check(
                    "nvme", L("NVMe sayaçları"),
                    n.danger ? .critical : (n.used ?? 0) >= 90 ? .warning : detail.isEmpty ? .unknown : .info,
                    (detail.isEmpty
                        ? L("Sayaçlar okunamadı. smartctl kurulu olmayabilir.") : detail.joined(separator: " · "))
                        + (n.danger ? L(" Servis incelemesi gerekli.") : "")))
        }
        return rows
    }
}

enum Mode: String, Codable, CaseIterable {
    case quick, full, deep
    var title: String {
        switch self {
        case .quick: return L("Hızlı")
        case .full: return L("Tam · 3 dk")
        case .deep: return L("Derin · 15 dk")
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
        case "thermal": return L("macOS ciddi ısınma bildirdi. Mac’i soğumaya bırakın.")
        case "battery": return L("Pil şarjı düşük. Güç adaptörünü bağlayın.")
        case "monitor": return L("Pil veya ısı durumu okunamadı. Hızlı taramayı kullanın.")
        case "pressure": return L("macOS bellek sıkışıklığı bildirdi. Diğer uygulamaları kapatın.")
        case "timeout": return L("Ölçüm zamanında yanıt vermedi. Bu durum tek başına arıza göstermez.")
        case "busy":
            return L("Test için kaynak ayrılamadı. Açık başka bir MacScore yük testi varsa bitmesini bekleyin.")
        case "cancelled": return L("Test kullanıcı tarafından durduruldu.")
        case "cpu", "gpu", "ram", "disk": return L("Veri doğrulamasında hata bulundu. İlgili ölçümü inceleyin.")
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
                        ? L("Veri doğrulaması başarısız. Tekrar test edin.")
                        : (detail ?? L("Ölçüm yok.")) + (!complete ? L(" Test tamamlanmadı.") : ""),
                    weight, error || warn ? 0 : known && weight > 0 ? weight : nil))
        }
        add("cpu", L("İşlemci"), 8, cpuRate.map { L("{0} milyon işlem/sn · tek iş parçacığı.", $0) })
        if let workers, let parallelRate, complete {
            rows.append(
                Check(
                    "parallel", L("Çok çekirdekli işlem"), .info,
                    L("{0} iş parçacığında toplam {1} milyon işlem/sn.", workers, parallelRate)))
        }
        add("gpu", "Metal GPU", 7, gpuRate.map { L("{0} bin öğe/sn · hesaplama testi.", $0) })
        add("ram", L("Bellek"), 10, memoryMiB.map { L("{0} MiB çalışma alanı · örüntü kontrolü.", $0) })
        let hot = (thermal ?? 0) >= 2 || fault == "thermal"
        add(
            "thermal", L("Isıl durum"), 10,
            thermal.map {
                [L("Normal"), L("Hafif yükselmiş"), L("Ciddi"), L("Kritik")][min(3, max(0, $0))]
                    + (drop.map { L(" · CPU hız kaybı %{0}", $0) } ?? "")
            }, warn: hot)
        let problem = ["cpu", "gpu", "ram", "disk", "thermal"].contains(fault ?? "")
        let slowdown = !legacy && complete && (drop ?? 0) >= Assessment.dropThreshold
        let advice =
            slowdown
            ? L(" İşlemci hızı %{0} düştü. Arka plandaki işleri kapatıp soğuyunca tekrarlayın.", drop ?? 0) : ""
        add(
            "stability", L("Kararlılık"), 5, L("{0} · {1} sn · {2} tur.", mode.title, seconds, rounds) + advice,
            warn: problem || slowdown)
        if fault == "battery" { rows.append(Check("low", L("Pil"), .warning, L("Düşük şarj nedeniyle test durdu."))) }
        if ["monitor", "pressure", "timeout", "busy"].contains(fault ?? ""), let stopReason {
            rows.append(Check("protection", L("Yük testi durdu"), .warning, stopReason))
        }
        if fault == "cancelled" {
            rows.append(Check("cancelled", L("İptal"), .info, L("Test kullanıcı tarafından durduruldu.")))
        }
        if diskRequested == true || writeMBps != nil || readMBps != nil || fault == "disk" || legacy {
            add(
                "disk", L("Geçici dosya"), 0,
                writeMBps.flatMap { w in readMBps.map { L("Yazma {0}, okuma {1} MB/sn · 32 MiB.", w, $0) } })
        }
        if let drain {
            let estimate =
                drain >= 2 && seconds >= 120
                ? L(" Tam dolumdan bu yükte yaklaşık {0} dk. Kısa örneklem.", seconds*100/drain/60) : ""
            rows.append(Check("drain", L("Yükte tüketim"), .info, L("{0} sn · {1} yüzde puan.{2}", seconds, drain, estimate)))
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
