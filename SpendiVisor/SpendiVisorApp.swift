//
//  SpendiVisorApp.swift
//  SpendiVisor
//
//  Created by Pepo on 10/02/26.
//

import SwiftUI
import SwiftData

@main
struct SpendiVisorApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Income.self,
            Expense.self,
            Subscription.self,
            MonthlyBalance.self,
            UserSettings.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(sharedModelContainer)
    }
}
