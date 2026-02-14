//
//  MainTabView.swift
//  SpendiVisor
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Tab = .dashboard
    
    enum Tab: Hashable {
        case dashboard
        case income
        case expenses
        case reports
        case settings
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Label("Resumo", systemImage: "chart.pie.fill")
                }
                .tag(Tab.dashboard)
            
            IncomeListView()
                .tabItem {
                    Label("Ganhos", systemImage: "arrow.down.circle.fill")
                }
                .tag(Tab.income)
            
            ExpenseListView()
                .tabItem {
                    Label("Gastos", systemImage: "arrow.up.circle.fill")
                }
                .tag(Tab.expenses)
            
            ReportsView()
                .tabItem {
                    Label("Relatórios", systemImage: "chart.bar.fill")
                }
                .tag(Tab.reports)
            
            SettingsView()
                .tabItem {
                    Label("Ajustes", systemImage: "gearshape.fill")
                }
                .tag(Tab.settings)
        }
        .tint(.blue)
        .onAppear {
            SubscriptionService.shared.processSubscriptions(context: modelContext)
        }
    }
    
    @Environment(\.modelContext) private var modelContext
}

