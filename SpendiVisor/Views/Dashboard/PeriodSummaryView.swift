//
//  PeriodSummaryView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData

struct PeriodSummaryView: View {
    let period: TimePeriod
    let date: Date
    let income: Double
    let expenses: Double
    
    // For Week/BiWeek, we need context of the full month for calculations
    let monthlyContextIncome: Double
    let monthlyContextExpenses: Double
    
    @Environment(\.modelContext) private var modelContext
    @Query private var allBalances: [MonthlyBalance]
    
    @State private var showingEditSheet = false
    @State private var showingEditingStartBalance = false
    
    private var calendar: Calendar { Calendar.current }
    
    // Logic for "Start Balance" Reference
    private var startBalanceDate: (month: Int, year: Int) {
        if period == .year {
            // For Year 2026, Start Balance is Dec 2025
            let prevYearDate = calendar.date(byAdding: .year, value: -1, to: date) ?? date
            return (12, calendar.component(.year, from: prevYearDate))
        } else {
            // For Month/Week/BiWeek, Start Balance is Prev Month
            // e.g. For Feb (or Week in Feb), Start is Jan
            let prevDate = calendar.date(byAdding: .month, value: -1, to: date) ?? date
            let components = calendar.dateComponents([.month, .year], from: prevDate)
            return (components.month ?? 1, components.year ?? 2026)
        }
    }
    
    // Logic for "End Balance" Reference
    private var endBalanceDate: (month: Int, year: Int) {
        if period == .year {
            // For Year 2026, End Balance is Dec 2026
            // We store "Yearly Balance" conceptually as the Dec MonthlyBalance of that year
            return (12, calendar.component(.year, from: date))
        } else {
            // For Month/Week/BiWeek, End Balance is Current Month
            let components = calendar.dateComponents([.month, .year], from: date)
            return (components.month ?? 1, components.year ?? 2026)
        }
    }
    
    private var startBalance: MonthlyBalance? {
        allBalances.first { $0.month == startBalanceDate.month && $0.year == startBalanceDate.year }
    }
    
    private var endBalance: MonthlyBalance? {
        allBalances.first { $0.month == endBalanceDate.month && $0.year == endBalanceDate.year }
    }
    
    private var startAmount: Double { startBalance?.closingBalance ?? 0 }
    private var endAmount: Double { endBalance?.closingBalance ?? 0 }
    
    private var expectedEndBalance: Double {
        if period == .year {
            return startAmount + income - expenses
        } else if period == .month {
             return startAmount + income - expenses
        } else {
            // For Week/BiWeek, we check the MONTHLY expected balance
            // Because "End Balance" is for the whole Month
            return startAmount + monthlyContextIncome - monthlyContextExpenses
        }
    }
    
    // Discrepancy = Expected - Real
    private var untrackedAmount: Double {
        expectedEndBalance - endAmount
    }
    
    private var isPartialPeriod: Bool {
        period == .week || period == .biWeek
    }
    
    private var totalRealExpenses: Double {
        if period == .year || period == .month {
             return startAmount + income - endAmount
        } else {
             return startAmount + monthlyContextIncome - endAmount
        }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // First Row: Income and Expenses (Always shows SELECTED PERIOD values)
            HStack(spacing: 12) {
                SummaryInfoCard(
                    title: "Ganhos \(periodLabel)",
                    value: income,
                    color: .green,
                    icon: "arrow.down.circle.fill"
                )
                
                SummaryInfoCard(
                    title: "Gasto Total",
                    value: totalRealExpenses,
                    color: .red,
                    icon: "arrow.up.circle.fill",
                    subtitle: "Rastreado: \(expenses.asCurrency)"
                )
            }
            
            // Second Row: Current Balance (Editable - Always Monthly/Yearly Context)
            Button {
                showingEditSheet = true
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(balanceLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Text(endAmount.asCurrency)
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundStyle(.blue)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        Image(systemName: "pencil.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.blue.opacity(0.8))
                        Spacer()
                    }
                }
                .padding()
                .background(Color.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            
            // Third Row: Discrepancy
            // For Weeks, we clarify that this is a MONTHLY discrepancy check
            if abs(untrackedAmount) > 0.01 {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(untrackedTitle)
                            .font(.caption)
                            .foregroundStyle(untrackedAmount > 0 ? .orange : .green)
                        
                        Text(abs(untrackedAmount).asCurrency)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(untrackedAmount > 0 ? .orange : .green)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(untrackedAmount > 0 ? "Gastos não cadastrados" : "Ganhos não cadastrados")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.trailing)
                        
                        if isPartialPeriod {
                            Text("(Baseado no fluxo mensal)")
                                .font(.caption2)
                                .foregroundStyle(.secondary.opacity(0.8))
                        }
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(untrackedAmount > 0 ? Color.orange.opacity(0.3) : Color.green.opacity(0.3), lineWidth: 1)
                        .background(untrackedAmount > 0 ? Color.orange.opacity(0.05) : Color.green.opacity(0.05))
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                HStack {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                    Text(isPartialPeriod ? "Contas do mês batendo!" : "Tudo certo! Contas batendo.")
                        .font(.subheadline)
                        .foregroundStyle(.green)
                    Spacer()
                }
                .padding()
                .background(Color.green.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
            }
            
            // Start Balance Indicator (Interactive)
            Button {
                showingEditingStartBalance = true
            } label: {
                HStack {
                    Text(startBalanceLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    
                    Image(systemName: "pencil")
                        .font(.caption2)
                        .foregroundStyle(.blue)
                    
                    Spacer()
                }
            }
            .buttonStyle(.plain)
        }
        .sheet(isPresented: $showingEditSheet) {
            EditBalanceSheet(
                year: endBalanceDate.year,
                month: endBalanceDate.month,
                existingBalance: endBalance
            )
            .presentationDetents([.height(250)])
        }
        .sheet(isPresented: $showingEditingStartBalance) {
            EditBalanceSheet(
                year: startBalanceDate.year,
                month: startBalanceDate.month,
                existingBalance: startBalance
            )
            .presentationDetents([.height(250)])
        }
        // Force refresh when data changes
        .id(date)
    }
    
    // Labels Helpers
    private var periodLabel: String {
        switch period {
        case .week: return "da Semana"
        case .biWeek: return "da Quinzena"
        case .month: return "do Mês"
        case .year: return "do Ano"
        }
    }
    
    private var balanceLabel: String {
        if period == .year {
            return "Saldo Final de \(calendar.component(.year, from: date))"
        } else {
            // "Saldo Final de Fevereiro"
            return "Saldo Final de \(monthName(from: date))"
        }
    }
    
    private func monthName(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.dateFormat = "MMMM"
        return formatter.string(from: date).capitalized
    }
    
    private var untrackedTitle: String {
        if untrackedAmount > 0 {
            return "Variação Negativa \(isPartialPeriod ? "(Mês)" : "")"
        } else {
            return "Variação Positiva \(isPartialPeriod ? "(Mês)" : "")"
        }
    }
    
    private var startBalanceLabel: String {
        if period == .year {
            return "Saldo Final de \(startBalanceDate.year): \(startAmount.asCurrency)"
        } else {
            return "Saldo mês anterior: \(startAmount.asCurrency)"
        }
    }
}

struct EditBalanceSheet: View {
    let year: Int
    let month: Int
    let existingBalance: MonthlyBalance?
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var amountText = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("R$")
                        TextField("0,00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .onAppear {
                                if let balance = existingBalance {
                                    amountText = String(format: "%.2f", balance.closingBalance)
                                        .replacingOccurrences(of: ".", with: ",")
                                }
                            }
                    }
                } header: {
                    Text("Saldo Final de \(monthName(month: month))/\(year)")
                }
            }
            .navigationTitle("Atualizar Saldo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        save()
                    }
                }
            }
        }
    }
    
    private func save() {
        let cleaned = amountText
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "R$", with: "")
            .replacingOccurrences(of: " ", with: "")
        let amount = Double(cleaned) ?? 0
        
        if let existing = existingBalance {
            existing.closingBalance = amount
            existing.timestamp = Date()
        } else {
            let newBalance = MonthlyBalance(year: year, month: month, closingBalance: amount)
            modelContext.insert(newBalance)
        }
        
        dismiss()
    }
    
    private func monthName(month: Int) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        return formatter.monthSymbols[month - 1].capitalized
    }
}

struct SummaryInfoCard: View {
    let title: String
    let value: Double
    let color: Color
    let icon: String
    var subtitle: String? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value.asCurrency)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.primary)
                
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.theme.background, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
    }
}
