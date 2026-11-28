import Foundation

struct ConnectionFields: Codable, Equatable {
    let server: String
    let key: String
}

enum ConnectionImport {
    static func server(_ raw: String) -> String? {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard s.utf8.count <= 4096, !s.contains(where: { $0.isWhitespace || $0.isNewline }),
              let url = URLComponents(string: s),
              ["rtmp", "rtmps"].contains(url.scheme?.lowercased() ?? ""),
              let host = url.host, !host.isEmpty,
              url.user == nil, url.password == nil, url.fragment == nil else { return nil }
        return s
    }
    static func key(_ raw: String) -> String? {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty, s.utf8.count <= 4096,
              !s.contains(where: { $0.isWhitespace || $0.isNewline }),
              !s.contains("://"), !s.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) else { return nil }
        return s
    }
    // Accept a pair only when both fields are unambiguous. Never split a full RTMP URL by its last slash.
    static func pair(_ raw: String) -> ConnectionFields? {
        guard raw.utf8.count <= 16384 else { return nil }
        var servers = Set<String>(), keys = Set<String>()
        var expecting: String?
        let serverLabels = ["server url", "rtmp url", "server", "địa chỉ máy chủ", "url máy chủ", "url"]
        let keyLabels = ["stream key", "stream name", "mã phát", "khóa luồng", "khóa phát", "khoá luồng", "key"]
        for line in raw.components(separatedBy: .newlines) {
            let s = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !s.isEmpty else { continue }
            if let url = server(s) { servers.insert(url); expecting = nil; continue }
            let parts = s.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
            let label = String(parts[0]).trimmingCharacters(in: .whitespaces).lowercased()
            let value = parts.count > 1 ? String(parts[1]).trimmingCharacters(in: .whitespaces) : ""
            if serverLabels.contains(label) {
                if let url = server(value) { servers.insert(url); expecting = nil }
                else if value.isEmpty { expecting = "server" } else { return nil }
            } else if keyLabels.contains(label) {
                if let token = key(value) { keys.insert(token); expecting = nil }
                else if value.isEmpty { expecting = "key" } else { return nil }
            } else if expecting == "key" {
                guard let token = key(s) else { return nil }; keys.insert(token); expecting = nil
            } else if expecting == "server" { return nil }
        }
        guard servers.count == 1, keys.count == 1, let url = servers.first, let token = keys.first else { return nil }
        return ConnectionFields(server: url, key: token)
    }
}
