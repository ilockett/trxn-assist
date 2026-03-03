// TransactionAssistant

import Foundation
import FoundationModels

/// Aggregates a filtered set of transactions and returns a numeric result.
/// The model calls this after searching transactions to compute totals, counts,
/// averages, and other summaries without needing to do arithmetic itself.
struct SummariseTool: Tool {
    let name = "summariseTransactions"
    let description = "Aggregate transactions: total, count, average, monthly average, min, or max. Default transactionType is debit (outgoing). Only use credit for income or money received."

    @Generable
    struct Arguments {
        @Guide(description: "Aggregation operation: total, count, average, monthlyAverage, min, or max")
        var operation: String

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

        // All SwiftData access, capture mutations, and aggregation happen on MainActor.
        let result: String = try await MainActor.run {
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
                operation: arguments.operation,
                merchant: arguments.merchant,
                rawCategory: arguments.category,
                category: resolvedCategory,
                startDate: arguments.startDateISO,
                endDate: arguments.endDateISO,
                transactionType: arguments.transactionType ?? "debit",
                resultCount: transactions.count
            ))

            guard !transactions.isEmpty else {
                return "No transactions found matching the given criteria."
            }

            switch arguments.operation.lowercased() {
            case "total":
                capture.append(transactions)
                let total = store.sum(transactions)
                return String(format: "Total: £%.2f across %d transaction(s)", total, transactions.count)

            case "count":
                capture.append(transactions)
                return "Count: \(transactions.count) transaction(s)"

            case "average":
                capture.append(transactions)
                let avg = store.averagePerTransaction(transactions)
                return String(format: "Average per transaction: £%.2f (based on %d transaction(s))", avg, transactions.count)

            case "monthlyaverage":
                capture.append(transactions)
                let avg = store.monthlyAverage(transactions)
                return String(format: "Monthly average: £%.2f (averaged over %d months, %d total transaction(s))",
                              avg, AppConfig.averagingMonths, transactions.count)

            case "min":
                let minValue = store.minimum(transactions) ?? 0
                let minTransactions = transactions.filter { $0.amount == minValue }
                capture.append(minTransactions)
                return String(format: "Minimum transaction: £%.2f", minValue)

            case "max":
                let maxValue = store.maximum(transactions) ?? 0
                let maxTransactions = transactions.filter { $0.amount == maxValue }
                capture.append(maxTransactions)
                return String(format: "Maximum transaction: £%.2f", maxValue)

            default:
                return "Unknown operation '\(arguments.operation)'. Use: total, count, average, monthlyAverage, min, or max."
            }
        }

        return result
    }
}
