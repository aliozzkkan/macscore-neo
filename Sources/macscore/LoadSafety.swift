import Foundation

#if os(macOS)
    import Darwin
#endif

extension Benchmark {
    // Product limits, not temperature or battery specifications supplied by Apple.
    static let minimumBattery = 20

    static func preflight(_ facts: Facts, mode: Mode, disk: Bool) -> String? {
        guard mode != .quick else { return nil }
        if facts.smart == .failing || facts.diagnostics?.nvme?.danger == true {
            return L("Disk arıza uyarısı var. Yük testi yapılmadı. Önce verilerinizi yedekleyin.")
        }
        if facts.condition == .service {
            return L("macOS pil için servis öneriyor. Önlem olarak yük testi yapılmadı. Hızlı taramayı kullanın.")
        }
        if facts.condition == .unknown {
            return L("Pil sağlığı doğrulanamadı. Yük testi yapılmadı. Hızlı taramayı kullanın.")
        }
        if disk && facts.smart != .verified {
            return L("Disk sağlığı doğrulanamadı. Geçici disk yazma seçeneğini kapatıp tekrar deneyin.")
        }
        return nil
    }

    static func powerReading(_ output: String) -> (Int, Bool)? {
        let lines = output.split(whereSeparator: \.isNewline)
        guard let source = lines.first,
            source.contains("'Battery Power'") || source.contains("'AC Power'"),
            let line = lines.first(where: { $0.contains("InternalBattery") }),
            !line.contains("present: false"),
            let range = line.range(of: #"\b\d+%"#, options: .regularExpression),
            let value = Int(line[range].dropLast()), (0...100).contains(value)
        else { return nil }
        return (value, source.contains("'Battery Power'") || line.contains("discharging"))
    }

    struct Status {
        let elapsed: Int
        let warm: Bool
        let percent: Int
        let discharging: Bool
    }

    struct Monitor {
        private var lastRead: Double = -.infinity
        private var initial: Int?
        private(set) var power: (Int, Bool)?
        private(set) var thermal: Int?
        private(set) var warm = false

        mutating func check(
            elapsed: Double, level: Int?, charge: () -> (Int, Bool)?
        ) -> String? {
            guard let level, (0...3).contains(level) else { return "monitor" }
            thermal = max(thermal ?? 0, level)
            if level >= 2 { return "thermal" }
            warm = level == 1
            if elapsed - lastRead >= 2 {
                guard let reading = charge(), (0...100).contains(reading.0) else { return "monitor" }
                if power == nil { initial = reading.0 }
                if !reading.1 { initial = nil }
                power = reading
                lastRead = elapsed
                if reading.1 && reading.0 <= minimumBattery { return "battery" }
            }
            return nil
        }

        var drain: Int? {
            guard let initial, let power, power.1, initial >= power.0 else { return nil }
            return initial - power.0
        }
    }
}

#if os(macOS)
    /// Both desktop apps and the CLI use this same per-user lock. Closing it releases
    /// the lock even on abnormal exit. Don't unlink a file another process may have open.
    final class LoadSession {
        private let file: Int32
        private let pressure: DispatchSourceMemoryPressure
        private let signal = DispatchSemaphore(value: 0)

        init?() {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(
                "com.aliozzkkan.macscore.load.lock")
            let fd = open(url.path, O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK, 0o600)
            guard fd >= 0 else { return nil }
            var info = stat()
            guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_uid == geteuid(),
                flock(fd, LOCK_EX | LOCK_NB) == 0
            else {
                close(fd)
                return nil
            }
            file = fd
            pressure = DispatchSource.makeMemoryPressureSource(
                eventMask: [.warning, .critical], queue: .global(qos: .userInitiated))
            pressure.setEventHandler { [signal] in signal.signal() }
            pressure.activate()
        }

        var memoryWarning: Bool { signal.wait(timeout: .now()) == .success }

        deinit {
            pressure.cancel()
            close(file)
        }
    }
#endif
