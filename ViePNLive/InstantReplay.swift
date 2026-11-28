import AVFoundation
import Foundation

// Optional rolling local segment recorder. All mutable state is confined to the capture queue.
// Segments are capped at ~80 seconds. A save rotates the active segment and snapshots files.
final class InstantReplay {
    private let directory: URL
    private let queue: DispatchQueue
    private let recorder: ReplayRecorder
    private var start: CMTime?
    private var completed: [(CMTime, URL)] = []
    private var finishing = 0
    private var requested: Int?
    private var exporting = false
    private var enabled = false
    private var epoch = UUID()
    init(queue: DispatchQueue) {
        self.queue = queue
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ViePNRing-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        directory = dir; recorder = ReplayRecorder(directory: dir, prefix: "SEG")
    }
    func append(_ sample: CMSampleBuffer, video: Bool) {
        guard enabled else { return }
        let pts = CMSampleBufferGetPresentationTimeStamp(sample)
        if video && start == nil { start = pts; recorder.begin() }
        if video, let s = start, CMTimeSubtract(pts, s).seconds >= 10 {
            rotate(); start = pts; recorder.begin()
        }
        if start != nil { recorder.append(sample, isVideo: video) }
    }
    func setEnabled(_ value: Bool) {
        guard value != enabled else { return }
        enabled = value
        if !value { epoch = UUID(); requested = nil; start = nil; recorder.finish { url in if let url { try? FileManager.default.removeItem(at: url) } }; completed.forEach { try? FileManager.default.removeItem(at: $0.1) }; completed = [] }
    }
    func save(seconds: Int) {
        guard enabled, !exporting, requested == nil else { Self.message("Instant Replay đang tắt hoặc đang xuất clip."); return }
        requested = seconds; rotate(); tryExport()
    }
    private func rotate() {
        guard let s = start else { return }
        start = nil; finishing += 1; let run = epoch
        recorder.finish { [weak self] url in
            guard let self else { return }
            self.queue.async {
                self.finishing -= 1
                if let url {
                    if self.epoch == run && self.enabled {
                        self.completed.append((s,url)); self.completed.sort { CMTimeCompare($0.0,$1.0) < 0 }
                        while self.completed.count > 9 { let old = self.completed.removeFirst(); try? FileManager.default.removeItem(at: old.1) }
                    } else { try? FileManager.default.removeItem(at: url) }
                }
                self.tryExport()
            }
        }
    }
    private func tryExport() {
        guard finishing == 0, let seconds = requested, !exporting else { return }
        requested = nil
        let urls = completed.map { $0.1 }
        guard !urls.isEmpty else { Self.message("Chưa đủ dữ liệu để lưu replay."); return }
        let snapshot = directory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: snapshot, withIntermediateDirectories: true)
            let copies = try urls.enumerated().map { i, url -> URL in
                let dst = snapshot.appendingPathComponent("\(i).mp4"); try FileManager.default.copyItem(at: url, to: dst); return dst
            }
            exporting = true
            Task.detached {
                defer { try? FileManager.default.removeItem(at: snapshot); self.queue.async { self.exporting = false } }
                do {
                    let composition = AVMutableComposition()
                    guard let v = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else { throw StudioError.captureFailed }
                    let a = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
                    var cursor = CMTime.zero
                    for url in copies {
                        let asset = AVURLAsset(url: url)
                        guard let source = try await asset.loadTracks(withMediaType: .video).first else { continue }
                        let range = try await source.load(.timeRange)
                        guard range.duration.isNumeric && range.duration.seconds > 0 else { continue }
                        try v.insertTimeRange(range, of: source, at: cursor)
                        if let audio = try await asset.loadTracks(withMediaType: .audio).first {
                            let ar = try await audio.load(.timeRange)
                            let length = CMTimeMinimum(ar.duration, range.duration)
                            if length.seconds > 0 { try a?.insertTimeRange(CMTimeRange(start: ar.start, duration: length), of: audio, at: cursor) }
                        }
                        cursor = CMTimeAdd(cursor, range.duration)
                    }
                    guard cursor.seconds > 0, let export = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else { throw StudioError.captureFailed }
                    let length = min(Double(seconds), cursor.seconds)
                    let out = ReplayRecorder.directory.appendingPathComponent("INSTANT-\(UUID().uuidString).partial")
                    export.outputURL = out; export.outputFileType = .mp4
                    export.timeRange = CMTimeRange(start: CMTime(seconds: cursor.seconds-length, preferredTimescale: 600), duration: CMTime(seconds: length, preferredTimescale: 600))
                    await export.export()
                    guard export.status == .completed else { try? FileManager.default.removeItem(at: out); throw StudioError.captureFailed }
                    try FileManager.default.moveItem(at: out, to: out.deletingPathExtension().appendingPathExtension("mp4"))
                    DispatchQueue.main.async { NotificationCenter.default.post(name: .replayUpdated, object: nil); NotificationCenter.default.post(name: .replayError, object: "Đã lưu Instant Replay vào kho.") }
                } catch { Self.message("Không thể xuất Instant Replay.") }
            }
        } catch { try? FileManager.default.removeItem(at: snapshot); Self.message("Không đủ dung lượng lưu replay.") }
    }
    private static func message(_ message: String) { DispatchQueue.main.async { NotificationCenter.default.post(name: .replayError, object: message) } }
}
