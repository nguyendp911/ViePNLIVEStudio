import Foundation

@main struct ConnectionImportTests {
    static func main() {
        let server = "rtmps://example.invalid:443/live"
        let key = "test-only-key_123"
        precondition(ConnectionImport.server(server) == server)
        precondition(ConnectionImport.server("https://example.invalid") == nil)
        precondition(ConnectionImport.server("rtmp://user:pass@example.invalid/live") == nil)
        precondition(ConnectionImport.server("rtmp://example.invalid/live#secret") == nil)
        precondition(ConnectionImport.key("  \(key)\n") == key)
        precondition(ConnectionImport.key(server) == nil)
        precondition(ConnectionImport.key("two words") == nil)
        precondition(ConnectionImport.pair("Server URL: \(server)\nStream Key: \(key)") == ConnectionFields(server: server, key: key))
        precondition(ConnectionImport.pair("Địa chỉ máy chủ\n\(server)\nMã phát\n\(key)") == ConnectionFields(server: server, key: key))
        precondition(ConnectionImport.pair("\(server)/\(key)") == nil)
        precondition(ConnectionImport.pair("Server URL: \(server)\nStream Key: \(key)\nStream Key: other") == nil)
        precondition(ConnectionImport.pair("Server URL: \(server)\nStream Key:") == nil)
        print("Connection import tests passed")
    }
}
