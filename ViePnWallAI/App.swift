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
    static let background = Color(red: 0.042, green: 0.063, blue: 0.113)
    static let card = Color(red: 0.082, green: 0.109, blue: 0.185)
    static let mint = Color(red: 0.38, green: 0.95, blue: 0.77)
    static let muted = Color(red: 0.61, green: 0.68, blue: 0.79)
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
        .toolbarBackground(Palette.background, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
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
