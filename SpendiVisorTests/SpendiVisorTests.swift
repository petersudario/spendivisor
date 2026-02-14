//
//  SpendiVisorTests.swift
//  SpendiVisorTests
//
//  Created by Pepo on 10/02/26.
//

import XCTest
import SwiftData
@testable import SpendiVisor

final class SpendiVisorTests: XCTestCase {
    
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!
    
    override func setUpWithError() throws {
        let schema = Schema([Income.self, Expense.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        modelContainer = try ModelContainer(for: schema, configurations: [config])
        modelContext = ModelContext(modelContainer)
    }
    
    override func tearDownWithError() throws {
        modelContainer = nil
        modelContext = nil
    }
    
    // MARK: - Income Tests
    
    func testIncomeCreation() throws {
        let income = Income(
            source: "Emprego Principal",
            amount: 3500.00,
            date: Date(),
            notes: "Salário mensal"
        )
        
        XCTAssertEqual(income.source, "Emprego Principal")
        XCTAssertEqual(income.amount, 3500.00)
        XCTAssertEqual(income.notes, "Salário mensal")
        XCTAssertNotNil(income.id)
        XCTAssertNotNil(income.createdAt)
    }
    
    func testIncomeDefaultValues() throws {
        let income = Income(
            source: "Freelance",
            amount: 1000.00,
            date: Date()
        )
        
        XCTAssertEqual(income.notes, "")
        XCTAssertNotNil(income.createdAt)
    }
    
    func testIncomePersistence() throws {
        let income = Income(
            source: "Test Source",
            amount: 500.00,
            date: Date()
        )
        
        modelContext.insert(income)
        try modelContext.save()
        
        let descriptor = FetchDescriptor<Income>()
        let fetchedIncomes = try modelContext.fetch(descriptor)
        
        XCTAssertEqual(fetchedIncomes.count, 1)
        XCTAssertEqual(fetchedIncomes.first?.source, "Test Source")
        XCTAssertEqual(fetchedIncomes.first?.amount, 500.00)
    }
    
    // MARK: - Expense Tests
    
    func testExpenseCreation() throws {
        let expense = Expense(
            name: "Almoço",
            amount: 35.50,
            location: "Restaurante",
            expenseDescription: "Almoço de trabalho",
            category: .food,
            paymentType: .cash
        )
        
        XCTAssertEqual(expense.name, "Almoço")
        XCTAssertEqual(expense.amount, 35.50)
        XCTAssertEqual(expense.location, "Restaurante")
        XCTAssertEqual(expense.expenseDescription, "Almoço de trabalho")
        XCTAssertEqual(expense.category, .food)
        XCTAssertEqual(expense.paymentType, .cash)
        XCTAssertFalse(expense.isInstallment)
    }
    
    func testExpenseDefaultValues() throws {
        let expense = Expense(
            name: "Test",
            amount: 100.00,
            category: .other
        )
        
        XCTAssertEqual(expense.location, "")
        XCTAssertEqual(expense.expenseDescription, "")
        XCTAssertEqual(expense.paymentType, .cash)
        XCTAssertFalse(expense.isInstallment)
        XCTAssertEqual(expense.totalInstallments, 1)
        XCTAssertEqual(expense.currentInstallment, 1)
        XCTAssertNil(expense.installmentGroupId)
    }
    
    func testExpenseInstallment() throws {
        let groupId = UUID()
        let expense = Expense(
            name: "iPhone",
            amount: 999.00,
            category: .technology,
            paymentType: .installments,
            isInstallment: true,
            totalInstallments: 12,
            currentInstallment: 1,
            installmentGroupId: groupId
        )
        
        XCTAssertTrue(expense.isInstallment)
        XCTAssertEqual(expense.totalInstallments, 12)
        XCTAssertEqual(expense.currentInstallment, 1)
        XCTAssertEqual(expense.installmentGroupId, groupId)
        XCTAssertEqual(expense.installmentDescription, "1/12")
    }
    
    func testExpenseFutureDate() throws {
        let futureDate = Calendar.current.date(byAdding: .day, value: 7, to: Date())!
        let expense = Expense(
            name: "Programado",
            amount: 100.00,
            category: .other,
            date: futureDate
        )
        
        XCTAssertTrue(expense.isFutureExpense)
    }
    
    func testExpensePastDate() throws {
        let pastDate = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        let expense = Expense(
            name: "Passado",
            amount: 100.00,
            category: .other,
            date: pastDate
        )
        
        XCTAssertFalse(expense.isFutureExpense)
    }
    
    func testExpensePersistence() throws {
        let expense = Expense(
            name: "Test Expense",
            amount: 250.00,
            category: .groceries
        )
        
        modelContext.insert(expense)
        try modelContext.save()
        
        let descriptor = FetchDescriptor<Expense>()
        let fetchedExpenses = try modelContext.fetch(descriptor)
        
        XCTAssertEqual(fetchedExpenses.count, 1)
        XCTAssertEqual(fetchedExpenses.first?.name, "Test Expense")
        XCTAssertEqual(fetchedExpenses.first?.category, .groceries)
    }
    
    // MARK: - ExpenseCategory Tests
    
    func testExpenseCategoryRawValues() throws {
        XCTAssertEqual(ExpenseCategory.food.rawValue, "Comida")
        XCTAssertEqual(ExpenseCategory.entertainment.rawValue, "Entretenimento")
        XCTAssertEqual(ExpenseCategory.transport.rawValue, "Transporte")
        XCTAssertEqual(ExpenseCategory.hobbies.rawValue, "Hobbies")
        XCTAssertEqual(ExpenseCategory.games.rawValue, "Jogos")
        XCTAssertEqual(ExpenseCategory.technology.rawValue, "Tecnologia")
        XCTAssertEqual(ExpenseCategory.subscriptions.rawValue, "Assinaturas")
        XCTAssertEqual(ExpenseCategory.groceries.rawValue, "Mercado")
        XCTAssertEqual(ExpenseCategory.clothing.rawValue, "Roupa")
        XCTAssertEqual(ExpenseCategory.other.rawValue, "Outros")
    }
    
    func testExpenseCategoryIcons() throws {
        XCTAssertEqual(ExpenseCategory.food.icon, "fork.knife")
        XCTAssertEqual(ExpenseCategory.entertainment.icon, "theatermasks")
        XCTAssertEqual(ExpenseCategory.transport.icon, "car.fill")
        XCTAssertEqual(ExpenseCategory.technology.icon, "laptopcomputer")
    }
    
    func testExpenseCategoryCodable() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        
        let original = ExpenseCategory.food
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(ExpenseCategory.self, from: data)
        
        XCTAssertEqual(original, decoded)
    }
    
    // MARK: - PaymentType Tests
    
    func testPaymentTypeRawValues() throws {
        XCTAssertEqual(PaymentType.cash.rawValue, "À Vista")
        XCTAssertEqual(PaymentType.installments.rawValue, "Parcelado")
    }
    
    func testPaymentTypeIcons() throws {
        XCTAssertEqual(PaymentType.cash.icon, "banknote")
        XCTAssertEqual(PaymentType.installments.icon, "creditcard")
    }
    
    // MARK: - Currency Extension Tests
    
    func testCurrencyFormatting() throws {
        let value1: Double = 1234.56
        let value2: Double = 0.00
        let value3: Double = 1000000.00
        
        XCTAssertTrue(value1.asCurrency.contains("1.234,56") || value1.asCurrency.contains("1234,56"))
        XCTAssertTrue(value2.asCurrency.contains("0,00"))
        XCTAssertTrue(value3.asCurrency.contains("R$"))
    }
    
    func testCompactCurrencyFormatting() throws {
        let smallValue: Double = 500.00
        let largeValue: Double = 2500.00
        
        XCTAssertTrue(smallValue.asCompactCurrency.contains("R$"))
        XCTAssertTrue(largeValue.asCompactCurrency.contains("k"))
    }
    
    // MARK: - Date Extension Tests
    
    func testStartOfMonth() throws {
        let calendar = Calendar.current
        let date = calendar.date(from: DateComponents(year: 2026, month: 2, day: 15))!
        let startOfMonth = date.startOfMonth
        
        let components = calendar.dateComponents([.year, .month, .day], from: startOfMonth)
        XCTAssertEqual(components.year, 2026)
        XCTAssertEqual(components.month, 2)
        XCTAssertEqual(components.day, 1)
    }
    
    func testEndOfMonth() throws {
        let calendar = Calendar.current
        let date = calendar.date(from: DateComponents(year: 2026, month: 2, day: 15))!
        let endOfMonth = date.endOfMonth
        
        let components = calendar.dateComponents([.year, .month, .day], from: endOfMonth)
        XCTAssertEqual(components.year, 2026)
        XCTAssertEqual(components.month, 2)
        XCTAssertEqual(components.day, 28)
    }
    
    func testStartOfWeek() throws {
        let calendar = Calendar.current
        let date = calendar.date(from: DateComponents(year: 2026, month: 2, day: 12))!
        let startOfWeek = date.startOfWeek
        
        let weekday = calendar.component(.weekday, from: startOfWeek)
        XCTAssertEqual(weekday, calendar.firstWeekday)
    }
    
    func testIsSameMonth() throws {
        let calendar = Calendar.current
        let date1 = calendar.date(from: DateComponents(year: 2026, month: 2, day: 10))!
        let date2 = calendar.date(from: DateComponents(year: 2026, month: 2, day: 25))!
        let date3 = calendar.date(from: DateComponents(year: 2026, month: 3, day: 10))!
        
        XCTAssertTrue(date1.isSameMonth(as: date2))
        XCTAssertFalse(date1.isSameMonth(as: date3))
    }
    
    func testBiWeekPeriod() throws {
        let calendar = Calendar.current
        let firstHalf = calendar.date(from: DateComponents(year: 2026, month: 2, day: 10))!
        let secondHalf = calendar.date(from: DateComponents(year: 2026, month: 2, day: 20))!
        
        let firstHalfStart = firstHalf.startOfBiWeek
        let secondHalfStart = secondHalf.startOfBiWeek
        
        let firstDay = calendar.component(.day, from: firstHalfStart)
        let secondDay = calendar.component(.day, from: secondHalfStart)
        
        XCTAssertEqual(firstDay, 1)
        XCTAssertEqual(secondDay, 16)
    }
    
    // MARK: - TimePeriod Tests
    
    func testTimePeriodDateRanges() throws {
        let date = Date()
        
        let weekRange = TimePeriod.week.dateRange(for: date)
        XCTAssertLessThan(weekRange.start, weekRange.end)
        
        let monthRange = TimePeriod.month.dateRange(for: date)
        XCTAssertLessThan(monthRange.start, monthRange.end)
        
        let yearRange = TimePeriod.year.dateRange(for: date)
        XCTAssertLessThan(yearRange.start, yearRange.end)
    }
    
    func testTimePeriodNavigation() throws {
        let date = Date()
        
        let previousMonth = TimePeriod.month.previousDate(from: date)
        let nextMonth = TimePeriod.month.nextDate(from: date)
        
        XCTAssertLessThan(previousMonth, date)
        XCTAssertGreaterThan(nextMonth, date)
    }
    
    // MARK: - Integration Tests
    
    func testMultipleExpenseCategories() throws {
        let expenses = [
            Expense(name: "Almoço", amount: 30.00, category: .food),
            Expense(name: "Uber", amount: 25.00, category: .transport),
            Expense(name: "Netflix", amount: 39.90, category: .subscriptions),
            Expense(name: "Mercado", amount: 200.00, category: .groceries)
        ]
        
        for expense in expenses {
            modelContext.insert(expense)
        }
        try modelContext.save()
        
        let descriptor = FetchDescriptor<Expense>()
        let fetchedExpenses = try modelContext.fetch(descriptor)
        
        XCTAssertEqual(fetchedExpenses.count, 4)
        
        let total = fetchedExpenses.reduce(0) { $0 + $1.amount }
        XCTAssertEqual(total, 294.90, accuracy: 0.01)
    }
    
    func testExpenseUpdateCategory() throws {
        let expense = Expense(
            name: "Compra",
            amount: 100.00,
            category: .other
        )
        
        modelContext.insert(expense)
        try modelContext.save()
        
        expense.category = .technology
        try modelContext.save()
        
        let descriptor = FetchDescriptor<Expense>()
        let fetchedExpenses = try modelContext.fetch(descriptor)
        
        XCTAssertEqual(fetchedExpenses.first?.category, .technology)
        XCTAssertEqual(fetchedExpenses.first?.categoryRawValue, "Tecnologia")
    }
    
    func testIncomeAndExpenseBalance() throws {
        let income = Income(source: "Salário", amount: 5000.00, date: Date())
        let expense1 = Expense(name: "Aluguel", amount: 1500.00, category: .other)
        let expense2 = Expense(name: "Mercado", amount: 500.00, category: .groceries)
        
        modelContext.insert(income)
        modelContext.insert(expense1)
        modelContext.insert(expense2)
        try modelContext.save()
        
        let incomeDescriptor = FetchDescriptor<Income>()
        let expenseDescriptor = FetchDescriptor<Expense>()
        
        let incomes = try modelContext.fetch(incomeDescriptor)
        let expenses = try modelContext.fetch(expenseDescriptor)
        
        let totalIncome = incomes.reduce(0) { $0 + $1.amount }
        let totalExpenses = expenses.reduce(0) { $0 + $1.amount }
        let balance = totalIncome - totalExpenses
        
        XCTAssertEqual(balance, 3000.00, accuracy: 0.01)
    }
}
