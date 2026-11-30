import SwiftUI
import SwiftData
import UIKit

private func currencySymbol(_ code: String) -> String {
    switch code {
    case "EUR": return "€"
    case "USD": return "$"
    case "GBP": return "£"
    case "BGN": return "лв."
    default: return code
    }
}

/// Account chooser shown as a tile with a menu.
private struct AccountPicker: View {
    let label: String
    let accounts: [Account]
    @Binding var selectedID: UUID?

    private var selected: Account? { accounts.first { $0.id == selectedID } }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
            Menu {
                ForEach(accounts) { account in
                    Button("\(account.name) · \(MoneyFormat.amount(account.balance, currency: account.currency))") {
                        selectedID = account.id
                    }
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selected?.name ?? "Избери сметка")
                            .font(NoirFont.body)
                            .foregroundStyle(NoirColor.textPrimary)
                        if let selected {
                            Text(MoneyFormat.amount(selected.balance, currency: selected.currency))
                                .font(NoirFont.secondary)
                                .foregroundStyle(NoirColor.textSecondary)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textSecondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: NoirLayout.buttonHeight)
                .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
            }
        }
    }
}

private struct TextInput: View {
    let label: String
    let placeholder: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
            TextField(placeholder, text: $text)
                .font(NoirFont.body)
                .foregroundStyle(NoirColor.textPrimary)
                .padding(.horizontal, 16)
                .frame(height: NoirLayout.buttonHeight)
                .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
        }
    }
}

struct MoneySheetContent: View {
    let kind: TransferKind

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Account.name) private var accounts: [Account]

    @State private var amountText = ""
    @State private var recipient = ""
    @State private var note = ""
    @State private var fromID: UUID?
    @State private var toID: UUID?
    @State private var errorText: String?
    @State private var successText: String?
    @State private var copied = false

    private let iban = "BG42 NOIR 9234 1000 4821 07"

    private var from: Account? { accounts.first { $0.id == fromID } ?? accounts.first }
    private var to: Account? {
        if let a = accounts.first(where: { $0.id == toID }) { return a }
        return accounts.first { $0.id != from?.id }
    }
    private var amount: Double? { MoneyFormat.parse(amountText) }

    private var title: String {
        switch kind {
        case .send: return "Изпрати"
        case .receive: return "Получи"
        case .add: return "Добави пари"
        case .exchange: return "Обмени"
        }
    }

    private var subtitle: String {
        switch kind {
        case .send: return "Изпрати пари на човек или фирма"
        case .receive: return "Дай своя IBAN, за да получиш превод"
        case .add: return "Зареди сметка с пари"
        case .exchange: return "Премести пари между свои сметки"
        }
    }

    private var buttonTitle: String {
        switch kind {
        case .send: return "Изпрати"
        case .receive: return "Симулирай входящ превод"
        case .add: return "Добави"
        case .exchange: return "Обмени"
        }
    }

    var body: some View {
        ZStack {
            NoirColor.sheet.ignoresSafeArea()
            if let successText {
                successView(successText)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        SheetHeader(title: title, subtitle: subtitle)
                        form
                        if let errorText {
                            Text(errorText)
                                .font(NoirFont.secondary)
                                .foregroundStyle(NoirColor.loss)
                        }
                        PrimaryButton(title: buttonTitle, isEnabled: from != nil, action: submit)
                    }
                    .padding(NoirLayout.screenMargin)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
    }

    @ViewBuilder private var form: some View {
        switch kind {
        case .send:
            TextInput(label: "Получател", placeholder: "Име на получател", text: $recipient)
            AmountField(label: "Сума", text: $amountText, currencySymbol: currencySymbol(from?.currency ?? "EUR"))
            TextInput(label: "Бележка", placeholder: "По желание", text: $note)
            AccountPicker(label: "От сметка", accounts: accounts, selectedID: fromBinding)
        case .receive:
            SurfaceCard {
                Text("Твоят IBAN")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                Text(iban)
                    .font(NoirFont.section)
                    .foregroundStyle(NoirColor.textPrimary)
                SecondaryButton(title: copied ? "Копирано" : "Копирай IBAN") {
                    UIPasteboard.general.string = iban
                    copied = true
                }
            }
            AmountField(label: "Сума на входящия превод", text: $amountText,
                        currencySymbol: currencySymbol(from?.currency ?? "EUR"))
            AccountPicker(label: "Към сметка", accounts: accounts, selectedID: fromBinding)
        case .add:
            AmountField(label: "Сума", text: $amountText, currencySymbol: currencySymbol(from?.currency ?? "EUR"))
            AccountPicker(label: "Към сметка", accounts: accounts, selectedID: fromBinding)
        case .exchange:
            AccountPicker(label: "От сметка", accounts: accounts, selectedID: fromBinding)
            AccountPicker(label: "Към сметка", accounts: accounts, selectedID: toBinding)
            AmountField(label: "Сума", text: $amountText, currencySymbol: currencySymbol(from?.currency ?? "EUR"))
            exchangePreview
        }
    }

    @ViewBuilder private var exchangePreview: some View {
        if let from, let to {
            let rate = BankService.rate(from: from.currency, to: to.currency)
            SurfaceCard {
                HStack {
                    Text("Курс")
                        .foregroundStyle(NoirColor.textSecondary)
                    Spacer()
                    Text("1 \(from.currency) = \(String(format: "%.4f", rate).replacingOccurrences(of: ".", with: ",")) \(to.currency)")
                        .foregroundStyle(NoirColor.textPrimary)
                }
                .font(NoirFont.secondary)
                HStack {
                    Text("Ще получиш")
                        .foregroundStyle(NoirColor.textSecondary)
                    Spacer()
                    Text(MoneyFormat.amount((amount ?? 0) * rate, currency: to.currency))
                        .foregroundStyle(NoirColor.textPrimary)
                }
                .font(NoirFont.body)
            }
        }
    }

    private var fromBinding: Binding<UUID?> {
        Binding(get: { from?.id }, set: { fromID = $0 })
    }
    private var toBinding: Binding<UUID?> {
        Binding(get: { to?.id }, set: { toID = $0 })
    }

    private func successView(_ text: String) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(NoirColor.income)
            Text("Успешно")
                .font(NoirFont.screenTitle)
                .foregroundStyle(NoirColor.textPrimary)
            Text(text)
                .font(NoirFont.body)
                .foregroundStyle(NoirColor.textSecondary)
                .multilineTextAlignment(.center)
            Spacer()
            PrimaryButton(title: "Готово") { dismiss() }
        }
        .padding(NoirLayout.screenMargin)
    }

    private func submit() {
        errorText = nil
        guard let from else { errorText = "Избери сметка."; return }
        guard let value = amount, value > 0 else { errorText = BankError.invalidAmount.errorDescription; return }
        do {
            switch kind {
            case .send:
                try BankService.send(value, to: recipient, from: from, note: note, context: context)
                successText = "Изпратени \(MoneyFormat.amount(value, currency: from.currency)) на \(recipient)."
            case .receive:
                try BankService.receive(value, from: "", to: from, context: context)
                successText = "Получени \(MoneyFormat.amount(value, currency: from.currency)) в \(from.name)."
            case .add:
                try BankService.addMoney(value, to: from, context: context)
                successText = "Добавени \(MoneyFormat.amount(value, currency: from.currency)) в \(from.name)."
            case .exchange:
                guard let to else { errorText = BankError.sameAccount.errorDescription; return }
                try BankService.exchange(value, from: from, to: to, context: context)
                let got = value * BankService.rate(from: from.currency, to: to.currency)
                successText = "Обменени \(MoneyFormat.amount(value, currency: from.currency)) в \(MoneyFormat.amount(got, currency: to.currency))."
            }
        } catch {
            errorText = error.localizedDescription
        }
    }
}
