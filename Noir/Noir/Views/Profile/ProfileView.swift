import SwiftUI
import SwiftData

struct ProfileView: View {
    @AppStorage("hideBalances") private var hideBalances = false
    @Environment(\.modelContext) private var context
    @AppStorage("appearance") private var appearanceRaw = Appearance.dark.rawValue
    @AppStorage("privacyLockOn") private var privacyLockOn = false
    @AppStorage(AppLock.faceIDKey) private var faceIDLogin = true
    @State private var changingPIN = false
    @State private var showLiveMarket = false
    @AppStorage("userName") private var userName = "Потребител"

    @Query(sort: \Account.name) private var accounts: [Account]
    @Query(sort: \AppNotification.date, order: .reverse) private var notifications: [AppNotification]

    @State private var editingAccount: Account?
    @State private var showNameSheet = false
    @State private var showResetDialog = false

    private var mainAccount: Account? { accounts.first { $0.kind == .main } }
    private var investingAccount: Account? { accounts.first { $0.kind == .investing } }
    private var unreadCount: Int { notifications.filter { !$0.isRead }.count }
    private var currentAppearance: Appearance { Appearance(rawValue: appearanceRaw) ?? .dark }
    private var memberYear: String { String(Calendar.current.component(.year, from: Date())) }

    var body: some View {
        NavigationStack {
            ZStack {
                NoirSpotlight(.quiet)
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        header
                        moneySection
                        settingsSection
                        resetSection
                        Text("Noir · всичко е симулирано")
                            .font(NoirFont.secondary)
                            .foregroundStyle(NoirColor.textSecondary)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, NoirLayout.screenMargin)
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle("Профил")
            .navigationDestination(for: ProfileRoute.self) { _ in
                NotificationsListView()
            }
            .sheet(isPresented: $showNameSheet) {
                NameEditSheet(name: $userName)
            }
            .sheet(item: $editingAccount) { account in
                BalanceEditSheet(account: account)
            }
            .confirmationDialog("Да започнеш ли отначало?", isPresented: $showResetDialog,
                                titleVisibility: .visible) {
                Button("Изтрий всичко", role: .destructive) {
                    SampleData.reset(context: context)
                    AppLock.clear()
                }
                Button("Отказ", role: .cancel) {}
            } message: {
                Text("Всички сметки, картите и историята ще се изтрият.")
            }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            MetalMonogram(letter: userName, size: 76)
                .padding(.bottom, 4)
            Button { showNameSheet = true } label: {
                HStack(spacing: 8) {
                    Text(userName)
                        .font(.custom(NoirFont.family, size: 28).weight(.light))
                        .foregroundStyle(NoirColor.textPrimary)
                    Image(systemName: "pencil")
                        .font(.system(size: 13))
                        .foregroundStyle(NoirColor.textSecondary)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Име: \(userName). Промени")
            CapsCaption(text: "Член от \(memberYear)")
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    private var moneySection: some View {
        VStack(alignment: .leading, spacing: 0) {
            CapsCaption(text: "Моите пари").padding(.bottom, 6)
            line
            if let mainAccount {
                moneyRow(title: "Основна сметка", account: mainAccount)
                line
            }
            if let investingAccount {
                moneyRow(title: "За инвестиции", account: investingAccount)
                line
            }
            if mainAccount == nil && investingAccount == nil {
                Text("Няма сметки.")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                    .padding(.vertical, 12)
            }
        }
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            CapsCaption(text: "Настройки").padding(.bottom, 6)
            line
            VStack(alignment: .leading, spacing: 10) {
                Text("Тема")
                    .font(NoirFont.body)
                    .foregroundStyle(NoirColor.textPrimary)
                NoirSegment(options: Appearance.allCases.map { ($0.rawValue, $0.title) },
                            selection: $appearanceRaw)
            }
            .padding(.vertical, 12)
            line
            Toggle(isOn: $privacyLockOn) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Скривай сумите при излизане")
                        .font(NoirFont.body)
                        .foregroundStyle(NoirColor.textPrimary)
                    Text("Показват се само с Face ID")
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textSecondary)
                }
            }
            .tint(NoirColor.accent)
            .frame(minHeight: 48)
            .padding(.vertical, 4)
            line
            if AppLock.biometryAvailable {
                Toggle(isOn: $faceIDLogin) {
                    Text("Вход с \(AppLock.biometryName)")
                        .font(NoirFont.body)
                        .foregroundStyle(NoirColor.textPrimary)
                }
                .tint(NoirColor.accent)
                .frame(minHeight: 48)
                line
            }
            Button { showLiveMarket = true } label: {
                HStack {
                    Text("Истински цени на акциите")
                        .font(NoirFont.body)
                        .foregroundStyle(NoirColor.textPrimary)
                    Spacer()
                    Text(MarketSimulator.shared.isLive ? "Включени" : "Изключени")
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textSecondary)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13))
                        .foregroundStyle(NoirColor.textSecondary)
                }
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $showLiveMarket) {
                LiveMarketSheet()
                    .presentationDetents([.medium, .large])
                    .presentationBackground(NoirColor.sheet)
                    .presentationCornerRadius(NoirLayout.sheetRadius)
            }
            line
            Button { changingPIN = true } label: {
                HStack {
                    Text("Смени ПИН")
                        .font(NoirFont.body)
                        .foregroundStyle(NoirColor.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13))
                        .foregroundStyle(NoirColor.textSecondary)
                }
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .fullScreenCover(isPresented: $changingPIN) {
                CreatePinView(askFaceID: false) { changingPIN = false }
                    .overlay(alignment: .topTrailing) {
                        Button("Отказ") { changingPIN = false }
                            .font(NoirFont.secondary)
                            .foregroundStyle(NoirColor.textSecondary)
                            .padding(20)
                    }
            }
            line
            NavigationLink(value: ProfileRoute.notifications) {
                HStack {
                    Text("Известия")
                        .font(NoirFont.body)
                        .foregroundStyle(NoirColor.textPrimary)
                    Spacer()
                    Text(unreadCount > 0 ? "\(unreadCount) нови" : "Няма нови")
                        .font(NoirFont.secondary)
                        .foregroundStyle(unreadCount > 0 ? NoirColor.accent : NoirColor.textSecondary)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundStyle(NoirColor.textSecondary)
                }
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            line
        }
    }

    private var line: some View {
        Rectangle().fill(NoirColor.divider).frame(height: 1)
    }

    private func moneyRow(title: String, account: Account) -> some View {
        Button { editingAccount = account } label: {
            HStack {
                Text(title)
                    .font(NoirFont.body)
                    .foregroundStyle(NoirColor.textPrimary)
                Spacer()
                Text(MoneyFormat.privacy(MoneyFormat.amount(account.balance, currency: account.currency), hidden: hideBalances))
                    .font(NoirFont.body)
                    .monospacedDigit()
                    .foregroundStyle(NoirColor.textSecondary)
                Image(systemName: "pencil")
                    .font(.system(size: 13))
                    .foregroundStyle(NoirColor.textSecondary)
            }
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(MoneyFormat.privacy(MoneyFormat.amount(account.balance, currency: account.currency), hidden: hideBalances)). Промени")
    }

    private var resetSection: some View {
        Button { showResetDialog = true } label: {
            Text("Започни отначало")
                .font(NoirFont.secondary.weight(.semibold))
                .foregroundStyle(NoirColor.loss)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private enum ProfileRoute: Hashable { case notifications }

/// Notifications list, pushed from the Профил tab.
private struct NotificationsListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \AppNotification.date, order: .reverse) private var notifications: [AppNotification]

    var body: some View {
        ZStack {
            NoirSpotlight(.quiet)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        CapsCaption(text: "Известия")
                        Spacer()
                        if notifications.contains(where: { !$0.isRead }) {
                            UnderlineAction(title: "Прочети всички", isPrimary: true) {
                                for item in notifications { item.isRead = true }
                                try? context.save()
                            }
                        }
                    }
                    .padding(.bottom, 6)
                    if notifications.isEmpty {
                        Text("Няма известия. Когато има нещо ново, ще го видиш тук.")
                            .font(NoirFont.secondary)
                            .foregroundStyle(NoirColor.textSecondary)
                            .padding(.vertical, 16)
                    } else {
                        Rectangle().fill(NoirColor.divider).frame(height: 1)
                        ForEach(notifications) { item in
                            Button {
                                item.isRead = true
                                try? context.save()
                            } label: {
                                notificationRow(item)
                            }
                            .buttonStyle(.plain)
                            Rectangle().fill(NoirColor.divider).frame(height: 1)
                        }
                    }
                }
                .padding(.horizontal, NoirLayout.screenMargin)
                .padding(.vertical, 16)
            }
        }
        .navigationTitle("Известия")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func notificationRow(_ item: AppNotification) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(item.isRead ? Color.clear : NoirColor.accent)
                .frame(width: 8, height: 8)
                .padding(.top, 7)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(NoirFont.body.weight(item.isRead ? .regular : .semibold))
                    .foregroundStyle(NoirColor.textPrimary)
                Text(item.message)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                Text(item.date.formatted(.relative(presentation: .named).locale(Locale(identifier: "bg_BG"))))
                    .font(NoirFont.label)
                    .foregroundStyle(NoirColor.textSecondary)
            }
            Spacer()
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(item.isRead ? "" : "Докосни, за да отбележиш като прочетено")
    }
}

/// Sheet to change the displayed name.
private struct NameEditSheet: View {
    @Binding var name: String
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""

    var body: some View {
        VStack(spacing: 20) {
            SheetHeader(title: "Твоето име")
            TextField("Име", text: $draft)
                .font(NoirFont.section)
                .foregroundStyle(NoirColor.textPrimary)
                .frame(minHeight: 48)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(NoirColor.divider).frame(height: 1)
                }
            let canSave = !draft.trimmingCharacters(in: .whitespaces).isEmpty
            UnderlineAction(title: "Запази", isPrimary: true) {
                name = draft.trimmingCharacters(in: .whitespaces)
                dismiss()
            }
            .disabled(!canSave)
            .opacity(canSave ? 1 : 0.4)
            Spacer()
        }
        .padding(NoirLayout.screenMargin)
        .padding(.top, 8)
        .background(NoirColor.sheet.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationCornerRadius(NoirLayout.sheetRadius)
        .onAppear { draft = name }
    }
}

/// Sheet to overwrite an account balance.
private struct BalanceEditSheet: View {
    let account: Account
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var errorMessage: String?

    private var value: Double? {
        Double(text.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
    }

    var body: some View {
        VStack(spacing: 20) {
            SheetHeader(title: account.name, subtitle: "Колко пари имаш тук?")
            AmountField(label: "Сума", text: $text, currencySymbol: symbol)
            if let errorMessage {
                Text(errorMessage)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.loss)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            UnderlineAction(title: "Запази", isPrimary: true) { save() }
                .disabled((value ?? -1) < 0)
                .opacity((value ?? -1) >= 0 ? 1 : 0.4)
            Spacer()
        }
        .padding(NoirLayout.screenMargin)
        .padding(.top, 8)
        .background(NoirColor.sheet.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationCornerRadius(NoirLayout.sheetRadius)
        .onAppear {
            text = String(format: "%.2f", account.balance).replacingOccurrences(of: ".", with: ",")
        }
    }

    private var symbol: String {
        switch account.currency {
        case "EUR": return "€"
        case "USD": return "$"
        case "GBP": return "£"
        default: return account.currency
        }
    }

    private func save() {
        guard let value else { return }
        do {
            try BankService.setBalance(value, of: account, context: context)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    ProfileView()
}
