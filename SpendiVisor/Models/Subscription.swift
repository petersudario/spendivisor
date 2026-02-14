//
//  Subscription.swift
//  SpendiVisor
//

import Foundation
import SwiftData

@Model
final class Subscription {
    var id: UUID
    var name: String
    var amount: Double
    var categoryRawValue: String
    var paymentTypeRawValue: String
    var startDate: Date
    var isActive: Bool
    var lastGeneratedDate: Date?
    var createdAt: Date
    
    // Computed properties for enums
    var category: ExpenseCategory {
        get { ExpenseCategory(rawValue: categoryRawValue) ?? .subscriptions }
        set { categoryRawValue = newValue.rawValue }
    }
    
    var paymentType: PaymentType {
        get { PaymentType(rawValue: paymentTypeRawValue) ?? .cash }
        set { paymentTypeRawValue = newValue.rawValue }
    }
    
    init(
        id: UUID = UUID(),
        name: String,
        amount: Double,
        category: ExpenseCategory = .subscriptions,
        paymentType: PaymentType = .cash,
        startDate: Date = Date(),
        isActive: Bool = true,
        lastGeneratedDate: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.amount = amount
        self.categoryRawValue = category.rawValue
        self.paymentTypeRawValue = paymentType.rawValue
        self.startDate = startDate
        self.isActive = isActive
        self.lastGeneratedDate = lastGeneratedDate
        self.createdAt = createdAt
    }
}

extension Subscription {
    static var preview: Subscription {
        Subscription(
            name: "Netflix",
            amount: 55.90,
            category: .subscriptions,
            paymentType: .cash
        )
    }
}
