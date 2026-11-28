import SwiftUI
import SafariServices

struct TikTokLiveBrowser: UIViewControllerRepresentable {
    static let producerURL = URL(string: "https://livecenter.tiktok.com/producer")!
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let config = SFSafariViewController.Configuration()
        config.entersReaderIfAvailable = false
        let browser = SFSafariViewController(url: Self.producerURL, configuration: config)
        browser.dismissButtonStyle = .done
        browser.preferredControlTintColor = .systemTeal
        return browser
    }
    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

struct TikTokConnectPanel: View {
    @ObservedObject var studio: StudioController
    @Environment(\.openURL) private var openURL
    @State private var browser = false
    @State private var message: String?
    @State private var confirmDelete = false
    @State private var confirmSave = false
    private var locked: Bool { studio.live || studio.busy || studio.reconnecting }
    private var valid: Bool { ConnectionImport.server(studio.server) != nil && ConnectionImport.key(studio.key) != nil && (try? BroadcastTarget(server: studio.server, key: studio.key)) != nil }
    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "antenna.radiowaves.left.and.right").font(.title2).foregroundStyle(.mint)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TikTok Connect").font(.headline)
                        Label(valid ? "Đủ thông tin RTMP" : "Chưa đủ thông tin", systemImage: valid ? "checkmark.circle" : "circle.dashed")
                            .font(.caption).foregroundStyle(valid ? Color.mint : Color.secondary)
                    }
                }
                Button { browser = true } label: { Label("Mở LIVE Center", systemImage: "safari").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).tint(.mint)
                Button { openURL(TikTokLiveBrowser.producerURL) } label: { Label("Mở bằng trình duyệt ngoài", systemImage: "arrow.up.right.square") }.buttonStyle(.borderless)
                Text("Đăng nhập trên trang chính thức, chọn Streaming software, sao chép Server URL và Stream Key. Nếu trang yêu cầu máy tính, dùng LIVE Center trên máy tính rồi nhập thông tin tại đây.").font(.caption).foregroundStyle(.secondary)
            }
        } header: { Text("Kết nối TikTok") }
        Section {
            TextField("rtmps://server/app", text: $studio.server)
                .keyboardType(.URL).textContentType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled().privacySensitive()
            HStack {
                Label("Dán Server URL", systemImage: "doc.on.clipboard").font(.subheadline)
                Spacer()
                PasteButton(payloadType: String.self) { values in
                    guard !locked else { return }
                    if values.count == 1, let s = ConnectionImport.server(values[0]) { studio.server = s; message = "Đã nhập Server URL." }
                    else { message = "Clipboard không chứa một Server URL RTMP/RTMPS hợp lệ." }
                }.labelStyle(.iconOnly).tint(.mint)
            }
            SecureField("Stream Key", text: $studio.key).textInputAutocapitalization(.never).autocorrectionDisabled().privacySensitive()
            HStack {
                Label("Dán Stream Key", systemImage: "key").font(.subheadline)
                Spacer()
                PasteButton(payloadType: String.self) { values in
                    guard !locked else { return }
                    if values.count == 1, let key = ConnectionImport.key(values[0]) { studio.key = key; message = "Đã nhập Stream Key." }
                    else { message = "Clipboard không chứa một Stream Key hợp lệ." }
                }.labelStyle(.iconOnly).tint(.mint)
            }
            HStack {
                Label("Dán cả hai trường", systemImage: "doc.on.doc").font(.subheadline)
                Spacer()
                PasteButton(payloadType: String.self) { values in
                    guard !locked else { return }
                    if let fields = ConnectionImport.pair(values.joined(separator: "\n")) { studio.server = fields.server; studio.key = fields.key; message = "Đã nhập hai trường." }
                    else { message = "Không nhận diện được cặp Server URL / Stream Key có nhãn. Hãy dán từng trường." }
                }.labelStyle(.iconOnly).tint(.mint)
            }
            Text("Chỉ dán khi bạn bấm nút. Không đọc clipboard nền, không tự gửi LIVE. Đủ thông tin không đồng nghĩa tài khoản có quyền phát.").font(.caption).foregroundStyle(.secondary)
            if ConnectionImport.server(studio.server) != nil && studio.server.lowercased().hasPrefix("rtmp://") { Label("RTMP không mã hóa; dùng RTMPS nếu TikTok cấp.", systemImage: "exclamationmark.shield").font(.caption).foregroundStyle(.orange) }
        } header: { Text("Đích phát") }
        .disabled(locked)
        Section {
            Label(studio.hasSavedConnection ? "Đã lưu trên thiết bị" : "Chưa lưu cấu hình", systemImage: studio.hasSavedConnection ? "lock.shield.fill" : "lock.shield").font(.subheadline)
            Button { confirmSave = true } label: { Label("Lưu vào Keychain", systemImage: "lock.fill") }.disabled(!valid || locked)
            Button { perform { try studio.restoreConnection(); message = studio.hasSavedConnection ? "Đã nạp cấu hình." : "Chưa có cấu hình đã lưu." } } label: { Label("Nạp cấu hình đã lưu", systemImage: "arrow.clockwise") }.disabled(locked)
            Button(role: .destructive) { confirmDelete = true } label: { Label("Xóa cấu hình và Stream Key", systemImage: "trash") }.disabled(locked)
            Text("Chỉ lưu khi bạn chọn lưu; tự nạp lại khi mở ứng dụng. Không đồng bộ iCloud, không gửi mật khẩu TikTok hoặc Stream Key lên máy chủ ViePN. Stream Key có thể hết hạn sau phiên LIVE.").font(.caption).foregroundStyle(.secondary)
            if let message { Text(message).font(.caption).foregroundStyle(.secondary) }
        } header: { Text("Bảo mật") }
        .sheet(isPresented: $browser) { TikTokLiveBrowser().ignoresSafeArea() }
        .confirmationDialog("Lưu đích phát trên iPhone này?", isPresented: $confirmSave, titleVisibility: .visible) {
            Button("Lưu an toàn") { perform { try studio.saveConnection(); message = "Đã lưu Keychain." } }
            Button("Hủy", role: .cancel) {}
        } message: { Text("Cấu hình hiện tại sẽ thay thế bản đã lưu trước đó.") }
        .confirmationDialog("Xóa cấu hình đã lưu?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Xóa", role: .destructive) { perform { try studio.deleteConnection(); message = "Đã xóa cấu hình trên thiết bị." } }
            Button("Hủy", role: .cancel) {}
        }
    }
    private func perform(_ action: () throws -> Void) {
        guard !locked else { return }
        do { try action() } catch { message = error.localizedDescription }
    }
}
