//
//  Color+Theme.swift
//  SpendiVisor
//

import SwiftUI

extension Color {
    static let theme = ColorTheme()
}

struct ColorTheme {
    let accent = Color("AccentColor")
    let background = Color(uiColor: .systemBackground)
    let secondaryBackground = Color(uiColor: .secondarySystemBackground)
    let tertiaryBackground = Color(uiColor: .tertiarySystemBackground)
    let text = Color(uiColor: .label)
    let secondaryText = Color(uiColor: .secondaryLabel)
    
    // Category colors
    let food = Color.orange
    let entertainment = Color.purple
    let transport = Color.blue
    let hobbies = Color.pink
    let games = Color.green
    let technology = Color.cyan
    let subscriptions = Color.red
    let groceries = Color.yellow
    let clothing = Color.indigo
    let study = Color.teal
    let gift = Color.mint
    let other = Color.gray
    
    // Semantic colors
    let income = Color.green
    let expense = Color.red
    let neutral = Color.blue
    
    func color(for category: ExpenseCategory) -> Color {
        switch category {
        case .food: return food
        case .entertainment: return entertainment
        case .transport: return transport
        case .hobbies: return hobbies
        case .games: return games
        case .technology: return technology
        case .subscriptions: return subscriptions
        case .groceries: return groceries
        case .clothing: return clothing
        case .study: return study
        case .gift: return gift
        case .other: return other
        }
    }
}

extension ShapeStyle where Self == Color {
    static var categoryFood: Color { .orange }
    static var categoryEntertainment: Color { .purple }
    static var categoryTransport: Color { .blue }
    static var categoryHobbies: Color { .pink }
    static var categoryGames: Color { .green }
    static var categoryTechnology: Color { .cyan }
    static var categorySubscriptions: Color { .red }
    static var categoryGroceries: Color { .yellow }
    static var categoryClothing: Color { .indigo }
    static var categoryStudy: Color { .teal }
    static var categoryGift: Color { .mint }
    static var categoryOther: Color { .gray }
}
