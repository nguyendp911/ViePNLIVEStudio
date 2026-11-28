import AVFoundation
import Foundation

// Runs exclusively on the capture queue. Records the same rendered video and microphone sent to RTMP.
final class ReplayRecorder {
    static var directory: URL {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("LiveReplays", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
    private let outputDirectory: URL
    private let filePrefix: String
    init(directory: URL = ReplayRecorder.directory, prefix: String = "LIVE") { self.outputDirectory = directory; self.filePrefix = prefix }
    private var writer: AVAssetWriter?
    private var video: AVAssetWriterInput?
    private var audio: AVAssetWriterInput?
    private var start: CMTime?
    private var url: URL?
    private var failed = false
    func begin() {
        guard writer == nil else { return }
        failed = false; start = nil
        let file = outputDirectory.appendingPathComponent("\(filePrefix)-\(UUID().uuidString).partial")
        do {
            let w = try AVAssetWriter(outputURL: file, fileType: .mp4)
            let v = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 720, AVVideoHeightKey: 1280, AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 3_000_000]])
            let a = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 128000])
            v.expectsMediaDataInRealTime = true; a.expectsMediaDataInRealTime = true
            guard w.canAdd(v), w.canAdd(a) else { throw StudioError.captureFailed }
            w.add(v); w.add(a); writer = w; video = v; audio = a; url = file
        } catch { failed = true; notify("Không thể tạo bản ghi LIVE.") }
    }
    func append(_ sample: CMSampleBuffer, isVideo: Bool) {
        guard let w = writer, !failed else { return }
        let pts = CMSampleBufferGetPresentationTimeStamp(sample)
        guard pts.isValid else { return }
        if start == nil {
            guard isVideo else { return }
            guard w.startWriting() else { failed = true; notify("Không thể ghi LIVE."); return }
            w.startSession(atSourceTime: pts); start = pts
        }
        guard let start, CMTimeCompare(pts, start) >= 0, w.status == .writing else { return }
        if let input = isVideo ? video : audio, input.isReadyForMoreMediaData, !input.append(sample) { failed = true; notify("Bản ghi LIVE bị gián đoạn.") }
    }
    func finish(completion: ((URL?) -> Void)? = nil) {
        guard let w = writer, let file = url else { completion?(nil); return }
        let valid = !failed && start != nil && w.status == .writing
        if valid {
            video?.markAsFinished(); audio?.markAsFinished()
            w.finishWriting {
                var saved: URL?
                if w.status == .completed {
                    let final = file.deletingPathExtension().appendingPathExtension("mp4")
                    do { try FileManager.default.moveItem(at: file, to: final); saved = final } catch { try? FileManager.default.removeItem(at: file) }
                } else { try? FileManager.default.removeItem(at: file) }
                completion?(saved); Self.refresh()
            }
        } else { if w.status == .writing { w.cancelWriting() }; try? FileManager.default.removeItem(at: file); completion?(nil); Self.refresh() }
        writer = nil; video = nil; audio = nil; start = nil; url = nil
    }
    private func notify(_ message: String) { DispatchQueue.main.async { NotificationCenter.default.post(name: .replayError, object: message) } }
    private static func refresh() { DispatchQueue.main.async { NotificationCenter.default.post(name: .replayUpdated, object: nil) } }
}
extension Notification.Name {
    static let replayUpdated = Notification.Name("ViePN.replay.updated")
    static let replayError = Notification.Name("ViePN.replay.error")
}
