import SwiftUI
import SwiftData
import Charts

private enum FinancePeriod: String, CaseIterable, Identifiable {
    case week = "Tuần"
    case month = "Tháng"
    case year = "Năm"
    var id: String { rawValue }
    var component: Calendar.Component {
        switch self { case .week: .weekOfYear; case .month: .month; case .year: .year }
    }
}

struct DashboardView: View {
    @Query(sort: \LedgerRecord.date, order: .reverse) private var records: [LedgerRecord]
    @Query private var wallets: [Wallet]
    @Query private var budgets: [SpendingBudget]
    @State private var selectedPeriod: FinancePeriod = .month
    @State private var showNew = false

    private var periodEntries: [LedgerRecord] {
        records.filter {
            Calendar.current.isDate($0.date, equalTo: .now, toGranularity: selectedPeriod.component)
        }
    }
    private var periodIncome: Int64 {
        periodEntries.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }
    private var periodExpense: Int64 {
        periodEntries.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }
    private var totalBalance: Int64 {
        wallets.reduce(0) { $0 + FinanceEngine.balance($1, records: records) }
    }
    private var monthlySnapshot: MonthSummary {
        FinanceEngine.summary(wallets: wallets, records: records)
    }
    private var primaryBudget: Int64 {
        budgets.reduce(0) { $0 + $1.limit }
    }
    private var monthlyBudgetSpend: Int64 {
        budgets.reduce(0) { $0 + (monthlySnapshot.groups[$1.category] ?? 0) }
    }
    private var categoryGroups: [(key: String, value: Int64)] {
        var sums: [String: Int64] = [:]
        for entry in periodEntries where entry.kind == .expense {
            sums[entry.category, default: 0] += entry.amount
        }
        return sums.sorted { $0.value > $1.value }
    }
    private var latestVerdict: RubikVerdict {
        guard let last = records.first(where: { $0.kind == .expense }),
              let wallet = wallets.first(where: { $0.id == last.fromWallet }) else {
            return .init(level: .easy, message: "Xin chào! Mình là RUBIK. Bắt đầu ghi giao dịch để mình cùng bạn giữ ngân sách khỏe mạnh nhé!", reason: "Trợ lý đồng hành quản lý chi tiêu")
        }
        let older = records.filter { $0.id != last.id && $0.date <= last.date }
        return RubikBrain.review(amount: last.amount, kind: last.kind, category: last.category,
                                 wallet: wallet, records: older, budgets: budgets,
                                 transactionDate: last.date)
    }

    var body: some View {
        ZStack {
            WallBackdrop()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    balanceHero
                    periodSelector
                    HStack(spacing: 12) {
                        WallMetric(title: "Tiền vào", value: periodIncome,
                                   symbol: "arrow.down.left", color: Palette.mint)
                        WallMetric(title: "Tiền ra", value: periodExpense,
                                   symbol: "arrow.up.right", color: Palette.blush)
                    }
                    WallPrimaryButton(title: "Thêm giao dịch mới", icon: "plus.circle.fill") {
                        showNew = true
                    }
                    rubikSpotlight
                    if primaryBudget > 0 { budgetCard }
                    categoryCard
                    recentCard
                }
                .padding(.horizontal, 19)
                .padding(.top, 11)
                .padding(.bottom, 32)
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showNew) {
            NavigationStack {
                EntryFormView()
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Đóng") { showNew = false }
                        }
                    }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text("VIEPN • SMART WALLET")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .tracking(2.8)
                    .foregroundStyle(Palette.mint)
                Text("Tài chính của bạn")
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Hiểu từng khoản chi, chủ động tương lai")
                    .font(.caption)
                    .foregroundStyle(Palette.muted)
            }
            Spacer()
            ZStack {
                Circle().fill(Palette.card).frame(width: 48, height: 48)
                Circle().strokeBorder(Palette.softBorder, lineWidth: 1).frame(width: 48, height: 48)
                Image(systemName: "wallet.pass.fill")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(Palette.mint)
            }
        }
    }

    private var balanceHero: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 27, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(red: 0.13, green: 0.28, blue: 0.49),
                             Color(red: 0.09, green: 0.41, blue: 0.47),
                             Color(red: 0.11, green: 0.24, blue: 0.41)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
            GeometryReader { geo in
                Circle()
                    .stroke(Color.white.opacity(0.09), lineWidth: 30)
                    .frame(width: 225, height: 225)
                    .offset(x: geo.size.width - 125, y: -85)
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    .frame(width: 310, height: 310)
                    .offset(x: geo.size.width - 180, y: -118)
            }
            .clipped()
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label("TỔNG SỐ DƯ", systemImage: "square.stack.3d.up.fill")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .tracking(1.3)
                        .foregroundStyle(.white.opacity(0.8))
                    Spacer()
                    Image(systemName: "waveform.path")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Palette.mint)
                }
                Text(Money.format(totalBalance))
                    .font(.system(size: 35, weight: .heavy, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .contentTransition(.numericText())
                HStack {
                    Image(systemName: "checkmark.shield.fill")
                    Text("Dữ liệu riêng tư trên thiết bị")
                }
                .font(.caption)
                .foregroundStyle(.white.opacity(0.77))
                HStack(spacing: 6) {
                    ForEach(wallets.prefix(3)) { wallet in
                        Label(wallet.name, systemImage: wallet.icon)
                            .font(.system(size: 10, weight: .medium))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(.white.opacity(0.14), in: Capsule())
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
            }
            .padding(22)
        }
        .frame(height: 208)
        .clipShape(RoundedRectangle(cornerRadius: 27))
    }

    private var periodSelector: some View {
        HStack(spacing: 7) {
            Image(systemName: "calendar")
                .foregroundStyle(Palette.muted)
                .font(.caption)
            Text("THỐNG KÊ")
                .font(.system(size: 10, weight: .heavy))
                .tracking(1.3)
                .foregroundStyle(Palette.muted)
            Spacer()
            ForEach(FinancePeriod.allCases) { period in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { selectedPeriod = period }
                } label: {
                    Text(period.rawValue)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(selectedPeriod == period ? Palette.background : Palette.muted)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 9)
                        .background(selectedPeriod == period ? Palette.mint : Palette.card,
                                    in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var rubikSpotlight: some View {
        WallSurface(padding: 0) {
            HStack(spacing: 0) {
                RubikRobot(level: latestVerdict.level, height: 187)
                    .frame(width: 149)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 7) {
                        Image(systemName: "sparkles")
                        Text("RUBIK AI")
                    }
                    .foregroundStyle(Palette.mint)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .tracking(1.1)
                    Text("Người bạn tài chính")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(latestVerdict.message)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.8))
                        .lineLimit(4)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(latestVerdict.level == .hard ? Palette.blush :
                                    latestVerdict.level == .medium ? Palette.gold : Palette.mint)
                            .frame(width: 6, height: 6)
                        Text("MỨC \(latestVerdict.level.title)")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(Palette.muted)
                    }
                }
                .padding(.trailing, 15)
                Spacer(minLength: 0)
            }
        }
    }

    private var budgetCard: some View {
        WallSurface {
            VStack(alignment: .leading, spacing: 14) {
                WallSectionHeader(title: "Ngân sách tháng",
                                  description: "Theo dõi các hạn mức đã thiết lập",
                                  icon: "chart.pie.fill")
                HStack(alignment: .firstTextBaseline) {
                    Text(Money.format(monthlyBudgetSpend))
                        .font(.title3.bold())
                    Text("/ " + Money.format(primaryBudget))
                        .font(.caption)
                        .foregroundStyle(Palette.muted)
                }
                GeometryReader { size in
                    Capsule().fill(.white.opacity(0.1))
                    Capsule()
                        .fill(monthlyBudgetSpend > primaryBudget ? Palette.blush : Palette.mint)
                        .frame(width: size.size.width * min(1, CGFloat(Double(monthlyBudgetSpend) /
                                                                       Double(max(primaryBudget, 1)))))
                }
                .frame(height: 8)
                HStack {
                    Text(monthlyBudgetSpend > primaryBudget ? "Đã vượt ngân sách" : "Tiếp tục giữ nhịp nhé!")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(monthlyBudgetSpend > primaryBudget ? Palette.blush : Palette.mint)
                    Spacer()
                    Text("\(Int(Double(monthlyBudgetSpend) / Double(max(primaryBudget, 1)) * 100))%")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }
            }
        }
    }

    private var categoryCard: some View {
        WallSurface {
            VStack(alignment: .leading, spacing: 15) {
                WallSectionHeader(title: "Chi tiêu theo nhóm",
                                  description: "Phân bố trong kỳ đã chọn",
                                  icon: "chart.bar.xaxis")
                if categoryGroups.isEmpty {
                    emptyState("Chưa có khoản chi trong kỳ này", icon: "chart.bar")
                } else {
                    ForEach(categoryGroups.prefix(5), id: \.key) { entry in
                        HStack(spacing: 11) {
                            Image(systemName: CategoryList.icon(entry.key))
                                .foregroundStyle(Palette.mint)
                                .frame(width: 36, height: 36)
                                .background(Palette.mint.opacity(0.09),
                                            in: RoundedRectangle(cornerRadius: 10))
                            VStack(alignment: .leading, spacing: 7) {
                                HStack {
                                    Text(CategoryList.title(entry.key))
                                        .font(.system(size: 13, weight: .medium))
                                    Spacer()
                                    Text(Money.format(entry.value))
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                GeometryReader { geo in
                                    Capsule().fill(.white.opacity(0.065))
                                    Capsule()
                                        .fill(Palette.electric)
                                        .frame(width: geo.size.width * CGFloat(Double(entry.value) /
                                            Double(max(periodExpense, 1))))
                                }
                                .frame(height: 5)
                            }
                        }
                    }
                }
            }
        }
    }

    private var recentCard: some View {
        WallSurface {
            VStack(alignment: .leading, spacing: 14) {
                WallSectionHeader(title: "Giao dịch mới nhất",
                                  description: "Cập nhật theo thời gian thực",
                                  icon: "clock.arrow.circlepath")
                if records.isEmpty {
                    emptyState("Hãy ghi khoản thu hoặc chi đầu tiên", icon: "tray")
                } else {
                    ForEach(Array(records.prefix(4))) { item in
                        EntryRow(record: item)
                        if item.id != records.prefix(4).last?.id {
                            Rectangle().fill(Palette.softBorder).frame(height: 1)
                        }
                    }
                }
            }
        }
    }

    private func emptyState(_ text: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Palette.mint)
            Text(text).font(.subheadline).foregroundStyle(Palette.muted)
        }
        .padding(.vertical, 20)
    }
}
