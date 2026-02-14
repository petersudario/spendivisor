//
//  TimePeriod.swift
//  SpendiVisor
//

import Foundation

enum TimePeriod: String, CaseIterable, Identifiable {
    case week = "Semana"
    case biWeek = "Quinzena"
    case month = "Mês"
    case year = "Ano"
    
    var id: String { rawValue }
    
    var displayName: String { rawValue }
    
    func dateRange(for date: Date) -> (start: Date, end: Date) {
        switch self {
        case .week:
            return (date.startOfWeek, date.endOfWeek)
        case .biWeek:
            return (date.startOfBiWeek, date.endOfBiWeek)
        case .month:
            return (date.startOfMonth, date.endOfMonth)
        case .year:
            return (date.startOfYear, date.endOfYear)
        }
    }
    
    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        
        switch self {
        case .week:
            let start = date.startOfWeek
            let end = date.endOfWeek
            let startFormatter = DateFormatter()
            startFormatter.dateFormat = "d"
            let endFormatter = DateFormatter()
            endFormatter.dateFormat = "d MMM"
            return "\(startFormatter.string(from: start)) - \(endFormatter.string(from: end))"
        case .biWeek:
            let day = Calendar.current.component(.day, from: date)
            formatter.dateFormat = "MMMM yyyy"
            let monthYear = formatter.string(from: date)
            return day <= 15 ? "1ª Quinzena - \(monthYear)" : "2ª Quinzena - \(monthYear)"
        case .month:
            formatter.dateFormat = "MMMM yyyy"
            return formatter.string(from: date).capitalized
        case .year:
            formatter.dateFormat = "yyyy"
            return formatter.string(from: date)
        }
    }
    
    func previousDate(from date: Date) -> Date {
        let calendar = Calendar.current
        switch self {
        case .week:
            return calendar.date(byAdding: .weekOfYear, value: -1, to: date) ?? date
        case .biWeek:
            let day = calendar.component(.day, from: date)
            if day <= 15 {
                // Go to previous month's second half
                if let previousMonth = calendar.date(byAdding: .month, value: -1, to: date) {
                    var components = calendar.dateComponents([.year, .month], from: previousMonth)
                    components.day = 16
                    return calendar.date(from: components) ?? date
                }
            } else {
                // Go to same month's first half
                var components = calendar.dateComponents([.year, .month], from: date)
                components.day = 1
                return calendar.date(from: components) ?? date
            }
            return date
        case .month:
            return calendar.date(byAdding: .month, value: -1, to: date) ?? date
        case .year:
            return calendar.date(byAdding: .year, value: -1, to: date) ?? date
        }
    }
    
    func nextDate(from date: Date) -> Date {
        let calendar = Calendar.current
        switch self {
        case .week:
            return calendar.date(byAdding: .weekOfYear, value: 1, to: date) ?? date
        case .biWeek:
            let day = calendar.component(.day, from: date)
            if day <= 15 {
                // Go to same month's second half
                var components = calendar.dateComponents([.year, .month], from: date)
                components.day = 16
                return calendar.date(from: components) ?? date
            } else {
                // Go to next month's first half
                if let nextMonth = calendar.date(byAdding: .month, value: 1, to: date) {
                    var components = calendar.dateComponents([.year, .month], from: nextMonth)
                    components.day = 1
                    return calendar.date(from: components) ?? date
                }
            }
            return date
        case .month:
            return calendar.date(byAdding: .month, value: 1, to: date) ?? date
        case .year:
            return calendar.date(byAdding: .year, value: 1, to: date) ?? date
        }
    }
}
