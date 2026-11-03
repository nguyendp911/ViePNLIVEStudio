import SwiftUI
import SwiftData

struct EntryRow: View {
    let record: LedgerRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: record.kind == .transfer ?
                  "arrow.left.arrow.right" : CategoryList.icon(record.category))
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(record.kind.tint)
                .frame(width: 43, height: 43)
                .background(record.kind.tint.opacity(0.13),
                            in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 5) {
                Text(record.memo.isEmpty ? (record.kind == .transfer ?
                     "Chuyển giữa các ví" : CategoryList.title(record.category)) : record.memo)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\(record.kind.label) · \(record.date, format: .dateTime.day().month().year())")
                    .font(.caption2)
                    .foregroundStyle(Palette.muted)
            }
            Spacer(minLength: 3)
            Text("\(record.kind == .expense ? "−" : record.kind == .income ? "+" : "⇄")\(Money.format(record.amount))")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(record.kind.tint)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .padding(.vertical, 4)
    }
}

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \LedgerRecord.date, order: .reverse) private var records: [LedgerRecord]
    @State private var selected = "all"
    @State private var search = ""
    @State private var deleteTarget: LedgerRecord?

    private var filtered: [LedgerRecord] {
        records.filter { item in
            (selected == "all" || item.kindRaw == selected) &&
            (search.isEmpty ||
             item.memo.localizedCaseInsensitiveContains(search) ||
             CategoryList.title(item.category).localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        ZStack {
            WallBackdrop()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 19) {
                    WallSectionHeader(title: "Dòng tiền của bạn",
                                      description: "Tất cả khoản thu, chi và chuyển ví",
                                      icon: "arrow.left.arrow.right")
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(Palette.muted)
                        TextField("Tìm giao dịch, danh mục...", text: $search)
                            .font(.subheadline)
                            .tint(Palette.mint)
                            .foregroundStyle(.white)
                    }
                    .padding(14)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14))
                    HStack(spacing: 6) {
                        filterChip("Tất cả", "all")
                        filterChip("Chi tiêu", "expense")
                        filterChip("Thu nhập", "income")
                        filterChip("Chuyển ví", "transfer")
                    }
                    if filtered.isEmpty {
                        WallSurface {
                            VStack(spacing: 12) {
                                Image(systemName: "tray.fill")
                                    .font(.system(size: 32))
                                    .foregroundStyle(Palette.mint)
                                Text("Chưa có giao dịch phù hợp")
                                    .font(.subheadline)
                                    .foregroundStyle(Palette.muted)
                            }
                            .frame(maxWidth: .infinity, minHeight: 135)
                        }
                    } else {
                        WallSurface {
                            VStack(spacing: 12) {
                                ForEach(filtered) { item in
                                    EntryRow(record: item)
                                        .contextMenu {
                                            Button("Xóa giao dịch", systemImage: "trash",
                                                   role: .destructive) {
                                                deleteTarget = item
                                            }
                                        }
                                    if item.id != filtered.last?.id {
                                        Rectangle().fill(Palette.softBorder).frame(height: 1)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 36)
            }
        }
        .navigationTitle("Lịch sử")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Xóa giao dịch này?", isPresented: Binding(
            get: { deleteTarget != nil },
            set: { if !$0 { deleteTarget = nil } }
        )) {
            Button("Xóa", role: .destructive) {
                if let deleteTarget {
                    context.delete(deleteTarget)
                    try? context.save()
                }
                deleteTarget = nil
            }
            Button("Hủy", role: .cancel) { deleteTarget = nil }
        } message: {
            Text("Số dư các ví và báo cáo sẽ được tính lại.")
        }
    }

    private func filterChip(_ label: String, _ value: String) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.16)) { selected = value }
        } label: {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(selected == value ? Palette.background : Palette.muted)
                .padding(.horizontal, 11)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(selected == value ? Palette.mint : Palette.card,
                            in: RoundedRectangle(cornerRadius: 11))
        }
        .buttonStyle(.plain)
    }
}

struct EntryFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var wallets: [Wallet]
    @Query private var records: [LedgerRecord]
    @Query private var budgets: [SpendingBudget]

    @State private var kind: RecordKind = .expense
    @State private var amountText = ""
    @State private var category = "food"
    @State private var memo = ""
    @State private var walletID: UUID?
    @State private var destinationID: UUID?
    @State private var date = Date()
    @State private var showHardConfirmation = false
    @State private var feedback = ""

    private var amount: Int64 { Money.parse(amountText) ?? 0 }
    private var selectedWallet: Wallet? { wallets.first { $0.id == walletID } }
    private var verdict: RubikVerdict? {
        guard let selectedWallet, amount > 0 else { return nil }
        return RubikBrain.review(amount: amount, kind: kind, category: category,
                                 wallet: selectedWallet, records: records,
                                 budgets: budgets, transactionDate: date)
    }
    private var canSave: Bool {
        guard amount > 0, walletID != nil else { return false }
        return kind != .transfer || (destinationID != nil && destinationID != walletID)
    }

    var body: some View {
        ZStack {
            WallBackdrop()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 19) {
                    WallSectionHeader(title: "Ghi giao dịch",
                                      description: "Nhanh gọn, chính xác, có RUBIK phân tích",
                                      icon: "square.and.pencil")
                    HStack(spacing: 8) {
                        ForEach(RecordKind.allCases) { value in
                            Button {
                                withAnimation { kind = value }
                            } label: {
                                VStack(spacing: 7) {
                                    Image(systemName: value.icon)
                                        .font(.title3)
                                    Text(value.label)
                                        .font(.caption.weight(.semibold))
                                }
                                .foregroundStyle(kind == value ? Palette.background : Palette.muted)
                                .frame(maxWidth: .infinity, minHeight: 74)
                                .background(kind == value ? Palette.mint : Palette.card,
                                            in: RoundedRectangle(cornerRadius: 15))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    WallSurface {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("SỐ TIỀN (VND)")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(2)
                                .foregroundStyle(Palette.muted)
                            HStack(alignment: .firstTextBaseline) {
                                TextField("0", text: $amountText)
                                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                                    .keyboardType(.numberPad)
                                    .tint(Palette.mint)
                                Text("₫")
                                    .font(.title2.bold())
                                    .foregroundStyle(Palette.mint)
                            }
                            Rectangle().fill(Palette.softBorder).frame(height: 1)
                            Text("RUBIK sẽ phân tích khi bạn nhập số tiền")
                                .font(.caption)
                                .foregroundStyle(Palette.muted)
                        }
                    }
                    WallSurface {
                        VStack(alignment: .leading, spacing: 14) {
                            entryPickerTitle("Ví thanh toán", icon: "wallet.bifold.fill")
                            Picker("Ví thanh toán", selection: $walletID) {
                                Text("Chọn ví").tag(nil as UUID?)
                                ForEach(wallets) { wallet in
                                    Text(wallet.name).tag(Optional(wallet.id))
                                }
                            }
                            .tint(Palette.mint)

                            if kind == .transfer {
                                Divider().overlay(Palette.softBorder)
                                entryPickerTitle("Chuyển đến ví", icon: "arrow.right.circle")
                                Picker("Ví đích", selection: $destinationID) {
                                    Text("Chọn ví").tag(nil as UUID?)
                                    ForEach(wallets) { wallet in
                                        Text(wallet.name).tag(Optional(wallet.id))
                                    }
                                }
                                .tint(Palette.mint)
                            } else {
                                Divider().overlay(Palette.softBorder)
                                entryPickerTitle("Danh mục", icon: "square.grid.2x2.fill")
                                Picker("Danh mục", selection: $category) {
                                    ForEach(kind == .income ? CategoryList.incomes :
                                            CategoryList.expenses, id: \.id) { category in
                                        Text(category.label).tag(category.id)
                                    }
                                }
                                .tint(Palette.mint)
                            }
                            Divider().overlay(Palette.softBorder)
                            entryPickerTitle("Ghi chú", icon: "text.bubble")
                            TextField("Ví dụ: Cà phê sáng", text: $memo)
                                .textFieldStyle(.plain)
                                .tint(Palette.mint)
                            Divider().overlay(Palette.softBorder)
                            DatePicker("Ngày giao dịch", selection: $date, displayedComponents: .date)
                                .tint(Palette.mint)
                                .font(.subheadline)
                        }
                    }
                    if let verdict {
                        RubikCard(verdict: verdict)
                    }
                    if wallets.isEmpty {
                        Text("Tạo ví tại tab Ví & quỹ trước khi thêm giao dịch.")
                            .font(.caption)
                            .foregroundStyle(Palette.gold)
                    }
                    WallPrimaryButton(title: "Lưu giao dịch", icon: "checkmark.circle.fill") {
                        if verdict?.level == .hard && kind == .expense {
                            showHardConfirmation = true
                        } else {
                            save()
                        }
                    }
                    .disabled(!canSave)
                    .opacity(canSave ? 1 : 0.45)
                    if !feedback.isEmpty {
                        Text(feedback)
                            .font(.footnote)
                            .foregroundStyle(Palette.mint)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 34)
            }
        }
        .navigationTitle("Thêm giao dịch")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if walletID == nil { walletID = wallets.first?.id }
        }
        .onChange(of: wallets.count) { _, _ in
            if walletID == nil { walletID = wallets.first?.id }
        }
        .onChange(of: kind) { _, value in
            category = value == .income ? "salary" : "food"
        }
        .alert("RUBIK muốn bạn cân nhắc", isPresented: $showHardConfirmation) {
            Button("Vẫn lưu") { save() }
            Button("Xem lại", role: .cancel) {}
        } message: {
            Text(verdict?.reason ?? "Khoản chi có thể ảnh hưởng ngân sách của bạn.")
        }
    }

    private func entryPickerTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Palette.muted)
    }

    private func save() {
        guard canSave, let walletID else { return }
        context.insert(LedgerRecord(kind: kind, amount: amount,
                                    category: kind == .transfer ? "transfer" : category,
                                    memo: memo.trimmingCharacters(in: .whitespacesAndNewlines),
                                    fromWallet: walletID,
                                    toWallet: kind == .transfer ? destinationID : nil,
                                    date: date))
        do {
            try context.save()
            feedback = "Đã ghi \(Money.format(amount))."
            amountText = ""
            memo = ""
            dismiss()
        } catch {
            feedback = "Lỗi lưu: \(error.localizedDescription)"
        }
    }
}
