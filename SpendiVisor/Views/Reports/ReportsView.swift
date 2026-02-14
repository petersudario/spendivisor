//
//  ReportsView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData
import Charts

struct ReportsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Income.date, order: .reverse) private var allIncomes: [Income]
    @Query(sort: \Expense.date, order: .reverse) private var allExpenses: [Expense]
    
    @State private var selectedPeriod: TimePeriod = .month
    @State private var selectedDate = Date()
    @State private var selectedCategory: ExpenseCategory?
    
    private var dateRange: (start: Date, end: Date) {
        selectedPeriod.dateRange(for: selectedDate)
    }
    
    private var filteredIncomes: [Income] {
        let (start, end) = dateRange
        return allIncomes.filter { $0.date >= start && $0.date <= end }
    }
    
    private var filteredExpenses: [Expense] {
        let (start, end) = dateRange
        var filtered = allExpenses.filter { $0.date >= start && $0.date <= end }
        if let category = selectedCategory {
            filtered = filtered.filter { $0.category == category }
        }
        return filtered
    }
    
    private var totalIncome: Double {
        filteredIncomes.reduce(0) { $0 + $1.amount }
    }
    
    private var totalExpenses: Double {
        filteredExpenses.reduce(0) { $0 + $1.amount }
    }
    
    private var balance: Double {
        totalIncome - totalExpenses
    }
    
    private var averageDailyExpense: Double {
        let days = Calendar.current.dateComponents([.day], from: dateRange.start, to: min(dateRange.end, Date())).day ?? 1
        return totalExpenses / Double(max(days, 1))
    }
    
    private var expensesByCategory: [(category: ExpenseCategory, total: Double)] {
        var categoryTotals: [ExpenseCategory: Double] = [:]
        let (start, end) = dateRange
        let baseExpenses = allExpenses.filter { $0.date >= start && $0.date <= end }
        
        for expense in baseExpenses {
            categoryTotals[expense.category, default: 0] += expense.amount
        }
        return categoryTotals
            .map { (category: $0.key, total: $0.value) }
            .sorted { $0.total > $1.total }
    }
    
    private var expensesByDay: [(date: Date, total: Double)] {
        let grouped = Dictionary(grouping: filteredExpenses) { expense in
            Calendar.current.startOfDay(for: expense.date)
        }
        return grouped
            .map { (date: $0.key, total: $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.date < $1.date }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    periodSelector
                    
                    summarySection
                    
                    if !expensesByCategory.isEmpty && selectedCategory == nil {
                        categoryChartSection
                    }
                    
                    if !expensesByDay.isEmpty {
                        dailyChartSection
                    }
                    
                    categoryFilterSection
                    
                    statisticsSection
                }
                .padding()
            }
            .background(Color.theme.secondaryBackground.ignoresSafeArea())
            .navigationTitle("Relatórios")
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
                    withAnimation {
                        selectedDate = selectedPeriod.previousDate(from: selectedDate)
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .fontWeight(.semibold)
                }
                
                Spacer()
                
                Text(selectedPeriod.formatDate(selectedDate))
                    .font(.headline)
                
                Spacer()
                
                Button {
                    withAnimation {
                        selectedDate = selectedPeriod.nextDate(from: selectedDate)
                    }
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
    
    private var summarySection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                StatCard(
                    title: "Ganhos",
                    value: totalIncome.asCurrency,
                    icon: "arrow.down.circle.fill",
                    color: .green
                )
                
                StatCard(
                    title: "Gastos",
                    value: totalExpenses.asCurrency,
                    icon: "arrow.up.circle.fill",
                    color: .red
                )
            }
            
            HStack(spacing: 16) {
                StatCard(
                    title: "Saldo",
                    value: balance.asCurrency,
                    icon: balance >= 0 ? "checkmark.circle.fill" : "exclamationmark.circle.fill",
                    color: balance >= 0 ? .green : .red
                )
                
                StatCard(
                    title: "Média Diária",
                    value: averageDailyExpense.asCurrency,
                    icon: "calendar",
                    color: .blue
                )
            }
        }
    }
    
    private var categoryChartSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Gastos por Categoria")
                .font(.headline)
            
            if #available(iOS 17.0, *) {
                Chart(expensesByCategory, id: \.category) { item in
                    SectorMark(
                        angle: .value("Total", item.total),
                        innerRadius: .ratio(0.5),
                        angularInset: 2
                    )
                    .foregroundStyle(Color.theme.color(for: item.category))
                    .cornerRadius(4)
                }
                .frame(height: 200)
            }
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))], spacing: 8) {
                ForEach(expensesByCategory, id: \.category) { item in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Color.theme.color(for: item.category))
                            .frame(width: 12, height: 12)
                        
                        Text(item.category.rawValue)
                            .font(.caption)
                            .lineLimit(1)
                        
                        Spacer()
                        
                        Text(item.total.asCompactCurrency)
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                }
            }
        }
        .padding()
        .background(Color.theme.background, in: RoundedRectangle(cornerRadius: 16))
    }
    
    private var dailyChartSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Gastos por Dia")
                .font(.headline)
            
            if #available(iOS 17.0, *) {
                Chart(expensesByDay, id: \.date) { item in
                    BarMark(
                        x: .value("Data", item.date, unit: .day),
                        y: .value("Total", item.total)
                    )
                    .foregroundStyle(
                        selectedCategory == nil ?
                        Color.red.gradient :
                        Color.theme.color(for: selectedCategory!).gradient
                    )
                    .cornerRadius(4)
                }
                .frame(height: 200)
                .chartXAxis {
                    AxisMarks(values: .stride(by: selectedPeriod == .week ? .day : .weekOfYear)) { value in
                        if let date = value.as(Date.self) {
                            AxisValueLabel {
                                Text(date, format: selectedPeriod == .week ? .dateTime.weekday(.narrow) : .dateTime.day())
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks { value in
                        if let doubleValue = value.as(Double.self) {
                            AxisValueLabel {
                                Text(doubleValue.asCompactCurrency)
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color.theme.background, in: RoundedRectangle(cornerRadius: 16))
    }
    
    private var categoryFilterSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Filtrar por Categoria")
                .font(.headline)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    CategoryFilterChip(
                        title: "Todas",
                        icon: "square.grid.2x2",
                        isSelected: selectedCategory == nil,
                        color: .blue
                    ) {
                        withAnimation {
                            selectedCategory = nil
                        }
                    }
                    
                    ForEach(ExpenseCategory.allCases) { category in
                        CategoryFilterChip(
                            title: category.rawValue,
                            icon: category.icon,
                            isSelected: selectedCategory == category,
                            color: Color.theme.color(for: category)
                        ) {
                            withAnimation {
                                selectedCategory = selectedCategory == category ? nil : category
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color.theme.background, in: RoundedRectangle(cornerRadius: 16))
    }
    
    private var statisticsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Estatísticas")
                .font(.headline)
            
            let stats = calculateStatistics()
            
            VStack(spacing: 12) {
                StatRow(title: "Maior gasto", value: stats.highestExpense?.name ?? "-", amount: stats.highestExpense?.amount ?? 0)
                StatRow(title: "Categoria mais cara", value: stats.topCategory?.rawValue ?? "-", amount: stats.topCategoryAmount)
                StatRow(title: "Total de transações", value: "\(stats.transactionCount) gastos", amount: nil)
                StatRow(title: "Taxa de economia", value: stats.savingsRate, amount: nil)
            }
        }
        .padding()
        .background(Color.theme.background, in: RoundedRectangle(cornerRadius: 16))
    }
    
    private func calculateStatistics() -> (
        highestExpense: Expense?,
        topCategory: ExpenseCategory?,
        topCategoryAmount: Double,
        transactionCount: Int,
        savingsRate: String
    ) {
        let highest = filteredExpenses.max(by: { $0.amount < $1.amount })
        let topCat = expensesByCategory.first
        let savingsRatio = totalIncome > 0 ? (totalIncome - totalExpenses) / totalIncome * 100 : 0
        let savingsText = totalIncome > 0 ? String(format: "%.1f%%", savingsRatio) : "-"
        
        return (
            highestExpense: highest,
            topCategory: topCat?.category,
            topCategoryAmount: topCat?.total ?? 0,
            transactionCount: filteredExpenses.count,
            savingsRate: savingsText
        )
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundStyle(color)
                Spacer()
            }
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.theme.background, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct StatRow: View {
    let title: String
    let value: String
    let amount: Double?
    
    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            if let amount = amount {
                VStack(alignment: .trailing) {
                    Text(value)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text(amount.asCurrency)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            } else {
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
        }
    }
}

#Preview {
    ReportsView()
        .modelContainer(for: [Income.self, Expense.self], inMemory: true)
}
