import Foundation
import CoreGraphics

struct BroadcastTarget {
    let server: String
    let key: String
    init(server: String, key: String) throws {
        let s = server.trimmingCharacters(in: .whitespacesAndNewlines)
        let k = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let u = URLComponents(string: s), ["rtmp", "rtmps"].contains(u.scheme?.lowercased() ?? ""), let host = u.host, !host.isEmpty, u.user == nil, u.password == nil, u.fragment == nil, !k.isEmpty, !k.contains(where: { $0.isWhitespace }) else { throw StudioError.invalidTarget }
        self.server = s; self.key = k
    }
}
enum StudioError: LocalizedError {
    case invalidTarget, denied, noCamera, captureFailed
    var errorDescription: String? {
        switch self {
        case .invalidTarget: return "Nhập đúng RTMP/RTMPS Server URL và Stream Key."
        case .denied: return "Cần cấp quyền camera và microphone trong Cài đặt."
        case .noCamera: return "Không tìm thấy camera. Hãy thử trên iPhone thật."
        case .captureFailed: return "Không thể cấu hình camera hoặc microphone."
        }
    }
}
enum StudioScene: String, CaseIterable, Identifiable, Codable {
    case camera = "Camera", talk = "Trò chuyện", product = "Sản phẩm", pause = "Tạm nghỉ", media = "Video"
    var id: String { rawValue }
    var icon: String { switch self { case .camera: return "video"; case .talk: return "bubble.left"; case .product: return "bag"; case .pause: return "pause.circle"; case .media: return "play.rectangle" } }
}
enum Look: String, CaseIterable, Identifiable, Codable {
    case natural = "Tự nhiên", cinema = "Cinema", warm = "Ấm", mono = "Đen trắng"
    var id: String { rawValue }
}
struct StudioSettings: Equatable, Codable {
    var scene: StudioScene = .camera
    var look: Look = .natural
    var title = "VIEPN LIVE"
    var subtitle = "Chào mừng bạn đến với livestream"
    var showBanner = true
    var exposure: Double = 0
    var saturation: Double = 1
    var softness: Double = 0
    var backgroundBlur = false
    var micMuted = false
    var cameraFront = true
    var mediaURL: URL?
    var captions = false
    var zoom: Double = 1
    var originalMediaAudio = true
    var mediaLoop = false
    var micGain: Double = 1
    var mediaGain: Double = 1
    var thermalGuard = true
    var logoText = ""
    var faceLight: Double = 0
    var instantReplay = false
    var autoFraming = false
    var backgroundStyle = "Blur"
    var autoReconnect = false
    var adaptiveBitrate = true
    var voicePreset = "Clean"
}
enum Quality: String, CaseIterable, Identifiable {
    case economy = "720p · 1.8 Mbps", standard = "720p · 3 Mbps", high = "720p · 4.5 Mbps"
    var id: String { rawValue }
    var bitrate: Int { switch self { case .economy: return 1_800_000; case .standard: return 3_000_000; case .high: return 4_500_000 } }
}
