//
//  DashboardView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Income.date, order: .reverse) private var allIncomes: [Income]
    @Query(sort: \Expense.date, order: .reverse) private var allExpenses: [Expense]
    @Query private var settingsList: [UserSettings]
    
    @State private var selectedPeriod: TimePeriod = .month
    @State private var selectedDate = Date()
    
    private var filteredIncomes: [Income] {
        let (start, end) = selectedPeriod.dateRange(for: selectedDate)
        return allIncomes.filter { $0.date >= start && $0.date <= end }
    }
    
    private var filteredExpenses: [Expense] {
        let (start, end) = selectedPeriod.dateRange(for: selectedDate)
        return allExpenses.filter { $0.date >= start && $0.date <= end }
    }
    
    private var userSettings: UserSettings? {
        settingsList.first
    }
    
    private var monthlyFixedIncome: Double {
        guard let settings = userSettings, settings.monthlyIncome > 0 else { return 0 }
        // Count how many complete months fit in the selected period
        let (start, end) = selectedPeriod.dateRange(for: selectedDate)
        let calendar = Calendar.current
        let startMonth = calendar.component(.month, from: start)
        let startYear = calendar.component(.year, from: start)
        let endMonth = calendar.component(.month, from: end)
        let endYear = calendar.component(.year, from: end)
        let months = max(1, (endYear - startYear) * 12 + (endMonth - startMonth) + 1)
        return settings.monthlyIncome * Double(months)
    }
    
    private var totalIncome: Double {
        filteredIncomes.reduce(0) { $0 + $1.amount } + monthlyFixedIncome
    }
    
    private var totalExpenses: Double {
        filteredExpenses.reduce(0) { $0 + $1.amount }
    }
    
    private var balance: Double {
        totalIncome - totalExpenses
    }
    
    private var expensesByCategory: [(category: ExpenseCategory, total: Double)] {
        var categoryTotals: [ExpenseCategory: Double] = [:]
        for expense in filteredExpenses {
            categoryTotals[expense.category, default: 0] += expense.amount
        }
        return categoryTotals
            .map { (category: $0.key, total: $0.value) }
            .sorted { $0.total > $1.total }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    periodSelector
                    
                    summaryCards
                    
                    if !expensesByCategory.isEmpty {
                        categoryBreakdown
                    }
                    
                    recentTransactions
                }
                .padding()
            }
            .background(Color.theme.secondaryBackground.ignoresSafeArea())
            .navigationTitle("SpendiVisor")
        }
    }
    
    private var periodSelector: some View {
        VStack(spacing: 12) {
            Picker("Período", selection: $selectedPeriod) {
                ForEach(TimePeriod.allCases) { period in
                    Text(period.displayName).tag(period)
                }
            }
            .pickerStyle(.segmented)
            
            HStack {
                Button {
                    selectedDate = selectedPeriod.previousDate(from: selectedDate)
                } label: {
                    Image(systemName: "chevron.left")
                        .fontWeight(.semibold)
                }
                
                Spacer()
                
                Text(selectedPeriod.formatDate(selectedDate))
                    .font(.headline)
                
                Spacer()
                
                Button {
                    selectedDate = selectedPeriod.nextDate(from: selectedDate)
                } label: {
                    Image(systemName: "chevron.right")
                        .fontWeight(.semibold)
                }
            }
            .padding(.horizontal)
        }
        .padding()
        .background(Color.theme.background, in: RoundedRectangle(cornerRadius: 16))
    }
    
    private var monthlyContextData: (income: Double, expense: Double) {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: selectedDate)
        let startOfMonth = calendar.date(from: components) ?? selectedDate
        let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, second: -1), to: startOfMonth) ?? selectedDate
        
        let monthlyIncomes = allIncomes.filter { $0.date >= startOfMonth && $0.date <= endOfMonth }
        let monthlyExpenses = allExpenses.filter { $0.date >= startOfMonth && $0.date <= endOfMonth }
        
        // Fixed income for 1 month
        let fixedIncome = (userSettings?.monthlyIncome ?? 0)
        
        let totalIncome = fixedIncome + monthlyIncomes.reduce(0) { $0 + $1.amount }
        let totalExpense = monthlyExpenses.reduce(0) { $0 + $1.amount }
        
        return (totalIncome, totalExpense)
    }
    
    private var summaryCards: some View {
        Group {
            let context = monthlyContextData
            PeriodSummaryView(
                period: selectedPeriod,
                date: selectedDate,
                income: totalIncome,
                expenses: totalExpenses,
                monthlyContextIncome: context.income,
                monthlyContextExpenses: context.expense
            )
        }
    }
    
    private var categoryBreakdown: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Gastos por Categoria")
                .font(.headline)
            
            ForEach(expensesByCategory, id: \.category) { item in
                CategoryRow(
                    category: item.category,
                    amount: item.total,
                    percentage: totalExpenses > 0 ? item.total / totalExpenses : 0
                )
            }
        }
        .padding()
        .background(Color.theme.background, in: RoundedRectangle(cornerRadius: 16))
    }
    
    private var recentTransactions: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Transações Recentes")
                .font(.headline)
            
            if filteredExpenses.isEmpty && filteredIncomes.isEmpty {
                ContentUnavailableView(
                    "Nenhuma transação",
                    systemImage: "tray",
                    description: Text("Adicione ganhos ou gastos para começar")
                )
                .frame(height: 150)
            } else {
                let recentItems = getRecentTransactions()
                ForEach(recentItems.prefix(5), id: \.id) { item in
                    TransactionRow(item: item)
                }
            }
        }
        .padding()
        .background(Color.theme.background, in: RoundedRectangle(cornerRadius: 16))
    }
    
    private func getRecentTransactions() -> [TransactionItem] {
        var items: [TransactionItem] = []
        
        for income in filteredIncomes {
            items.append(TransactionItem(
                id: income.id,
                name: income.source,
                amount: income.amount,
                date: income.date,
                isIncome: true,
                category: nil
            ))
        }
        
        for expense in filteredExpenses {
            items.append(TransactionItem(
                id: expense.id,
                name: expense.name,
                amount: expense.amount,
                date: expense.date,
                isIncome: false,
                category: expense.category
            ))
        }
        
        return items.sorted { $0.date > $1.date }
    }
}

struct TransactionItem: Identifiable {
    let id: UUID
    let name: String
    let amount: Double
    let date: Date
    let isIncome: Bool
    let category: ExpenseCategory?
}

struct SummaryCard: View {
    let title: String
    let value: Double
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)
                Spacer()
            }
            
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Text(value.asCurrency)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(color)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.theme.background, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct BalanceCard: View {
    let balance: Double
    
    private var isPositive: Bool {
        balance >= 0
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Saldo")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Text(balance.asCurrency)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundStyle(isPositive ? .green : .red)
            }
            
            Spacer()
            
            Image(systemName: isPositive ? "arrow.up.right.circle.fill" : "arrow.down.right.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(isPositive ? .green : .red)
        }
        .padding()
        .background(
            LinearGradient(
                colors: [
                    isPositive ? Color.green.opacity(0.1) : Color.red.opacity(0.1),
                    Color.theme.background
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 16)
        )
    }
}

struct CategoryRow: View {
    let category: ExpenseCategory
    let amount: Double
    let percentage: Double
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: category.icon)
                    .font(.body)
                    .foregroundStyle(Color.theme.color(for: category))
                    .frame(width: 24)
                
                Text(category.rawValue)
                    .font(.subheadline)
                
                Spacer()
                
                Text(amount.asCurrency)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text("\(Int(percentage * 100))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 40, alignment: .trailing)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.theme.secondaryBackground)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.theme.color(for: category))
                        .frame(width: geometry.size.width * percentage)
                }
            }
            .frame(height: 6)
        }
    }
}

struct TransactionRow: View {
    let item: TransactionItem
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(item.isIncome ? Color.green.opacity(0.2) : Color.theme.color(for: item.category ?? .other).opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: item.isIncome ? "arrow.down" : (item.category?.icon ?? "ellipsis.circle"))
                        .font(.body)
                        .foregroundStyle(item.isIncome ? .green : Color.theme.color(for: item.category ?? .other))
                }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(item.date.shortDateString)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Text(item.isIncome ? "+\(item.amount.asCurrency)" : "-\(item.amount.asCurrency)")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(item.isIncome ? .green : .red)
        }
    }
}

#Preview {
    DashboardView()
        .modelContainer(for: [Income.self, Expense.self], inMemory: true)
}
