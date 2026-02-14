//
//  EditIncomeView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData

struct EditIncomeView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var income: Income
    
    @State private var amountText: String = ""
    @FocusState private var focusedField: Field?
    
    enum Field {
        case source, amount, notes
    }
    
    private var amount: Double {
        let cleanedText = amountText
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "R$", with: "")
            .replacingOccurrences(of: " ", with: "")
        return Double(cleanedText) ?? 0
    }
    
    private var isValid: Bool {
        !income.source.trimmingCharacters(in: .whitespaces).isEmpty && amount > 0
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Informações do Ganho") {
                    TextField("Origem (ex: Emprego, Freelance)", text: $income.source)
                        .focused($focusedField, equals: .source)
                    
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
                                    income.amount = value
                                }
                            }
                    }
                    
                    DatePicker("Data do Recebimento", selection: $income.date, displayedComponents: [.date])
                }
                
                Section("Observações") {
                    TextField("Notas (opcional)", text: $income.notes, axis: .vertical)
                        .lineLimit(3...6)
                        .focused($focusedField, equals: .notes)
                }
                
                if amount > 0 {
                    Section {
                        HStack {
                            Text("Valor")
                            Spacer()
                            Text(amount.asCurrency)
                                .fontWeight(.semibold)
                                .foregroundStyle(.green)
                        }
                    }
                }
            }
            .navigationTitle("Editar Ganho")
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
                amountText = String(format: "%.2f", income.amount).replacingOccurrences(of: ".", with: ",")
            }
        }
    }
}

#Preview {
    EditIncomeView(income: Income.preview)
        .modelContainer(for: [Income.self, Expense.self], inMemory: true)
}
