import SwiftUI
import AVFoundation
import AVKit

struct ClipEditor: View {
    let source: URL
    let onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var duration = 0.0
    @State private var start = 0.0
    @State private var end = 0.0
    @State private var player: AVPlayer?
    @State private var exporting = false
    @State private var result: URL?
    @State private var error: String?
    var body: some View {
        NavigationStack {
            Form {
                if let player { VideoPlayer(player: player).frame(height: 280) }
                if duration > 0 {
                    Section("Khoảng cắt") {
                        Text("Bắt đầu: \(start, specifier: "%.1f") giây")
                        Slider(value: $start, in: 0...max(0.001, duration)) { Text("Bắt đầu") }.onChange(of: start) { _, x in end = max(end, x); player?.pause(); player?.seek(to: CMTime(seconds: x, preferredTimescale: 600)) }
                        Text("Kết thúc: \(end, specifier: "%.1f") giây")
                        Slider(value: $end, in: 0...max(0.001, duration)) { Text("Kết thúc") }.onChange(of: end) { _, x in start = min(start, x) }
                        HStack { ForEach([15,30,60], id: \.self) { seconds in Button("\(seconds)s") { end = min(duration, start + Double(seconds)) }.buttonStyle(.bordered) } }
                        Button("Xuất clip MP4") { Task { await export() } }.disabled(exporting || end-start < 0.1)
                    }
                }
                if exporting { ProgressView("Đang xuất…") }
                if let result { Section("Đã lưu vào Replay Studio") { ShareLink(item: result) { Label("Chia sẻ clip", systemImage: "square.and.arrow.up") } } }
                if let error { Text(error).foregroundStyle(.red) }
            }.navigationTitle("Highlight Studio").toolbar { ToolbarItem(placement: .confirmationAction) { Button("Xong") { dismiss() } } }
        }.task {
            let asset = AVURLAsset(url: source); player = AVPlayer(url: source)
            do { let d = try await asset.load(.duration); if d.isNumeric && d.seconds > 0 { duration = d.seconds; end = min(duration, 30) } else { error = "Video không có thời lượng hợp lệ." } } catch { self.error = "Không đọc được video." }
        }.onDisappear { player?.pause() }
    }
    private func export() async {
        guard !exporting, end > start else { return }
        exporting = true; error = nil; defer { exporting = false }
        let asset = AVURLAsset(url: source)
        guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else { error = "Không thể tạo bộ xuất video."; return }
        let output = ReplayRecorder.directory.appendingPathComponent("CLIP-\(UUID().uuidString).mp4")
        session.outputURL = output; session.outputFileType = .mp4
        session.timeRange = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: 600), duration: CMTime(seconds: end-start, preferredTimescale: 600))
        session.shouldOptimizeForNetworkUse = true
        await session.export()
        if session.status == .completed { result = output; onSaved() } else { try? FileManager.default.removeItem(at: output); error = "Xuất clip thất bại." }
    }
}
