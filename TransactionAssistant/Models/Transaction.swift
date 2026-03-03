// TransactionAssistant

import Foundation
import SwiftData

/// The type of a financial transaction.
enum TransactionType: String, Codable, CaseIterable {
    case debit = "debit"
    case credit = "credit"
}

/// A single financial transaction, equivalent to one row on a bank statement.
@Model
final class Transaction {
    var id: UUID
    var date: Date
    /// Positive value; the sign is determined by `type`.
    var amount: Double
    var merchant: String
    var category: String
    var transactionDescription: String
    /// Raw string backing store for `type`, enabling SwiftData predicate filtering.
    var typeRawValue: String

    /// Typed accessor for the transaction type.
    var type: TransactionType {
        get { TransactionType(rawValue: typeRawValue) ?? .debit }
        set { typeRawValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        date: Date,
        amount: Double,
        merchant: String,
        category: String,
        transactionDescription: String,
        type: TransactionType
    ) {
        self.id = id
        self.date = date
        self.amount = amount
        self.merchant = merchant
        self.category = category
        self.transactionDescription = transactionDescription
        self.typeRawValue = type.rawValue
    }
}
