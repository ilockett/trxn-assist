// TransactionAssistant

import Foundation
import SwiftData

/// Generates a realistic set of sample transactions spanning ~7 months,
/// suitable for seeding the store on first launch.
enum SampleData {
    static func transactions() -> [Transaction] {
        let calendar = Calendar.current
        let now = Date.now

        /// Convenience: create a date at a given offset in days from today.
        func daysAgo(_ days: Int) -> Date {
            calendar.date(byAdding: .day, value: -days, to: now) ?? now
        }

        return [
            // --- Groceries ---
            Transaction(date: daysAgo(3),   amount: 72.40,  merchant: "Tesco",               category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(10),  amount: 58.15,  merchant: "Sainsbury's",          category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(17),  amount: 84.30,  merchant: "Tesco",               category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(24),  amount: 110.60, merchant: "Costco",              category: "Groceries",     transactionDescription: "Bulk shop",             type: .debit),
            Transaction(date: daysAgo(31),  amount: 49.90,  merchant: "Aldi",                category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(38),  amount: 91.75,  merchant: "Waitrose",            category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(45),  amount: 63.20,  merchant: "Sainsbury's",          category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(52),  amount: 55.80,  merchant: "Aldi",                category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(62),  amount: 78.45,  merchant: "Tesco",               category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(70),  amount: 44.60,  merchant: "Lidl",                category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(80),  amount: 88.20,  merchant: "Waitrose",            category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(90),  amount: 61.35,  merchant: "Sainsbury's",          category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(100), amount: 47.90,  merchant: "Aldi",                category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(110), amount: 82.50,  merchant: "Tesco",               category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(120), amount: 56.70,  merchant: "Lidl",                category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(130), amount: 95.10,  merchant: "Waitrose",            category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(140), amount: 67.85,  merchant: "Sainsbury's",          category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(150), amount: 53.40,  merchant: "Aldi",                category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(160), amount: 79.60,  merchant: "Tesco",               category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),
            Transaction(date: daysAgo(170), amount: 42.25,  merchant: "Lidl",                category: "Groceries",     transactionDescription: "Weekly shop",           type: .debit),

            // --- Dining ---
            Transaction(date: daysAgo(2),   amount: 38.50,  merchant: "Wahaca",              category: "Dining",        transactionDescription: "Lunch",                 type: .debit),
            Transaction(date: daysAgo(5),   amount: 72.00,  merchant: "Dishoom",             category: "Dining",        transactionDescription: "Dinner",                type: .debit),
            Transaction(date: daysAgo(9),   amount: 6.80,   merchant: "Pret a Manger",       category: "Dining",        transactionDescription: "Coffee and lunch",      type: .debit),
            Transaction(date: daysAgo(14),  amount: 48.40,  merchant: "Hawksmoor",           category: "Dining",        transactionDescription: "Dinner",                type: .debit),
            Transaction(date: daysAgo(20),  amount: 19.90,  merchant: "Wahaca",              category: "Dining",        transactionDescription: "Lunch",                 type: .debit),
            Transaction(date: daysAgo(28),  amount: 5.50,   merchant: "Pret a Manger",       category: "Dining",        transactionDescription: "Coffee",                type: .debit),
            Transaction(date: daysAgo(35),  amount: 62.00,  merchant: "Dishoom",             category: "Dining",        transactionDescription: "Dinner",                type: .debit),
            Transaction(date: daysAgo(50),  amount: 31.20,  merchant: "Nando's",             category: "Dining",        transactionDescription: "Lunch",                 type: .debit),
            Transaction(date: daysAgo(65),  amount: 7.40,   merchant: "Costa Coffee",        category: "Dining",        transactionDescription: "Coffee",                type: .debit),
            Transaction(date: daysAgo(75),  amount: 85.00,  merchant: "Hawksmoor",           category: "Dining",        transactionDescription: "Dinner",                type: .debit),

            // --- Amazon ---
            Transaction(date: daysAgo(1),   amount: 14.99,  merchant: "Amazon",              category: "Shopping",      transactionDescription: "Books",                 type: .debit),
            Transaction(date: daysAgo(3),   amount: 129.99, merchant: "Amazon",              category: "Shopping",      transactionDescription: "Electronics",           type: .debit),
            Transaction(date: daysAgo(6),   amount: 18.49,  merchant: "Amazon",              category: "Shopping",      transactionDescription: "Household items",        type: .debit),
            Transaction(date: daysAgo(15),  amount: 49.99,  merchant: "Amazon",              category: "Shopping",      transactionDescription: "Clothing",              type: .debit),
            Transaction(date: daysAgo(22),  amount: 29.50,  merchant: "Amazon",              category: "Shopping",      transactionDescription: "Books",                 type: .debit),
            Transaction(date: daysAgo(40),  amount: 79.99,  merchant: "Amazon",              category: "Shopping",      transactionDescription: "Electronics",           type: .debit),
            Transaction(date: daysAgo(55),  amount: 22.99,  merchant: "Amazon",              category: "Shopping",      transactionDescription: "Household items",        type: .debit),
            Transaction(date: daysAgo(68),  amount: 39.99,  merchant: "Amazon",              category: "Shopping",      transactionDescription: "Clothing",              type: .debit),
            Transaction(date: daysAgo(95),  amount: 11.99,  merchant: "Amazon",              category: "Shopping",      transactionDescription: "Books",                 type: .debit),
            Transaction(date: daysAgo(115), amount: 169.99, merchant: "Amazon",              category: "Shopping",      transactionDescription: "Electronics",           type: .debit),

            // --- Transport ---
            Transaction(date: daysAgo(2),   amount: 9.80,   merchant: "TfL",                 category: "Transport",     transactionDescription: "Oyster top-up",         type: .debit),
            Transaction(date: daysAgo(7),   amount: 14.50,  merchant: "Uber",                category: "Transport",     transactionDescription: "Ride",                  type: .debit),
            Transaction(date: daysAgo(12),  amount: 68.00,  merchant: "BP",                  category: "Transport",     transactionDescription: "Petrol",                type: .debit),
            Transaction(date: daysAgo(19),  amount: 9.80,   merchant: "TfL",                 category: "Transport",     transactionDescription: "Oyster top-up",         type: .debit),
            Transaction(date: daysAgo(30),  amount: 65.40,  merchant: "Shell",               category: "Transport",     transactionDescription: "Petrol",                type: .debit),
            Transaction(date: daysAgo(44),  amount: 22.30,  merchant: "National Rail",       category: "Transport",     transactionDescription: "Train ticket",          type: .debit),
            Transaction(date: daysAgo(60),  amount: 58.90,  merchant: "BP",                  category: "Transport",     transactionDescription: "Petrol",                type: .debit),
            Transaction(date: daysAgo(85),  amount: 18.40,  merchant: "Uber",                category: "Transport",     transactionDescription: "Ride",                  type: .debit),

            // --- Subscriptions ---
            Transaction(date: daysAgo(5),   amount: 17.99,  merchant: "Netflix",             category: "Subscriptions", transactionDescription: "Monthly subscription",   type: .debit),
            Transaction(date: daysAgo(35),  amount: 17.99,  merchant: "Netflix",             category: "Subscriptions", transactionDescription: "Monthly subscription",   type: .debit),
            Transaction(date: daysAgo(65),  amount: 17.99,  merchant: "Netflix",             category: "Subscriptions", transactionDescription: "Monthly subscription",   type: .debit),
            Transaction(date: daysAgo(95),  amount: 17.99,  merchant: "Netflix",             category: "Subscriptions", transactionDescription: "Monthly subscription",   type: .debit),
            Transaction(date: daysAgo(125), amount: 17.99,  merchant: "Netflix",             category: "Subscriptions", transactionDescription: "Monthly subscription",   type: .debit),
            Transaction(date: daysAgo(7),   amount: 11.99,  merchant: "Spotify",             category: "Subscriptions", transactionDescription: "Monthly subscription",   type: .debit),
            Transaction(date: daysAgo(37),  amount: 11.99,  merchant: "Spotify",             category: "Subscriptions", transactionDescription: "Monthly subscription",   type: .debit),
            Transaction(date: daysAgo(67),  amount: 11.99,  merchant: "Spotify",             category: "Subscriptions", transactionDescription: "Monthly subscription",   type: .debit),
            Transaction(date: daysAgo(97),  amount: 11.99,  merchant: "Spotify",             category: "Subscriptions", transactionDescription: "Monthly subscription",   type: .debit),
            Transaction(date: daysAgo(10),  amount: 8.99,   merchant: "Apple",               category: "Subscriptions", transactionDescription: "iCloud+ subscription",   type: .debit),
            Transaction(date: daysAgo(40),  amount: 8.99,   merchant: "Apple",               category: "Subscriptions", transactionDescription: "iCloud+ subscription",   type: .debit),
            Transaction(date: daysAgo(70),  amount: 8.99,   merchant: "Apple",               category: "Subscriptions", transactionDescription: "iCloud+ subscription",   type: .debit),
            Transaction(date: daysAgo(100), amount: 8.99,   merchant: "Apple",               category: "Subscriptions", transactionDescription: "iCloud+ subscription",   type: .debit),

            // --- Utilities ---
            Transaction(date: daysAgo(8),   amount: 95.00,  merchant: "British Gas",         category: "Utilities",     transactionDescription: "Energy bill",           type: .debit),
            Transaction(date: daysAgo(38),  amount: 88.50,  merchant: "British Gas",         category: "Utilities",     transactionDescription: "Energy bill",           type: .debit),
            Transaction(date: daysAgo(68),  amount: 102.40, merchant: "British Gas",         category: "Utilities",     transactionDescription: "Energy bill",           type: .debit),
            Transaction(date: daysAgo(98),  amount: 79.80,  merchant: "British Gas",         category: "Utilities",     transactionDescription: "Energy bill",           type: .debit),
            Transaction(date: daysAgo(128), amount: 118.60, merchant: "British Gas",         category: "Utilities",     transactionDescription: "Energy bill",           type: .debit),
            Transaction(date: daysAgo(158), amount: 91.20,  merchant: "British Gas",         category: "Utilities",     transactionDescription: "Energy bill",           type: .debit),

            // --- Health ---
            Transaction(date: daysAgo(4),   amount: 9.90,   merchant: "Boots",               category: "Health",        transactionDescription: "Prescription",          type: .debit),
            Transaction(date: daysAgo(25),  amount: 65.00,  merchant: "BUPA",                category: "Health",        transactionDescription: "GP appointment",         type: .debit),
            Transaction(date: daysAgo(55),  amount: 12.50,  merchant: "Boots",               category: "Health",        transactionDescription: "Prescription",          type: .debit),
            Transaction(date: daysAgo(90),  amount: 120.00, merchant: "BUPA",                category: "Health",        transactionDescription: "Specialist appointment", type: .debit),

            // --- Entertainment ---
            Transaction(date: daysAgo(6),   amount: 22.00,  merchant: "Odeon",               category: "Entertainment", transactionDescription: "Cinema tickets",         type: .debit),
            Transaction(date: daysAgo(33),  amount: 92.00,  merchant: "Ticketmaster",        category: "Entertainment", transactionDescription: "Concert tickets",        type: .debit),
            Transaction(date: daysAgo(72),  amount: 16.50,  merchant: "Vue Cinema",          category: "Entertainment", transactionDescription: "Cinema tickets",         type: .debit),
            Transaction(date: daysAgo(105), amount: 145.00, merchant: "Ticketmaster",        category: "Entertainment", transactionDescription: "Football match",         type: .debit),

            // --- Travel ---
            Transaction(date: daysAgo(45),  amount: 210.00, merchant: "British Airways",     category: "Travel",        transactionDescription: "Flight LHR-EDI",         type: .debit),
            Transaction(date: daysAgo(46),  amount: 175.00, merchant: "Premier Inn",         category: "Travel",        transactionDescription: "Hotel stay",             type: .debit),
            Transaction(date: daysAgo(120), amount: 320.00, merchant: "easyJet",             category: "Travel",        transactionDescription: "Flight LGW-BCN",         type: .debit),
            Transaction(date: daysAgo(121), amount: 195.00, merchant: "Travelodge",          category: "Travel",        transactionDescription: "Hotel stay",             type: .debit),

            // --- Income ---
            Transaction(date: daysAgo(2),   amount: 3800.00, merchant: "Acme Ltd",           category: "Income",        transactionDescription: "Monthly salary",         type: .credit),
            Transaction(date: daysAgo(32),  amount: 3800.00, merchant: "Acme Ltd",           category: "Income",        transactionDescription: "Monthly salary",         type: .credit),
            Transaction(date: daysAgo(62),  amount: 3800.00, merchant: "Acme Ltd",           category: "Income",        transactionDescription: "Monthly salary",         type: .credit),
            Transaction(date: daysAgo(92),  amount: 3800.00, merchant: "Acme Ltd",           category: "Income",        transactionDescription: "Monthly salary",         type: .credit),
            Transaction(date: daysAgo(122), amount: 3800.00, merchant: "Acme Ltd",           category: "Income",        transactionDescription: "Monthly salary",         type: .credit),
            Transaction(date: daysAgo(152), amount: 3800.00, merchant: "Acme Ltd",           category: "Income",        transactionDescription: "Monthly salary",         type: .credit),
            Transaction(date: daysAgo(182), amount: 3800.00, merchant: "Acme Ltd",           category: "Income",        transactionDescription: "Monthly salary",         type: .credit),
        ]
    }
}
