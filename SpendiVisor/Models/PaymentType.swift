//
//  PaymentType.swift
//  SpendiVisor
//

import Foundation

enum PaymentType: String, CaseIterable, Codable, Identifiable {
    case cash = "À Vista"
    case installments = "Parcelado"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .cash: return "banknote"
        case .installments: return "creditcard"
        }
    }
}
