// TransactionAssistant

import Foundation
import FoundationModels
import SwiftData

extension ISO8601DateFormatter {
    /// Returns a date as a YYYY-MM-DD string.
    static func isoDateString(from date: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withFullDate]
        return f.string(from: date)
    }
}



/// Manages the chat session and message history.
/// Owns a single `LanguageModelSession` configured with transaction query tools.
@Observable
@MainActor
final class ChatViewModel {
    private(set) var messages: [ChatMessage] = []
    private(set) var isResponding: Bool = false
    private(set) var modelAvailable: Bool = false

    /// Non-nil while the model is suspended waiting for the user to pick a category.
    /// This is a real stored property so @Observable tracks it and SwiftUI re-renders.
    private(set) var pendingDisambiguation: DisambiguationRequest?

    private var session: LanguageModelSession?
    private let store: TransactionStore
    private let capture = TransactionCapture()

    init(store: TransactionStore) {
        self.store = store
        // Write-through from capture into this tracked property so SwiftUI observes changes.
        capture.onDisambiguationChanged = { [weak self] request in
            self?.pendingDisambiguation = request
        }
        checkAvailability()
    }

    // MARK: - Availability

    private func checkAvailability() {
        let model = SystemLanguageModel.default
        guard case .available = model.availability else {
            modelAvailable = false
            return
        }
        modelAvailable = true
        configureSession()
    }

    private func configureSession() {
        let todayISO = ISO8601DateFormatter.isoDateString(from: .now)

        let instructions = """
        You are a personal finance assistant. Answer questions about the user's bank \
        transactions clearly and helpfully.

        Today's date is \(todayISO).

        ## Tool decision order

        For every query, work through these steps in order:

        1. DATE RESOLUTION — if the query contains any date reference (e.g., "last year", \
           "this month", "in January", "2024"), call resolveDateRange FIRST with that \
           phrase to get the exact ISO date strings. If no date is mentioned, pass "none" \
           to resolveDateRange. Use the returned startDate and endDate in subsequent tool calls.

        2. MERCHANT CHECK — if the query contains any proper noun or brand name \
           (e.g. "Tesco", "Pret", "Netflix", "Uber"), call findMerchant with that term. \
           - If findMerchant returns matches → use the exact returned name as the \
             merchant filter in searchTransactions / summariseTransactions. Do not \
             also set a category filter. Skip steps 3 and 4.
           - If findMerchant returns no matches → the term is a spending type; \
             continue to step 3.

        3. CATEGORY RESOLUTION — if the spending term clearly maps to one category \
           (e.g. "groceries" → Groceries, "travel" → Travel, "dining" → Dining, \
           "transport" → Transport), use it directly as the category filter. Skip step 4.

        4. DISAMBIGUATION — only call disambiguateCategory if the term is genuinely \
           ambiguous between two or more categories (e.g. "food" could be Dining or \
           Groceries). Never call disambiguateCategory for proper nouns or brand names.

        ## Fetching data

        - searchTransactions: use to retrieve the list of matching transactions \
          shown to the user in the table. Call this when the user asks to "show", \
          "list", or "find" transactions, or whenever you need to display individual items.
        - summariseTransactions: use to compute any numeric result — total, count, \
          average, monthlyAverage, min, or max. NEVER calculate numbers yourself; \
          always delegate to this tool.
        - You may call searchTransactions and summariseTransactions independently \
          with the same filters. You do not need to call both for every query.

        ## General rules

        - NEVER invent or estimate figures — only report what the tools return.
        - ALWAYS use transactionType "debit" by default (outgoing payments). Only use \
          "credit" when the user explicitly asks about income, salary, or money received.
        - For monthly averages, use the monthlyAverage operation. \
          The averaging window is \(AppConfig.averagingMonths) months.
        - Date arguments MUST be in YYYY-MM-DD format, e.g. 2026-01-31. Get these from \
          resolveDateRange, never calculate dates yourself.
        - Present monetary amounts in a friendly format, e.g. "£42.50".
        - Keep answers concise and conversational. Use plain English, no jargon.
        - NEVER list individual transactions in your text response. The app displays \
          them automatically in a table. Only state the summary answer.
        - If no transactions match, say so clearly.
        """

        session = LanguageModelSession(
            tools: [
                ResolveDateRangeTool(capture: capture),
                FindMerchantTool(store: store, capture: capture),
                SearchTransactionsTool(store: store, capture: capture),
                SummariseTool(store: store, capture: capture),
                DisambiguateCategoryTool(capture: capture)
            ],
            instructions: instructions
        )
    }

    // MARK: - Transaction data

    /// Fetches all transactions sorted by date descending, for display in the transaction list.
    func fetchAllTransactions() -> [Transaction] {
        (try? store.fetchTransactions()) ?? []
    }

    // MARK: - Sending messages

    func send(_ text: String) async {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        guard let session else { return }

        let userMessage = ChatMessage(sender: .user, text: text)
        messages.append(userMessage)
        await performSend(text, session: session)
    }

    /// Called by the disambiguation UI when the user taps a category button.
    /// Resumes the suspended model turn with the chosen category.
    func resolveDisambiguation(_ chosenCategory: String) {
        capture.resolveDisambiguation(with: chosenCategory)
    }

    private func performSend(_ text: String, session: LanguageModelSession) async {
        // Insert a placeholder for the assistant response.
        let assistantMessage = ChatMessage(sender: .assistant, text: "")
        messages.append(assistantMessage)
        let assistantIndex = messages.count - 1

        isResponding = true
        capture.reset()

        do {
            let response = try await session.respond(to: text)
            messages[assistantIndex].text = response.content
            // De-duplicate by id and attach the transactions the tools fetched.
            var seen = Set<UUID>()
            for t in capture.transactions where seen.insert(t.id).inserted {
                messages[assistantIndex].transactions.append(t)
            }
            messages[assistantIndex].toolCalls = capture.toolCalls
        } catch let error as LanguageModelSession.GenerationError {
            messages[assistantIndex].text = errorMessage(for: error)
        } catch {
            messages[assistantIndex].text = "Sorry, something went wrong. Please try again."
        }

        isResponding = false
    }

    // MARK: - Error handling

    private func errorMessage(for error: LanguageModelSession.GenerationError) -> String {
        switch error {
        case .guardrailViolation:
            return "I can't help with that request."
        case .unsupportedLanguageOrLocale:
            return "Your language or locale isn't supported by Apple Intelligence."
        case .exceededContextWindowSize:
            return "The conversation is too long. Please start a new chat."
        default:
            return "Sorry, I couldn't generate a response. Please try again."
        }
    }
}
