//
//  Expense.swift
//  SpendiVisor
//

import Foundation
import SwiftData

@Model
final class Expense {
    var id: UUID
    var name: String
    var amount: Double
    var location: String
    var expenseDescription: String
    var categoryRawValue: String
    var paymentTypeRawValue: String
    var date: Date
    var createdAt: Date
    
    // Installment properties
    var isInstallment: Bool
    var totalInstallments: Int
    var currentInstallment: Int
    var installmentGroupId: UUID?
    var subscriptionId: UUID?
    
    // Computed properties for enums
    var category: ExpenseCategory {
        get { ExpenseCategory(rawValue: categoryRawValue) ?? .other }
        set { categoryRawValue = newValue.rawValue }
    }
    
    var paymentType: PaymentType {
        get { PaymentType(rawValue: paymentTypeRawValue) ?? .cash }
        set { paymentTypeRawValue = newValue.rawValue }
    }
    
    var isFutureExpense: Bool {
        date > Date()
    }
    
    var installmentDescription: String {
        guard isInstallment else { return "" }
        return "\(currentInstallment)/\(totalInstallments)"
    }
    
    init(
        id: UUID = UUID(),
        name: String,
        amount: Double,
        location: String = "",
        expenseDescription: String = "",
        category: ExpenseCategory,
        paymentType: PaymentType = .cash,
        date: Date = Date(),
        createdAt: Date = Date(),
        isInstallment: Bool = false,
        totalInstallments: Int = 1,
        currentInstallment: Int = 1,
        installmentGroupId: UUID? = nil,
        subscriptionId: UUID? = nil
    ) {
        self.id = id
        self.name = name
        self.amount = amount
        self.location = location
        self.expenseDescription = expenseDescription
        self.categoryRawValue = category.rawValue
        self.paymentTypeRawValue = paymentType.rawValue
        self.date = date
        self.createdAt = createdAt
        self.isInstallment = isInstallment
        self.totalInstallments = totalInstallments
        self.currentInstallment = currentInstallment
        self.installmentGroupId = installmentGroupId
        self.subscriptionId = subscriptionId
    }
}

extension Expense {
    static var preview: Expense {
        Expense(
            name: "Almoço",
            amount: 35.50,
            location: "Restaurante do Centro",
            expenseDescription: "Almoço de trabalho",
            category: .food,
            paymentType: .cash
        )
    }
    
    static var previewList: [Expense] {
        [
            Expense(name: "Almoço", amount: 35.50, location: "Restaurante", category: .food),
            Expense(name: "Uber", amount: 25.00, location: "Casa → Trabalho", category: .transport),
            Expense(name: "Netflix", amount: 39.90, category: .subscriptions),
            Expense(name: "Mercado", amount: 250.00, location: "Supermercado Extra", category: .groceries),
            Expense(name: "iPhone 15", amount: 999.00, location: "Apple Store", category: .technology, paymentType: .installments, isInstallment: true, totalInstallments: 12, currentInstallment: 1)
        ]
    }
}
