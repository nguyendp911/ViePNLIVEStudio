import SwiftUI
import AVKit
import Speech
import UniformTypeIdentifiers

struct StudioView: View {
    @ObservedObject var studio: StudioController
    @State private var tool = Tool.scene
    @State private var destination = false
    @State private var replay = false
    @State private var importer = false
    @State private var confirmStart = false
    @State private var confirmStop = false
    @State private var script = ""
    @State private var prompter = false
    @State private var scrollPrompt = false
    @State private var offset = 0.0
    @State private var speed = 1.0
    @State private var replayError: String?
    private let mint = Color(red: 0.35, green: 0.92, blue: 0.81)
    private let panel = Color(red: 0.10, green: 0.11, blue: 0.15)
    private let background = Color(red: 0.045, green: 0.05, blue: 0.075)
    enum Tool: String, CaseIterable {
        case scene = "Cảnh", color = "Hình ảnh", audio = "Âm thanh", overlay = "Chữ", prompt = "Kịch bản"
        var icon: String { switch self { case .scene: return "square.stack"; case .color: return "camera.filters"; case .audio: return "waveform"; case .overlay: return "textformat"; case .prompt: return "text.alignleft" } }
    }
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                header
                preview.frame(height: 420)
                stats
                if studio.live { Label(studio.directorTip, systemImage: "sparkle.magnifyingglass").font(.caption).foregroundStyle(mint).frame(maxWidth: .infinity, alignment: .leading).padding(10).background(panel, in: RoundedRectangle(cornerRadius: 12)) }
                HStack(spacing: 6) {
                    ForEach(Tool.allCases, id: \.self) { item in
                        Button { tool = item } label: {
                            VStack(spacing: 7) { Image(systemName: item.icon).font(.title3); Text(item.rawValue).font(.system(size: 10, weight: .semibold)) }
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                .foregroundStyle(tool == item ? mint : .secondary)
                                .background(tool == item ? mint.opacity(0.12) : panel, in: RoundedRectangle(cornerRadius: 14))
                        }.buttonStyle(.plain)
                    }
                }
                inspector
                Button { destination = true } label: {
                    HStack { Image(systemName: "antenna.radiowaves.left.and.right").foregroundStyle(mint); VStack(alignment: .leading) { Text("TikTok / Custom RTMP").font(.subheadline.bold()); Text(studio.key.isEmpty ? "Chưa cấu hình" : "Đã nhập Stream Key").font(.caption).foregroundStyle(.secondary) }; Spacer(); Image(systemName: "chevron.right").foregroundStyle(.secondary) }.padding(14).background(panel, in: RoundedRectangle(cornerRadius: 16))
                }.buttonStyle(.plain)
            }.padding(16)
        }.background(background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { actionBar }
        .sheet(isPresented: $destination) { destinationSheet }
        .sheet(isPresented: $replay) { ReplayLibrary { url in studio.settings.mediaURL = url; studio.settings.scene = .media; replay = false } }
        .fileImporter(isPresented: $importer, allowedContentTypes: [.movie]) { result in
            do {
                let url = try result.get(); let access = url.startAccessingSecurityScopedResource(); defer { if access { url.stopAccessingSecurityScopedResource() } }
                let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Media", isDirectory: true)
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                let copy = dir.appendingPathComponent(UUID().uuidString).appendingPathExtension(url.pathExtension.isEmpty ? "mov" : url.pathExtension)
                try FileManager.default.copyItem(at: url, to: copy)
                studio.settings.mediaURL = copy; studio.settings.scene = .media
            } catch { replayError = "Không thể nhập video." }
        }
        .confirmationDialog("Bắt đầu livestream và lưu bản ghi trên máy?", isPresented: $confirmStart, titleVisibility: .visible) { Button("Bắt đầu LIVE") { Task { await studio.start() } } }
        .confirmationDialog("Kết thúc phiên LIVE?", isPresented: $confirmStop, titleVisibility: .visible) { Button("Kết thúc", role: .destructive) { Task { await studio.stop() } } }
        .alert("Thông báo", isPresented: Binding(get: { studio.error != nil || replayError != nil }, set: { if !$0 { studio.error = nil; replayError = nil } })) { Button("OK", role: .cancel) { studio.error = nil; replayError = nil } } message: { Text(studio.error ?? replayError ?? "") }
        .onReceive(NotificationCenter.default.publisher(for: .replayError)) { note in replayError = note.object as? String }
        .onReceive(Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()) { _ in if prompter && scrollPrompt { offset += speed } }
    }
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) { Text("ViePN").foregroundStyle(.white); Text("LIVE").foregroundStyle(mint) }.font(.system(size: 26, weight: .heavy, design: .rounded))
                Text("M O B I L E   B R O A D C A S T").font(.system(size: 9, weight: .semibold)).foregroundStyle(.secondary)
            }
            Spacer()
            Button { replay = true } label: { Image(systemName: "clock.arrow.circlepath").font(.title3).frame(width: 44, height: 44).background(panel, in: RoundedRectangle(cornerRadius: 14)) }.buttonStyle(.plain).accessibilityLabel("Kho phát lại")
            Button { destination = true } label: { Image(systemName: "slider.horizontal.3").font(.title3).frame(width: 44, height: 44).background(panel, in: RoundedRectangle(cornerRadius: 14)) }.buttonStyle(.plain)
        }
    }
    private var preview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22).fill(panel)
            if let image = studio.preview { Image(uiImage: image).resizable().scaledToFit() }
            else { VStack(spacing: 12) { Image(systemName: "video.fill").font(.largeTitle).foregroundStyle(mint); Button("Bật camera") { Task { await studio.prepare() } } }.foregroundStyle(mint) }
            if prompter {
                VStack {
                    Text(script.isEmpty ? "Nhập kịch bản ở tab Kịch bản" : script)
                        .font(.title3.weight(.semibold)).foregroundStyle(.white).frame(maxWidth: 220).offset(y: -CGFloat(offset))
                }.frame(width: 236, height: 150, alignment: .top).clipped().padding(8).background(.black.opacity(0.65), in: RoundedRectangle(cornerRadius: 12))
            }
            VStack {
                HStack { HStack(spacing: 6) { Circle().fill(studio.live ? .red : mint).frame(width: 7, height: 7); Text(studio.phase.rawValue).font(.caption2.bold()) }.padding(9).background(.black.opacity(0.7), in: Capsule()); Spacer(); Text("9:16").font(.caption.bold()).padding(9).background(.black.opacity(0.7), in: Capsule()) }
                Spacer()
                HStack {
                    Button { Task { await studio.flip() } } label: { Image(systemName: "camera.rotate").frame(width: 42, height: 42).background(.black.opacity(0.7), in: Circle()) }.disabled(!studio.ready || studio.busy)
                    Spacer()
                    Button { studio.settings.micMuted.toggle() } label: { Image(systemName: studio.settings.micMuted ? "mic.slash.fill" : "mic.fill").foregroundStyle(studio.settings.micMuted ? .red : .white).frame(width: 42, height: 42).background(.black.opacity(0.7), in: Circle()) }
                }.buttonStyle(.plain)
            }.padding(12)
        }.clipShape(RoundedRectangle(cornerRadius: 22)).overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.1)))
    }
    private var stats: some View {
        HStack {
            metric("MẠNG", studio.network)
            Divider().frame(height: 28)
            metric("ĐẦU RA", studio.live ? "\(studio.fps) FPS" : "720 × 1280")
            Divider().frame(height: 28)
            metric("THỜI GIAN", String(format: "%02d:%02d:%02d", studio.elapsed/3600, studio.elapsed/60%60, studio.elapsed%60))
        }.padding(12).background(panel, in: RoundedRectangle(cornerRadius: 15))
    }
    private func metric(_ label: String, _ value: String) -> some View {
        VStack(spacing: 6) { Text(label).font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary); Text(value).font(.caption.monospacedDigit().bold()).lineLimit(1).minimumScaleFactor(0.6) }.frame(maxWidth: .infinity)
    }
    private var inspector: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(tool.rawValue.uppercased()).font(.caption.bold()).foregroundStyle(.secondary)
            switch tool {
            case .scene:
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84))], spacing: 8) {
                    ForEach(StudioScene.allCases) { item in
                        Button { if item == .media && studio.settings.mediaURL == nil { importer = true } else { studio.settings.scene = item } } label: {
                            VStack(spacing: 6) { Image(systemName: item.icon).font(.title3); Text(item.rawValue).font(.caption2) }.frame(maxWidth: .infinity).padding(.vertical, 12).foregroundStyle(studio.settings.scene == item ? mint : .white).background(.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 10))
                        }.buttonStyle(.plain)
                    }
                }
                Button("Nhập video từ Files") { importer = true }.foregroundStyle(mint)
                Button("Kho replay / phát lại video LIVE") { replay = true }.foregroundStyle(mint)
                Toggle("Bộ đệm Instant Replay", isOn: $studio.settings.instantReplay).tint(mint)
                if studio.live && studio.settings.instantReplay { HStack { ForEach([15,30,60], id: \.self) { seconds in Button("Lưu \(seconds)s") { studio.saveReplay(seconds: seconds) }.buttonStyle(.bordered).tint(mint) } } }
                Text("Bộ đệm dùng thêm bộ mã hóa và dung lượng; tự tắt khi thiết bị quá nóng.").font(.caption2).foregroundStyle(.secondary)
                if studio.settings.scene == .media {
                    Toggle("Âm thanh gốc video", isOn: $studio.settings.originalMediaAudio).tint(mint)
                    Toggle("Lặp video", isOn: $studio.settings.mediaLoop).tint(mint)
                    Text("Video được gắn nhãn ghi trước. Chọn âm thanh gốc hoặc micro; không trộn đồng thời.").font(.caption).foregroundStyle(.secondary)
                }
            case .color:
                Picker("Preset", selection: $studio.settings.look) { ForEach(Look.allCases) { Text($0.rawValue).tag($0) } }.tint(mint)
                slider("Phơi sáng", $studio.settings.exposure, -1...1)
                slider("Bão hòa", $studio.settings.saturation, 0...2)
                slider("Làm mềm toàn khung", $studio.settings.softness, 0...1)
                slider("Zoom kỹ thuật số", $studio.settings.zoom, 1...3)
                Toggle("Làm mờ hậu cảnh Vision", isOn: $studio.settings.backgroundBlur).tint(mint)
                slider("Ánh sáng khuôn mặt", $studio.settings.faceLight, 0...1)
                Toggle("Tự căn khung theo khuôn mặt", isOn: $studio.settings.autoFraming).tint(mint)
                Picker("Hậu cảnh", selection: $studio.settings.backgroundStyle) { Text("Làm mờ").tag("Blur"); Text("Midnight").tag("Midnight"); Text("Xanh studio").tag("Studio") }.disabled(!studio.settings.backgroundBlur)
                HStack { Button("Lưu preset") { studio.savePreset() }; Spacer(); Button("Nạp preset") { studio.loadPreset() }.disabled(studio.live || studio.busy) }.foregroundStyle(mint)
            case .audio:
                Toggle("Tắt microphone", isOn: $studio.settings.micMuted).tint(mint)
                HStack(spacing: 4) { ForEach(0..<20) { i in RoundedRectangle(cornerRadius: 2).fill(Float(i + 1)/20 <= studio.micLevel ? mint : .white.opacity(0.09)).frame(height: 18) } }
                Picker("Giọng nói", selection: $studio.settings.voicePreset) { Text("Gốc").tag("Clean"); Text("Lọc âm trầm").tag("LowCut"); Text("Rõ giọng").tag("Clarity"); Text("Broadcast").tag("Broadcast") }
                slider("Gain microphone", $studio.settings.micGain, 0...2)
                slider("Gain video", $studio.settings.mediaGain, 0...2)
                Text("Mức tín hiệu microphone; gain PCM áp dụng cho định dạng được hỗ trợ.").font(.caption).foregroundStyle(.secondary)
            case .overlay:
                Toggle("Banner", isOn: $studio.settings.showBanner).tint(mint)
                TextField("Tiêu đề", text: $studio.settings.title).textFieldStyle(.roundedBorder)
                TextField("Nội dung phụ", text: $studio.settings.subtitle).textFieldStyle(.roundedBorder)
                TextField("Watermark chữ", text: $studio.settings.logoText).textFieldStyle(.roundedBorder)
                Toggle("Phụ đề tiếng Việt offline", isOn: Binding(get: { studio.settings.captions }, set: { enabled in
                    if !enabled { studio.settings.captions = false; return }
                    SFSpeechRecognizer.requestAuthorization { status in DispatchQueue.main.async { studio.settings.captions = status == .authorized; if status != .authorized { replayError = "Chưa cấp quyền nhận diện giọng nói." } } }
                })).tint(mint)
            case .prompt:
                TextEditor(text: $script).frame(height: 110).scrollContentBackground(.hidden).padding(8).background(.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 10))
                Toggle("Hiện nhắc lời (chỉ trên preview)", isOn: $prompter).tint(mint)
                Toggle("Tự cuộn", isOn: $scrollPrompt).tint(mint)
                slider("Tốc độ", $speed, 0.25...3)
                Button("Về đầu") { offset = 0 }.foregroundStyle(mint)
            }
        }.padding(14).background(panel, in: RoundedRectangle(cornerRadius: 16))
    }
    private func slider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>) -> some View {
        VStack { HStack { Text(title).font(.caption); Spacer(); Text(value.wrappedValue, format: .number.precision(.fractionLength(2))).font(.caption.monospacedDigit()) }; Slider(value: value, in: range).tint(mint) }
    }
    private var actionBar: some View {
        Button {
            if studio.reconnecting { studio.cancelRetry() }
            else if studio.live { confirmStop = true }
            else if studio.canStart { confirmStart = true }
            else { destination = true }
        } label: {
            HStack { if studio.busy { ProgressView().tint(.white) } else { Image(systemName: studio.live ? "stop.circle.fill" : "dot.radiowaves.left.and.right") }; Text(studio.reconnecting ? "HỦY KẾT NỐI LẠI" : studio.busy ? studio.phase.rawValue : studio.live ? "KẾT THÚC LIVE" : "GO LIVE").fontWeight(.heavy) }
                .frame(maxWidth: .infinity).frame(height: 54).background(LinearGradient(colors: [.pink, .purple], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 15)).foregroundStyle(.white)
        }.buttonStyle(.plain).disabled(studio.busy).padding(.horizontal, 16).padding(.vertical, 10).background(background)
    }
    private var destinationSheet: some View {
        NavigationStack {
            Form {
                Section("Đích phát") { TextField("rtmps://server/app", text: $studio.server).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled(); SecureField("Stream Key", text: $studio.key).textInputAutocapitalization(.never).autocorrectionDisabled() }.disabled(studio.live || studio.busy)
                Section("Chất lượng") { Picker("H.264 / AAC", selection: $studio.quality) { ForEach(Quality.allCases) { Text($0.rawValue).tag($0) } } }.disabled(studio.live || studio.busy)
                Section("Đường truyền") { Toggle("Giảm bitrate khi FPS thấp", isOn: $studio.settings.adaptiveBitrate); Toggle("Thử nối lại khi mất kết nối", isOn: $studio.settings.autoReconnect); Text("Tối đa 3 lần khi RTMP ngắt. TikTok có thể không giữ phiên LIVE cũ.").font(.caption) }
                Section("Bảo vệ thiết bị") { Toggle("Thermal Guard", isOn: $studio.settings.thermalGuard); LabeledContent("Nhiệt độ", value: studio.thermal); LabeledContent("Bitrate mục tiêu", value: "\(studio.actualBitrate / 1000) kbps") }
                Section("Lưu ý") { Text("Cần Stream Key chính thức của TikTok. Bản ghi được lưu cục bộ sau khi dừng LIVE. Giữ ứng dụng ở foreground.").font(.footnote) }
            }.navigationTitle("Cấu hình livestream").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .confirmationAction) { Button("Xong") { destination = false }.tint(mint) } }
        }
    }
}

struct ReplayLibrary: View {
    @Environment(\.dismiss) private var dismiss
    @State private var files: [URL] = []
    @State private var selected: URL?
    @State private var player: AVPlayer?
    @State private var deleteCandidate: URL?
    @State private var error: String?
    @State private var clipEditor = false
    let onBroadcast: (URL) -> Void
    var body: some View {
        NavigationStack {
            List {
                if files.isEmpty { ContentUnavailableView("Chưa có bản ghi", systemImage: "play.rectangle", description: Text("Bản LIVE đã kết thúc và ghi thành công sẽ xuất hiện tại đây.")) }
                if let player, let selected {
                    Section("Xem lại") {
                        VideoPlayer(player: player).frame(height: 310)
                        Button("Đưa video này vào phân cảnh LIVE") { player.pause(); onBroadcast(selected) }
                        ShareLink(item: selected) { Label("Chia sẻ MP4", systemImage: "square.and.arrow.up") }
                        Button { player.pause(); clipEditor = true } label: { Label("Cắt Highlight / Reels", systemImage: "scissors") }
                    }
                }
                Section("Bản ghi trên iPhone") {
                    ForEach(files, id: \.self) { url in
                        Button {
                            selected = url; player?.pause(); player = AVPlayer(url: url); player?.play()
                        } label: {
                            HStack { Image(systemName: "film").foregroundStyle(.mint); VStack(alignment: .leading) { Text(dateLabel(url)); Text(sizeLabel(url)).font(.caption).foregroundStyle(.secondary) }; Spacer(); Image(systemName: "play.circle") }
                        }.swipeActions { Button("Xóa", role: .destructive) { deleteCandidate = url } }
                    }
                }
            }.navigationTitle("Replay Studio").toolbar { ToolbarItem(placement: .confirmationAction) { Button("Xong") { player?.pause(); dismiss() } } }
            .sheet(isPresented: $clipEditor) { if let selected { ClipEditor(source: selected) { load() } } }
            .onAppear { load() }.onDisappear { player?.pause() }.onReceive(NotificationCenter.default.publisher(for: .replayUpdated)) { _ in load() }
            .confirmationDialog("Xóa bản ghi này?", isPresented: Binding(get: { deleteCandidate != nil }, set: { if !$0 { deleteCandidate = nil } })) { Button("Xóa vĩnh viễn", role: .destructive) { if let url = deleteCandidate { if selected == url { player?.pause(); player = nil; selected = nil }; do { try FileManager.default.removeItem(at: url); load() } catch { self.error = error.localizedDescription } }; deleteCandidate = nil } }
            .alert("Không thể xóa", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK") { error = nil } } message: { Text(error ?? "") }
        }
    }
    private func load() { files = ((try? FileManager.default.contentsOfDirectory(at: ReplayRecorder.directory, includingPropertiesForKeys: [.creationDateKey, .fileSizeKey], options: [.skipsHiddenFiles])) ?? []).filter { $0.pathExtension == "mp4" }.sorted { created($0) > created($1) } }
    private func created(_ url: URL) -> Date { (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast }
    private func dateLabel(_ url: URL) -> String { created(url).formatted(date: .abbreviated, time: .shortened) }
    private func sizeLabel(_ url: URL) -> String { ByteCountFormatter.string(fromByteCount: Int64((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0), countStyle: .file) }
}
