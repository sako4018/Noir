import SwiftUI

/// Which money action a bottom sheet shows. Shared contract between Home and Transfers.
enum TransferKind: String, Identifiable, CaseIterable {
    case add, receive, send, exchange
    var id: String { rawValue }

    var title: String {
        switch self {
        case .add: return "Добави"
        case .receive: return "Получи"
        case .send: return "Изпрати"
        case .exchange: return "Обмени"
        }
    }

    var symbol: String {
        switch self {
        case .add: return "plus"
        case .receive: return "arrow.down"
        case .send: return "arrow.up"
        case .exchange: return "arrow.left.arrow.right"
        }
    }
}

/// Entry point for all money sheets. Present with `.sheet(item:) { TransferSheet(kind: $0) }`.
struct TransferSheet: View {
    let kind: TransferKind

    var body: some View {
        MoneySheetContent(kind: kind)
            .presentationDetents(kind == .exchange || kind == .send ? [.large] : [.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(NoirLayout.sheetRadius)
    }
}
