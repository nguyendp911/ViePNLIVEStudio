import Foundation
import SwiftUI
import SwiftData

@Model
final class Wallet {
    var id: UUID
    var name: String
    var openingBalance: Int64
    var icon: String
    var createdAt: Date

    init(name: String, openingBalance: Int64, icon: String = "wallet.bifold.fill") {
        self.id = UUID()
        self.name = name
        self.openingBalance = openingBalance
        self.icon = icon
        self.createdAt = Date()
    }
}

@Model
final class LedgerRecord {
    var id: UUID
    var date: Date
    var kindRaw: String
    var amount: Int64
    var category: String
    var memo: String
    var fromWallet: UUID
    var toWallet: UUID?

    init(kind: RecordKind, amount: Int64, category: String, memo: String,
         fromWallet: UUID, toWallet: UUID? = nil, date: Date = .now) {
        self.id = UUID()
        self.date = date
        self.kindRaw = kind.rawValue
        self.amount = amount
        self.category = category
        self.memo = memo
        self.fromWallet = fromWallet
        self.toWallet = toWallet
    }

    var kind: RecordKind { RecordKind(rawValue: kindRaw) ?? .expense }
}

@Model
final class SpendingBudget {
    var id: UUID
    var category: String
    var limit: Int64

    init(category: String, limit: Int64) {
        self.id = UUID()
        self.category = category
        self.limit = limit
    }
}

enum RecordKind: String, CaseIterable, Identifiable {
    case expense
    case income
    case transfer

    var id: String { rawValue }
    var label: String {
        switch self {
        case .expense: "Chi tiêu"
        case .income: "Thu nhập"
        case .transfer: "Chuyển ví"
        }
    }
    var icon: String {
        switch self {
        case .expense: "arrow.up.right"
        case .income: "arrow.down.left"
        case .transfer: "arrow.left.arrow.right"
        }
    }
    var tint: Color {
        switch self {
        case .expense: .orange
        case .income: Palette.mint
        case .transfer: .cyan
        }
    }
}

struct FinanceCategory: Identifiable {
    let id: String
    let label: String
    let icon: String
}

enum CategoryList {
    static let expenses: [FinanceCategory] = [
        .init(id: "food", label: "Ăn uống", icon: "fork.knife"),
        .init(id: "transport", label: "Đi lại", icon: "car.fill"),
        .init(id: "shopping", label: "Mua sắm", icon: "bag.fill"),
        .init(id: "housing", label: "Nhà ở", icon: "house.fill"),
        .init(id: "utilities", label: "Hóa đơn", icon: "bolt.fill"),
        .init(id: "health", label: "Sức khỏe", icon: "cross.case.fill"),
        .init(id: "education", label: "Giáo dục", icon: "book.fill"),
        .init(id: "entertainment", label: "Giải trí", icon: "gamecontroller.fill"),
        .init(id: "other", label: "Khác", icon: "square.grid.2x2.fill")
    ]
    static let incomes: [FinanceCategory] = [
        .init(id: "salary", label: "Lương", icon: "banknote.fill"),
        .init(id: "bonus", label: "Thưởng", icon: "gift.fill"),
        .init(id: "business", label: "Kinh doanh", icon: "briefcase.fill"),
        .init(id: "otherIncome", label: "Thu khác", icon: "plus.circle.fill")
    ]

    static func title(_ id: String) -> String {
        (expenses + incomes).first { $0.id == id }?.label ?? "Chuyển ví"
    }
    static func icon(_ id: String) -> String {
        (expenses + incomes).first { $0.id == id }?.icon ?? "arrow.left.arrow.right"
    }
}

enum Money {
    static func format(_ amount: Int64) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return (formatter.string(from: NSNumber(value: amount)) ?? String(amount)) + " ₫"
    }

    static func parse(_ text: String) -> Int64? {
        let digits = String(text.filter { $0.isASCII && $0.isNumber })
        guard let value = Int64(digits), value > 0 else { return nil }
        return value
    }
}

extension View {
    func wallCard() -> some View {
        self.padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 19))
    }
}
