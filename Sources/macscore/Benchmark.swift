import Foundation

#if os(macOS)
    import Metal
    import Darwin
#endif

enum Benchmark {
    static func clock() -> Double { ProcessInfo.processInfo.systemUptime }
    @inline(never) static func cpu(_ seed: UInt32) -> UInt32 {
        var x = seed
        for _ in 0..<1_000_000 { x = (x &* 33) ^ (x >> 3) }
        return x
    }
    // Check between 4 MiB blocks instead of waiting for a whole 512 MiB sweep.
    private static let blockWords = 1_048_576
    @discardableResult
    @inline(never) static func fill(
        _ words: inout [UInt32], _ seed: UInt32, stop: () -> Bool = { false }
    ) -> Bool {
        for first in stride(from: 0, to: words.count, by: blockWords) {
            if stop() { return false }
            for i in first..<min(words.count, first + blockWords) { words[i] = UInt32(i) ^ seed }
        }
        return true
    }
    @inline(never) static func verify(
        _ words: [UInt32], _ seed: UInt32, stop: () -> Bool = { false }
    ) -> Bool {
        for first in stride(from: 0, to: words.count, by: blockWords) {
            if stop() { return false }
            for i in first..<min(words.count, first + blockWords) {
                if words[i] != UInt32(i) ^ seed { return false }
            }
        }
        return true
    }
    static func rate(_ units: Double, _ seconds: Double) -> Int {
        max(1, Int(min(1e9, units / max(0.000001, seconds))))
    }
    static func workingSet(_ mode: Mode, bytes: UInt64) -> Int {
        let mib = Int(bytes / 1_048_576)
        return mode == .deep ? min(512, max(32, mib / 32)) : min(128, max(32, mib / 64))
    }

    // Keep the original serial sample for comparisons. Each worker owns one distinct slot.
    private static func parallelCheck(_ workers: Int, seed: UInt32, expected: UInt32) -> Bool {
        var values = [UInt32](repeating: 0, count: workers)
        values.withUnsafeMutableBufferPointer { outputs in
            let slots = outputs.baseAddress!
            DispatchQueue.concurrentPerform(iterations: workers) { i in slots[i] = cpu(seed) }
        }
        return values.allSatisfy { $0 == expected }
    }

    static func run(
        _ mode: Mode, disk: Bool = false, cancelled: () -> Bool = { false },
        progress: (Status) -> Void = { _ in }, thermal: () -> Int? = heat,
        charge: () -> (Int, Bool)? = battery, duration: Int? = nil
    ) -> LoadResult? {
        guard mode != .quick else { return nil }
        var r = LoadResult(mode: mode)
        #if os(macOS)
            guard let session = LoadSession() else {
                r.fault = "busy"
                return r
            }
            defer { withExtendedLifetime(session) {} }
        #endif
        let limit = duration ?? mode.duration
        let start = clock()
        var monitor = Monitor()
        var lastReport = -1
        func unsafeToContinue() -> Bool {
            if cancelled() {
                r.fault = "cancelled"
                return true
            }
            #if os(macOS)
                if session.memoryWarning {
                    r.fault = "pressure"
                    return true
                }
            #endif
            let elapsed = clock() - start
            r.seconds = Int(elapsed)
            r.fault = monitor.check(elapsed: elapsed, level: thermal(), charge: charge)
            r.thermal = monitor.thermal
            guard r.fault == nil else { return true }
            // Reading the power source may have blocked while the user cancelled.
            if cancelled() {
                r.fault = "cancelled"
                return true
            }
            if r.seconds != lastReport, let power = monitor.power {
                lastReport = r.seconds
                progress(Status(elapsed: r.seconds, warm: monitor.warm, percent: power.0, discharging: power.1))
            }
            return false
        }
        guard !unsafeToContinue() else { return r }
        if disk {
            r.diskRequested = true
            var sample = LoadResult(mode: mode)
            diskTest(&sample, stop: unsafeToContinue)
            if let fault = sample.fault { r.fault = fault }
            r.writeMBps = sample.writeMBps
            r.readMBps = sample.readMBps
        }
        guard r.fault == nil, !unsafeToContinue() else { return r }
        let gpu = GPUProbe()
        guard !unsafeToContinue() else { return r }
        let size = workingSet(mode, bytes: ProcessInfo.processInfo.physicalMemory)
        let workers = min(mode == .deep ? 8 : 4, max(1, ProcessInfo.processInfo.activeProcessorCount))
        var parallelTime = 0.0
        var ram = [UInt32](repeating: 0, count: size * 262144)
        var early = 0.0
        var late = 0.0
        var earlyN = 0
        var lateN = 0
        var cpuTime = 0.0
        var gpuTime = 0.0
        let vectors: [(UInt32, UInt32)] = [(123, 3_180_753_854), (.max, 2_157_718_204), (42, 868_154_785)]
        while !unsafeToContinue() && r.seconds < limit {
            if monitor.warm {
                // Add idle time for a slightly elevated thermal state. Never
                // include this interval in a measured CPU or GPU time.
                Thread.sleep(forTimeInterval: 0.2)
                if unsafeToContinue() || r.seconds >= limit { break }
            }
            let vector = vectors[r.rounds % vectors.count]
            let before = clock()
            guard cpu(vector.0) == vector.1 else {
                r.fault = "cpu"
                break
            }
            let span = clock() - before
            cpuTime += span
            if r.seconds < limit / 4 {
                early += span
                earlyN += 1
            }
            if r.seconds >= 3 * limit / 4 {
                late += span
                lateN += 1
            }
            if unsafeToContinue() { break }
            let parallelStart = clock()
            guard parallelCheck(workers, seed: vector.0, expected: vector.1) else {
                r.fault = "cpu"
                break
            }
            parallelTime += clock() - parallelStart
            let seed = UInt32(truncatingIfNeeded: r.rounds) &* 2_654_435_761
            guard fill(&ram, seed, stop: unsafeToContinue) else { break }
            guard verify(ram, seed, stop: unsafeToContinue) else {
                if r.fault == nil { r.fault = "ram" }
                break
            }
            r.memoryMiB = size
            if let gpu {
                if unsafeToContinue() { break }
                let t = clock()
                let result = gpu.step(seed)
                guard result == true else {
                    r.fault = result == nil ? "timeout" : "gpu"
                    break
                }
                gpuTime += clock() - t
            }
            r.rounds += 1
        }
        if r.fault == nil && r.rounds == 0 { r.fault = "timeout" }
        if r.rounds > 0 {
            r.cpuRate = rate(Double(r.rounds), cpuTime)
            r.workers = workers
            r.parallelRate = rate(Double(workers * r.rounds), parallelTime)
            if gpuTime > 0 { r.gpuRate = rate(Double(r.rounds) * 262.144, gpuTime) }
        }
        if earlyN > 0 && lateN > 0 && late > 0 {
            r.drop = Int(max(0, 100 * (1 - early * Double(lateN) / (late * Double(earlyN)))).rounded())
        }
        r.drain = monitor.drain
        return r
    }

    static func heat() -> Int? {
        #if os(macOS)
            return ProcessInfo.processInfo.thermalState.rawValue
        #else
            return nil
        #endif
    }

    static func battery() -> (Int, Bool)? {
        #if os(macOS)
            guard let raw = Scanner.execute("/usr/bin/pmset", ["-g", "batt"], 2),
                let line = String(data: raw, encoding: .utf8)
            else { return nil }
            return powerReading(line)
        #else
            return nil
        #endif
    }

    static func diskTest(_ r: inout LoadResult, stop: () -> Bool) {
        #if os(macOS)
            let dir = FileManager.default.temporaryDirectory.resolvingSymlinksInPath()
            guard
                let info = try? dir.resourceValues(forKeys: [.volumeIsInternalKey, .volumeAvailableCapacityKey]),
                info.volumeIsInternal == true, (info.volumeAvailableCapacity ?? 0) > 1_073_741_824
            else { return }
            let url = dir.appendingPathComponent(UUID().uuidString)
            let fd = open(url.path, O_RDWR | O_CREAT | O_EXCL | O_NOFOLLOW, 0o600)
            guard fd >= 0 else { return }
            defer { close(fd) }
            guard unlink(url.path) == 0, fcntl(fd, F_NOCACHE, 1) == 0 else { return }
            let file = FileHandle(fileDescriptor: fd, closeOnDealloc: false)
            var chunk = Data(count: 1_048_576)
            chunk.withUnsafeMutableBytes { (buf: UnsafeMutableRawBufferPointer) in
                arc4random_buf(buf.baseAddress!, buf.count)
            }
            do {
                let t = clock()
                for _ in 0..<32 {
                    if stop() { return }
                    try file.write(contentsOf: chunk)
                }
                if stop() { return }
                try file.synchronize()
                let mid = clock()
                try file.seek(toOffset: 0)
                var readTime = 0.0
                for _ in 0..<32 {
                    if stop() { return }
                    let before = clock()
                    var data = Data()
                    while data.count < chunk.count {
                        guard let part = try file.read(upToCount: chunk.count - data.count), !part.isEmpty else {
                            r.fault = "disk"
                            return
                        }
                        data.append(part)
                    }
                    readTime += clock() - before
                    guard data == chunk else {
                        r.fault = "disk"
                        return
                    }
                }
                r.writeMBps = rate(33.554432, mid - t)
                r.readMBps = rate(33.554432, readTime)
            } catch { return }  // Unavailable space/permissions do not diagnose hardware failure.
        #endif
    }
}

#if os(macOS)
    private final class GPUProbe {
        let pipeline: MTLComputePipelineState
        let queue: MTLCommandQueue
        let output: MTLBuffer
        init?() {
            let source = """
                #include <metal_stdlib>
                using namespace metal;
                kernel void check(device uint *out [[buffer(0)]],constant uint &seed [[buffer(1)]],uint i [[thread_position_in_grid]]) {
                  uint x=i^seed;
                  for (uint j=0;j<256;j++) x=(x*33u)^(x>>3u);
                  out[i]=x;
                }
                """
            guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
                let library = try? device.makeLibrary(source: source, options: nil),
                let fn = library.makeFunction(name: "check"),
                let pipeline = try? device.makeComputePipelineState(function: fn),
                let buffer = device.makeBuffer(length: 1_048_576, options: .storageModeShared)
            else { return nil }
            self.pipeline = pipeline
            self.queue = queue
            output = buffer
        }
        func step(_ seed: UInt32) -> Bool? {
            autoreleasepool {
                guard let buffer = queue.makeCommandBuffer(), let encoder = buffer.makeComputeCommandEncoder()
                else { return false }
                encoder.setComputePipelineState(pipeline)
                encoder.setBuffer(output, offset: 0, index: 0)
                var v = seed
                encoder.setBytes(&v, length: 4, index: 1)
                encoder.dispatchThreadgroups(
                    MTLSize(width: 4096, height: 1, depth: 1),
                    threadsPerThreadgroup: MTLSize(width: 64, height: 1, depth: 1))
                encoder.endEncoding()
                let finished = DispatchSemaphore(value: 0)
                buffer.addCompletedHandler { _ in finished.signal() }
                buffer.commit()
                guard finished.wait(timeout: .now() + 2) == .success else { return nil }
                guard buffer.status == .completed else { return false }
                let words = output.contents().assumingMemoryBound(to: UInt32.self)
                // Rotate the 1,024 sampled lanes so each address is covered in 256 passes.
                for i in stride(from: Int(seed & 255), to: 262144, by: 256) {
                    var x = UInt32(i) ^ seed
                    for _ in 0..<256 { x = (x &* 33) ^ (x >> 3) }
                    if words[i] != x { return false }
                }
                return true
            }
        }
    }
#else
    private struct GPUProbe {
        init?() { return nil }
        func step(_ seed: UInt32) -> Bool? { false }
    }
#endif
