import Foundation

enum History {
    private static func unique(_ records: [InspectionRecord]) -> [InspectionRecord] {
        var codes = Set<String>()
        return records.filter {
            guard let code = $0.receipt?.code else { return false }
            return codes.insert(code).inserted
        }.sorted { $0.date < $1.date }
    }
    #if canImport(CryptoKit) || canImport(Crypto)
        static func timeline(_ records: [InspectionRecord], serial: String) -> [InspectionRecord] {
            unique(records).filter { $0.receipt?.matchesSerial(serial) == true }
        }
    #endif
    static func changes(from a: Facts, to b: Facts) -> [String] {
        var notes = [String]()
        if let before = a.cycles, let after = b.cycles, after < before {
            notes.append(L("Döngü sayısı azalmış. Pil servis kaydını isteyin."))
        }
        if let before = a.capacity, let after = b.capacity, after - before >= 10 {
            notes.append(L("Pil kapasitesi en az 10 puan yükselmiş. Ölçüm kaynağını karşılaştırın."))
        }
        if let before = a.diagnostics?.nvme?.writtenGB, let after = b.diagnostics?.nvme?.writtenGB, after < before
        {
            notes.append(L("SSD yazım sayacı gerilemiş. Depolama geçmişini sorun."))
        }
        if let before = a.diskBytes, let after = b.diskBytes, after != before {
            notes.append(L("Disk boyutu farklı."))
        }
        if a.modelID != b.modelID { notes.append(L("Model numarası uyuşmuyor.")) }
        if a.load?.mode != b.load?.mode {
            notes.append(L("Test türleri farklı. Puanlar doğrudan karşılaştırılamaz."))
        }
        return notes
    }
    // Matched snapshots, not a population of unique computers.
    static func comparison(_ current: InspectionRecord, others: [InspectionRecord]) -> [String] {
        let f = current.facts
        guard let run = f.load, run.fault == nil, current.receipt != nil, f.chip != nil, f.memory != nil,
            f.modelID != nil
        else { return [] }
        let group = unique(others).filter {
            $0.receipt?.code != current.receipt?.code && $0.facts.modelID == f.modelID && $0.facts.chip == f.chip
                && $0.facts.memory == f.memory && $0.facts.load?.mode == run.mode && $0.facts.load?.fault == nil
        }
        return speeds(run, group)
    }

    // Only locally measured or signed samples are passed in. A resave of the same scan isn't a new benchmark.
    static func localComparison(_ current: Report, others: [InspectionRecord]) -> [String] {
        let f = current.facts
        guard let run = f.load, run.fault == nil, f.modelID != nil, f.chip != nil, f.memory != nil else {
            return []
        }
        var times: Set<Int64> = [Int64(current.createdAt.timeIntervalSince1970)]
        let group = others.filter {
            $0.facts.modelID == f.modelID && $0.facts.chip == f.chip && $0.facts.memory == f.memory
                && $0.facts.load?.mode == run.mode && $0.facts.load?.fault == nil
                && $0.report.version == current.version
                && times.insert(Int64($0.date.timeIntervalSince1970)).inserted
        }
        return speeds(run, group)
    }

    private static func speeds(_ run: LoadResult, _ group: [InspectionRecord]) -> [String] {
        return [("CPU", \LoadResult.cpuRate), ("GPU", \LoadResult.gpuRate)].compactMap { name, path in
            guard let value = run[keyPath: path] else { return nil }
            let sample = group.compactMap { $0.facts.load?[keyPath: path] }.sorted()
            guard sample.count >= 3 else { return nil }
            let median = (sample[(sample.count - 1) / 2] + sample[sample.count / 2]) / 2
            guard median > 0 else { return nil }
            return L("{0} · {1} benzer yerel raporun ortanca hızının %{2}’i.", name, sample.count, 100*value/median)
        }
    }
}
