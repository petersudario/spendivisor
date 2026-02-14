//
//  SubscriptionListView.swift
//  SpendiVisor
//

import SwiftUI
import SwiftData

struct SubscriptionListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Subscription.createdAt, order: .reverse) private var subscriptions: [Subscription]
    
    var body: some View {
        List {
            if subscriptions.isEmpty {
                ContentUnavailableView("Nenhuma Assinatura", systemImage: "calendar.badge.clock", description: Text("Adicione assinaturas no menu de Novo Gasto."))
            } else {
                ForEach(subscriptions) { subscription in
                    SubscriptionRow(subscription: subscription)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                modelContext.delete(subscription)
                            } label: {
                                Label("Excluir", systemImage: "trash")
                            }
                        }
                }
            }
        }
        .navigationTitle("Minhas Assinaturas")
    }
}

struct SubscriptionRow: View {
    @Bindable var subscription: Subscription
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(subscription.name)
                    .font(.headline)
                
                HStack {
                    Text(subscription.amount.asCurrency)
                        .foregroundColor(.secondary)
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text(subscription.category.rawValue)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.1))
                        .cornerRadius(4)
                }
            }
            
            Spacer()
            
            Toggle("", isOn: $subscription.isActive)
                .labelsHidden()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        SubscriptionListView()
            .modelContainer(for: Subscription.self, inMemory: true)
    }
}
