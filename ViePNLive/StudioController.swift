import SwiftUI
@preconcurrency import AVFoundation
import HaishinKit
import VideoToolbox
import Network

@MainActor final class StudioController: ObservableObject {
    enum Phase: String { case idle = "CHƯA PHÁT", connecting = "ĐANG KẾT NỐI", live = "ĐANG LIVE", stopping = "ĐANG DỪNG", failed = "GIÁN ĐOẠN" }
    @Published var settings = StudioSettings() { didSet { capture.update(settings) } }
    @Published private(set) var thermal = "Bình thường"
    @Published private(set) var actualBitrate = 0
    @Published var quality: Quality = .standard
    @Published var server = ""
    @Published var key = ""
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var preview: UIImage?
    @Published private(set) var micLevel: Float = 0
    @Published private(set) var ready = false
    @Published private(set) var network = "Đang kiểm tra"
    @Published private(set) var fps: UInt16 = 0
    @Published private(set) var elapsed = 0
    @Published var error: String?
    private let capture = CaptureEngine()
    private let monitor = NWPathMonitor()
    private var connection: RTMPConnection?
    private var stream: RTMPStream?
    private var pump: Task<Void, Never>?
    private var observer: Task<Void, Never>?
    private var clock: Task<Void, Never>?
    private var continuation: AsyncStream<CMSampleBuffer>.Continuation?
    private var generation = UUID()
    private var preparing = false
    var busy: Bool { phase == .connecting || phase == .stopping }
    var live: Bool { phase == .live }
    var canStart: Bool { ready && !busy && !live && (try? BroadcastTarget(server: server, key: key)) != nil }
    init() {
        capture.onPreview = { [weak self] image in Task { @MainActor in self?.preview = image } }
        capture.onMeter = { [weak self] level in Task { @MainActor in self?.micLevel = level } }
        monitor.pathUpdateHandler = { [weak self] path in
            let label = path.status != .satisfied ? "Mất mạng" : path.usesInterfaceType(.wifi) ? "Wi-Fi" : path.usesInterfaceType(.cellular) ? "Di động" : "Đã kết nối"
            Task { @MainActor in self?.network = label }
        }
        monitor.start(queue: DispatchQueue(label: "vn.viepn.network"))
    }
    func saveReplay(seconds: Int) { guard live else { return }; capture.saveReplay(seconds: seconds) }
    func savePreset() { var preset = settings; preset.scene = .camera; preset.mediaURL = nil; preset.captions = false; if let data = try? JSONEncoder().encode(preset) { UserDefaults.standard.set(data, forKey: "viepn.studio.preset.v2") } }
    func loadPreset() { guard !live, !busy, let data = UserDefaults.standard.data(forKey: "viepn.studio.preset.v2"), var preset = try? JSONDecoder().decode(StudioSettings.self, from: data) else { return }; preset.cameraFront = settings.cameraFront; settings = preset }
    func prepare() async {
        guard !ready, !preparing else { return }; preparing = true; defer { preparing = false }
        do { try await capture.configure(); ready = true } catch { self.error = error.localizedDescription }
    }
    func flip() async {
        guard ready, !busy else { return }
        let front = !settings.cameraFront
        do { try await capture.flip(to: front); settings.cameraFront = front } catch { self.error = "Không thể đổi camera." }
    }
    func start() async {
        guard canStart, let target = try? BroadcastTarget(server: server, key: key) else { return }
        phase = .connecting; error = nil; elapsed = 0; fps = 0
        let run = UUID(); generation = run
        let conn = RTMPConnection(); let output = RTMPStream(connection: conn)
        connection = conn; stream = output
        var video = await output.videoSettings
        video.videoSize = FrameRenderer.size; video.bitRate = quality.bitrate
        video.profileLevel = kVTProfileLevel_H264_Main_AutoLevel as String
        video.maxKeyFrameIntervalDuration = 2; video.allowFrameReordering = false
        await output.setVideoSettings(video)
        var audio = await output.audioSettings; audio.bitRate = 128_000; await output.setAudioSettings(audio)
        do {
            _ = try await conn.connect(target.server)
            guard generation == run else { try? await conn.close(); return }
            _ = try await output.publish(target.key)
            guard generation == run else { _ = try? await output.close(); try? await conn.close(); return }
            let (frames, writer) = AsyncStream<CMSampleBuffer>.makeStream(bufferingPolicy: .bufferingNewest(18))
            continuation = writer
            pump = Task.detached(priority: .userInitiated) { for await frame in frames { if Task.isCancelled { break }; await output.append(frame) } }
            await capture.setSink(writer)
            guard generation == run else { return }
            phase = .live; actualBitrate = quality.bitrate
            observer = Task { [weak self] in
                for await status in await conn.status {
                    guard !Task.isCancelled, let self, self.generation == run else { break }
                    if ["NetConnection.Connect.Closed", "NetConnection.Connect.Failed", "NetConnection.Connect.Rejected", "NetConnection.Connect.InvalidApp"].contains(status.code) {
                        await self.stop(failed: true); break
                    }
                }
            }
            clock = Task { [weak self] in
                let started = Date()
                while !Task.isCancelled {
                    guard let self, self.generation == run else { return }
                    self.elapsed = Int(Date().timeIntervalSince(started)); self.fps = await output.currentFPS
                    let thermalState = ProcessInfo.processInfo.thermalState
                    self.thermal = thermalState == .critical ? "Rất nóng" : thermalState == .serious ? "Nóng" : thermalState == .fair ? "Ấm" : "Bình thường"
                    let cap = self.settings.thermalGuard && thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue ? min(self.quality.bitrate, 1_800_000) : self.quality.bitrate
                    if cap != self.actualBitrate { var v = await output.videoSettings; v.bitRate = cap; await output.setVideoSettings(v); self.actualBitrate = cap }
                    try? await Task.sleep(for: .seconds(1))
                }
            }
        } catch {
            if generation == run { await stop(failed: true); self.error = "RTMP bị từ chối hoặc mất kết nối. Kiểm tra URL, Stream Key và quyền LIVE. Không hiển thị thông tin bí mật trong lỗi." }
        }
    }
    func stop(failed: Bool = false) async {
        guard phase == .live || phase == .connecting else { return }
        generation = UUID(); phase = .stopping
        let conn = connection; let output = stream
        connection = nil; stream = nil
        await capture.setSink(nil); continuation?.finish(); continuation = nil
        pump?.cancel(); pump = nil; clock?.cancel(); clock = nil; observer?.cancel(); observer = nil
        if let output { _ = try? await output.close() }; if let conn { try? await conn.close() }
        fps = 0; actualBitrate = 0; phase = failed ? .failed : .idle
        if failed { error = "Kết nối đã bị gián đoạn. Hãy kiểm tra TikTok LIVE và kết nối lại." }
    }
    func background() async { await stop(); capture.shutdown(); ready = false; preview = nil }
}
