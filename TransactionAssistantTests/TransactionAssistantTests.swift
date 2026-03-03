// TransactionAssistantTests

import Testing
import Foundation
import SwiftData
@testable import TransactionAssistant

// MARK: - Helpers

/// Creates an in-memory ModelContainer and a TransactionStore suitable for tests.
@MainActor
private func makeStore() throws -> TransactionStore {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try ModelContainer(for: Transaction.self, configurations: config)
    return TransactionStore(context: container.mainContext)
}

/// Creates a transaction with a date offset in days from today.
private func transaction(
    daysAgo: Int,
    amount: Double,
    merchant: String = "Test Merchant",
    category: String = "Shopping",
    type: TransactionType = .debit
) -> Transaction {
    let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now)!
    return Transaction(
        date: date,
        amount: amount,
        merchant: merchant,
        category: category,
        transactionDescription: "Test",
        type: type
    )
}

// MARK: - TransactionStore tests

@Suite("TransactionStore")
struct TransactionStoreTests {

    @Test("seedIfNeeded inserts sample data on empty store")
    @MainActor func seedInsertsSampleData() throws {
        let store = try makeStore()
        try store.seedIfNeeded()
        let all = try store.fetchTransactions()
        #expect(all.count > 0)
    }

    @Test("seedIfNeeded is idempotent")
    @MainActor func seedIsIdempotent() throws {
        let store = try makeStore()
        try store.seedIfNeeded()
        let countAfterFirst = try store.fetchTransactions().count
        try store.seedIfNeeded()
        let countAfterSecond = try store.fetchTransactions().count
        #expect(countAfterFirst == countAfterSecond)
    }

    @Test("fetchTransactions filters by merchant (case-insensitive)")
    @MainActor func fetchByMerchant() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Transaction.self, configurations: config)
        let ctx = container.mainContext
        let localStore = TransactionStore(context: ctx)

        ctx.insert(transaction(daysAgo: 1, amount: 10, merchant: "Amazon"))
        ctx.insert(transaction(daysAgo: 2, amount: 20, merchant: "Whole Foods"))
        try ctx.save()

        let results = try localStore.fetchTransactions(merchant: "amazon")
        #expect(results.count == 1)
        #expect(results.first?.merchant == "Amazon")
    }

    @Test("fetchTransactions filters by category")
    @MainActor func fetchByCategory() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Transaction.self, configurations: config)
        let ctx = container.mainContext
        let store = TransactionStore(context: ctx)

        ctx.insert(transaction(daysAgo: 1, amount: 50, category: "Groceries"))
        ctx.insert(transaction(daysAgo: 2, amount: 30, category: "Dining"))
        ctx.insert(transaction(daysAgo: 3, amount: 25, category: "Groceries"))
        try ctx.save()

        let results = try store.fetchTransactions(category: "Groceries")
        #expect(results.count == 2)
    }

    @Test("fetchTransactions filters by date range")
    @MainActor func fetchByDateRange() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Transaction.self, configurations: config)
        let ctx = container.mainContext
        let store = TransactionStore(context: ctx)

        ctx.insert(transaction(daysAgo: 2, amount: 10))
        ctx.insert(transaction(daysAgo: 5, amount: 20))
        ctx.insert(transaction(daysAgo: 10, amount: 30))
        try ctx.save()

        let startDate = Calendar.current.date(byAdding: .day, value: -7, to: .now)!
        let results = try store.fetchTransactions(startDate: startDate)
        #expect(results.count == 2)
    }

    @Test("fetchTransactions filters by type")
    @MainActor func fetchByType() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Transaction.self, configurations: config)
        let ctx = container.mainContext
        let store = TransactionStore(context: ctx)

        ctx.insert(transaction(daysAgo: 1, amount: 100, type: .credit))
        ctx.insert(transaction(daysAgo: 2, amount: 50, type: .debit))
        ctx.insert(transaction(daysAgo: 3, amount: 75, type: .debit))
        try ctx.save()

        let credits = try store.fetchTransactions(type: .credit)
        #expect(credits.count == 1)

        let debits = try store.fetchTransactions(type: .debit)
        #expect(debits.count == 2)
    }
}

// MARK: - Aggregation tests

@Suite("Aggregation")
struct AggregationTests {

    @Test("sum returns correct total")
    @MainActor func sumIsCorrect() throws {
        let store = try makeStore()
        let txns = [
            transaction(daysAgo: 1, amount: 10.00),
            transaction(daysAgo: 2, amount: 20.50),
            transaction(daysAgo: 3, amount: 5.75)
        ]
        let total = store.sum(txns)
        #expect(abs(total - 36.25) < 0.001)
    }

    @Test("monthlyAverage divides by AppConfig.averagingMonths")
    @MainActor func monthlyAverageIsCorrect() throws {
        let store = try makeStore()
        let txns = (0..<6).map { transaction(daysAgo: $0 * 30, amount: 100.0) }
        let expected = store.sum(txns) / Double(AppConfig.averagingMonths)
        let result = store.monthlyAverage(txns)
        #expect(abs(result - expected) < 0.001)
    }

    @Test("averagePerTransaction returns correct per-item average")
    @MainActor func averagePerTransactionIsCorrect() throws {
        let store = try makeStore()
        let txns = [
            transaction(daysAgo: 1, amount: 30.0),
            transaction(daysAgo: 2, amount: 60.0),
            transaction(daysAgo: 3, amount: 90.0)
        ]
        let avg = store.averagePerTransaction(txns)
        #expect(abs(avg - 60.0) < 0.001)
    }

    @Test("minimum and maximum return correct values")
    @MainActor func minMaxAreCorrect() throws {
        let store = try makeStore()
        let txns = [
            transaction(daysAgo: 1, amount: 5.0),
            transaction(daysAgo: 2, amount: 150.0),
            transaction(daysAgo: 3, amount: 42.0)
        ]
        #expect(store.minimum(txns) == 5.0)
        #expect(store.maximum(txns) == 150.0)
    }

    @Test("aggregation on empty array returns sensible defaults")
    @MainActor func emptyAggregation() throws {
        let store = try makeStore()
        let empty: [Transaction] = []
        #expect(store.sum(empty) == 0)
        #expect(store.monthlyAverage(empty) == 0)
        #expect(store.averagePerTransaction(empty) == 0)
        #expect(store.minimum(empty) == nil)
        #expect(store.maximum(empty) == nil)
    }
}

// MARK: - AppConfig tests

@Suite("AppConfig")
struct AppConfigTests {

    @Test("knownCategories is non-empty")
    func knownCategoriesNonEmpty() {
        #expect(!CategoryResolver.knownCategories.isEmpty)
    }

    @Test("averagingMonths is positive")
    func averagingMonthsPositive() {
        #expect(AppConfig.averagingMonths > 0)
    }

    @Test("recentDays is positive")
    func recentDaysPositive() {
        #expect(AppConfig.recentDays > 0)
    }
}
