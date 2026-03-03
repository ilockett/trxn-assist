// TransactionAssistant

import Foundation
import FoundationModels

/// A lightweight summary of a single transaction suitable for returning to the model.
/// Amount is formatted as a display string to prevent the model attempting arithmetic.
struct TransactionSummary: Codable, Sendable {
    let date: String
    let merchant: String
    let category: String
    let amount: String
    let type: String
}

/// Searches transactions using optional filters and returns matching results.
/// The model calls this tool to look up raw transaction data before summarising.
struct SearchTransactionsTool: Tool {
    let name = "searchTransactions"
    let description = "Search and list transactions by merchant, category, and/or date range. Use this to show which transactions match, not to calculate totals — use summariseTransactions for any numeric result. Default transactionType is debit (outgoing). Only use credit for income or money received."

    @Generable
    struct Arguments {
        @Guide(description: "Merchant name to filter by, e.g. Tesco")
        var merchant: String?

        @Guide(description: "Category to filter by, e.g. Groceries")
        var category: String?

        @Guide(description: "Start date in ISO 8601 format, e.g. 2024-01-01")
        var startDateISO: String?

        @Guide(description: "End date in ISO 8601 format, e.g. 2024-01-31")
        var endDateISO: String?

        @Guide(description: "Transaction type: debit (default, outgoing) or credit (incoming). Omit only if the user asks about all transactions regardless of type.")
        var transactionType: String?
    }

    private let store: TransactionStore
    private let capture: TransactionCapture

    init(store: TransactionStore, capture: TransactionCapture) {
        self.store = store
        self.capture = capture
    }

    func call(arguments: Arguments) async throws -> String {
        let parsedDates = ToolArgumentParsing.parseDateRange(
            startDateISO: arguments.startDateISO,
            endDateISO: arguments.endDateISO
        )
        let type = ToolArgumentParsing.parseTransactionType(arguments.transactionType)
        let normalizedType = arguments.transactionType?.lowercased()
        let resolvedCategory = CategoryResolver.resolveCategory(from: arguments.category)

        // If the caller supplied a category but it couldn't be resolved, tell the model
        // rather than silently running an unconstrained query.
        if let raw = arguments.category, !raw.isEmpty, resolvedCategory == nil {
            return "Unknown category \"\(raw)\". Call disambiguateCategory to let the user pick the correct category."
        }

        let queryKey = TransactionQueryKey(
            merchant: arguments.merchant,
            category: resolvedCategory,
            startDateISO: arguments.startDateISO,
            endDateISO: arguments.endDateISO,
            transactionType: normalizedType
        )

        // All SwiftData access and capture mutations happen on MainActor.
        let summaries: [TransactionSummary] = try await MainActor.run {
            let transactions: [Transaction]
            if let cached = capture.cachedTransactions(for: queryKey) {
                transactions = cached
            } else {
                let fetched = try store.fetchTransactions(
                    merchant: arguments.merchant,
                    category: resolvedCategory,
                    startDate: parsedDates.startDate,
                    endDate: parsedDates.endDate,
                    type: type
                )
                capture.cache(transactions: fetched, for: queryKey)
                transactions = fetched
            }

            capture.appendToolCall(ToolCallRecord(
                toolName: name,
                operation: nil,
                merchant: arguments.merchant,
                rawCategory: arguments.category,
                category: resolvedCategory,
                startDate: arguments.startDateISO,
                endDate: arguments.endDateISO,
                transactionType: arguments.transactionType ?? "debit",
                resultCount: transactions.count
            ))

            guard !transactions.isEmpty else { return [] }

            capture.append(transactions)

            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .medium

            let currencyFormatter = NumberFormatter()
            currencyFormatter.numberStyle = .currency
            currencyFormatter.currencyCode = "GBP"

            return transactions.map { t in
                TransactionSummary(
                    date: dateFormatter.string(from: t.date),
                    merchant: t.merchant,
                    category: t.category,
                    amount: currencyFormatter.string(from: NSNumber(value: t.amount)) ?? "£\(t.amount)",
                    type: t.type.rawValue
                )
            }
        }

        guard !summaries.isEmpty else {
            return "No transactions found matching the given criteria."
        }

        let encoded = try JSONEncoder().encode(summaries)
        return String(data: encoded, encoding: .utf8) ?? "Unable to encode results."
    }
}
