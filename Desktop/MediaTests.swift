import AVFoundation
import SwiftUI

// Each step owns one capture session. Never write samples or request access on page entry.
private final class CaptureProbe: NSObject, ObservableObject, AVCaptureAudioDataOutputSampleBufferDelegate {
    // Discard each buffer. The UI polls only the capture connection's power meter.
    func captureOutput(
        _ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection
    ) {}
    @Published var message = ""
    @Published var running = false
    @Published var pending = false
    @Published var level: Float = 0
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "MacScore.capture")
    private var attempt = UUID()
    private var meter: Timer?
    private var timeout: Timer?

    func start(_ kind: AVMediaType) {
        let token = UUID()
        attempt = token
        pending = true
        message = L("İzin bekleniyor…")
        AVCaptureDevice.requestAccess(for: kind) { [weak self] granted in
            DispatchQueue.main.async {
                guard let self, self.attempt == token else { return }
                guard NSApp.isActive else {
                    self.stop()
                    return
                }
                guard granted else {
                    self.pending = false
                    self.message =
                        L("İzin verilmedi. Sistem Ayarları → Gizlilik ve Güvenlik bölümünü kontrol edin veya adımı atlayın.")
                    return
                }
                self.message = L("Bağlanıyor…")
                self.configure(kind, token)
            }
        }
    }

    private func configure(_ kind: AVMediaType, _ token: UUID) {
        queue.async { [weak self, session, queue] in
            let device = AVCaptureDevice.default(for: kind)
            let input = device.flatMap { try? AVCaptureDeviceInput(device: $0) }
            let audio = kind == .audio ? AVCaptureAudioDataOutput() : nil
            if let input, session.canAddInput(input) {
                session.beginConfiguration()
                session.addInput(input)
                if let audio, session.canAddOutput(audio) {
                    audio.setSampleBufferDelegate(self, queue: queue)
                    session.addOutput(audio)
                }
                session.commitConfiguration()
                session.startRunning()
            }
            let channel = audio?.connection(with: .audio)?.audioChannels.first
            let ok = session.isRunning && (kind == .video || channel != nil)
            DispatchQueue.main.async { [weak self] in
                guard let self, self.attempt == token else { return }
                guard NSApp.isActive else {
                    self.stop()
                    return
                }
                guard ok else {
                    self.stop()
                    self.message = L("Aygıt açılamadı. Aygıtı kullanan diğer uygulamaları kapatıp tekrar deneyin.")
                    return
                }
                self.pending = false
                self.running = true
                self.message = L("Kayıt yapılmıyor. Test 60 saniye içinde durur.")
                if let channel {
                    self.meter = .scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                        self?.level = min(1, max(0, (channel.averagePowerLevel + 55) / 55))
                    }
                }
                self.timeout = .scheduledTimer(withTimeInterval: 60, repeats: false) { [weak self] _ in
                    self?.stop()
                }
            }
        }
    }
    func stop() {
        attempt = UUID()
        timeout?.invalidate()
        meter?.invalidate()
        running = false
        pending = false
        message = ""
        level = 0
        queue.async { [session] in
            session.stopRunning()
            for output in session.outputs { session.removeOutput(output) }
            for input in session.inputs { session.removeInput(input) }
        }
    }
}

private struct CameraPreview: NSViewRepresentable {
    let session: AVCaptureSession
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspect
        view.layer = layer
        view.wantsLayer = true
        return view
    }
    func updateNSView(_ view: NSView, context: Context) {}
}

struct CaptureTest: View {
    let video: Bool
    @StateObject private var probe = CaptureProbe()
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if video {
                ZStack {
                    Color.black.opacity(0.45)
                    if probe.running {
                        CameraPreview(session: probe.session)
                    } else {
                        Image(systemName: "video").font(.largeTitle)
                    }
                }.frame(maxWidth: 420).frame(height: 166).clipShape(RoundedRectangle(cornerRadius: 14))
            } else {
                ProgressView(value: probe.level, total: 1).tint(Art.mint).accessibilityLabel(L("Mikrofon düzeyi"))
            }
            HStack {
                Button(probe.running || probe.pending ? L("Durdur") : video ? L("Kamerayı aç") : L("Mikrofonu dene")) {
                    if probe.running || probe.pending {
                        probe.stop()
                    } else {
                        probe.start(video ? .video : .audio)
                    }
                }
                Text(probe.message.isEmpty ? L("Sadece bu adımda kullanılır.") : probe.message).font(.callout)
            }
        }.onDisappear { probe.stop() }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                if probe.running { probe.stop() }
            }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didMiniaturizeNotification)) { _ in
                probe.stop()
            }
    }
}

// A short, quiet diagnostic tone with a soft attack/release, never a system-volume change.
struct ChannelTest: View {
    let left: Bool
    @State private var engine: AVAudioEngine?
    @State private var error = ""
    static func tone(left: Bool) -> AVAudioPCMBuffer? {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2),
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 26460),
            let data = buffer.floatChannelData
        else { return nil }
        buffer.frameLength = buffer.frameCapacity
        let n = Int(buffer.frameLength)
        for i in 0..<n {
            let fade = min(1, Double(min(i, n - i - 1)) / 900)
            data[left ? 0 : 1][i] = Float(0.08 * fade * sin(2 * Double.pi * 440 * Double(i) / 44100))
            data[left ? 1 : 0][i] = 0
        }
        return buffer
    }
    private func play() {
        let audio = AVAudioEngine()
        let player = AVAudioPlayerNode()
        guard let buffer = Self.tone(left: left), audio.outputNode.outputFormat(forBus: 0).channelCount >= 2 else {
            error = L("Stereo çıkış bulunamadı. Ses ayarlarınızı kontrol edin.")
            return
        }
        audio.attach(player)
        audio.connect(player, to: audio.mainMixerNode, format: buffer.format)
        do {
            try audio.start()
            error = ""
            engine = audio
            player.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { _ in
                DispatchQueue.main.async {
                    if engine === audio {
                        audio.stop()
                        engine = nil
                    }
                }
            }
            player.play()
        } catch { self.error = L("Ses başlatılamadı. Çıkış aygıtını kontrol edin.") }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L("Kulaklığı çıkarın, Mac hoparlörlerini seçin ve sesi kısın."), systemImage: "speaker.wave.1")
            Button(engine == nil ? (left ? L("Sol kanalı çal") : L("Sağ kanalı çal")) : L("Durdur")) {
                if let engine {
                    engine.stop()
                    self.engine = nil
                } else {
                    play()
                }
            }
            if !error.isEmpty { Text(error).foregroundStyle(Art.tint(.warning)) }
        }.onDisappear {
            engine?.stop()
            engine = nil
        }
    }
}
