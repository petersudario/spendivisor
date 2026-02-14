//
//  EditExpenseView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData

struct EditExpenseView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var expense: Expense
    
    @State private var amountText: String = ""
    @FocusState private var focusedField: Field?
    
    enum Field {
        case name, amount, location, description
    }
    
    private var amount: Double {
        let cleanedText = amountText
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "R$", with: "")
            .replacingOccurrences(of: " ", with: "")
        return Double(cleanedText) ?? 0
    }
    
    private var isValid: Bool {
        !expense.name.trimmingCharacters(in: .whitespaces).isEmpty && amount > 0
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Informações do Gasto") {
                    TextField("Nome do gasto", text: $expense.name)
                        .focused($focusedField, equals: .name)
                    
                    HStack {
                        Text("R$")
                            .foregroundStyle(.secondary)
                        TextField("0,00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .amount)
                            .onChange(of: amountText) { _, newValue in
                                let cleanedText = newValue
                                    .replacingOccurrences(of: ",", with: ".")
                                    .replacingOccurrences(of: "R$", with: "")
                                    .replacingOccurrences(of: " ", with: "")
                                if let value = Double(cleanedText) {
                                    expense.amount = value
                                }
                            }
                    }
                    
                    TextField("Local (opcional)", text: $expense.location)
                        .focused($focusedField, equals: .location)
                    
                    TextField("Descrição (opcional)", text: $expense.expenseDescription, axis: .vertical)
                        .lineLimit(2...4)
                        .focused($focusedField, equals: .description)
                }
                
                Section("Categoria") {
                    Picker("Categoria", selection: $expense.category) {
                        ForEach(ExpenseCategory.allCases) { cat in
                            Label(cat.rawValue, systemImage: cat.icon)
                                .tag(cat)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
                
                Section("Pagamento") {
                    Picker("Tipo de Pagamento", selection: $expense.paymentType) {
                        ForEach(PaymentType.allCases) { type in
                            Label(type.rawValue, systemImage: type.icon)
                                .tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    if expense.isInstallment {
                        HStack {
                            Text("Parcela")
                            Spacer()
                            Text(expense.installmentDescription)
                                .foregroundStyle(.blue)
                        }
                    }
                }
                
                Section("Data") {
                    DatePicker("Data do Gasto", selection: $expense.date, displayedComponents: [.date, .hourAndMinute])
                    
                    if expense.date > Date() {
                        HStack {
                            Image(systemName: "calendar.badge.clock")
                                .foregroundStyle(.orange)
                            Text("Este é um gasto programado (futuro)")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                }
                
                if amount > 0 {
                    Section {
                        HStack {
                            Text("Total")
                            Spacer()
                            Text(amount.asCurrency)
                                .fontWeight(.semibold)
                                .foregroundStyle(.red)
                        }
                    }
                }
                
                Section {
                    HStack {
                        Text("Registrado em")
                        Spacer()
                        Text(expense.createdAt.mediumDateString)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Editar Gasto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!isValid)
                }
                
                ToolbarItem(placement: .keyboard) {
                    HStack {
                        Spacer()
                        Button("OK") {
                            focusedField = nil
                        }
                    }
                }
            }
            .onAppear {
                amountText = String(format: "%.2f", expense.amount).replacingOccurrences(of: ".", with: ",")
            }
        }
    }
}

#Preview {
    EditExpenseView(expense: Expense.preview)
        .modelContainer(for: [Income.self, Expense.self], inMemory: true)
}
