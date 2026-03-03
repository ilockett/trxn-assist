// TransactionAssistant

import Foundation
import SwiftData

/// Provides query methods over the transaction store.
/// All methods operate on a `ModelContext` and return plain value types,
/// making them easy to test without involving the AI layer.
@MainActor
final class TransactionStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Seeding

    /// The current sample data version. Bump this whenever SampleData changes
    /// so that existing installs get the fresh data on next launch.
    private static let sampleDataVersion = 2
    private static let sampleDataVersionKey = "sampleDataVersion"

    /// Seeds the store with sample data if it is empty or the sample data
    /// version has changed since the last seed.
    func seedIfNeeded() throws {
        let lastVersion = UserDefaults.standard.integer(forKey: Self.sampleDataVersionKey)
        let needsReseed = lastVersion < Self.sampleDataVersion

        if needsReseed {
            // Delete all existing transactions before reseeding.
            let existing = try context.fetch(FetchDescriptor<Transaction>())
            for t in existing { context.delete(t) }
        }

        let count = try context.fetchCount(FetchDescriptor<Transaction>())
        guard count == 0 else { return }

        for transaction in SampleData.transactions() {
            context.insert(transaction)
        }
        try context.save()
        UserDefaults.standard.set(Self.sampleDataVersion, forKey: Self.sampleDataVersionKey)
    }

    // MARK: - Queries

    /// Fetches transactions matching the supplied filters.
    /// All parameters are optional; omitting them returns all transactions.
    func fetchTransactions(
        merchant: String? = nil,
        category: String? = nil,
        startDate: Date? = nil,
        endDate: Date? = nil,
        type: TransactionType? = nil
    ) throws -> [Transaction] {
        var descriptor = FetchDescriptor<Transaction>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )

        // Only push predicates using stored primitives into SwiftData —
        // computed string properties (e.g. localizedLowercase) are not supported.
        var predicates: [Predicate<Transaction>] = []

        if let startDate {
            predicates.append(#Predicate<Transaction> { $0.date >= startDate })
        }

        if let endDate {
            predicates.append(#Predicate<Transaction> { $0.date <= endDate })
        }

        if let type {
            let rawValue = type.rawValue
            predicates.append(#Predicate<Transaction> { $0.typeRawValue == rawValue })
        }

        switch predicates.count {
        case 0:
            break
        case 1:
            descriptor.predicate = predicates[0]
        default:
            descriptor.predicate = predicates.dropFirst().reduce(predicates[0]) { combined, next in
                #Predicate<Transaction> { combined.evaluate($0) && next.evaluate($0) }
            }
        }

        var results = try context.fetch(descriptor)

        // Apply string filters in Swift where case-insensitive matching is needed.
        if let merchant {
            results = results.filter { $0.merchant.localizedCaseInsensitiveContains(merchant) }
        }

        if let category {
            results = results.filter { $0.category.localizedCaseInsensitiveContains(category) }
        }

        return results
    }

    /// Returns all unique categories present in the store.
    func fetchCategories() throws -> [String] {
        let transactions = try context.fetch(FetchDescriptor<Transaction>())
        let unique = Set(transactions.map(\.category))
        return unique.sorted()
    }

    /// Returns distinct merchant names that contain the given search term (case-insensitive).
    /// Pass nil or empty string to return all distinct merchants.
    func fetchMerchants(matching term: String? = nil) throws -> [String] {
        let transactions = try context.fetch(FetchDescriptor<Transaction>())
        let unique = Set(transactions.map(\.merchant))
        guard let term, !term.isEmpty else { return unique.sorted() }
        return unique.filter { $0.localizedCaseInsensitiveContains(term) }.sorted()
    }

    // MARK: - Aggregation helpers

    /// Sums the `amount` of the supplied transactions.
    func sum(_ transactions: [Transaction]) -> Double {
        transactions.reduce(0) { $0 + $1.amount }
    }

    /// Returns the average monthly total for the supplied transactions,
    /// computed over `AppConfig.averagingMonths` months.
    func monthlyAverage(_ transactions: [Transaction]) -> Double {
        let months = Double(AppConfig.averagingMonths)
        guard months > 0 else { return 0 }
        return sum(transactions) / months
    }

    /// Returns the average amount per transaction.
    func averagePerTransaction(_ transactions: [Transaction]) -> Double {
        guard !transactions.isEmpty else { return 0 }
        return sum(transactions) / Double(transactions.count)
    }

    /// Returns the minimum transaction amount, or nil if the list is empty.
    func minimum(_ transactions: [Transaction]) -> Double? {
        transactions.map(\.amount).min()
    }

    /// Returns the maximum transaction amount, or nil if the list is empty.
    func maximum(_ transactions: [Transaction]) -> Double? {
        transactions.map(\.amount).max()
    }
}
