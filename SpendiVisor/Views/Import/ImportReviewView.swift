//
//  ImportReviewView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData

struct ImportReviewView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @StateObject private var importService = PDFImportService()
    let fileURL: URL
    
    @State private var hasStartedProcessing = false
    @State private var showSuccessAlert = false
    @State private var importedCount = 0
    
    private var selectedCount: Int {
        importService.transactions.filter(\.isSelected).count
    }
    
    private var selectedTotal: Double {
        importService.transactions.filter(\.isSelected).reduce(0) { $0 + $1.amount }
    }
    
    var body: some View {
        NavigationStack {
            Group {
                if importService.isProcessing {
                    processingView
                } else if let error = importService.errorMessage, importService.transactions.isEmpty {
                    errorView(error)
                } else if importService.transactions.isEmpty {
                    emptyView
                } else {
                    transactionList
                }
            }
            .navigationTitle("Importar Fatura")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                
                if !importService.transactions.isEmpty && !importService.isProcessing {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Importar (\(selectedCount))") {
                            importSelected()
                        }
                        .fontWeight(.semibold)
                        .disabled(selectedCount == 0)
                    }
                }
            }
            .alert("Importação Concluída!", isPresented: $showSuccessAlert) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("\(importedCount) transações foram importadas com sucesso.")
            }
            .task {
                if !hasStartedProcessing {
                    hasStartedProcessing = true
                    await importService.processFile(at: fileURL)
                }
            }
        }
    }
    
    // MARK: - Processing View
    
    private var processingView: some View {
        VStack(spacing: 24) {
            Spacer()
            
            ProgressView()
                .scaleEffect(1.5)
            
            Text("Processando PDF...")
                .font(.headline)
            
            if importService.progress > 0 {
                VStack(spacing: 8) {
                    ProgressView(value: importService.progress)
                        .progressViewStyle(.linear)
                        .frame(width: 200)
                    
                    Text("\(Int(importService.progress * 100))%")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Text("Extraindo texto do PDF via OCR.\nIsso pode levar alguns segundos.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            Spacer()
        }
        .padding()
    }
    
    // MARK: - Error View
    
    private func errorView(_ message: String) -> some View {
        ContentUnavailableView(
            "Erro ao Processar",
            systemImage: "exclamationmark.triangle",
            description: Text(message)
        )
    }
    
    // MARK: - Empty View
    
    private var emptyView: some View {
        ContentUnavailableView(
            "Aguardando Processamento",
            systemImage: "doc.text.magnifyingglass",
            description: Text("O PDF será processado automaticamente.")
        )
    }
    
    // MARK: - Transaction List
    
    private var transactionList: some View {
        VStack(spacing: 0) {
            // Summary Header
            VStack(spacing: 8) {
                HStack {
                    Text("\(importService.transactions.count) transações encontradas")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    Button(selectedCount == importService.transactions.count ? "Deselecionar Todos" : "Selecionar Todos") {
                        let allSelected = selectedCount == importService.transactions.count
                        for i in importService.transactions.indices {
                            importService.transactions[i].isSelected = !allSelected
                        }
                    }
                    .font(.caption)
                }
                
                HStack {
                    Text("Total selecionado:")
                        .font(.subheadline)
                    Spacer()
                    Text(selectedTotal.asCurrency)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(.red)
                }
            }
            .padding()
            .background(Color.red.opacity(0.1))
            
            if let errorMsg = importService.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(errorMsg)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.1))
            }
            
            // Transaction Rows
            List {
                ForEach($importService.transactions) { $transaction in
                    ImportTransactionRow(transaction: $transaction)
                }
            }
            .listStyle(.insetGrouped)
        }
    }
    
    // MARK: - Import
    
    private func importSelected() {
        let selected = importService.transactions.filter(\.isSelected)
        
        for transaction in selected {
            let expense = Expense(
                name: transaction.name,
                amount: transaction.amount,
                category: transaction.category,
                paymentType: transaction.installmentInfo != nil ? .installments : .cash,
                date: transaction.date,
                isInstallment: transaction.installmentInfo != nil,
                totalInstallments: parseTotal(transaction.installmentInfo),
                currentInstallment: parseCurrent(transaction.installmentInfo)
            )
            modelContext.insert(expense)
        }
        
        importedCount = selected.count
        showSuccessAlert = true
    }
    
    private func parseCurrent(_ info: String?) -> Int {
        guard let info = info,
              let part = info.split(separator: "/").first,
              let num = Int(part) else { return 1 }
        return num
    }
    
    private func parseTotal(_ info: String?) -> Int {
        guard let info = info,
              let part = info.split(separator: "/").last,
              let num = Int(part) else { return 1 }
        return num
    }
}

// MARK: - Transaction Row

struct ImportTransactionRow: View {
    @Binding var transaction: ImportedTransaction
    @State private var isEditing = false
    @State private var editName: String = ""
    @State private var editAmountText: String = ""
    @State private var editDate: Date = Date()
    @State private var editCategory: ExpenseCategory = .other
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                // Selection toggle
                Button {
                    transaction.isSelected.toggle()
                } label: {
                    Image(systemName: transaction.isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(transaction.isSelected ? .blue : .secondary)
                }
                .buttonStyle(.plain)
                
                // Category icon
                Circle()
                    .fill(Color.theme.color(for: transaction.category).opacity(0.2))
                    .frame(width: 36, height: 36)
                    .overlay {
                        Image(systemName: transaction.category.icon)
                            .font(.caption)
                            .foregroundStyle(Color.theme.color(for: transaction.category))
                    }
                
                // Details
                VStack(alignment: .leading, spacing: 2) {
                    Text(transaction.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .lineLimit(1)
                    
                    HStack(spacing: 4) {
                        Text(transaction.date.shortDateString)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        if let installment = transaction.installmentInfo {
                            Text("•")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("Parc \(installment)")
                                .font(.caption)
                                .foregroundStyle(.blue)
                        }
                        
                        Text("•")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Text(transaction.category.rawValue)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Spacer()
                
                // Value
                Text(transaction.amount.asCurrency)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.red)
                
                // Edit button
                Button {
                    editName = transaction.name
                    editAmountText = String(format: "%.2f", transaction.amount).replacingOccurrences(of: ".", with: ",")
                    editDate = transaction.date
                    editCategory = transaction.category
                    isEditing = true
                } label: {
                    Image(systemName: "pencil.circle")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .opacity(transaction.isSelected ? 1.0 : 0.5)
        .sheet(isPresented: $isEditing) {
            editSheet
        }
    }
    
    private var editSheet: some View {
        NavigationStack {
            Form {
                Section("Nome") {
                    TextField("Nome", text: $editName)
                }
                
                Section("Valor") {
                    HStack {
                        Text("R$")
                            .foregroundStyle(.secondary)
                        TextField("0,00", text: $editAmountText)
                            .keyboardType(.decimalPad)
                    }
                }
                
                Section("Data") {
                    DatePicker("Data", selection: $editDate, displayedComponents: .date)
                }
                
                Section("Categoria") {
                    Picker("Categoria", selection: $editCategory) {
                        ForEach(ExpenseCategory.allCases) { cat in
                            Label(cat.rawValue, systemImage: cat.icon)
                                .tag(cat)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
            }
            .navigationTitle("Editar Transação")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        isEditing = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        transaction.name = editName
                        let cleaned = editAmountText
                            .replacingOccurrences(of: ",", with: ".")
                            .replacingOccurrences(of: "R$", with: "")
                            .replacingOccurrences(of: " ", with: "")
                        if let value = Double(cleaned) {
                            transaction.amount = value
                        }
                        transaction.date = editDate
                        transaction.category = editCategory
                        isEditing = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
