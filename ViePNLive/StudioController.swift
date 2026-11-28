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
    @Published private(set) var hasSavedConnection = false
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
    private var retryTask: Task<Void, Never>?
    private var retryAttempts = 0
    @Published private(set) var reconnecting = false
    @Published private(set) var directorTip = "Chuẩn bị khung hình và kiểm tra microphone."
    private var slowTicks = 0
    var busy: Bool { phase == .connecting || phase == .stopping }
    var live: Bool { phase == .live }
    var canStart: Bool { ready && !busy && !live && !reconnecting && (try? BroadcastTarget(server: server, key: key)) != nil }
    init() {
        capture.onPreview = { [weak self] image in Task { @MainActor in self?.preview = image } }
        capture.onMeter = { [weak self] level in Task { @MainActor in self?.micLevel = level } }
        monitor.pathUpdateHandler = { [weak self] path in
            let label = path.status != .satisfied ? "Mất mạng" : path.usesInterfaceType(.wifi) ? "Wi-Fi" : path.usesInterfaceType(.cellular) ? "Di động" : "Đã kết nối"
            Task { @MainActor in self?.network = label }
        }
        monitor.start(queue: DispatchQueue(label: "vn.viepn.network"))
        try? restoreConnection()
    }
    func saveConnection() throws {
        guard !live, !busy, !reconnecting, let s = ConnectionImport.server(server), let k = ConnectionImport.key(key) else { throw StudioError.invalidTarget }
        _ = try BroadcastTarget(server: s, key: k)
        try ConnectionVault.save(ConnectionFields(server: s, key: k))
        server = s; key = k; hasSavedConnection = true
    }
    func restoreConnection() throws {
        guard !live, !busy, !reconnecting else { return }
        guard let fields = try ConnectionVault.load() else { hasSavedConnection = false; return }
        guard ConnectionImport.server(fields.server) != nil, ConnectionImport.key(fields.key) != nil else { throw StudioError.invalidTarget }
        _ = try BroadcastTarget(server: fields.server, key: fields.key)
        server = fields.server; key = fields.key; hasSavedConnection = true
    }
    func deleteConnection() throws {
        guard !live, !busy, !reconnecting else { return }
        try ConnectionVault.remove()
        hasSavedConnection = false; server = ""; key = ""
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
    func start() async { retryTask?.cancel(); retryTask = nil; reconnecting = false; retryAttempts = 0; await connect() }
    private func connect() async {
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
            phase = .live; actualBitrate = quality.bitrate; slowTicks = 0
            observer = Task { [weak self] in
                for await status in await conn.status {
                    guard !Task.isCancelled, let self, self.generation == run else { break }
                    if ["NetConnection.Connect.Closed", "NetConnection.Connect.Failed", "NetConnection.Connect.Rejected", "NetConnection.Connect.InvalidApp"].contains(status.code) {
                        let retry = status.code == "NetConnection.Connect.Closed" || status.code == "NetConnection.Connect.Failed"
                        await self.stop(failed: true)
                        if retry { self.scheduleReconnect() }; break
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
                    let thermalCap = self.settings.thermalGuard && thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue ? min(self.quality.bitrate, 1_800_000) : self.quality.bitrate
                    if self.fps < 24 && self.elapsed > 5 { self.slowTicks += 1 } else { self.slowTicks = 0 }
                    var cap = min(thermalCap, self.actualBitrate)
                    if self.settings.adaptiveBitrate && self.slowTicks == 3 { cap = max(1_200_000, Int(Double(cap) * 0.75)) }
                    if !self.settings.adaptiveBitrate || (self.elapsed % 15 == 0 && self.fps >= 28 && self.slowTicks == 0) { cap = min(thermalCap, cap + 300_000) }
                    if cap != self.actualBitrate { var v = await output.videoSettings; v.bitRate = cap; await output.setVideoSettings(v); self.actualBitrate = cap }
                    self.directorTip = thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue ? "Thiết bị nóng: giảm hiệu ứng, để iPhone thông thoáng." : self.fps < 24 && self.elapsed > 5 ? "Khung hình chậm: giảm hiệu ứng hoặc bitrate." : self.settings.scene == .media ? "Đang phát video ghi trước; kiểm tra quyền sử dụng nội dung." : self.micLevel < 0.015 && !self.settings.micMuted ? "Tín hiệu micro thấp; kiểm tra nếu bạn đang nói." : self.elapsed > 0 && self.elapsed % 300 < 8 ? "Có thể nhắc lại chủ đề hoặc thông tin sản phẩm." : "Đường truyền đang hoạt động; giữ nội dung và bố cục ổn định."
                    if self.elapsed > 60 { self.retryAttempts = 0 }
                    try? await Task.sleep(for: .seconds(1))
                }
            }
        } catch {
            if generation == run { await stop(failed: true); self.error = "RTMP bị từ chối hoặc mất kết nối. Kiểm tra URL, Stream Key và quyền LIVE. Không hiển thị thông tin bí mật trong lỗi." }
        }
    }
    private func scheduleReconnect() {
        guard settings.autoReconnect, retryAttempts < 3, ready, phase == .failed else { return }
        retryTask?.cancel(); retryAttempts += 1; reconnecting = true; error = nil
        let attempt = retryAttempts
        retryTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Double(attempt * 3)))
            guard let self, !Task.isCancelled, self.reconnecting else { return }
            self.reconnecting = false
            if self.network == "Mất mạng" { self.scheduleReconnect(); return }
            await self.connect()
        }
    }
    func cancelRetry() { retryTask?.cancel(); retryTask = nil; reconnecting = false }
    func stop(failed: Bool = false) async {
        if !failed { cancelRetry() }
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
    func background() async { cancelRetry(); await stop(); capture.shutdown(); ready = false; preview = nil }
}
