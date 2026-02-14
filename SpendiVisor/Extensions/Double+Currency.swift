//
//  Double+Currency.swift
//  SpendiVisor
//

import Foundation

extension Double {
    var asCurrency: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: "pt_BR")
        return formatter.string(from: NSNumber(value: self)) ?? "R$ 0,00"
    }
    
    var asCompactCurrency: String {
        if self >= 1000 {
            let thousands = self / 1000
            return String(format: "R$ %.1fk", thousands)
        }
        return asCurrency
    }
}
