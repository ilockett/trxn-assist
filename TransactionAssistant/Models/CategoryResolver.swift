// TransactionAssistant

import Foundation

/// Resolves free-form category terms to the app's canonical category list.
///
/// All methods are `nonisolated` pure functions — no state, no actor requirements.
enum CategoryResolver {

    /// All recognised transaction categories.
    /// Used by `GetCategoryListTool`, `SearchTransactionsTool`, `SummariseTool`,
    /// and `DisambiguateCategoryTool` as the source of truth.
    nonisolated static let knownCategories: [String] = [
        "Groceries",
        "Dining",
        "Transport",
        "Entertainment",
        "Shopping",
        "Health",
        "Utilities",
        "Subscriptions",
        "Travel",
        "Education",
        "Income",
        "Transfer",
        "Other"
    ]

    /// Resolves a free-form user input string to the best-matching known category.
    /// Returns `nil` if no category scores above the minimum confidence threshold.
    nonisolated static func resolveCategory(from input: String?) -> String? {
        guard let input else { return nil }
        let candidates = candidateCategories(for: input)
        guard !candidates.isEmpty else { return nil }
        if candidates.count == 1 { return candidates[0].category }
        // Use the top match if it is clearly ahead of the second
        if candidates[0].score - candidates[1].score > 0.25 { return candidates[0].category }
        return candidates[0].category
    }

    /// Returns all categories that score above the minimum threshold for a given input,
    /// sorted by descending score.
    nonisolated static func candidateCategories(for input: String) -> [(category: String, score: Double)] {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let inputKey = normalizedKey(trimmed)
        guard !inputKey.isEmpty else { return [] }

        // Exact synonym match → score 1.0, unambiguous
        if let synonymMatch = synonymMatches[inputKey] {
            return [(synonymMatch, 1.0)]
        }

        var scored: [(category: String, score: Double)] = []

        for category in knownCategories {
            let categoryKey = normalizedKey(category)
            if inputKey == categoryKey {
                return [(category, 1.0)]
            }

            let score: Double
            if inputKey.contains(categoryKey) || categoryKey.contains(inputKey) {
                score = 0.9
            } else {
                let distance = editDistance(inputKey, categoryKey)
                let maxLength = max(inputKey.count, categoryKey.count)
                score = maxLength == 0 ? 0 : 1.0 - (Double(distance) / Double(maxLength))
            }

            if score >= 0.5 {
                scored.append((category, score))
            }
        }

        return scored.sorted { $0.score > $1.score }
    }

    // MARK: - Synonym table

    /// Maps normalised alias keys to their canonical category name.
    /// Rule: only generic descriptive terms that describe a *type of spending*.
    /// Never add specific merchant or brand names — they would intercept
    /// merchant-specific queries (e.g. "how much at Tesco?").
    nonisolated private static let synonymMatches: [String: String] = {
        var map: [String: String] = [:]

        func add(_ aliases: [String], category: String) {
            for alias in aliases {
                map[normalizedKey(alias)] = category
            }
        }

        // Dining — eating out, cafes, takeaways.
        // "food" and "eating" intentionally omitted: also match Groceries → disambiguation.
        // No merchant names — "pret", "costa" etc. are merchants, not category descriptors.
        add([
            "eating out", "restaurant", "restaurants", "cafe", "cafes", "coffee shop",
            "takeaway", "takeaways", "take away", "take out", "fast food", "chippy",
            "fish and chips", "curry", "pub lunch", "pub dinner", "brunch",
            "pizza", "burger", "sandwich shop", "meal out", "dine out"
        ], category: "Dining")

        // Groceries — supermarkets and food shopping.
        // "food" omitted — ambiguous with Dining.
        // No supermarket names — "tesco", "sainsburys" etc. are merchants.
        add([
            "grocery", "groceries", "supermarket", "supermarkets", "weekly shop",
            "big shop", "food shopping", "food shop", "convenience store", "corner shop"
        ], category: "Groceries")

        // Transport — getting around.
        // "gas" omitted — ambiguous with Utilities.
        // "tickets" omitted — ambiguous with Entertainment and Travel.
        // No operator names — "tfl", "national rail", "uber" etc. are merchants.
        add([
            "transit", "transportation", "bus", "bus fare", "train fare",
            "rail", "tube", "underground", "metro", "tram", "overground",
            "taxi", "cab", "minicab", "black cab", "fuel", "petrol", "diesel",
            "parking", "car park", "congestion charge", "toll", "coach"
        ], category: "Transport")

        // Entertainment — leisure, events, media.
        // "tickets" omitted — ambiguous with Travel.
        // "film"/"films" omitted — ambiguous with Subscriptions (streaming).
        // No venue names — "odeon", "vue", "ticketmaster" etc. are merchants.
        add([
            "fun", "movies", "cinema", "shows", "concert", "concerts",
            "gig", "gigs", "events", "games", "gaming", "theatre", "theater",
            "museum", "gallery", "exhibition", "bowling", "escape room", "comedy",
            "theme park", "amusement", "mini golf", "go karting", "paintball",
            "night out", "clubbing", "pub", "bar", "leisure"
        ], category: "Entertainment")

        // Shopping — retail, online, clothing.
        // No retailer names — "amazon", "argos", "ikea" etc. are merchants.
        add([
            "shopping", "retail", "stores", "store", "online shopping",
            "clothes", "clothing", "fashion", "electronics", "gadgets",
            "homeware", "furniture", "appliances", "gifts", "presents"
        ], category: "Shopping")

        // Health — medical, pharmacy, wellbeing, fitness.
        // No brand names — "boots", "bupa", "nhs" etc. are merchants/providers.
        add([
            "healthcare", "medical", "doctor", "gp", "pharmacy", "chemist",
            "prescription", "dentist", "dental", "optician", "glasses", "hospital",
            "physio", "physiotherapy", "osteopath", "therapy", "counselling",
            "mental health", "gym", "fitness", "yoga", "pilates", "personal trainer",
            "vitamins", "supplements", "wellbeing", "health check"
        ], category: "Health")

        // Utilities — household bills.
        // "gas" omitted — ambiguous with Transport (petrol/fuel).
        // No provider names — "british gas", "bt", "vodafone" etc. are merchants.
        add([
            "bills", "utilities", "electric", "electricity", "water bill",
            "gas bill", "energy", "energy bill", "broadband", "internet", "wifi",
            "phone bill", "mobile bill", "council tax", "tv licence",
            "household bills", "home bills"
        ], category: "Utilities")

        // Subscriptions — recurring digital or membership services.
        // No service names — "netflix", "spotify" etc. are merchants.
        add([
            "subs", "subscription", "subscriptions", "membership", "memberships",
            "streaming", "monthly fee", "annual fee", "recurring",
            "digital subscription", "online subscription"
        ], category: "Subscriptions")

        // Travel — trips, accommodation, flights abroad.
        // No airline/hotel names — "easyjet", "premier inn" etc. are merchants.
        add([
            "travel", "trip", "trips", "holiday", "holidays", "vacation", "break",
            "weekend away", "city break", "hotel", "hotels", "hostel",
            "lodging", "accommodation", "airfare", "plane ticket", "flight ticket",
            "ferry", "cruise", "car hire", "car rental", "abroad"
        ], category: "Travel")

        // Education — learning, courses, school costs.
        // No platform names — "udemy", "coursera" etc. are merchants.
        add([
            "education", "tuition", "tuition fees", "course", "courses", "class",
            "classes", "training", "school", "college", "university", "uni",
            "textbooks", "revision", "exam fees",
            "tutoring", "private tuition", "school trip", "school uniform"
        ], category: "Education")

        // Income — money received.
        // "hmrc" omitted — also appears as a tax payment (debit), not just refund.
        add([
            "salary", "wages", "pay", "payslip", "income",
            "bonus", "commission", "overtime", "freelance", "contracting",
            "tax refund", "tax rebate", "refund", "cashback",
            "interest", "dividend", "pension", "universal credit",
            "child benefit", "student loan", "bursary", "grant"
        ], category: "Income")

        // Transfer — moving money between accounts or to people.
        // No app names — "monzo", "revolut", "paypal" etc. are merchants.
        add([
            "transfer", "transfers", "internal transfer", "move money",
            "bank transfer", "send money", "faster payment", "bacs", "chaps",
            "savings transfer", "isa transfer", "standing order"
        ], category: "Transfer")

        return map
    }()

    // MARK: - Private helpers

    nonisolated private static func normalizedKey(_ value: String) -> String {
        let allowed = CharacterSet.alphanumerics
        return value
            .lowercased()
            .unicodeScalars
            .filter { allowed.contains($0) }
            .map(String.init)
            .joined()
    }

    nonisolated private static func editDistance(_ lhs: String, _ rhs: String) -> Int {
        let left = Array(lhs)
        let right = Array(rhs)
        if left.isEmpty { return right.count }
        if right.isEmpty { return left.count }

        var previous = Array(0...right.count)
        var current = Array(repeating: 0, count: right.count + 1)

        for i in 1...left.count {
            current[0] = i
            for j in 1...right.count {
                let cost = left[i - 1] == right[j - 1] ? 0 : 1
                current[j] = min(
                    previous[j] + 1,
                    current[j - 1] + 1,
                    previous[j - 1] + cost
                )
            }
            swap(&previous, &current)
        }

        return previous[right.count]
    }
}
