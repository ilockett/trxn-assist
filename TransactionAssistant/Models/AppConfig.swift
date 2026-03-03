// TransactionAssistant

import Foundation

/// App-wide numeric tunables that control query behaviour.
enum AppConfig {
    /// Number of months to look back when computing averages (e.g. "average spend per month").
    static var averagingMonths: Int = 6

    /// Number of days that constitute "recent" for relative queries (e.g. "last week").
    static var recentDays: Int = 7
}
