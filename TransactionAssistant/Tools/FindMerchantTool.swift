// TransactionAssistant

import Foundation
import FoundationModels

/// A tool that looks up merchant names in the transaction store matching a search term.
///
/// Use this to resolve whether a term in the user's query (e.g. "Tesco", "Pret") is a
/// known merchant before deciding how to filter. If matches are returned, use the exact
/// merchant name as the merchant filter in subsequent tool calls. If no matches are
/// returned, the term is likely a category or generic spending type — consider calling
/// disambiguateCategory if ambiguous between categories, otherwise use it as a category filter directly.
struct FindMerchantTool: Tool {
    let name = "findMerchant"
    let description = """
        Searches transaction history for merchant names matching the given term. \
        Call this when the user mentions a name that could be a merchant \
        (e.g. "Tesco", "Pret", "Netflix") to get the exact merchant name(s) to use \
        as a filter. Returns a list of matching merchant names, or an empty list if \
        no merchants match. If the result is empty, the term is not a known merchant \
        — treat it as a category or spending type instead.
        """

    private let store: TransactionStore
    private let capture: TransactionCapture

    init(store: TransactionStore, capture: TransactionCapture) {
        self.store = store
        self.capture = capture
    }

    @Generable
    struct Arguments {
        @Guide(description: "The merchant name or partial name to search for, e.g. \"Tesco\" or \"Pret\".")
        var term: String
    }

    func call(arguments: Arguments) async throws -> String {
        try await MainActor.run {
            let matches = try store.fetchMerchants(matching: arguments.term)

            capture.appendToolCall(ToolCallRecord(
                toolName: name,
                operation: nil,
                merchant: arguments.term,
                rawCategory: nil,
                category: nil,
                startDate: nil,
                endDate: nil,
                transactionType: nil,
                resultCount: matches.count
            ))

            if matches.isEmpty {
                return "No merchants found matching \"\(arguments.term)\"."
            }
            return matches.joined(separator: ", ")
        }
    }
}
