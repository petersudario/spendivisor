//
//  SubscriptionService.swift
//  SpendiVisor
//

import Foundation
import SwiftData

@MainActor
class SubscriptionService {
    static let shared = SubscriptionService()
    
    private init() {}
    
    func processSubscriptions(context: ModelContext) {
        let descriptor = FetchDescriptor<Subscription>(
            predicate: #Predicate<Subscription> { $0.isActive }
        )
        
        do {
            let activeSubscriptions = try context.fetch(descriptor)
            let now = Date()
            let calendar = Calendar.current
            
            for subscription in activeSubscriptions {
                // Determine the next date to generate
                var generationDate: Date
                if let lastDate = subscription.lastGeneratedDate {
                    generationDate = calendar.date(byAdding: .month, value: 1, to: lastDate) ?? now
                } else {
                    generationDate = subscription.startDate
                }
                
                // Keep generating until we reach the current month/year
                while generationDate <= now {
                    // Check if an expense already exists for this subscription and month
                    if !expenseExists(for: subscription, date: generationDate, context: context) {
                        let expense = Expense(
                            name: subscription.name,
                            amount: subscription.amount,
                            category: subscription.category,
                            paymentType: subscription.paymentType,
                            date: generationDate,
                            subscriptionId: subscription.id
                        )
                        context.insert(expense)
                    }
                    
                    subscription.lastGeneratedDate = generationDate
                    generationDate = calendar.date(byAdding: .month, value: 1, to: generationDate) ?? now
                    
                    // Safety break if somehow we are in an infinite loop
                    if generationDate > now.addingTimeInterval(3600 * 24 * 31 * 12) { break }
                }
            }
            
            try context.save()
        } catch {
            print("Failed to process subscriptions: \(error)")
        }
    }
    
    private func expenseExists(for subscription: Subscription, date: Date, context: ModelContext) -> Bool {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.month, .year], from: date)
        let month = components.month ?? 0
        let year = components.year ?? 0
        
        let subId = subscription.id
        let descriptor = FetchDescriptor<Expense>(
            predicate: #Predicate<Expense> { $0.subscriptionId == subId }
        )
        
        do {
            let expenses = try context.fetch(descriptor)
            return expenses.contains {
                let expComp = calendar.dateComponents([.month, .year], from: $0.date)
                return expComp.month == month && expComp.year == year
            }
        } catch {
            return false
        }
    }
}
