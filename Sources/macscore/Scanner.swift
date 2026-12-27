import Foundation

struct Scanner {
    typealias Run = (String, [String], TimeInterval) -> Data?
    var run: Run = Scanner.execute
    var extended = false
    var panicDirectory = URL(fileURLWithPath: "/Library/Logs/DiagnosticReports")

    static func execute(_ path: String, _ args: [String], _ timeout: TimeInterval) -> Data? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: path)
        task.arguments = args
        task.environment = ["LC_ALL": "C", "LANG": "C", "PATH": "/usr/bin:/usr/sbin:/bin:/sbin"]
        task.standardInput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        let pipe = Pipe()
        task.standardOutput = pipe
        do { try task.run() } catch { return nil }

        let timer = DispatchWorkItem {
            if task.isRunning { kill(task.processIdentifier, SIGKILL) }
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: timer)
        defer { timer.cancel() }
        // Drain before waiting. system_profiler output can exceed the pipe buffer.
        let bytes = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        guard task.terminationReason == .exit,
            task.terminationStatus == 0 || (path.hasSuffix("/smartctl") && task.terminationStatus & 3 == 0)
        else { return nil }
        return bytes
    }

    func collect(now: Date, onSerial: ((String?) -> Void)? = nil) -> Facts {
        let profile = run(
            "/usr/sbin/system_profiler",
            ["-json", "-timeout", "8", "SPHardwareDataType", "SPPowerDataType"], 11)
        onSerial?(Parse.serial(profile))
        let registry = run("/usr/sbin/ioreg", ["-arc", "AppleSmartBattery"], 2)
        var f = Parse.hardware(profile, registry: registry)
        func string(_ path: String, _ args: [String]) -> String {
            run(path, args, 3).flatMap { String(data: $0, encoding: .utf8) } ?? ""
        }
        f.os = Parse.text(string("/usr/bin/sw_vers", ["-productVersion"]))
        if f.modelID == nil {
            f.modelID = Parse.text(string("/usr/sbin/sysctl", ["-n", "hw.model"]))
            f.model = f.modelID.flatMap(Catalog.model) ?? f.model
        }
        if f.chip == nil { f.chip = Parse.text(string("/usr/sbin/sysctl", ["-n", "machdep.cpu.brand_string"])) }
        if f.memory == nil, let value = Parse.text(string("/usr/sbin/sysctl", ["-n", "hw.memsize"])),
            let bytes = UInt64(value), bytes > 0
        {
            f.memory = "\(bytes / 1_073_741_824) GB"
        }
        if extended {
            if let model = f.modelID, let other = Parse.text(string("/usr/sbin/sysctl", ["-n", "hw.model"])) {
                f.diagnostics?.modelMismatch = model != other
            }
            if let ram = f.memory, ram.hasSuffix(" GB"), let gb = UInt64(ram.dropLast(3)),
                let bytes = UInt64(
                    string("/usr/sbin/sysctl", ["-n", "hw.memsize"]).trimmingCharacters(
                        in: .whitespacesAndNewlines))
            {
                f.diagnostics?.memoryMismatch = gb != bytes / 1_073_741_824
            }
        }
        let diskutil = "/usr/sbin/diskutil"
        if let id = Parse.diskID(run(diskutil, ["list", "-plist", "internal", "physical"], 3)) {
            Parse.disk(run(diskutil, ["info", "-plist", id], 3), id: id, into: &f)
            if extended, f.diskBytes != nil {
                let paths = ["/opt/homebrew/sbin", "/usr/local/sbin", "/opt/homebrew/bin", "/usr/local/bin"]
                let exe = paths.map { $0 + "/smartctl" }.first { FileManager.default.isExecutableFile(atPath: $0) }
                f.diagnostics?.nvme = Parse.nvme(exe.flatMap { run($0, ["-a", "-j", "/dev/" + id], 6) })
            }
        }
        let status = string("/usr/bin/profiles", ["status", "-type", "enrollment"])
        f.mdm = Parse.enrollment(status, label: "mdm enrollment")
        f.ade = Parse.enrollment(status, label: "enrolled via dep")
        f.sip = Parse.sip(string("/usr/bin/csrutil", ["status"]))
        f.recentPanics = Parse.panicCount(in: panicDirectory, now: now)
        return f
    }
}
