import SwiftUI
import SwiftData

struct EntryRow: View {
    let record: LedgerRecord

    var body: some View {
        HStack(spacing: 11) {
            Image(systemName: record.kind == .transfer ? "arrow.left.arrow.right" : CategoryList.icon(record.category))
                .foregroundStyle(record.kind.tint)
                .frame(width: 40, height: 40)
                .background(record.kind.tint.opacity(0.14),
                            in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(record.memo.isEmpty ? CategoryList.title(record.category) : record.memo)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Text("\(CategoryList.title(record.category)) · \(record.date, format: .dateTime.day().month().year())")
                    .font(.caption)
                    .foregroundStyle(Palette.muted)
            }
            Spacer(minLength: 4)
            Text("\(record.kind == .expense ? "−" : record.kind == .income ? "+" : "⇄")\(Money.format(record.amount))")
                .font(.subheadline.bold())
                .foregroundStyle(record.kind.tint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \LedgerRecord.date, order: .reverse) private var records: [LedgerRecord]
    @State private var selected = "all"
    @State private var search = ""

    private var filtered: [LedgerRecord] {
        records.filter { item in
            (selected == "all" || item.kindRaw == selected) &&
            (search.isEmpty ||
                item.memo.localizedCaseInsensitiveContains(search) ||
                CategoryList.title(item.category).localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        VStack {
            Picker("Loại giao dịch", selection: $selected) {
                Text("Tất cả").tag("all")
                Text("Chi").tag("expense")
                Text("Thu").tag("income")
                Text("Chuyển").tag("transfer")
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            List {
                if filtered.isEmpty {
                    ContentUnavailableView("Chưa có giao dịch", systemImage: "tray")
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(filtered) { item in
                        EntryRow(record: item)
                            .listRowBackground(Palette.card)
                    }
                    .onDelete { indices in
                        for index in indices { context.delete(filtered[index]) }
                        try? context.save()
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle("Lịch sử")
        .searchable(text: $search, prompt: "Tìm giao dịch")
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
    private var wallet: Wallet? { wallets.first { $0.id == walletID } }

    private var verdict: RubikVerdict? {
        guard let wallet, amount > 0 else { return nil }
        return RubikBrain.review(amount: amount, kind: kind, category: category,
                                 wallet: wallet, records: records, budgets: budgets,
                                 transactionDate: date)
    }

    private var canSave: Bool {
        guard amount > 0, walletID != nil else { return false }
        if kind == .transfer {
            return destinationID != nil && destinationID != walletID
        }
        return true
    }

    var body: some View {
        Form {
            Section("Giao dịch") {
                Picker("Loại", selection: $kind) {
                    ForEach(RecordKind.allCases) { item in
                        Text(item.label).tag(item)
                    }
                }
                Picker("Ví nguồn", selection: $walletID) {
                    Text("Chọn ví").tag(nil as UUID?)
                    ForEach(wallets) { item in
                        Text(item.name).tag(Optional(item.id))
                    }
                }
                if kind == .transfer {
                    Picker("Ví đích", selection: $destinationID) {
                        Text("Chọn ví").tag(nil as UUID?)
                        ForEach(wallets) { item in
                            Text(item.name).tag(Optional(item.id))
                        }
                    }
                }
                HStack {
                    Text("Số tiền (VND)")
                    Spacer()
                    TextField("150000", text: $amountText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                }
                if kind != .transfer {
                    Picker("Danh mục", selection: $category) {
                        ForEach(kind == .expense ? CategoryList.expenses : CategoryList.incomes,
                                id: \.id) { item in
                            Text(item.label).tag(item.id)
                        }
                    }
                }
                TextField("Ghi chú (tùy chọn)", text: $memo)
                DatePicker("Ngày", selection: $date, displayedComponents: .date)
            }

            if let verdict {
                Section("RUBIK đánh giá") {
                    RubikCard(verdict: verdict)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }

            Section {
                Button {
                    if verdict?.level == .hard && kind == .expense {
                        showHardConfirmation = true
                    } else {
                        save()
                    }
                } label: {
                    Label("Lưu giao dịch", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .disabled(!canSave)

                if !feedback.isEmpty {
                    Text(feedback).font(.footnote).foregroundStyle(Palette.mint)
                }
                if wallets.isEmpty {
                    Text("Hãy tạo một ví trong tab Ví & quỹ trước khi ghi giao dịch.")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle("Ghi thu chi")
        .onAppear {
            if walletID == nil { walletID = wallets.first?.id }
        }
        .onChange(of: wallets.count) { _, _ in
            if walletID == nil { walletID = wallets.first?.id }
        }
        .onChange(of: kind) { _, newKind in
            category = newKind == .income ? "salary" : "food"
        }
        .alert("RUBIK muốn bạn cân nhắc", isPresented: $showHardConfirmation) {
            Button("Vẫn lưu") { save() }
            Button("Xem lại", role: .cancel) { }
        } message: {
            Text(verdict?.reason ?? "Khoản chi có thể ảnh hưởng ngân sách.")
        }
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
            feedback = "Đã lưu \(Money.format(amount)). RUBIK đã cập nhật số dư!"
            amountText = ""
            memo = ""
            dismiss()
        } catch {
            feedback = "Không thể lưu giao dịch: \(error.localizedDescription)"
        }
    }
}
