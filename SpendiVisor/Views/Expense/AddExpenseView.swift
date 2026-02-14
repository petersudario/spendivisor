//
//  AddExpenseView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData

struct AddExpenseView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var amountText = ""
    @State private var location = ""
    @State private var expenseDescription = ""
    @State private var category: ExpenseCategory = .other
    @State private var paymentType: PaymentType = .cash
    @State private var date: Date? = nil
    @State private var showDatePicker = false
    @State private var isInstallment = false
    @State private var totalInstallments = 2
    @State private var installmentValueText = ""
    @State private var expenseType: ExpenseType = .single
    
    enum ExpenseType: String, CaseIterable, Identifiable {
        case single = "Único"
        case installment = "Parcelado"
        case subscription = "Assinatura"
        
        var id: String { self.rawValue }
        var icon: String {
            switch self {
            case .single: return "cart"
            case .installment: return "creditcard"
            case .subscription: return "calendar.badge.clock"
            }
        }
    }
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case name, amount, location, description
    }
    
    private var amount: Double {
        if expenseType == .installment {
            return installmentValue * Double(totalInstallments)
        }
        let cleanedText = amountText
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "R$", with: "")
            .replacingOccurrences(of: " ", with: "")
        return Double(cleanedText) ?? 0
    }
    
    private var installmentValue: Double {
        let cleanedText = installmentValueText
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "R$", with: "")
            .replacingOccurrences(of: " ", with: "")
        return Double(cleanedText) ?? 0
    }
    
    private var installmentAmount: Double {
        if expenseType == .installment {
            return installmentValue
        }
        guard totalInstallments > 0 else { return 0 }
        return amount / Double(totalInstallments)
    }
    
    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && amount > 0 && date != nil
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Tipo de Gasto") {
                    Picker("Tipo", selection: $expenseType) {
                        ForEach(ExpenseType.allCases) { type in
                            Label(type.rawValue, systemImage: type.icon)
                                .tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section("Informações do Gasto") {
                    TextField("Nome do gasto", text: $name)
                        .focused($focusedField, equals: .name)
                    
                    if expenseType == .installment {
                        HStack {
                            Text("R$ da Parcela")
                                .foregroundStyle(.secondary)
                            TextField("0,00", text: $installmentValueText)
                                .keyboardType(.decimalPad)
                                .focused($focusedField, equals: .amount)
                        }
                        
                        Stepper("Parcelas: \(totalInstallments)x", value: $totalInstallments, in: 2...48)
                    } else {
                        HStack {
                            Text("R$")
                                .foregroundStyle(.secondary)
                            TextField("0,00", text: $amountText)
                                .keyboardType(.decimalPad)
                                .focused($focusedField, equals: .amount)
                        }
                    }
                    
                    TextField("Local (opcional)", text: $location)
                        .focused($focusedField, equals: .location)
                    
                    TextField("Descrição (opcional)", text: $expenseDescription, axis: .vertical)
                        .lineLimit(2...4)
                        .focused($focusedField, equals: .description)
                }
                
                Section("Categoria") {
                    Picker("Categoria", selection: $category) {
                        ForEach(ExpenseCategory.allCases) { cat in
                            Label(cat.rawValue, systemImage: cat.icon)
                                .tag(cat)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
                
                Section("Pagamento") {
                    Picker("Tipo de Pagamento", selection: $paymentType) {
                        ForEach(PaymentType.allCases) { type in
                            Label(type.rawValue, systemImage: type.icon)
                                .tag(type)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
                
                Section("Data") {
                    if let selectedDate = date {
                        DatePicker("Data do Gasto", selection: Binding(
                            get: { selectedDate },
                            set: { date = $0 }
                        ), displayedComponents: [.date, .hourAndMinute])
                        
                        if selectedDate > Date() {
                            HStack {
                                Image(systemName: "calendar.badge.clock")
                                    .foregroundStyle(.orange)
                                Text("Este é um gasto programado (futuro)")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                            }
                        }
                        
                        Button(role: .destructive) {
                            withAnimation {
                                date = nil
                            }
                        } label: {
                            Label("Remover Data", systemImage: "xmark.circle")
                                .font(.caption)
                        }
                    } else {
                        Button {
                            withAnimation {
                                date = Date()
                            }
                        } label: {
                            HStack {
                                Image(systemName: "calendar.badge.plus")
                                    .foregroundStyle(.blue)
                                Text("Selecionar Data")
                                    .foregroundStyle(.blue)
                                Spacer()
                                Text("Obrigatório")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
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
            }
            .navigationTitle("Novo Gasto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        saveExpense()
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
            .onChange(of: expenseType) { _, newValue in
                if newValue == .installment {
                    paymentType = .installments
                } else if newValue == .subscription {
                    category = .subscriptions
                }
            }
            .onAppear {
                focusedField = .name
            }
        }
    }
    
    private func saveExpense() {
        let nameTrimmed = name.trimmingCharacters(in: .whitespaces)
        let locationTrimmed = location.trimmingCharacters(in: .whitespaces)
        let descTrimmed = expenseDescription.trimmingCharacters(in: .whitespaces)
        let baseDate = date ?? Date()
        
        switch expenseType {
        case .subscription:
            let subscription = Subscription(
                name: nameTrimmed,
                amount: amount,
                category: category,
                paymentType: paymentType,
                startDate: baseDate
            )
            modelContext.insert(subscription)
            
            // Generate the first expense for the subscription
            let expense = Expense(
                name: nameTrimmed,
                amount: amount,
                location: locationTrimmed,
                expenseDescription: descTrimmed,
                category: category,
                paymentType: paymentType,
                date: baseDate,
                subscriptionId: subscription.id
            )
            modelContext.insert(expense)
            subscription.lastGeneratedDate = baseDate
            
        case .installment:
            let groupId = UUID()
            let calendar = Calendar.current
            
            for i in 1...totalInstallments {
                let installmentDate = calendar.date(byAdding: .month, value: i - 1, to: baseDate) ?? baseDate
                
                let expense = Expense(
                    name: nameTrimmed,
                    amount: installmentValue,
                    location: locationTrimmed,
                    expenseDescription: descTrimmed,
                    category: category,
                    paymentType: paymentType,
                    date: installmentDate,
                    isInstallment: true,
                    totalInstallments: totalInstallments,
                    currentInstallment: i,
                    installmentGroupId: groupId
                )
                modelContext.insert(expense)
            }
            
        case .single:
            let expense = Expense(
                name: nameTrimmed,
                amount: amount,
                location: locationTrimmed,
                expenseDescription: descTrimmed,
                category: category,
                paymentType: paymentType,
                date: baseDate
            )
            modelContext.insert(expense)
        }
        
        dismiss()
    }
}

#Preview {
    AddExpenseView()
        .modelContainer(for: [Income.self, Expense.self], inMemory: true)
}
