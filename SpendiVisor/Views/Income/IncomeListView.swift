//
//  IncomeListView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData

struct IncomeListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Income.date, order: .reverse) private var incomes: [Income]
    @Query private var settingsList: [UserSettings]
    
    @State private var showAddIncome = false
    @State private var selectedIncome: Income?
    @State private var searchText = ""
    @State private var selectedMonth = Date()
    
    private var filteredIncomes: [Income] {
        let monthStart = selectedMonth.startOfMonth
        let monthEnd = selectedMonth.endOfMonth
        
        var filtered = incomes.filter { $0.date >= monthStart && $0.date <= monthEnd }
        
        if !searchText.isEmpty {
            filtered = filtered.filter { income in
                income.source.localizedStandardContains(searchText) ||
                income.notes.localizedStandardContains(searchText)
            }
        }
        
        return filtered
    }
    
    private var totalForMonth: Double {
        filteredIncomes.reduce(0) { $0 + $1.amount } + fixedMonthlyIncome
    }
    
    private var fixedMonthlyIncome: Double {
        settingsList.first?.monthlyIncome ?? 0
    }
    
    private var groupedByDate: [(date: Date, incomes: [Income])] {
        let grouped = Dictionary(grouping: filteredIncomes) { income in
            Calendar.current.startOfDay(for: income.date)
        }
        return grouped
            .map { (date: $0.key, incomes: $0.value) }
            .sorted { $0.date > $1.date }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                monthSelector
                
                totalHeader
                
                if filteredIncomes.isEmpty {
                    emptyState
                } else {
                    incomeList
                }
            }
            .background(Color.theme.secondaryBackground)
            .navigationTitle("Ganhos")
            .searchable(text: $searchText, prompt: "Buscar por origem ou notas")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddIncome = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showAddIncome) {
                AddIncomeView()
            }
            .sheet(item: $selectedIncome) { income in
                EditIncomeView(income: income)
            }
        }
    }
    
    private var monthSelector: some View {
        HStack {
            Button {
                withAnimation {
                    selectedMonth = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonth) ?? selectedMonth
                }
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)
            }
            
            Spacer()
            
            Text(selectedMonth.monthYearString)
                .font(.headline)
            
            Spacer()
            
            Button {
                withAnimation {
                    selectedMonth = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonth) ?? selectedMonth
                }
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)
            }
        }
        .padding()
        .background(Color.theme.background)
    }
    
    private var totalHeader: some View {
        VStack(spacing: 8) {
            VStack(spacing: 4) {
                Text("Total do Mês")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Text(totalForMonth.asCurrency)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundStyle(.green)
            }
            
            if fixedMonthlyIncome > 0 {
                HStack(spacing: 6) {
                    Image(systemName: "repeat.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green.opacity(0.7))
                    Text("Ganho fixo: \(fixedMonthlyIncome.asCurrency)/mês")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.green.opacity(0.1))
    }
    
    private var emptyState: some View {
        ContentUnavailableView(
            "Nenhum ganho registrado",
            systemImage: "arrow.down.circle",
            description: Text("Toque em + para adicionar um novo ganho")
        )
        .frame(maxHeight: .infinity)
    }
    
    private var incomeList: some View {
        List {
            ForEach(groupedByDate, id: \.date) { group in
                Section {
                    ForEach(group.incomes) { income in
                        IncomeRow(income: income)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedIncome = income
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    deleteIncome(income)
                                } label: {
                                    Label("Excluir", systemImage: "trash")
                                }
                            }
                    }
                } header: {
                    Text(group.date.mediumDateString)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private func deleteIncome(_ income: Income) {
        withAnimation {
            modelContext.delete(income)
        }
    }
}

struct IncomeRow: View {
    let income: Income
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.green.opacity(0.2))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: "arrow.down")
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(.green)
                }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(income.source)
                    .font(.body)
                    .fontWeight(.medium)
                
                if !income.notes.isEmpty {
                    Text(income.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            Text(income.amount.asCurrency)
                .font(.body)
                .fontWeight(.semibold)
                .foregroundStyle(.green)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    IncomeListView()
        .modelContainer(for: [Income.self, Expense.self], inMemory: true)
}
