// TransactionAssistant

import Foundation
import FoundationModels

/// A tool that asks the user to resolve an ambiguous category term.
///
/// When the model is unsure whether a term like "food" means Dining or Groceries,
/// it calls this tool with the term and the candidate categories. The tool suspends
/// the model turn entirely — via an async continuation held in `TransactionCapture` —
/// until the user taps a category button in the chat UI. The chosen category is then
/// returned to the model so it can proceed with the correct filter.
struct DisambiguateCategoryTool: Tool {
    let name = "disambiguateCategory"
    let description = """
        Call this tool ONLY when the user's query contains a generic spending-type word \
        that is ambiguous between two or more known categories \
        (e.g. "food" could be Dining or Groceries, "tickets" could be Entertainment or Travel). \
        Do NOT call this tool for merchant or brand names (e.g. Tesco, Netflix, Uber, Amazon) — \
        those are always merchant filters, never categories. \
        Do NOT call this tool when the term clearly maps to a single category. \
        The user will be shown buttons to pick the intended category. \
        The tool returns the chosen category name.
        """

    private let capture: TransactionCapture

    init(capture: TransactionCapture) {
        self.capture = capture
    }

    @Generable
    struct Arguments {
        @Guide(description: "The ambiguous word or phrase from the user's query, e.g. \"food\".")
        var term: String

        @Guide(description: "The list of known category names this term could refer to.")
        var candidates: [String]
    }

    func call(arguments: Arguments) async throws -> String {
        // Suspend the model turn until the user picks a category.
        // awaitCategorySelection sets pendingDisambiguation (observed by the UI)
        // and suspends until resolveDisambiguation(with:) is called.
        let selected = await capture.awaitCategorySelection(
            term: arguments.term,
            candidates: arguments.candidates
        )

        // Record the completed tool call in the debug log now that we have the result.
        await MainActor.run {
            capture.appendToolCall(ToolCallRecord(
                toolName: name,
                operation: nil,
                merchant: nil,
                rawCategory: arguments.term,
                category: selected,
                startDate: nil,
                endDate: nil,
                transactionType: nil,
                resultCount: arguments.candidates.count
            ))
        }

        return selected
    }
}
