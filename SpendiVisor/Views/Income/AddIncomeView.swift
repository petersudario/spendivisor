//
//  AddIncomeView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData

struct AddIncomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var source = ""
    @State private var amountText = ""
    @State private var date = Date()
    @State private var notes = ""
    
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
        !source.trimmingCharacters(in: .whitespaces).isEmpty && amount > 0
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Informações do Ganho") {
                    TextField("Origem (ex: Emprego, Freelance)", text: $source)
                        .focused($focusedField, equals: .source)
                    
                    HStack {
                        Text("R$")
                            .foregroundStyle(.secondary)
                        TextField("0,00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .amount)
                    }
                    
                    DatePicker("Data do Recebimento", selection: $date, displayedComponents: [.date])
                }
                
                Section("Observações") {
                    TextField("Notas (opcional)", text: $notes, axis: .vertical)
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
            .navigationTitle("Novo Ganho")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        saveIncome()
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
                focusedField = .source
            }
        }
    }
    
    private func saveIncome() {
        let income = Income(
            source: source.trimmingCharacters(in: .whitespaces),
            amount: amount,
            date: date,
            notes: notes.trimmingCharacters(in: .whitespaces)
        )
        modelContext.insert(income)
        dismiss()
    }
}

#Preview {
    AddIncomeView()
        .modelContainer(for: [Income.self, Expense.self], inMemory: true)
}
