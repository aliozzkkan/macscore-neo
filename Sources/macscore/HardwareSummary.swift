import Foundation

extension Facts {
    var hardwareSummary: String {
        let disk = diskBytes.map { bytes in
            let type = solidState.map { $0 ? " SSD" : " HDD" } ?? ""
            return "\(Int((Double(bytes) / 1e9).rounded())) GB" + type
        }
        return [model ?? modelID ?? "Mac", chip, memory.map { $0 + " RAM" }, disk]
            .compactMap { $0 }.joined(separator: " · ")
    }
}

extension Report {
    var hardwarePriorities: [Check] {
        let transfer = Set(security.map(\.id))
        return priorities.filter { !transfer.contains($0.id) }
    }
}
