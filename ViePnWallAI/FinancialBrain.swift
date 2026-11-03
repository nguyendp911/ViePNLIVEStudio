import Foundation

struct MonthSummary {
    let income: Int64
    let expense: Int64
    let balance: Int64
    let groups: [String: Int64]
}

enum FinanceEngine {
    static func sameMonth(_ a: Date, _ b: Date = .now) -> Bool {
        Calendar.current.isDate(a, equalTo: b, toGranularity: .month)
    }

    static func balance(_ wallet: Wallet, records: [LedgerRecord]) -> Int64 {
        records.reduce(wallet.openingBalance) { total, entry in
            switch entry.kind {
            case .income:
                return total + (entry.fromWallet == wallet.id ? entry.amount : 0)
            case .expense:
                return total - (entry.fromWallet == wallet.id ? entry.amount : 0)
            case .transfer:
                var next = total
                if entry.fromWallet == wallet.id { next -= entry.amount }
                if entry.toWallet == wallet.id { next += entry.amount }
                return next
            }
        }
    }

    static func summary(wallets: [Wallet], records: [LedgerRecord], month: Date = .now) -> MonthSummary {
        let filtered = records.filter { sameMonth($0.date, month) }
        let income = filtered.filter { $0.kind == .income }.reduce(Int64(0)) { $0 + $1.amount }
        let expense = filtered.filter { $0.kind == .expense }.reduce(Int64(0)) { $0 + $1.amount }
        var groups: [String: Int64] = [:]
        for entry in filtered where entry.kind == .expense {
            groups[entry.category, default: 0] += entry.amount
        }
        let balance = wallets.reduce(Int64(0)) { $0 + self.balance($1, records: records) }
        return .init(income: income, expense: expense, balance: balance, groups: groups)
    }
}

enum RubikLevel: String {
    case easy, medium, hard

    var title: String {
        switch self {
        case .easy: "DỄ"
        case .medium: "VỪA"
        case .hard: "KHÓ"
        }
    }
}

struct RubikVerdict {
    let level: RubikLevel
    let message: String
    let reason: String
}

enum RubikBrain {
    // Dữ liệu phân loại tài chính tính bằng quy tắc rõ ràng; không để LLM tự tính số dư.
    static func review(amount: Int64, kind: RecordKind, category: String, wallet: Wallet,
                       records: [LedgerRecord], budgets: [SpendingBudget],
                       transactionDate: Date = .now) -> RubikVerdict {
        if kind == .income {
            return .init(level: .easy,
                         message: "Tuyệt! RUBIK đã thấy một khoản thu mới. Mình tiếp tục theo dõi mục tiêu nhé!",
                         reason: "Khoản này làm tăng số dư.")
        }
        if kind == .transfer {
            return .init(level: .easy,
                         message: "RUBIK đã sẵn sàng chuyển tiền giữa các ví. Tổng tài sản của bạn không đổi.",
                         reason: "Chuyển ví không được tính là thu nhập hay chi phí.")
        }

        let available = FinanceEngine.balance(wallet, records: records)
        if available <= 0 {
            return .init(level: .hard,
                         message: "RUBIK chưa thấy số dư khả dụng trong ví này. Bạn kiểm tra dữ liệu trước nhé.",
                         reason: "Số dư ghi nhận không dương; có thể bạn chưa cập nhật số dư.")
        }
        if amount > available {
            return .init(level: .hard,
                         message: "RUBIK hơi lo vì khoản này vượt số dư đang ghi nhận. Mình xem lại một chút nhé?",
                         reason: "Chi phí lớn hơn số dư ví.")
        }

        if let budget = budgets.first(where: { $0.category == category }) {
            let alreadySpent = records.filter {
                $0.kind == .expense && $0.category == category &&
                FinanceEngine.sameMonth($0.date, transactionDate)
            }.reduce(Int64(0)) { $0 + $1.amount }
            let projected = Double(alreadySpent) + Double(amount)
            if projected > Double(budget.limit) {
                return .init(level: .hard,
                             message: "Danh mục này có nguy cơ vượt ngân sách. Nếu là khoản cần thiết, mình cùng điều chỉnh kế hoạch nhé!",
                             reason: "Dự kiến chi vượt hạn mức \(CategoryList.title(category)).")
            }
            if projected >= Double(budget.limit) * 0.8 {
                return .init(level: .medium,
                             message: "Hmm, ngân sách của nhóm này đang thu hẹp. Mình cân nhắc các khoản sắp tới nhé.",
                             reason: "Dự kiến dùng ít nhất 80% ngân sách danh mục.")
            }
        }

        let fraction = Double(amount) / Double(available)
        if fraction > 0.30 {
            return .init(level: .hard,
                         message: "Khoản này khá lớn so với số dư hiện có. RUBIK muốn bạn kiểm tra những chi phí thiết yếu trước nhé.",
                         reason: "Khoản chi vượt 30% số dư ví.")
        }
        if fraction >= 0.10 {
            return .init(level: .medium,
                         message: "Khoản này đáng cân nhắc đấy. Nếu thực sự cần, RUBIK sẽ giúp theo dõi ngân sách.",
                         reason: "Khoản chi từ 10% đến 30% số dư ví.")
        }
        return .init(level: .easy,
                     message: "Ổn rồi! Khoản chi này tương đối nhỏ so với số dư bạn đã ghi. Mình tiếp tục theo dõi nhé!",
                     reason: "Dưới 10% số dư ví và chưa chạm ngưỡng ngân sách.")
    }

    static func answer(_ text: String, wallets: [Wallet], records: [LedgerRecord],
                       budgets: [SpendingBudget]) -> String {
        let query = text.folding(options: [.diacriticInsensitive, .caseInsensitive],
                                 locale: Locale(identifier: "vi_VN"))
        let s = FinanceEngine.summary(wallets: wallets, records: records)
        if query.contains("an uong") || query.contains("an sang") || query.contains("ca phe") {
            return "Trong tháng, bạn đã ghi \(Money.format(s.groups["food"] ?? 0)) cho ăn uống."
        }
        if query.contains("so du") || query.contains("con bao nhieu") || query.contains("tai san") {
            return "Tổng số dư các ví đang khai báo là \(Money.format(s.balance))."
        }
        if query.contains("ngan sach") || query.contains("vuot") {
            if budgets.isEmpty { return "Bạn chưa đặt ngân sách. Hãy vào tab Ví & quỹ để tạo hạn mức nhé." }
            return budgets.map {
                "\(CategoryList.title($0.category)): \(Money.format(s.groups[$0.category] ?? 0))/\(Money.format($0.limit))"
            }.joined(separator: "\n")
        }
        if query.contains("thu nhap") || query.contains("tien luong") {
            return "Thu nhập được ghi nhận trong tháng là \(Money.format(s.income))."
        }
        if query.contains("chi") || query.contains("tieu") || query.contains("thang") {
            return "Tháng này bạn đã thu \(Money.format(s.income)) và chi \(Money.format(s.expense)). Đây là số liệu từ các giao dịch đã nhập."
        }
        return "RUBIK hiện có thể trả lời về số dư, thu chi, ăn uống và ngân sách. Hội thoại AI mở rộng sẽ được bổ sung qua máy chủ bảo mật trong phiên bản tiếp theo."
    }
}
