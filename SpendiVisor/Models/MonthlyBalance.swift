//
//  MonthlyBalance.swift
//  SpendiVisor
//

import Foundation
import SwiftData

@Model
final class MonthlyBalance {
    var id: UUID
    var year: Int
    var month: Int
    var closingBalance: Double
    var timestamp: Date
    
    init(
        id: UUID = UUID(),
        year: Int,
        month: Int,
        closingBalance: Double,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.year = year
        self.month = month
        self.closingBalance = closingBalance
        self.timestamp = timestamp
    }
}
