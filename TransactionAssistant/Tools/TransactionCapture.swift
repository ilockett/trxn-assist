// TransactionAssistant

import Foundation

/// A record of a single tool invocation, capturing the arguments the model supplied.
struct ToolCallRecord: Identifiable {
    let id: UUID = UUID()
    let toolName: String
    let operation: String?       // summariseTransactions only
    let merchant: String?
    let rawCategory: String?     // what the model passed in
    let category: String?        // after fuzzy resolution to a known category
    let startDate: String?
    let endDate: String?
    let transactionType: String?
    let resultCount: Int
}

/// A stable key describing a transaction query for caching during a single response.
struct TransactionQueryKey: Hashable {
    let merchant: String?
    let category: String?
    let startDateISO: String?
    let endDateISO: String?
    let transactionType: String?
}

/// The state for a category disambiguation request issued by the model mid-turn.
struct DisambiguationRequest: Identifiable {
    let id: UUID = UUID()
    /// The ambiguous term the model identified (e.g. "food").
    let term: String
    /// The candidate categories the user can choose between.
    let candidates: [String]
}

/// Accumulates transactions and tool call records fetched by tools during a single
/// model response turn. Always accessed on the main actor, so no locking is required.
@MainActor
final class TransactionCapture {
    private var _transactions: [Transaction] = []
    private var _toolCalls: [ToolCallRecord] = []
    private var _queryCache: [TransactionQueryKey: [Transaction]] = [:]

    private var _disambiguationContinuation: CheckedContinuation<String, Never>?

    /// Called whenever `pendingDisambiguation` changes so the `@Observable` view model
    /// can write through to a tracked stored property and trigger SwiftUI updates.
    var onDisambiguationChanged: ((DisambiguationRequest?) -> Void)?

    var transactions: [Transaction] { _transactions }
    var toolCalls: [ToolCallRecord] { _toolCalls }

    func append(_ newTransactions: [Transaction]) {
        _transactions.append(contentsOf: newTransactions)
    }

    func cachedTransactions(for key: TransactionQueryKey) -> [Transaction]? {
        _queryCache[key]
    }

    func cache(transactions: [Transaction], for key: TransactionQueryKey) {
        _queryCache[key] = transactions
    }

    func appendToolCall(_ record: ToolCallRecord) {
        _toolCalls.append(record)
    }

    /// Called by `DisambiguateCategoryTool` to suspend the model turn until the user
    /// selects a category. Returns the chosen category name.
    func awaitCategorySelection(term: String, candidates: [String]) async -> String {
        return await withCheckedContinuation { continuation in
            _disambiguationContinuation = continuation
            onDisambiguationChanged?(DisambiguationRequest(term: term, candidates: candidates))
        }
    }

    /// Called by the UI (via ChatViewModel) when the user taps a category button.
    func resolveDisambiguation(with category: String) {
        onDisambiguationChanged?(nil)
        _disambiguationContinuation?.resume(returning: category)
        _disambiguationContinuation = nil
    }

    func reset() {
        _transactions = []
        _toolCalls = []
        _queryCache = [:]
        onDisambiguationChanged?(nil)
        _disambiguationContinuation = nil
    }
}
