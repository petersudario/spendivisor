//
//  UserSettings.swift
//  SpendiVisor
//

import Foundation
import SwiftData

@Model
final class UserSettings {
    var id: UUID
    var monthlyIncome: Double
    var bankBalance: Double
    var bankBalanceDate: Date
    
    init(
        id: UUID = UUID(),
        monthlyIncome: Double = 0,
        bankBalance: Double = 0,
        bankBalanceDate: Date = Date()
    ) {
        self.id = id
        self.monthlyIncome = monthlyIncome
        self.bankBalance = bankBalance
        self.bankBalanceDate = bankBalanceDate
    }
}
