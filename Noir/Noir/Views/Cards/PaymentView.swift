import SwiftUI
import SwiftData

/// Simulated contactless payment, variant B "Метален пръстен" (approved 2026-11-30):
/// Face ID → the card stands at the top, a silver ring closes around the contactless sign
/// ("Доближи до терминала") → the ring turns into a check and the amount is shown.
/// There is no real terminal: a shop and an amount are made up.
struct PaymentView: View {
    let card: Card
    let holder: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var accounts: [Account]

    enum Phase: Equatable { case auth, pin, waiting, done, failed(String) }
    @AppStorage(AppLock.faceIDKey) private var faceIDLogin = true
    @State private var phase: Phase = .auth
    @State private var progress: CGFloat = 0
    @State private var purchase = Self.randomPurchase()

    private static let shops: [(String, TransactionCategory, ClosedRange<Double>)] = [
        ("Кафе Фабрика", .food, 3...9), ("Lidl", .food, 12...64), ("Billa", .food, 8...45),
        ("Метро София", .transport, 1.6...1.6), ("Аптека Марешки", .health, 6...38),
        ("Zara", .shopping, 25...90), ("Кино Арена", .entertainment, 12...28),
        ("OMV", .transport, 30...80), ("dm", .shopping, 7...35)
    ]

    private static func randomPurchase() -> (shop: String, category: TransactionCategory, amount: Double) {
        let shop = shops.randomElement()!
        let amount = (Double.random(in: shop.2) * 100).rounded() / 100
        return (shop.0, shop.1, amount)
    }

    private var mainAccount: Account? {
        accounts.first { $0.kind == .main } ?? accounts.first { $0.kind != .investing }
    }

    var body: some View {
        ZStack {
            NoirSpotlight(.quiet)

            VStack(spacing: 0) {
                PlatinumCard(number: CardNumber.full(for: card), holder: holder, expiry: card.expiry,
                             tier: card.isVirtual ? "VIRTUAL" : "PLATINUM", isFrozen: false,
                             shine: CGPoint(x: progress * 1.6 - 0.8, y: 0.1),
                             isGraphite: card.isVirtual)
                    .padding(.horizontal, 24)
                    .padding(.top, 40)
                    .frame(maxWidth: phase == .pin ? 230 : .infinity)
                    .scaleEffect(phase == .done ? 0.86 : 1)
                    .opacity(phase == .done ? 0.55 : 1)

                if phase == .pin {
                    // Pay with the app PIN instead of Face ID (2026-11-30).
                    PinPad(title: "Въведи ПИН за плащане",
                           onBiometry: canUseFaceID ? { Task { await authenticate() } } : nil) { pin in
                        guard AppLock.check(pin) else { return false }
                        Task { await pay() }
                        return true
                    }
                    .transition(.opacity)
                    Spacer(minLength: 0)
                } else {
                    Spacer(minLength: 0)
                    ring
                    Spacer(minLength: 0)

                    status
                        .frame(height: 110, alignment: .top)
                    if phase == .auth {
                        Button("Плати с ПИН") { phase = .pin }
                            .font(NoirFont.secondary)
                            .foregroundStyle(NoirColor.textSecondary)
                            .frame(minHeight: 44)
                    }
                }

                Button(phase == .done ? "Готово" : "Отказ") { dismiss() }
                    .font(NoirFont.body.weight(.semibold))
                    .foregroundStyle(phase == .done ? Color(red: 0.09, green: 0.09, blue: 0.1) : NoirColor.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: NoirLayout.buttonHeight)
                    .background {
                        if phase == .done {
                            Capsule().fill(LinearGradient(colors: [Color(white: 0.95), Color(white: 0.64)],
                                                          startPoint: .topLeading, endPoint: .bottomTrailing))
                        }
                    }
                    .padding(.horizontal, 30)
                    .padding(.bottom, 30)
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: phase)
        .sensoryFeedback(.success, trigger: phase == .done)
        .sensoryFeedback(.error, trigger: { if case .failed = phase { return true }; return false }())
        .task { await start() }
    }

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(NoirColor.textSecondary.opacity(0.25), lineWidth: 3)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(LinearGradient(colors: [.white, Color(white: 0.6), Color(white: 0.92)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if phase == .done {
                Circle()
                    .fill(LinearGradient(colors: [Color(white: 0.95), Color(white: 0.62)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .padding(6)
                    .transition(.scale(scale: 0.5).combined(with: .opacity))
                Image(systemName: "checkmark")
                    .font(.system(size: 46, weight: .semibold))
                    .foregroundStyle(Color(red: 0.09, green: 0.09, blue: 0.1))
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            } else if case .failed = phase {
                Image(systemName: "xmark")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(NoirColor.loss)
            } else {
                Image(systemName: "wave.3.right")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(NoirColor.textPrimary)
                    .symbolEffect(.variableColor.iterative, isActive: phase == .waiting)
            }
        }
        .frame(width: 150, height: 150)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var status: some View {
        switch phase {
        case .auth, .pin:
            CapsCaption(text: "Потвърди с \(AppLock.biometryName)")
        case .waiting:
            CapsCaption(text: "Доближи до терминала")
        case .done:
            VStack(spacing: 6) {
                Text("−" + MoneyFormat.amount(purchase.amount))
                    .font(.custom(NoirFont.family, size: 40).weight(.light))
                    .foregroundStyle(NoirColor.textPrimary)
                    .monospacedDigit()
                CapsCaption(text: "Платено · \(purchase.shop)")
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .accessibilityElement(children: .combine)
        case .failed(let message):
            Text(message)
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.loss)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }

    private var canUseFaceID: Bool { faceIDLogin && AppLock.biometryAvailable }

    private func start() async {
        try? await Task.sleep(for: .milliseconds(300))   // let the screen appear first
        await authenticate()
    }

    /// Face ID first; if it is off, fails or is cancelled, the PIN keypad appears.
    private func authenticate() async {
        guard canUseFaceID else { phase = .pin; return }
        switch await AppLock.unlockWithBiometrics() {
        case .success: await pay()
        case .wantsPIN, .interrupted: phase = .pin
        }
    }

    private func pay() async {
        phase = .waiting
        // "Holding near the terminal": the ring closes in about 2 seconds.
        withAnimation(.easeInOut(duration: 2.1)) { progress = 1 }
        try? await Task.sleep(for: .seconds(2.2))
        guard let account = mainAccount else { phase = .failed("Няма сметка, от която да се плати."); return }
        do {
            try BankService.pay(purchase.amount, at: purchase.shop, category: purchase.category,
                                with: card, from: account, context: context)
            phase = .done
        } catch {
            withAnimation(.easeOut(duration: 0.3)) { progress = 0 }
            phase = .failed(error.localizedDescription)
        }
    }
}
