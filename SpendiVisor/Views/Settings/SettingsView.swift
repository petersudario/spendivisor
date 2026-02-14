//
//  SettingsView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settingsList: [UserSettings]
    
    @State private var monthlyIncomeText = ""
    @State private var bankBalanceText = ""
    @State private var bankBalanceDate = Date()
    @State private var showSavedAlert = false
    @State private var hasLoaded = false
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case monthlyIncome, bankBalance
    }
    
    private var settings: UserSettings {
        if let existing = settingsList.first {
            return existing
        }
        let new = UserSettings()
        modelContext.insert(new)
        return new
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Defina seu salário/ganho mensal fixo. Este valor será automaticamente somado aos seus ganhos em todos os meses.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("R$")
                            .foregroundStyle(.secondary)
                        TextField("0,00", text: $monthlyIncomeText)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .monthlyIncome)
                    }
                } header: {
                    Label("Ganho Mensal Fixo", systemImage: "arrow.down.circle.fill")
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Informe o saldo atual da sua conta bancária. O app calculará gastos não rastreados com base na diferença entre o saldo esperado e o real.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("R$")
                            .foregroundStyle(.secondary)
                        TextField("0,00", text: $bankBalanceText)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .bankBalance)
                    }
                    
                    DatePicker("Data do Saldo", selection: $bankBalanceDate, displayedComponents: .date)
                } header: {
                    Label("Saldo Bancário", systemImage: "banknote")
                }
                
                Section {
                    NavigationLink {
                        SubscriptionListView()
                    } label: {
                        Label {
                            Text("Gerenciar Assinaturas")
                        } icon: {
                            Image(systemName: "calendar.badge.clock")
                                .foregroundStyle(.orange)
                        }
                    }
                } header: {
                    Text("Recorrência")
                }
                
                Section {
                    let monthlyIncome = parseAmount(monthlyIncomeText)
                    let bankBalance = parseAmount(bankBalanceText)
                    
                    HStack {
                        Text("Ganho Mensal")
                        Spacer()
                        Text(monthlyIncome.asCurrency)
                            .foregroundStyle(.green)
                            .fontWeight(.medium)
                    }
                    
                    HStack {
                        Text("Saldo no Banco")
                        Spacer()
                        Text(bankBalance.asCurrency)
                            .foregroundStyle(.blue)
                            .fontWeight(.medium)
                    }
                } header: {
                    Text("Resumo")
                }
            }
            .navigationTitle("Ajustes")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        saveSettings()
                    }
                    .fontWeight(.semibold)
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
            .alert("Configurações Salvas!", isPresented: $showSavedAlert) {
                Button("OK") { }
            }
            .onAppear {
                if !hasLoaded {
                    loadSettings()
                    hasLoaded = true
                }
            }
        }
    }
    
    private func loadSettings() {
        let s = settings
        monthlyIncomeText = s.monthlyIncome > 0
            ? String(format: "%.2f", s.monthlyIncome).replacingOccurrences(of: ".", with: ",")
            : ""
        bankBalanceText = s.bankBalance > 0
            ? String(format: "%.2f", s.bankBalance).replacingOccurrences(of: ".", with: ",")
            : ""
        bankBalanceDate = s.bankBalanceDate
    }
    
    private func saveSettings() {
        let s = settings
        s.monthlyIncome = parseAmount(monthlyIncomeText)
        s.bankBalance = parseAmount(bankBalanceText)
        s.bankBalanceDate = bankBalanceDate
        showSavedAlert = true
    }
    
    private func parseAmount(_ text: String) -> Double {
        let cleaned = text
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "R$", with: "")
            .replacingOccurrences(of: " ", with: "")
        return Double(cleaned) ?? 0
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [UserSettings.self, Income.self, Expense.self], inMemory: true)
}
