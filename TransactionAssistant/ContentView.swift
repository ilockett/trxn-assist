// TransactionAssistant

import SwiftUI
import SwiftData

/// Root view that creates the `TransactionStore` and `ChatViewModel`
/// from the injected SwiftData model context.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ChatViewContainer(modelContext: modelContext)
    }
}

/// Intermediate view that initialises the store and view model once
/// the model context is available, then seeds sample data if needed.
private struct ChatViewContainer: View {
    private let store: TransactionStore

    init(modelContext: ModelContext) {
        store = TransactionStore(context: modelContext)
        // Seed sample data on first launch; errors are non-fatal here.
        try? store.seedIfNeeded()
    }

    var body: some View {
        ChatView(store: store)
    }
}
