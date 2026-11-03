import SwiftUI
import SwiftData

@main
struct ViePnWallAIApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: [Wallet.self, LedgerRecord.self, SpendingBudget.self])
    }
}

enum Palette {
    static let background = Color(red: 0.045, green: 0.075, blue: 0.125)
    static let card = Color(red: 0.105, green: 0.155, blue: 0.235)
    static let mint = Color(red: 0.30, green: 0.90, blue: 0.73)
    static let muted = Color(red: 0.64, green: 0.72, blue: 0.82)
}

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Query private var wallets: [Wallet]
    @State private var didSeed = false

    var body: some View {
        TabView {
            NavigationStack { DashboardView() }
                .tabItem { Label("Tổng quan", systemImage: "house.fill") }
            NavigationStack { HistoryView() }
                .tabItem { Label("Giao dịch", systemImage: "list.bullet") }
            NavigationStack { EntryFormView() }
                .tabItem { Label("Thêm", systemImage: "plus.circle.fill") }
            NavigationStack { RubikChatView() }
                .tabItem { Label("RUBIK", systemImage: "sparkles") }
            NavigationStack { WalletBudgetView() }
                .tabItem { Label("Ví & quỹ", systemImage: "wallet.bifold.fill") }
        }
        .tint(Palette.mint)
        .task {
            guard !didSeed else { return }
            didSeed = true
            if wallets.isEmpty {
                context.insert(Wallet(name: "Tiền mặt", openingBalance: 0, icon: "banknote.fill"))
                try? context.save()
            }
        }
    }
}
