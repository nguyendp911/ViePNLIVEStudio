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

    private var snapshot: MonthSummary {
        FinanceEngine.summary(wallets: wallets, records: records)
    }

    var body: some View {
        ZStack {
            WallBackdrop()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    WallSectionHeader(title: "Ví & ngân sách",
                                      description: "Kiểm soát tài sản trong một nơi",
                                      icon: "wallet.bifold.fill")

                    WallSurface {
                        VStack(alignment: .leading, spacing: 15) {
                            WallSectionHeader(title: "Ví tiền của bạn",
                                              description: "\(wallets.count) ví đang được quản lý",
                                              icon: "creditcard.fill")
                            if wallets.isEmpty {
                                Text("Chưa có ví. Hãy bắt đầu bằng tiền mặt hoặc tài khoản ngân hàng.")
                                    .foregroundStyle(Palette.muted)
                                    .font(.subheadline)
                            }
                            ForEach(wallets) { wallet in
                                HStack(spacing: 12) {
                                    Image(systemName: wallet.icon)
                                        .foregroundStyle(Palette.mint)
                                        .frame(width: 43, height: 43)
                                        .background(Palette.mint.opacity(0.12),
                                                    in: RoundedRectangle(cornerRadius: 13))
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(wallet.name)
                                            .font(.subheadline.bold())
                                        Text("Số dư hiện tại")
                                            .font(.caption2)
                                            .foregroundStyle(Palette.muted)
                                    }
                                    Spacer(minLength: 3)
                                    Text(Money.format(FinanceEngine.balance(wallet, records: records)))
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .minimumScaleFactor(0.6)
                                        .lineLimit(1)
                                }
                                if wallet.id != wallets.last?.id {
                                    Rectangle().fill(Palette.softBorder).frame(height: 1)
                                }
                            }
                            Button {
                                addingWallet = true
                            } label: {
                                Label("Tạo thêm ví", systemImage: "plus.circle.fill")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Palette.mint)
                                    .background(Palette.mint.opacity(0.10),
                                                in: RoundedRectangle(cornerRadius: 13))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    WallSurface {
                        VStack(alignment: .leading, spacing: 16) {
                            WallSectionHeader(title: "Ngân sách tháng",
                                              description: "Giới hạn theo từng danh mục",
                                              icon: "chart.pie.fill")
                            if budgets.isEmpty {
                                Text("Đặt hạn mức để RUBIK đánh giá khoản chi chính xác hơn.")
                                    .font(.caption)
                                    .foregroundStyle(Palette.muted)
                            }
                            ForEach(budgets) { item in
                                VStack(alignment: .leading, spacing: 9) {
                                    HStack {
                                        Text(CategoryList.title(item.category))
                                            .font(.subheadline.weight(.semibold))
                                        Spacer()
                                        Text(Money.format(snapshot.groups[item.category] ?? 0))
                                            .foregroundStyle(Palette.muted)
                                            .font(.caption)
                                        Text("/ " + Money.format(item.limit))
                                            .foregroundStyle(.white)
                                            .font(.caption.bold())
                                    }
                                    GeometryReader { geometry in
                                        Capsule().fill(Color.white.opacity(0.09))
                                        Capsule().fill((snapshot.groups[item.category] ?? 0) > item.limit ?
                                                       Palette.blush : Palette.mint)
                                        .frame(width: geometry.size.width * min(1, CGFloat(
                                            Double(snapshot.groups[item.category] ?? 0) /
                                            Double(max(item.limit, 1)))))
                                    }
                                    .frame(height: 7)
                                }
                            }
                            Text("THÊM / SỬA HẠN MỨC")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.6)
                                .foregroundStyle(Palette.muted)
                                .padding(.top, 4)
                            Picker("Danh mục", selection: $category) {
                                ForEach(CategoryList.expenses) { item in
                                    Text(item.label).tag(item.id)
                                }
                            }
                            .tint(Palette.mint)
                            HStack(spacing: 10) {
                                TextField("Hạn mức VND", text: $limitText)
                                    .keyboardType(.numberPad)
                                    .textFieldStyle(.roundedBorder)
                                    .tint(Palette.mint)
                                Button("Lưu") { saveLimit() }
                                    .font(.subheadline.bold())
                                    .buttonStyle(.borderedProminent)
                                    .tint(Palette.mint)
                                    .foregroundStyle(Palette.background)
                            }
                            if !feedback.isEmpty {
                                Text(feedback)
                                    .font(.caption)
                                    .foregroundStyle(Palette.mint)
                            }
                        }
                    }

                    WallSurface {
                        VStack(alignment: .leading, spacing: 9) {
                            Label("Riêng tư trước tiên", systemImage: "lock.shield.fill")
                                .foregroundStyle(Palette.mint)
                                .font(.headline)
                            Text("Dữ liệu được ghi trên iPhone bằng SwiftData. Bản này không gửi giao dịch lên AI bên ngoài hoặc tự kết nối tài khoản ngân hàng.")
                                .foregroundStyle(Palette.muted)
                                .font(.caption)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 34)
            }
        }
        .navigationTitle("Ví & quỹ")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $addingWallet) {
            NavigationStack { AddWalletView() }
        }
    }

    private func saveLimit() {
        guard let newLimit = Money.parse(limitText) else {
            feedback = "Nhập hạn mức lớn hơn 0."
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
            feedback = "RUBIK đã cập nhật hạn mức!"
        } catch {
            feedback = "Lỗi lưu: \(error.localizedDescription)"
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
            Section("Thông tin ví mới") {
                TextField("Tên ví (ví dụ: Tiền mặt)", text: $name)
                TextField("Số dư ban đầu (VND)", text: $openingBalance)
                    .keyboardType(.numberPad)
                Picker("Biểu tượng", selection: $icon) {
                    Label("Ví", systemImage: "wallet.bifold.fill").tag("wallet.bifold.fill")
                    Label("Tiền mặt", systemImage: "banknote.fill").tag("banknote.fill")
                    Label("Ngân hàng", systemImage: "building.columns.fill").tag("building.columns.fill")
                    Label("Thẻ", systemImage: "creditcard.fill").tag("creditcard.fill")
                }
            }
            if !errorMessage.isEmpty {
                Text(errorMessage).foregroundStyle(Palette.blush)
            }
        }
        .scrollContentBackground(.hidden)
        .background(WallBackdrop())
        .navigationTitle("Ví mới")
        .navigationBarTitleDisplayMode(.inline)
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
                    context.insert(Wallet(name: trimmed,
                                          openingBalance: Int64(digits) ?? 0, icon: icon))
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
    let fromRubik: Bool
    let text: String
}

struct RubikChatView: View {
    @Query private var wallets: [Wallet]
    @Query private var records: [LedgerRecord]
    @Query private var budgets: [SpendingBudget]
    @State private var question = ""
    @State private var conversation: [RubikChatMessage] = [
        .init(fromRubik: true, text: "Xin chào! Mình là RUBIK. Bạn muốn biết tháng này đã chi bao nhiêu, số dư ví còn bao nhiêu hay ngân sách đang thế nào?")
    ]

    var body: some View {
        ZStack {
            WallBackdrop()
            VStack(spacing: 0) {
                WallSurface(padding: 8) {
                    HStack(spacing: 1) {
                        RubikRobot(level: .easy, height: 147)
                            .frame(width: 138)
                        VStack(alignment: .leading, spacing: 6) {
                            Label("RUBIK AI", systemImage: "sparkles")
                                .font(.headline)
                                .foregroundStyle(Palette.mint)
                            Text("Người bạn của túi tiền")
                                .font(.subheadline.bold())
                            Text("Hội thoại tài chính offline")
                                .font(.caption)
                                .foregroundStyle(Palette.muted)
                        }
                        Spacer()
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 13) {
                            ForEach(conversation) { item in
                                HStack {
                                    if !item.fromRubik { Spacer(minLength: 30) }
                                    VStack(alignment: .leading, spacing: 9) {
                                        Text(item.text)
                                            .font(.subheadline)
                                            .foregroundStyle(.white)
                                        if item.fromRubik {
                                            Button {
                                                RubikSpeech.say(item.text)
                                            } label: {
                                                Label("Nghe RUBIK", systemImage: "speaker.wave.2")
                                                    .font(.caption2.bold())
                                                    .foregroundStyle(Palette.mint)
                                            }
                                        }
                                    }
                                    .padding(14)
                                    .background(item.fromRubik ? Palette.card :
                                                 Palette.electric.opacity(0.34),
                                                in: RoundedRectangle(cornerRadius: 18))
                                    if item.fromRubik { Spacer(minLength: 30) }
                                }
                                .id(item.id)
                            }
                        }
                        .padding(14)
                    }
                    .onChange(of: conversation.count) { _, _ in
                        if let last = conversation.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }

                HStack(spacing: 9) {
                    TextField("Hỏi RUBIK về tiền bạc...", text: $question)
                        .font(.subheadline)
                        .padding(12)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 13))
                        .onSubmit(send)
                    Button(action: send) {
                        Image(systemName: "arrow.up")
                            .font(.headline.bold())
                            .foregroundStyle(Palette.background)
                            .frame(width: 43, height: 43)
                            .background(Palette.mint, in: RoundedRectangle(cornerRadius: 13))
                    }
                    .disabled(question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 11)
            }
        }
        .navigationTitle("RUBIK")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func send() {
        let text = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        conversation.append(.init(fromRubik: false, text: text))
        conversation.append(.init(fromRubik: true,
                                  text: RubikBrain.answer(text, wallets: wallets,
                                                          records: records, budgets: budgets)))
        question = ""
    }
}
