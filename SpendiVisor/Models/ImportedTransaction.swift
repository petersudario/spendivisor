//
//  ImportedTransaction.swift
//  SpendiVisor
//

import Foundation

struct ImportedTransaction: Identifiable {
    let id = UUID()
    var date: Date
    var name: String
    var amount: Double
    var installmentInfo: String?  // ex: "03/10"
    var category: ExpenseCategory
    var isSelected: Bool = true
}
