// TransactionAssistant

import Foundation
import FoundationModels

/// Resolves natural language date references into ISO 8601 date strings.
/// Returns null dates if no date reference is found in the query.
struct ResolveDateRangeTool: Tool {
    let name = "resolveDateRange"
    let description = "Converts natural language date references (e.g., 'last year', 'this month', 'January 2024') into ISO 8601 date strings. Call this FIRST if the query contains any date reference. Returns startDate and endDate as YYYY-MM-DD strings, or nulls if no date was mentioned."
    
    @Generable
    struct Arguments {
        @Guide(description: "The date phrase from the user's query, e.g., 'last year', 'this month', 'in January', '2024', 'last week'. If no date reference exists, pass 'none'.")
        var datePhrase: String
    }
    
    struct Result: Codable {
        let startDate: String?
        let endDate: String?
        let interpretation: String
    }
    
    private let dateRanges: [String: (Date, Date)]
    private let capture: TransactionCapture
    
    init(capture: TransactionCapture, calendar: Calendar = .current, now: Date = .now) {
        self.capture = capture
        var ranges: [String: (Date, Date)] = [:]
        
        // Today
        let todayStart = calendar.startOfDay(for: now)
        let todayEnd = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: now)!
        ranges["today"] = (todayStart, todayEnd)
        
        // This week (Mon–today)
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now))!
        ranges["this week"] = (weekStart, todayEnd)
        
        // Last week (Mon–Sun of the previous week)
        let lastWeekStart = calendar.date(byAdding: .weekOfYear, value: -1, to: weekStart)!
        let lastWeekEnd = calendar.date(byAdding: .day, value: -1, to: weekStart)!
            .applying(hour: 23, minute: 59, second: 59, calendar: calendar)
        ranges["last week"] = (lastWeekStart, lastWeekEnd)
        
        // This month (1st–today)
        let thisMonthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
        ranges["this month"] = (thisMonthStart, todayEnd)
        
        // Last month (1st–last day of previous calendar month)
        let lastMonthEnd = calendar.date(byAdding: .day, value: -1, to: thisMonthStart)!
            .applying(hour: 23, minute: 59, second: 59, calendar: calendar)
        let lastMonthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: lastMonthEnd))!
        ranges["last month"] = (lastMonthStart, lastMonthEnd)
        
        // Last N days
        ranges["last 7 days"] = (calendar.date(byAdding: .day, value: -7, to: todayStart)!, todayEnd)
        ranges["last 30 days"] = (calendar.date(byAdding: .day, value: -30, to: todayStart)!, todayEnd)
        ranges["last 90 days"] = (calendar.date(byAdding: .day, value: -90, to: todayStart)!, todayEnd)
        
        // This year (1 Jan–today)
        let thisYearStart = calendar.date(from: calendar.dateComponents([.year], from: now))!
        ranges["this year"] = (thisYearStart, todayEnd)
        
        // Last year (all of previous calendar year)
        let lastYearStart = calendar.date(byAdding: .year, value: -1, to: thisYearStart)!
        let lastYearEnd = calendar.date(byAdding: .day, value: -1, to: thisYearStart)!
            .applying(hour: 23, minute: 59, second: 59, calendar: calendar)
        ranges["last year"] = (lastYearStart, lastYearEnd)
        
        // Specific years (support last 5 years)
        let currentYear = calendar.component(.year, from: now)
        for yearOffset in 0...5 {
            let year = currentYear - yearOffset
            let yearStartComps = DateComponents(year: year, month: 1, day: 1)
            let yearEndComps = DateComponents(year: year, month: 12, day: 31, hour: 23, minute: 59, second: 59)
            if let start = calendar.date(from: yearStartComps),
               let end = calendar.date(from: yearEndComps) {
                ranges["\(year)"] = (start, end)
                ranges["in \(year)"] = (start, end)
            }
        }
        
        // Month names - assume historical (most recent past occurrence)
        let currentMonth = calendar.component(.month, from: now)
        let monthNames = ["january", "february", "march", "april", "may", "june",
                         "july", "august", "september", "october", "november", "december"]
        for (index, monthName) in monthNames.enumerated() {
            let monthNum = index + 1
            // If the month is <= current month, use current year (most recent past)
            // If the month is > current month, use previous year (hasn't happened yet this year)
            let yearToUse = monthNum <= currentMonth ? currentYear : currentYear - 1
            let startComps = DateComponents(year: yearToUse, month: monthNum, day: 1)
            let endComps = DateComponents(year: yearToUse, month: monthNum + 1, day: 0, hour: 23, minute: 59, second: 59)
            if let start = calendar.date(from: startComps),
               let end = calendar.date(from: endComps) {
                ranges[monthName] = (start, end)
                ranges["in \(monthName)"] = (start, end)
            }
        }
        
        self.dateRanges = ranges
    }
    
    func call(arguments: Arguments) async throws -> String {
        let normalized = arguments.datePhrase.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        // If explicitly none or empty
        if normalized == "none" || normalized.isEmpty {
            let result = Result(
                startDate: nil,
                endDate: nil,
                interpretation: "No date range specified. Query applies to all available transactions."
            )
            await recordToolCall(datePhrase: arguments.datePhrase, result: result)
            return try encodeResult(result)
        }
        
        // Try exact match first
        if let (start, end) = dateRanges[normalized] {
            let result = Result(
                startDate: iso(start),
                endDate: iso(end),
                interpretation: "'\(arguments.datePhrase)' → \(iso(start)) to \(iso(end))"
            )
            await recordToolCall(datePhrase: arguments.datePhrase, result: result)
            return try encodeResult(result)
        }
        
        // Try to parse month/year combos like "January 2024" or "Feb 2025"
        let monthNames = ["january", "february", "march", "april", "may", "june",
                         "july", "august", "september", "october", "november", "december"]
        let shortMonthNames = ["jan", "feb", "mar", "apr", "may", "jun",
                              "jul", "aug", "sep", "oct", "nov", "dec"]
        
        for (index, monthName) in monthNames.enumerated() {
            if normalized.contains(monthName) || normalized.contains(shortMonthNames[index]) {
                // Check if there's a year in the phrase (4 digits)
                if let yearMatch = normalized.range(of: "\\d{4}", options: .regularExpression),
                   let year = Int(normalized[yearMatch]) {
                    let monthNum = index + 1
                    let calendar = Calendar.current
                    let startComps = DateComponents(year: year, month: monthNum, day: 1)
                    let endComps = DateComponents(year: year, month: monthNum + 1, day: 0, hour: 23, minute: 59, second: 59)
                    if let start = calendar.date(from: startComps),
                       let end = calendar.date(from: endComps) {
                        let result = Result(
                            startDate: iso(start),
                            endDate: iso(end),
                            interpretation: "'\(arguments.datePhrase)' → \(iso(start)) to \(iso(end))"
                        )
                        await recordToolCall(datePhrase: arguments.datePhrase, result: result)
                        return try encodeResult(result)
                    }
                }
                // No year specified, use current year
                if let (start, end) = dateRanges[monthName] {
                    let result = Result(
                        startDate: iso(start),
                        endDate: iso(end),
                        interpretation: "'\(arguments.datePhrase)' → \(iso(start)) to \(iso(end))"
                    )
                    await recordToolCall(datePhrase: arguments.datePhrase, result: result)
                    return try encodeResult(result)
                }
            }
        }
        
        // Try partial match for other phrases
        for (key, (start, end)) in dateRanges {
            if normalized.contains(key) {
                let result = Result(
                    startDate: iso(start),
                    endDate: iso(end),
                    interpretation: "'\(arguments.datePhrase)' → \(iso(start)) to \(iso(end))"
                )
                await recordToolCall(datePhrase: arguments.datePhrase, result: result)
                return try encodeResult(result)
            }
        }
        
        // Not recognized - return null dates with explanation
        let result = Result(
            startDate: nil,
            endDate: nil,
            interpretation: "Could not parse '\(arguments.datePhrase)' as a date range. Query will apply to all available transactions."
        )
        await recordToolCall(datePhrase: arguments.datePhrase, result: result)
        return try encodeResult(result)
    }
    
    private func recordToolCall(datePhrase: String, result: Result) async {
        await MainActor.run {
            capture.appendToolCall(ToolCallRecord(
                toolName: name,
                operation: result.interpretation,
                merchant: nil,
                rawCategory: nil,
                category: nil,
                startDate: result.startDate,
                endDate: result.endDate,
                transactionType: nil,
                resultCount: result.startDate != nil ? 1 : 0
            ))
        }
    }
    
    private func iso(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        return formatter.string(from: date)
    }
    
    private func encodeResult(_ result: Result) throws -> String {
        let data = try JSONEncoder().encode(result)
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}

private extension Date {
    func applying(hour: Int, minute: Int, second: Int, calendar: Calendar) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: second, of: self) ?? self
    }
}
