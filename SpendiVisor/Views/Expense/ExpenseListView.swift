//
//  ExpenseListView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ExpenseListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    
    @State private var showAddExpense = false
    @State private var selectedExpense: Expense?
    @State private var searchText = ""
    @State private var selectedMonth = Date()
    @State private var selectedCategory: ExpenseCategory?
    @State private var showFilters = false
    @State private var expenseToDeleteGroup: Expense?
    @State private var showDeleteGroupAlert = false
    @State private var showDocumentPicker = false
    @State private var importFileURL: URL?
    @State private var showImportReview = false
    
    private var filteredExpenses: [Expense] {
        let monthStart = selectedMonth.startOfMonth
        let monthEnd = selectedMonth.endOfMonth
        
        var filtered = expenses.filter { $0.date >= monthStart && $0.date <= monthEnd }
        
        if let category = selectedCategory {
            filtered = filtered.filter { $0.category == category }
        }
        
        if !searchText.isEmpty {
            filtered = filtered.filter { expense in
                expense.name.localizedStandardContains(searchText) ||
                expense.location.localizedStandardContains(searchText) ||
                expense.expenseDescription.localizedStandardContains(searchText)
            }
        }
        
        return filtered
    }
    
    private var totalForMonth: Double {
        filteredExpenses.reduce(0) { $0 + $1.amount }
    }
    
    private var groupedByDate: [(date: Date, expenses: [Expense])] {
        let grouped = Dictionary(grouping: filteredExpenses) { expense in
            Calendar.current.startOfDay(for: expense.date)
        }
        return grouped
            .map { (date: $0.key, expenses: $0.value) }
            .sorted { $0.date > $1.date }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                monthSelector
                
                totalHeader
                
                categoryFilter
                
                if filteredExpenses.isEmpty {
                    emptyState
                } else {
                    expenseList
                }
            }
            .background(Color.theme.secondaryBackground)
            .navigationTitle("Gastos")
            .searchable(text: $searchText, prompt: "Buscar gastos")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    HStack(spacing: 12) {
                        Button {
                            showDocumentPicker = true
                        } label: {
                            Image(systemName: "doc.text.viewfinder")
                                .font(.title3)
                        }
                        
                        Button {
                            showAddExpense = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddExpense) {
                AddExpenseView()
            }
            .sheet(item: $selectedExpense) { expense in
                EditExpenseView(expense: expense)
            }
            .sheet(isPresented: $showDocumentPicker) {
                DocumentPicker(contentTypes: [UTType.pdf]) { url in
                    importFileURL = url
                    showImportReview = true
                }
            }
            .sheet(isPresented: $showImportReview) {
                if let url = importFileURL {
                    ImportReviewView(fileURL: url)
                }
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
        VStack(spacing: 4) {
            Text(selectedCategory == nil ? "Total do Mês" : "Total em \(selectedCategory!.rawValue)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Text(totalForMonth.asCurrency)
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(.red)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.red.opacity(0.1))
    }
    
    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                CategoryFilterChip(
                    title: "Todos",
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
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
        .background(Color.theme.background)
    }
    
    private var emptyState: some View {
        ContentUnavailableView(
            "Nenhum gasto registrado",
            systemImage: "arrow.up.circle",
            description: Text("Toque em + para adicionar um novo gasto")
        )
        .frame(maxHeight: .infinity)
    }
    
    private var expenseList: some View {
        List {
            ForEach(groupedByDate, id: \.date) { group in
                Section {
                    ForEach(group.expenses) { expense in
                        ExpenseRow(expense: expense)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedExpense = expense
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    deleteExpense(expense)
                                } label: {
                                    Label("Excluir", systemImage: "trash")
                                }
                                
                                if expense.isInstallment, expense.installmentGroupId != nil {
                                    Button {
                                        expenseToDeleteGroup = expense
                                        showDeleteGroupAlert = true
                                    } label: {
                                        Label("Excluir Todas", systemImage: "trash.slash")
                                    }
                                    .tint(.orange)
                                }
                            }
                    }
                } header: {
                    HStack {
                        Text(group.date.mediumDateString)
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Spacer()
                        
                        let dayTotal = group.expenses.reduce(0) { $0 + $1.amount }
                        Text(dayTotal.asCurrency)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .alert("Excluir Todas as Parcelas?", isPresented: $showDeleteGroupAlert, presenting: expenseToDeleteGroup) { expense in
            Button("Cancelar", role: .cancel) { }
            Button("Excluir Todas", role: .destructive) {
                deleteInstallmentGroup(expense)
            }
        } message: { expense in
            let count = expenses.filter { $0.installmentGroupId == expense.installmentGroupId }.count
            Text("Isso vai excluir todas as \(count) parcelas de \"\(expense.name)\". Esta ação não pode ser desfeita.")
        }
    }
    
    private func deleteExpense(_ expense: Expense) {
        withAnimation {
            modelContext.delete(expense)
        }
    }
    
    private func deleteInstallmentGroup(_ expense: Expense) {
        guard let groupId = expense.installmentGroupId else { return }
        let allInGroup = expenses.filter { $0.installmentGroupId == groupId }
        withAnimation {
            for exp in allInGroup {
                modelContext.delete(exp)
            }
        }
    }
}

struct CategoryFilterChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                isSelected ? color : Color.theme.secondaryBackground,
                in: Capsule()
            )
            .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}

struct ExpenseRow: View {
    let expense: Expense
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.theme.color(for: expense.category).opacity(0.2))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: expense.category.icon)
                        .font(.body)
                        .foregroundStyle(Color.theme.color(for: expense.category))
                }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(expense.name)
                        .font(.body)
                        .fontWeight(.medium)
                    
                    if expense.isFutureExpense {
                        Text("Programado")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.2), in: Capsule())
                            .foregroundStyle(.orange)
                    }
                }
                
                HStack(spacing: 8) {
                    Text(expense.category.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    if !expense.location.isEmpty {
                        Text("•")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Text(expense.location)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    
                    if expense.isInstallment {
                        Text("•")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Text(expense.installmentDescription)
                            .font(.caption)
                            .foregroundStyle(.blue)
                    }
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text(expense.amount.asCurrency)
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(.red)
                
                Image(systemName: expense.paymentType.icon)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ExpenseListView()
        .modelContainer(for: [Income.self, Expense.self], inMemory: true)
}
