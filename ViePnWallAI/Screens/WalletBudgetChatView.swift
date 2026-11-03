import SwiftUI
import SwiftData

struct WalletBudgetView: View {
    @Environment(\.modelContext) private var context
    @Query private var wallets: [Wallet]
    @Query private var budgets: [SpendingBudget]
    @Query private var records: [LedgerRecord]
    @State private var addingWallet = false
    @State private var category = "food"
    @State private var limitText = ""
    @State private var feedback = ""

    var body: some View {
        List {
            Section {
                ForEach(wallets) { item in
                    HStack(spacing: 12) {
                        Image(systemName: item.icon)
                            .foregroundStyle(Palette.mint)
                            .frame(width: 34)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name).font(.headline)
                            Text("Số dư hiện tại").font(.caption).foregroundStyle(Palette.muted)
                        }
                        Spacer()
                        Text(Money.format(FinanceEngine.balance(item, records: records)))
                            .font(.subheadline.bold())
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)
                    }
                }
                Button {
                    addingWallet = true
                } label: {
                    Label("Thêm ví mới", systemImage: "plus.circle")
                }
            } header: {
                Text("Các ví")
            } footer: {
                Text("Số dư mỗi ví được tính từ số dư ban đầu cộng trừ các giao dịch.")
            }

            Section("Ngân sách tháng theo danh mục") {
                ForEach(budgets) { item in
                    HStack {
                        Text(CategoryList.title(item.category))
                        Spacer()
                        Text(Money.format(item.limit))
                            .foregroundStyle(Palette.mint)
                    }
                }
                Picker("Danh mục", selection: $category) {
                    ForEach(CategoryList.expenses, id: \.id) { item in
                        Text(item.label).tag(item.id)
                    }
                }
                TextField("Hạn mức mỗi tháng (VND)", text: $limitText)
                    .keyboardType(.numberPad)
                Button("Lưu hạn mức") {
                    guard let newLimit = Money.parse(limitText) else {
                        feedback = "Nhập hạn mức hợp lệ lớn hơn 0."
                        return
                    }
                    if let existing = budgets.first(where: { $0.category == category }) {
                        existing.limit = newLimit
                    } else {
                        context.insert(SpendingBudget(category: category, limit: newLimit))
                    }
                    do {
                        try context.save()
                        limitText = ""
                        feedback = "Đã cập nhật ngân sách."
                    } catch {
                        feedback = "Lỗi lưu: \(error.localizedDescription)"
                    }
                }
                if !feedback.isEmpty {
                    Text(feedback).font(.caption).foregroundStyle(Palette.mint)
                }
            }

            Section("Quyền riêng tư") {
                Label("Dữ liệu hiện được lưu trên iPhone bằng SwiftData", systemImage: "lock.shield")
                Text("Bản MVP chưa tự kết nối ngân hàng và chưa gửi giao dịch tới dịch vụ AI bên ngoài.")
                    .font(.caption)
                    .foregroundStyle(Palette.muted)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle("Ví & ngân sách")
        .sheet(isPresented: $addingWallet) {
            NavigationStack {
                AddWalletView()
            }
        }
    }
}

private struct AddWalletView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var openingBalance = ""
    @State private var icon = "wallet.bifold.fill"
    @State private var errorMessage = ""

    var body: some View {
        Form {
            TextField("Tên ví (ví dụ: Vietcombank)", text: $name)
            TextField("Số dư ban đầu, có thể bằng 0", text: $openingBalance)
                .keyboardType(.numberPad)
            Picker("Biểu tượng", selection: $icon) {
                Label("Ví", systemImage: "wallet.bifold.fill").tag("wallet.bifold.fill")
                Label("Tiền mặt", systemImage: "banknote.fill").tag("banknote.fill")
                Label("Ngân hàng", systemImage: "building.columns.fill").tag("building.columns.fill")
                Label("Thẻ", systemImage: "creditcard.fill").tag("creditcard.fill")
            }
            if !errorMessage.isEmpty {
                Text(errorMessage).foregroundStyle(.red)
            }
        }
        .navigationTitle("Thêm ví")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Hủy") { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Lưu") {
                    let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else {
                        errorMessage = "Vui lòng nhập tên ví."
                        return
                    }
                    let digits = String(openingBalance.filter { $0.isASCII && $0.isNumber })
                    guard digits.isEmpty || Int64(digits) != nil else {
                        errorMessage = "Số dư ban đầu không hợp lệ."
                        return
                    }
                    context.insert(Wallet(name: trimmed, openingBalance: Int64(digits) ?? 0, icon: icon))
                    do {
                        try context.save()
                        dismiss()
                    } catch {
                        errorMessage = error.localizedDescription
                    }
                }
            }
        }
    }
}

private struct RubikChatMessage: Identifiable {
    let id = UUID()
    let isRubik: Bool
    let text: String
}

struct RubikChatView: View {
    @Query private var wallets: [Wallet]
    @Query private var records: [LedgerRecord]
    @Query private var budgets: [SpendingBudget]
    @State private var question = ""
    @State private var conversation: [RubikChatMessage] = [
        .init(isRubik: true,
              text: "Chào bạn! Mình là RUBIK. Hãy thử hỏi: 'Tháng này tôi chi bao nhiêu?' hoặc 'Số dư còn bao nhiêu?'")
    ]

    var body: some View {
        VStack(spacing: 10) {
            RubikRobot(level: .easy, height: 180)
                .frame(maxWidth: .infinity)
            Text("RUBIK · Trợ lý tài chính")
                .font(.headline)
            Text("Chế độ phản hồi offline, chưa dùng API AI bên ngoài")
                .font(.caption)
                .foregroundStyle(Palette.muted)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(conversation) { item in
                            HStack {
                                if !item.isRubik { Spacer(minLength: 32) }
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(item.text)
                                        .font(.subheadline)
                                    if item.isRubik {
                                        Button {
                                            RubikSpeech.say(item.text)
                                        } label: {
                                            Label("Nghe", systemImage: "speaker.wave.2")
                                                .font(.caption2)
                                        }
                                    }
                                }
                                .padding(12)
                                .background(item.isRubik ? Palette.card : Palette.mint.opacity(0.22),
                                            in: RoundedRectangle(cornerRadius: 14))
                                if item.isRubik { Spacer(minLength: 32) }
                            }
                            .id(item.id)
                        }
                    }
                    .padding(.horizontal, 12)
                }
                .onChange(of: conversation.count) { _, _ in
                    if let last = conversation.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            HStack {
                TextField("Hỏi RUBIK về thu chi...", text: $question)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(send)
                Button(action: send) {
                    Image(systemName: "paperplane.fill")
                        .padding(8)
                }
                .disabled(question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle("RUBIK AI")
    }

    private func send() {
        let text = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        conversation.append(.init(isRubik: false, text: text))
        conversation.append(.init(isRubik: true,
                                  text: RubikBrain.answer(text, wallets: wallets,
                                                          records: records, budgets: budgets)))
        question = ""
    }
}
