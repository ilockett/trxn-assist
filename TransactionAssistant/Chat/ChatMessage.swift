// TransactionAssistant

import Foundation

/// The sender of a chat message.
enum MessageSender {
    case user
    case assistant
}

/// A single message in the chat conversation.
struct ChatMessage: Identifiable {
    let id: UUID
    let sender: MessageSender
    var text: String
    let date: Date
    /// Transactions fetched by tools while answering this message, for inline display.
    var transactions: [Transaction]
    /// Tool invocation records for the debug panel.
    var toolCalls: [ToolCallRecord]

    init(id: UUID = UUID(), sender: MessageSender, text: String, date: Date = .now,
         transactions: [Transaction] = [], toolCalls: [ToolCallRecord] = []) {
        self.id = id
        self.sender = sender
        self.text = text
        self.date = date
        self.transactions = transactions
        self.toolCalls = toolCalls
    }
}
