import Foundation

/// One fixed scale for every scan. Unmeasured checks never earn points.
/// A partial score is an upper bound, not a prediction for the untested parts.
enum ScoreV2 {
    static let weights = [
        "capacity": 25, "condition": 0, "smart": 10, "nvme": 5, "panics": 2,
        "cpu": 7, "gpu": 5, "ram": 8, "thermal": 6, "stability": 4,
        "display": 12, "input": 5, "chassis": 4, "ports": 4, "media": 3,
    ]
    static let limits = [
        "smart": Assessment.storageCap, "capacity": Assessment.batteryCap, "chassis": 79, "display": 84,
    ]
    static let serviceLoss = 15

    // Product curve, in hundredths of a point. Round once after the quadratic adjustment.
    static func capacityLoss(_ percent: Int) -> Int {
        let wear = 100 - min(100, max(0, percent))
        return min(25, (wear * (55 + 2 * wear) + 50) / 100)
    }

    static func cycleLoss(_ cycles: Int) -> Int {
        min(12, max(0, cycles - 600) / 40)
    }

    static func diskLoss(_ used: Int) -> Int { (min(100, used) + 10) / 20 }
    static func dropLoss(_ drop: Int) -> Int { min(4, max(0, drop - 10) / 10) }

    static func weigh(_ row: Check, facts f: Facts) -> Check {
        guard let weight = weights[row.id] else { return row }
        func scored(_ loss: Int?, _ detail: String? = nil) -> Check {
            Check(row.id, row.name, row.state, detail ?? row.detail, weight, loss.map { weight - $0 })
        }
        switch row.id {
        case "capacity":
            guard let capacity = f.capacity, f.condition != .unknown else { return scored(nil) }
            let wear = capacityLoss(capacity)
            let cycles = f.modelID.flatMap(Catalog.model) == nil ? 0 : cycleLoss(f.cycles ?? 0)
            let service = f.condition == .service ? serviceLoss : 0
            let loss = max(wear, cycles, service)
            let basis: String
            if service == loss && loss > 0 {
                basis = L("macOS pil için servis öneriyor.")
            } else if cycles > wear {
                basis = L("{0} döngü esas alındı. Kapasite için ikinci kesinti yok.", f.cycles ?? 0)
            } else {
                basis = f.cycles.map { L("{0} döngü için ek kesinti yok.", $0) } ?? L("Kapasite esas alındı.")
            }
            return scored(loss, row.detail + (loss > 0 ? " \(basis)" : ""))
        case "condition": return scored(nil)
        case "panics":
            guard let count = f.recentPanics else { return row }
            return scored(min(2, count))
        case "nvme":
            if f.diagnostics?.nvme?.danger == true { return scored(weight) }
            guard let used = f.diagnostics?.nvme?.used else { return row }
            return scored(diskLoss(used))
        case "stability":
            if let run = f.load, run.fault == nil, let drop = run.drop {
                return scored(
                    dropLoss(drop),
                    drop >= Assessment.dropThreshold ? row.detail : row.detail + L(" İşlemci hız kaybı %{0}.", drop))
            }
        default: break
        }
        return scored(row.points.map { $0 == row.weight ? 0 : weight })
    }

    struct Loss: Identifiable {
        let id: String
        let name: String
        let reason: String
        let points: Int
    }

    struct Result {
        let score: Int
        let losses: [Loss]
    }

    static func result(_ facts: Facts, _ rows: [Check]) -> Result {
        var losses = rows.compactMap { row -> Loss? in
            guard let points = row.points, points < row.weight else { return nil }
            let reason: String
            switch row.id {
            case "nvme":
                reason =
                    facts.diagnostics?.nvme?.danger == true
                    ? L("Disk, kritik bir sağlık uyarısı bildirdi.")
                    : L("Kullanılan SSD dayanıklılığı %{0}.", facts.diagnostics?.nvme?.used ?? 0)
            case "stability": reason = L("Yükte işlemci hız kaybı %{0}.", facts.load?.drop ?? 0)
            default:
                if let group = Inspection(rawValue: row.id), let observations = facts.physical {
                    let failed = PhysicalStep.allCases.filter { $0.group == group && observations[$0.id] == false }
                    reason = L("{0} için sorun bildirildi.", failed.map(\.name).joined(separator: ", "))
                } else {
                    reason = row.detail
                }
            }
            let name =
                ["capacity": L("Pil sağlığı"), "panics": L("Sistem çökmeleri"), "nvme": L("SSD sağlığı")][row.id]
                ?? row.name
            return Loss(id: row.id, name: name, reason: reason, points: row.weight - points)
        }
        let raw = 100 - losses.reduce(0) { $0 + $1.points }
        var ceiling = 100
        var cause = ""
        func limit(_ id: String, _ reason: String) {
            if let points = limits[id], points < ceiling {
                ceiling = points
                cause = reason
            }
        }
        if facts.smart == .failing || facts.diagnostics?.nvme?.danger == true {
            limit("smart", L("Disk arıza uyarısı"))
        }
        if facts.condition == .service || (facts.capacity ?? 100) < Assessment.batteryThreshold {
            limit("capacity", facts.condition == .service ? L("Pil servis uyarısı") : L("Pil kapasitesi %80’in altında"))
        }
        if rows.contains(where: { $0.id == "chassis" && $0.state == .warning }) {
            limit("chassis", L("Kasa veya menteşe sorunu"))
        }
        if rows.contains(where: { $0.id == "display" && $0.state == .warning }) {
            limit("display", L("Ekran sorunu"))
        }
        if raw > ceiling {
            losses.append(
                Loss(
                    id: "limit", name: L("Puan sınırı"),
                    reason: L("{0}. {1} puanlık sonuç {2} puanla sınırlandı.", cause, raw, ceiling),
                    points: raw - ceiling))
        }
        return Result(score: min(raw, ceiling), losses: losses)
    }
}

extension Report {
    var displayScore: String {
        guard let score else { return "–" }
        return version == Assessment.version && coverage < 100 ? "≤\(score)" : String(score)
    }

    var deductions: [ScoreV2.Loss] {
        guard version == Assessment.version, score != nil else { return [] }
        return ScoreV2.result(facts, health + manual).losses
    }

    var pendingChecks: [String] {
        var list = [String]()
        if facts.load == nil { list.append(L("Tam veya Derin tarama (30)")) }
        if facts.diagnostics?.nvme?.used == nil && facts.diagnostics?.nvme?.danger != true {
            list.append(L("SSD aşınması için NVMe verisi (5)"))
        }
        if facts.recentPanics == nil { list.append(L("Panik kayıtları (2)")) }
        return list + manual.filter { $0.points == nil }.map { "\($0.name) (\($0.weight))" }
    }
}
