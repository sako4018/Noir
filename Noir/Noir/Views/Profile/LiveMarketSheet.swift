import SwiftUI
import SwiftData

/// Profile → "Истински цени": paste the Finnhub key to switch Акции to real prices.
/// The practice portfolio starts again with the same amount of money.
struct LiveMarketSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var accounts: [Account]
    @Query private var holdings: [Holding]
    @State private var key = ""
    @State private var historyKey = ""
    @State private var historySaved = MarketKeyStore.historyKey != nil
    @State private var working = false
    @State private var problem: String?
    private let market = MarketSimulator.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SheetHeader(title: "Истински цени",
                        subtitle: market.isLive ? "Свързано с Finnhub" : "Цени от борсата на живо (САЩ)")
            if market.isLive {
                Text("Акциите показват истински цени. Купуваш и продаваш с пари за упражнения.")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                VStack(alignment: .leading, spacing: 8) {
                    CapsCaption(text: "История за графиките · Twelve Data")
                    if historySaved {
                        HStack {
                            Text("Свързано — истински ден, месец, година")
                                .font(NoirFont.secondary)
                                .foregroundStyle(NoirColor.textPrimary)
                            Spacer()
                            Button("Махни") {
                                MarketKeyStore.removeHistoryKey()
                                historySaved = false
                            }
                            .font(NoirFont.secondary)
                            .foregroundStyle(NoirColor.textSecondary)
                        }
                    } else {
                        SecureField("Twelve Data API key", text: $historyKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(NoirFont.body)
                            .padding(14)
                            .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
                        PrimaryButton(title: working ? "Проверка…" : "Свържи историята") { connectHistory() }
                            .disabled(historyKey.trimmingCharacters(in: .whitespaces).isEmpty || working)
                    }
                    if let problem {
                        Text(problem).font(NoirFont.secondary).foregroundStyle(NoirColor.loss)
                    }
                }
                .padding(.top, 8)
                Button("Изключи и върни симулираните цени", role: .destructive) {
                    market.disconnectLive()
                    dismiss()
                }
                .font(NoirFont.body)
                .foregroundStyle(NoirColor.loss)
            } else {
                Text("Постави ключа (API key) от таблото на finnhub.io. Пази се само на този телефон.")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                SecureField("API key", text: $key)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(NoirFont.body)
                    .padding(14)
                    .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
                Text("Портфейлът за упражнения започва наново: дяловете се продават по сегашната цена и парите остават в сметката за акции.")
                    .font(NoirFont.label)
                    .foregroundStyle(NoirColor.textSecondary)
                if let problem {
                    Text(problem).font(NoirFont.secondary).foregroundStyle(NoirColor.loss)
                }
                PrimaryButton(title: working ? "Свързване…" : "Свържи") { connect() }
                    .disabled(key.trimmingCharacters(in: .whitespaces).isEmpty || working)
            }
            Spacer()
        }
        .padding(NoirLayout.screenMargin)
    }

    private func connectHistory() {
        working = true
        problem = nil
        let key = historyKey.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            do {
                // One small request to check the key.
                _ = try await CandleStore.download("SPY", period: .month, key: key)
                MarketKeyStore.saveHistoryKey(key)
                historySaved = true
                historyKey = ""
            } catch {
                problem = error.localizedDescription
            }
            working = false
        }
    }

    private func connect() {
        working = true
        problem = nil
        Task {
            do {
                // Check the key first, so nothing changes if it is wrong.
                _ = try await FinnhubFeed.quote("SPY", key: key.trimmingCharacters(in: .whitespacesAndNewlines))
                if let cash = accounts.first(where: { $0.kind == .investing }) {
                    for holding in holdings {
                        try? market.sell(holding.symbol, quantity: holding.quantity, cash: cash, context: context)
                    }
                }
                try? context.delete(model: RecurringBuy.self)
                try? context.delete(model: PriceOrder.self)
                try? context.save()
                try await market.connectLive(key: key)
                dismiss()
            } catch {
                problem = error.localizedDescription
            }
            working = false
        }
    }
}
