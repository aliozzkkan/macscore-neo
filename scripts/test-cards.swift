import Foundation
import PDFKit
import SwiftUI

@main struct BoardCheck {
    @MainActor static func main() throws {
        let appName = "MacScore Neo"
        precondition(Art.name == appName)
        precondition(DesktopArchive().folder.path.hasSuffix("/\(appName)/History"))
        precondition(ResultLayout.list.columns(for: 774) == 1)
        precondition(ResultLayout.widgets.columns(for: 1144) == 3)
        precondition(ResultLayout.thumbnails.columns(for: 774) == 3)
        precondition(ResultLayout.thumbnails.columns(for: 1144) == 6)
        let missing = BoardItem.items(Assessment.build(Facts()))
        precondition(missing.count == 6 && missing.allSatisfy { $0.state == .unknown })
        let report = Assessment.build(
            Facts(
                modelID: "test", model: "MacBook Pro 16″ · 2023", chip: "Intel Core i9",
                memory: "64 GB", capacity: 92, cycles: 400, condition: .normal, diskBytes: 512_000_000_000,
                smart: .failing, recentPanics: 1, lock: .yes))
        let cards = BoardItem.items(report)
        precondition(cards[0].title == "MacBook Pro 16″" && cards[0].state == .warning)
        precondition(cards[1].checks.contains("capacity") && !cards[1].checks.contains("smart"))
        precondition(cards[2].state == .critical && cards[2].checks.contains("smart"))
        precondition(cards[3].checks.contains("cpu") && cards[4].checks.contains("ram"))
        precondition(cards[5].state == .critical && cards[5].section == .transfer)
        let quick = BoardItem.items(
            Assessment.build(
                Facts(
                    chip: "M4", memory: "16 GB", capacity: 95, condition: .normal, diskBytes: 250, smart: .verified
                )))
        precondition(quick[3].state == .skipped && quick[4].state == .skipped)
        precondition(quick[1].state == .pass && quick[2].state == .pass)
        for left in [true, false] {
            let tone = ChannelTest.tone(left: left)!
            let channels = tone.floatChannelData!
            let active = UnsafeBufferPointer(start: channels[left ? 0 : 1], count: Int(tone.frameLength))
            let muted = UnsafeBufferPointer(start: channels[left ? 1 : 0], count: Int(tone.frameLength))
            precondition(active.contains { abs($0) > 0.05 } && active.allSatisfy { abs($0) <= 0.081 })
            precondition(muted.allSatisfy { $0 == 0 })
        }
        precondition(!LoadRequest(mode: .quick, disk: true).disk)
        let request = LoadRequest(mode: .deep, disk: true)
        precondition(request.mode.duration == 900 && request.disk)
        precondition(!LoadRequest(mode: .full, disk: false).disk)
        var launches = 0
        func openTests(_ entry: PhysicalTestEntry, _ answers: [String: Bool] = [:]) -> PhysicalStep? {
            entry.open(answers: answers) { launches += 1 }
        }
        precondition(openTests(Art.sidebarTests) == nil)
        precondition(openTests(Art.sidebarTests, ["display": true]) == nil)
        precondition(launches == 0)
        precondition(openTests(.start) == .display && launches == 1)
        precondition(openTests(.start, ["display": false]) == .keyboard)
        let completed = Dictionary(uniqueKeysWithValues: PhysicalStep.allCases.map { ($0.id, true) })
        precondition(openTests(.start, completed) == nil && launches == 1)

        var item: PhysicalStep? = .mic
        var didWrite = false
        let view = PhysicalTests(
            current: Binding(get: { item }, set: { item = $0 }), answers: ["mic": false],
            record: { _, _ in didWrite = true }, colors: {}, touchID: {}, touch: "", done: {}, hasReport: true)
        view.next(.mic)
        precondition(!didWrite && item == .left)
        var sample = report.facts
        sample.model = "MacBook Pro 16″ · Örnek"
        sample.physical = Dictionary(uniqueKeysWithValues: PhysicalStep.allCases.map { ($0.id, $0 != .mic) })
        sample.load = LoadResult(
            mode: .full, seconds: 180, rounds: 123, cpuRate: 345, gpuRate: 123, memoryMiB: 128, thermal: 0)
        let data = try ReportPDF.data(Assessment.build(sample, demo: true))
        let pdf = PDFDocument(data: data)!
        let content = pdf.string ?? ""
        precondition(pdf.pageCount >= 2 && content.contains("Mikrofon") && content.contains("Ödeme öncesi"))
        precondition(content.contains("Disk SMART") && content.contains("MacBook Pro"))
        precondition(content.contains("Puan sınırı") && content.contains("39 puan"))
        let breakdown = Assessment.build(Facts(capacity: 93, condition: .normal, smart: .verified))
        precondition(breakdown.displayScore == "≤95" && breakdown.deductions.first?.points == 5)
        precondition(breakdown.html().contains("Pil sağlığı −5"))
        if let path = ProcessInfo.processInfo.environment["MACSCORE_PDF_PREVIEW"] {
            for i in 0..<pdf.pageCount {
                let preview = pdf.page(at: i)!.thumbnail(of: NSSize(width: 595, height: 842), for: .mediaBox)
                let bitmap = NSBitmapImageRep(data: preview.tiffRepresentation!)!
                try bitmap.representation(using: .png, properties: [:])?.write(
                    to: URL(fileURLWithPath: path + "-\(i).png"))
            }
        }
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: temp) }
        let store = DesktopArchive(folder: temp)
        let first = try store.add(Data(Assessment.build(sample).json().utf8), local: true)
        let second = try store.add(Data(Assessment.build(Facts()).json().utf8), local: false)
        let history = try store.load()
        precondition(history.entries.count == 2 && history.skipped == 0)
        try store.remove(first)
        let remaining = try store.load()
        precondition(remaining.entries.map(\.id) == [second.id])
        try Data("bad".utf8).write(to: temp.appendingPathComponent("broken.json"))
        let bad = try store.load()
        precondition(bad.skipped == 1 && bad.entries.count == 1)
        print("6 kart, eksik ölçüm, uyarı ve ayrıntı eşleşmeleri geçti.")
    }
}
