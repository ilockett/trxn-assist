// TransactionAssistant

import SwiftUI

/// Displays all transactions in descending date order.
struct TransactionListView: View {
    let transactions: [Transaction]

    var body: some View {
        List(transactions) { transaction in
            TransactionRowView(transaction: transaction)
        }
        .listStyle(.plain)
        .navigationTitle("Transactions")
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if transactions.isEmpty {
                ContentUnavailableView("No Transactions", systemImage: "creditcard")
            }
        }
    }
}

// MARK: - Row

struct TransactionRowView: View {
    let transaction: Transaction

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        return f
    }()

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.merchant)
                    .bold()
                Text(transaction.category)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(Self.dateFormatter.string(from: transaction.date))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(transaction.amount, format: .currency(code: "GBP"))
                    .bold()
                    .foregroundStyle(transaction.type == .credit ? Color.green : Color.primary)
                Text(transaction.type == .credit ? "Credit" : "Debit")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
