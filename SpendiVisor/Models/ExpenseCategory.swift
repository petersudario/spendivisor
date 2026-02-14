//
//  ExpenseCategory.swift
//  SpendiVisor
//

import Foundation

enum ExpenseCategory: String, CaseIterable, Codable, Identifiable {
    case food = "Comida"
    case entertainment = "Entretenimento"
    case transport = "Transporte"
    case hobbies = "Hobbies"
    case games = "Jogos"
    case technology = "Tecnologia"
    case subscriptions = "Assinaturas"
    case groceries = "Mercado"
    case clothing = "Roupa"
    case study = "Estudo"
    case gift = "Presente"
    case other = "Outros"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .food: return "fork.knife"
        case .entertainment: return "theatermasks"
        case .transport: return "car.fill"
        case .hobbies: return "paintpalette"
        case .games: return "gamecontroller.fill"
        case .technology: return "laptopcomputer"
        case .subscriptions: return "repeat.circle"
        case .groceries: return "cart.fill"
        case .clothing: return "tshirt"
        case .study: return "book.fill"
        case .gift: return "gift.fill"
        case .other: return "ellipsis.circle"
        }
    }
    
    var color: String {
        switch self {
        case .food: return "orange"
        case .entertainment: return "purple"
        case .transport: return "blue"
        case .hobbies: return "pink"
        case .games: return "green"
        case .technology: return "cyan"
        case .subscriptions: return "red"
        case .groceries: return "yellow"
        case .clothing: return "indigo"
        case .study: return "teal"
        case .gift: return "mint"
        case .other: return "gray"
        }
    }
}
