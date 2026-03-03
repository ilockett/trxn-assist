// TransactionAssistant

import Foundation

/// Shared helpers for parsing tool arguments in the transaction tools.
enum ToolArgumentParsing {
    nonisolated static func parseDateRange(startDateISO: String?, endDateISO: String?) -> (startDate: Date?, endDate: Date?) {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]

        let startDate = startDateISO.flatMap { formatter.date(from: $0) }
        let endDate = endDateISO
            .flatMap { formatter.date(from: $0) }
            .map { Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: $0) ?? $0 }

        return (startDate, endDate)
    }

    nonisolated static func parseTransactionType(_ value: String?) -> TransactionType? {
        switch value?.lowercased() {
        case "debit":
            return .debit
        case "credit":
            return .credit
        default:
            return nil
        }
    }
}
