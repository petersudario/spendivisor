//
//  Income.swift
//  SpendiVisor
//

import Foundation
import SwiftData

@Model
final class Income {
    var id: UUID
    var source: String
    var amount: Double
    var date: Date
    var notes: String
    var createdAt: Date
    
    init(
        id: UUID = UUID(),
        source: String,
        amount: Double,
        date: Date,
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.source = source
        self.amount = amount
        self.date = date
        self.notes = notes
        self.createdAt = createdAt
    }
}

extension Income {
    static var preview: Income {
        Income(
            source: "Emprego Principal",
            amount: 3500.00,
            date: Date(),
            notes: "Salário mensal"
        )
    }
    
    static var previewList: [Income] {
        [
            Income(source: "Emprego Principal", amount: 3500.00, date: Date(), notes: "Salário dia 15"),
            Income(source: "Freelance", amount: 1200.00, date: Date().addingTimeInterval(-86400 * 5), notes: "Projeto web"),
            Income(source: "Emprego Secundário", amount: 1800.00, date: Date().addingTimeInterval(-86400 * 15), notes: "Salário fim do mês")
        ]
    }
}
