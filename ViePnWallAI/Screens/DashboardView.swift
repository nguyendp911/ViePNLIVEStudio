import SwiftUI
import SwiftData
import Charts

private struct CategoryBar: Identifiable {
    let id: String
    let title: String
    let amount: Int64
}

struct DashboardView: View {
    @Query(sort: \LedgerRecord.date, order: .reverse) private var records: [LedgerRecord]
    @Query private var wallets: [Wallet]
    @Query private var budgets: [SpendingBudget]
    @State private var showingAdd = false

    private var snapshot: MonthSummary {
        FinanceEngine.summary(wallets: wallets, records: records)
    }

    private var bars: [CategoryBar] {
        snapshot.groups.map {
            CategoryBar(id: $0.key, title: CategoryList.title($0.key), amount: $0.value)
        }
        .sorted { $0.amount > $1.amount }
        .prefix(6)
        .map { $0 }
    }

    private var verdict: RubikVerdict {
        guard let expense = records.first(where: { $0.kind == .expense }),
              let wallet = wallets.first(where: { $0.id == expense.fromWallet }) else {
            return RubikVerdict(level: .easy,
                                message: "Xin chào! RUBIK là robot đồng hành cùng bạn quản lý tiền bạc.",
                                reason: "Ghi giao dịch đầu tiên để RUBIK bắt đầu phân tích.")
        }
        let before = records.filter { $0.id != expense.id && $0.date <= expense.date }
        return RubikBrain.review(amount: expense.amount, kind: .expense,
                                 category: expense.category, wallet: wallet,
                                 records: before, budgets: budgets,
                                 transactionDate: expense.date)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                Text(Date.now, format: .dateTime.day().month(.wide).year())
                    .foregroundStyle(Palette.muted)
                    .font(.footnote)

                VStack(alignment: .leading, spacing: 13) {
                    Label("Tổng số dư các ví", systemImage: "wallet.bifold.fill")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                    Text(Money.format(snapshot.balance))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.65)
                        .lineLimit(1)
                    Text("Tính từ số dư ban đầu và các giao dịch đã lưu")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.65))
                }
                .padding(22)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    LinearGradient(colors: [
                        Color(red: 0.10, green: 0.45, blue: 0.52),
                        Color(red: 0.13, green: 0.22, blue: 0.44)
                    ], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 22)
                )

                HStack(spacing: 12) {
                    amountCard("Thu tháng này", amount: snapshot.income,
                               icon: "arrow.down.left", color: Palette.mint)
                    amountCard("Chi tháng này", amount: snapshot.expense,
                               icon: "arrow.up.right", color: .orange)
                }

                Button {
                    showingAdd = true
                } label: {
                    Label("Ghi khoản chi / thu mới", systemImage: "plus.circle.fill")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Palette.mint)
                .foregroundStyle(Palette.background)

                RubikCard(verdict: verdict)

                VStack(alignment: .leading, spacing: 14) {
                    Text("Chi theo danh mục").font(.headline)
                    if bars.isEmpty {
                        Text("Chưa có khoản chi trong tháng này.")
                            .foregroundStyle(Palette.muted)
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, minHeight: 100)
                    } else {
                        Chart(bars) { item in
                            BarMark(
                                x: .value("Danh mục", item.title),
                                y: .value("VND", Double(item.amount))
                            )
                            .foregroundStyle(Palette.mint)
                            .cornerRadius(5)
                        }
                        .frame(height: 210)
                        .chartYAxis { AxisMarks(position: .leading) }
                    }
                }
                .wallCard()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Giao dịch gần đây").font(.headline)
                    if records.isEmpty {
                        Text("Chưa có giao dịch. Bắt đầu ghi chép để theo dõi tài chính nhé!")
                            .font(.subheadline)
                            .foregroundStyle(Palette.muted)
                    } else {
                        ForEach(Array(records.prefix(5))) { record in
                            EntryRow(record: record)
                            if record.id != records.prefix(5).last?.id { Divider() }
                        }
                    }
                }
                .wallCard()
            }
            .padding(16)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle("ViePn Wall-AI")
        .sheet(isPresented: $showingAdd) {
            NavigationStack {
                EntryFormView()
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Đóng") { showingAdd = false }
                        }
                    }
            }
        }
    }

    private func amountCard(_ title: String, amount: Int64, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(Money.format(amount))
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .wallCard()
    }
}
