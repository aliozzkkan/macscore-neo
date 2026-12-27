import Foundation

func errorLine(_ text: String) {
    FileHandle.standardError.write(Data((text + "\n").utf8))
}

let help = """
    MacScore \(Assessment.version) · MacBook satın alma kontrolü
    Kullanım: macscore [--interactive] [--json | --html] [--no-color] [--demo]

      --interactive, -i   Fiziksel kontrolleri sor (e / h / Enter ile atla)
      --json              JSON raporunu standart çıktıya yaz
      --html              Çevrimdışı HTML raporunu standart çıktıya yaz
      --demo              Örnek verilerle çalış, cihazı tarama
      --mode MOD          quick, full (3 dk) veya deep (15 dk). Durdurmak için Ctrl+C
      --disk-test         Uzun testte dahili birimde 32 MiB geçici dosya yaz ve oku
      --smart             Ek kontroller ve kuruluysa smartctl ile NVMe sayaçlarını oku
      --no-color          Terminal renklerini kapat
      --sale DOSYA         Satış taramasıyla imzalı dosya oluşturur. Seri numarasının özetini içerir.
      --verify DOSYA       İmzalı dosyayı açar. İsteğe bağlı --code KOD ve --this-mac
      --version           Sürümü göster
      --help, -h          Bu yardımı göster

    Örnek: macscore -i --html > macbook.html
    """

var options = Array(CommandLine.arguments.dropFirst())
func usage() -> Never {
    errorLine("Geçersiz seçenek. Bir çıktı biçimi seçin.\n" + help)
    exit(64)
}
func option(_ name: String) -> String? {
    guard let index = options.firstIndex(of: name) else { return nil }
    guard index + 1 < options.count, !options[index + 1].hasPrefix("-"), !options[index + 1].isEmpty else {
        usage()
    }
    let value = options[index + 1]
    options.removeSubrange(index...index + 1)
    return value
}
if options.contains("--help") || options.contains("-h") {
    print(help)
    exit(0)
}
if options.contains("--version") {
    print(Assessment.version)
    exit(0)
}
let salePath = option("--sale")
let verifyPath = option("--verify")
let expected = option("--code")
let requestedMode = option("--mode")
guard let mode = Mode(rawValue: requestedMode ?? "quick") else { usage() }
let args = Set(options)
guard !(requestedMode != nil && verifyPath != nil), !(mode != .quick && args.contains("--demo")),
    !(mode == .quick && args.contains("--disk-test"))
else { usage() }
let supported: Set<String> = [
    "--interactive", "-i", "--json", "--html", "--no-color", "--demo", "--smart", "--disk-test",
]
if let verifyPath {
    guard salePath == nil, args.isSubset(of: ["--this-mac", "--no-color"]) else { usage() }
    do {
        let file = try FileHandle(forReadingFrom: URL(fileURLWithPath: verifyPath))
        defer { try? file.close() }
        let bytes = try file.read(upToCount: 32769) ?? Data()
        let record = try SaleFile.open(bytes)
        guard let receipt = record.receipt else { throw SaleFile.Failure.invalid }
        if let expected, !receipt.matchesCode(expected) { throw SaleFile.Failure.code }
        if args.contains("--this-mac") {
            #if os(macOS) && canImport(CryptoKit)
                let info = Scanner.execute("/usr/sbin/system_profiler", ["-json", "SPHardwareDataType"], 10)
                guard let serial = Parse.serial(info), receipt.matchesSerial(serial) else {
                    errorLine("Bu Mac ile seri numarası eşleşmesi doğrulanamadı.")
                    exit(65)
                }
            #else
                throw SaleFile.Failure.unsupported
            #endif
        }
        print("Satıcı imzası tutarlı · \(receipt.code)")
        print(expected == nil ? "İlan kodu karşılaştırılmadı." : "İlan kodu eşleşti.")
        print(
            args.contains("--this-mac") ? "Bu Mac’in seri numarası eşleşti." : "Cihaz eşleşmesi kontrol edilmedi.")
        print("Ölçümler, yerel saat ve satıcı kimliği bağımsız olarak doğrulanmadı.")
        if let notice = SaleReceipt.ageNotice(record.date) { print(notice) }
        print(record.report.terminal(color: false))
        exit(0)
    } catch {
        errorLine(error.localizedDescription)
        exit(65)
    }
}
guard expected == nil, args.isSubset(of: supported),
    [args.contains("--json"), args.contains("--html"), salePath != nil].filter({ $0 }).count <= 1,
    !(salePath != nil && args.contains("--demo"))
else { usage() }
var saleSerial: String?
let demo = args.contains("--demo")
let interactive = args.contains("-i") || args.contains("--interactive")
let now = Date()
var facts: Facts
if demo {
    facts = Facts(
        modelID: "Mac14,5", model: Catalog.model("Mac14,5"), chip: "Apple M2 Pro",
        memory: "16 GB", os: "15.5", capacity: 89, capacitySource: .macOS,
        cycles: 423, condition: .normal, diskBytes: 500_277_790_720,
        solidState: true, smart: .verified, recentPanics: 0, sip: .yes,
        mdm: .no, ade: .no, lock: .no)
} else {
    #if os(macOS)
        if isatty(STDERR_FILENO) != 0 { errorLine("MacScore · Yerel kontroller yapılıyor…") }
        if salePath != nil {
            facts = Scanner(extended: args.contains("--smart")).collect(now: now) { saleSerial = $0 }
        } else {
            facts = Scanner(extended: args.contains("--smart")).collect(now: now)
        }
    #else
        errorLine("Gerçek tarama macOS gerektirir. Örnek için macscore --demo çalıştırın.")
        exit(69)
    #endif
}

if mode != .quick {
    if let reason = Benchmark.preflight(facts, mode: mode, disk: args.contains("--disk-test")) {
        errorLine(reason)
        exit(65)
    }
    errorLine("Yalnızca sağlam, iyi havalandırılan bir Mac’te çalıştırın. Pilde şişme varsa kullanmayın.")
    facts.load = Benchmark.run(
        mode, disk: args.contains("--disk-test"),
        progress: { status in
            let elapsed = status.elapsed
            if elapsed % 15 == 0 {
                errorLine("Yük testi · \(elapsed) / \(mode.duration) sn · Ctrl+C ile durdurun")
            }
        })
    if let reason = facts.load?.stopReason { errorLine("Yük testi tamamlanmadı. " + reason) }
}

var answers: [Inspection: Bool] = [:]
if interactive {
    if demo { errorLine("Örnek mod. Gerçek cihaz taranmadı.") }
    errorLine("Evet [e] · Sorun var [h] · Denemedim [Enter]. Şişme belirtisi varsa kullanımı durdurun.")
    for item in Inspection.allCases {
        errorLine(item.prompt)
        while let answer = readLine() {
            let value = answer.trimmingCharacters(in: .whitespaces).lowercased()
            if ["evet", "e"].contains(value) {
                answers[item] = true
            } else if ["hayır", "hayir", "h"].contains(value) {
                answers[item] = false
            } else if !value.isEmpty {
                errorLine("e, h veya Enter ile cevaplayın.")
                continue
            }
            break
        }
    }
}

let report = Assessment.build(facts, answers: answers, demo: demo, now: now)
if let salePath {
    #if canImport(CryptoKit) || canImport(Crypto)
        do {
            let data = try SaleFile.create(report, serial: saleSerial ?? "")
            try data.write(to: URL(fileURLWithPath: salePath), options: .withoutOverwriting)
            print("İmzalı rapor kaydedildi. İlan metnine bu kodu ayrıca ekleyin.\n\(SaleFile.code(data))")
            print("Yerel imza ölçümleri veya satıcı kimliğini bağımsız doğrulamaz.")
        } catch {
            errorLine(error.localizedDescription)
            exit(65)
        }
    #else
        errorLine(SaleFile.Failure.unsupported.localizedDescription)
        exit(69)
    #endif
} else if args.contains("--json") {
    print(try report.json())
} else if args.contains("--html") {
    print(report.html())
} else {
    let color =
        isatty(STDOUT_FILENO) != 0 && !args.contains("--no-color")
        && ProcessInfo.processInfo.environment["NO_COLOR"] == nil
    print(report.terminal(color: color))
}
