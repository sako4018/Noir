import SwiftUI
import SwiftData

struct ProfileView: View {
    @AppStorage("hideBalances") private var hideBalances = false
    @Environment(\.modelContext) private var context
    @AppStorage("appearance") private var appearanceRaw = Appearance.dark.rawValue
    @AppStorage("privacyLockOn") private var privacyLockOn = false
    @AppStorage("userName") private var userName = "Потребител"

    @Query(sort: \Account.name) private var accounts: [Account]
    @Query(sort: \AppNotification.date, order: .reverse) private var notifications: [AppNotification]

    @State private var editingAccount: Account?
    @State private var showNameSheet = false
    @State private var showResetDialog = false

    private var mainAccount: Account? { accounts.first { $0.kind == .main } }
    private var investingAccount: Account? { accounts.first { $0.kind == .investing } }

    private var initials: String {
        let letters = userName.split(separator: " ").prefix(2).compactMap { $0.first }
        let text = String(letters).uppercased()
        return text.isEmpty ? "?" : text
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoirColor.background.ignoresSafeArea()
                BackgroundLines().ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        header
                        themeSection
                        moneySection
                        privacySection
                        notificationsSection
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
                }
                Button("Отказ", role: .cancel) {}
            } message: {
                Text("Всички сметки, картите и историята ще се изтрият.")
            }
        }
    }

    private var header: some View {
        Button { showNameSheet = true } label: {
            VStack(spacing: 12) {
                Text(initials)
                    .font(NoirFont.amount)
                    .foregroundStyle(.white)
                    .frame(width: 96, height: 96)
                    .background(NoirColor.accent, in: Circle())
                HStack(spacing: 8) {
                    Text(userName)
                        .font(NoirFont.screenTitle)
                        .foregroundStyle(NoirColor.textPrimary)
                    Image(systemName: "pencil")
                        .foregroundStyle(NoirColor.textSecondary)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Име: \(userName). Промени")
    }

    private var themeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Тема")
            Picker("Тема", selection: $appearanceRaw) {
                ForEach(Appearance.allCases) { item in
                    Text(item.title).tag(item.rawValue)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var moneySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Моите пари")
            SurfaceCard {
                if let mainAccount {
                    moneyRow(title: "Основна сметка", account: mainAccount)
                }
                if mainAccount != nil, investingAccount != nil {
                    Divider().overlay(NoirColor.divider)
                }
                if let investingAccount {
                    moneyRow(title: "Пари за инвестиции", account: investingAccount)
                }
                if mainAccount == nil && investingAccount == nil {
                    Text("Няма сметки.")
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textSecondary)
                }
            }
        }
    }

    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Поверителност")
            SurfaceCard {
                Toggle(isOn: $privacyLockOn) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Скривай сумите при излизане")
                            .font(NoirFont.body)
                            .foregroundStyle(NoirColor.textPrimary)
                        Text("Показват се отново само с Face ID.")
                            .font(NoirFont.secondary)
                            .foregroundStyle(NoirColor.textSecondary)
                    }
                }
                .tint(NoirColor.accent)
                .frame(minHeight: 44)
            }
        }
    }

    private func moneyRow(title: String, account: Account) -> some View {
        Button { editingAccount = account } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(NoirFont.body)
                        .foregroundStyle(NoirColor.textPrimary)
                    Text(MoneyFormat.privacy(MoneyFormat.amount(account.balance, currency: account.currency), hidden: hideBalances))
                        .font(NoirFont.secondary)
                        .monospacedDigit()
                        .foregroundStyle(NoirColor.textSecondary)
                }
                Spacer()
                Image(systemName: "pencil")
                    .foregroundStyle(NoirColor.textSecondary)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var notificationsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Известия",
                          actionTitle: notifications.contains { !$0.isRead } ? "Прочети всички" : nil) {
                for item in notifications { item.isRead = true }
                try? context.save()
            }
            if notifications.isEmpty {
                EmptyStateView(systemImage: "bell", title: "Няма известия",
                               message: "Когато има нещо ново, ще го видиш тук.")
            } else {
                SurfaceCard {
                    ForEach(notifications) { item in
                        Button {
                            item.isRead = true
                            try? context.save()
                        } label: {
                            notificationRow(item)
                        }
                        .buttonStyle(.plain)
                        if item.id != notifications.last?.id {
                            Divider().overlay(NoirColor.divider)
                        }
                    }
                }
            }
        }
    }

    private func notificationRow(_ item: AppNotification) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(item.isRead ? Color.clear : NoirColor.accent)
                .frame(width: 10, height: 10)
                .padding(.top, 6)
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
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(item.isRead ? "" : "Докосни, за да отбележиш като прочетено")
    }

    private var resetSection: some View {
        Button { showResetDialog = true } label: {
            Text("Започни отначало")
                .font(NoirFont.body.weight(.semibold))
                .foregroundStyle(NoirColor.loss)
                .frame(maxWidth: .infinity)
                .frame(height: NoirLayout.buttonHeight)
                .background(NoirColor.tile, in: Capsule())
        }
        .buttonStyle(.plain)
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
                .padding(.horizontal, 16)
                .frame(height: NoirLayout.buttonHeight)
                .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
            PrimaryButton(title: "Запази",
                          isEnabled: !draft.trimmingCharacters(in: .whitespaces).isEmpty) {
                name = draft.trimmingCharacters(in: .whitespaces)
                dismiss()
            }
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
            PrimaryButton(title: "Запази", isEnabled: (value ?? -1) >= 0) { save() }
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
