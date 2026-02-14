//
//  PDFImportService.swift
//  SpendiVisor
//

import Foundation
import PDFKit
import Vision
import UIKit
import Combine

@MainActor
class PDFImportService: ObservableObject {
    @Published var isProcessing = false
    @Published var progress: Double = 0
    @Published var transactions: [ImportedTransaction] = []
    @Published var errorMessage: String?
    
    func processFile(at url: URL) async {
        isProcessing = true
        progress = 0
        transactions = []
        errorMessage = nil
        
        do {
            let extractedText = try await extractText(from: url)
            let parsed = parseTransactions(from: extractedText)
            transactions = parsed
            
            if parsed.isEmpty {
                errorMessage = "Nenhuma transação encontrada no PDF. Verifique se o arquivo é uma fatura do Bradesco."
            }
        } catch {
            errorMessage = "Erro ao processar o PDF: \(error.localizedDescription)"
        }
        
        isProcessing = false
    }
    
    // MARK: - PDF to Text (OCR via Vision)
    
    private func extractText(from url: URL) async throws -> String {
        // Ensure we can access the file
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }
        
        guard let pdfDocument = PDFDocument(url: url) else {
            throw ImportError.cannotOpenPDF
        }
        
        let pageCount = pdfDocument.pageCount
        var allText = ""
        
        for pageIndex in 0..<pageCount {
            guard let page = pdfDocument.page(at: pageIndex) else { continue }
            
            // Try text extraction first (for text-based PDFs)
            if let pageText = page.string, !pageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                allText += pageText + "\n"
            } else {
                // Fallback to OCR for image-based PDFs
                let pageRect = page.bounds(for: .mediaBox)
                let scale: CGFloat = 2.0  // Higher resolution for OCR
                let size = CGSize(width: pageRect.width * scale, height: pageRect.height * scale)
                
                let renderer = UIGraphicsImageRenderer(size: size)
                let image = renderer.image { ctx in
                    ctx.cgContext.setFillColor(UIColor.white.cgColor)
                    ctx.cgContext.fill(CGRect(origin: .zero, size: size))
                    
                    ctx.cgContext.translateBy(x: 0, y: size.height)
                    ctx.cgContext.scaleBy(x: scale, y: -scale)
                    
                    page.draw(with: .mediaBox, to: ctx.cgContext)
                }
                
                guard let cgImage = image.cgImage else { continue }
                
                let text = try await recognizeText(in: cgImage)
                allText += text + "\n"
            }
            
            await MainActor.run {
                self.progress = Double(pageIndex + 1) / Double(pageCount)
            }
        }
        
        return allText
    }
    
    private func recognizeText(in image: CGImage) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: "")
                    return
                }
                
                let text = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }.joined(separator: "\n")
                
                continuation.resume(returning: text)
            }
            
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["pt-BR", "pt", "en"]
            request.usesLanguageCorrection = true
            
            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
    
    // MARK: - Parse Transactions from Text
    
    func parseTransactions(from text: String) -> [ImportedTransaction] {
        var transactions: [ImportedTransaction] = []
        let lines = text.components(separatedBy: .newlines)
        
        // Pattern: DD/MM DESCRIPTION VALUE
        // Bradesco format varies, but typically:
        // "14/01  COMPRA NOME LOJA    123,45"
        // or "14/01  COMPRA NOME LOJA  PARC 03/10   123,45"
        
        let datePattern = #"^(\d{2}/\d{2})\s+"#
        let valuePattern = #"(\d{1,3}(?:\.\d{3})*,\d{2})\s*$"#
        let installmentPattern = #"(?:PARC|PARCELA)\s*(\d{1,2}/\d{1,2})"#
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }
            
            // Check if line starts with a date pattern DD/MM
            guard let dateMatch = trimmed.range(of: datePattern, options: .regularExpression) else {
                continue
            }
            
            // Check if line ends with a value
            guard let valueMatch = trimmed.range(of: valuePattern, options: .regularExpression) else {
                continue
            }
            
            // Extract date string
            let dateString = String(trimmed[dateMatch]).trimmingCharacters(in: .whitespaces)
            
            // Extract value string
            let valueString = String(trimmed[valueMatch]).trimmingCharacters(in: .whitespaces)
            
            // Extract description (between date and value)
            let descStart = dateMatch.upperBound
            let descEnd = valueMatch.lowerBound
            guard descStart < descEnd else { continue }
            var description = String(trimmed[descStart..<descEnd]).trimmingCharacters(in: .whitespaces)
            
            // Check for installment info
            var installmentInfo: String? = nil
            if let installmentMatch = description.range(of: installmentPattern, options: .regularExpression) {
                let fullMatch = String(description[installmentMatch])
                // Extract just the XX/XX part
                if let numMatch = fullMatch.range(of: #"\d{1,2}/\d{1,2}"#, options: .regularExpression) {
                    installmentInfo = String(fullMatch[numMatch])
                }
                description = description.replacingOccurrences(of: fullMatch, with: "").trimmingCharacters(in: .whitespaces)
            }
            
            // Parse date (DD/MM, assume current year)
            guard let date = parseDate(dateString) else { continue }
            
            // Parse value
            guard let amount = parseValue(valueString) else { continue }
            
            // Skip very small values (likely fees/IOF) or negative values
            guard amount > 0 else { continue }
            
            // Guess category from description
            let category = guessCategory(from: description)
            
            // Clean description
            let cleanName = cleanDescription(description)
            guard !cleanName.isEmpty else { continue }
            
            let transaction = ImportedTransaction(
                date: date,
                name: cleanName,
                amount: amount,
                installmentInfo: installmentInfo,
                category: category
            )
            transactions.append(transaction)
        }
        
        return transactions
    }
    
    // MARK: - Helpers
    
    private func parseDate(_ dateStr: String) -> Date? {
        let components = dateStr.split(separator: "/")
        guard components.count == 2,
              let day = Int(components[0]),
              let month = Int(components[1]) else {
            return nil
        }
        
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: Date())
        
        var dateComponents = DateComponents()
        dateComponents.year = currentYear
        dateComponents.month = month
        dateComponents.day = day
        dateComponents.hour = 12
        
        return calendar.date(from: dateComponents)
    }
    
    private func parseValue(_ valueStr: String) -> Double? {
        // Brazilian format: 1.234,56 → 1234.56
        let cleaned = valueStr
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: ",", with: ".")
        return Double(cleaned)
    }
    
    private func guessCategory(from description: String) -> ExpenseCategory {
        let upper = description.uppercased()
        
        // Food
        if upper.contains("IFOOD") || upper.contains("RESTAUR") || upper.contains("LANCHE") ||
            upper.contains("PIZZA") || upper.contains("BURGER") || upper.contains("PADARIA") ||
            upper.contains("CAFE") || upper.contains("MCDONALD") || upper.contains("SUBWAY") ||
            upper.contains("SUSHI") || upper.contains("AÇAI") {
            return .food
        }
        
        // Transport
        if upper.contains("UBER") || upper.contains("99POP") || upper.contains("99 POP") ||
            upper.contains("COMBUSTIVEL") || upper.contains("POSTO") || upper.contains("ESTACIONAMENTO") ||
            upper.contains("PEDÁGIO") || upper.contains("PEDAGIO") {
            return .transport
        }
        
        // Subscriptions
        if upper.contains("NETFLIX") || upper.contains("SPOTIFY") || upper.contains("DISNEY") ||
            upper.contains("AMAZON PRIME") || upper.contains("HBO") || upper.contains("YOUTUBE") ||
            upper.contains("APPLE.COM") || upper.contains("GOOGLE PLAY") || upper.contains("ICLOUD") ||
            upper.contains("DEEZER") || upper.contains("CRUNCHYROLL") || upper.contains("STEAM") {
            return .subscriptions
        }
        
        // Technology
        if upper.contains("APPLE") || upper.contains("SAMSUNG") || upper.contains("KABUM") ||
            upper.contains("PICHAU") || upper.contains("TERABYTE") || upper.contains("AMAZON") {
            return .technology
        }
        
        // Games
        if upper.contains("PLAYSTATION") || upper.contains("XBOX") || upper.contains("NINTENDO") ||
            upper.contains("STEAM") || upper.contains("RIOT") || upper.contains("EPIC GAMES") {
            return .games
        }
        
        // Groceries
        if upper.contains("MERCADO") || upper.contains("SUPERMERC") || upper.contains("EXTRA") ||
            upper.contains("CARREFOUR") || upper.contains("ATACADAO") || upper.contains("ASSAI") ||
            upper.contains("PAO DE ACUCAR") || upper.contains("BIG") {
            return .groceries
        }
        
        // Entertainment
        if upper.contains("CINEMA") || upper.contains("INGRESSO") || upper.contains("SHOW") ||
            upper.contains("TEATRO") || upper.contains("PARQUE") {
            return .entertainment
        }
        
        // Clothing
        if upper.contains("RENNER") || upper.contains("RIACHUELO") || upper.contains("C&A") ||
            upper.contains("ZARA") || upper.contains("SHEIN") || upper.contains("CENTAURO") ||
            upper.contains("NIKE") || upper.contains("ADIDAS") || upper.contains("SHOPEE") {
            return .clothing
        }
        
        // Study
        if upper.contains("LIVRAR") || upper.contains("UDEMY") || upper.contains("COURSERA") ||
            upper.contains("HOTMART") || upper.contains("ESCOLA") || upper.contains("FACULDADE") ||
            upper.contains("UNIVERSIDADE") || upper.contains("CURSO") || upper.contains("ALURA") {
            return .study
        }
        
        // Gift
        if upper.contains("PRESENTE") || upper.contains("GIFT") || upper.contains("FLORICULTURA") ||
            upper.contains("JOALHERIA") {
            return .gift
        }
        
        return .other
    }
    
    private func cleanDescription(_ desc: String) -> String {
        // Remove common prefixes from Bradesco statements
        var cleaned = desc
        let prefixes = ["COMPRA ", "COMPRA CARTAO ", "PAG ", "PGTO ", "DÉB. ", "DEB. "]
        for prefix in prefixes {
            if cleaned.uppercased().hasPrefix(prefix) {
                cleaned = String(cleaned.dropFirst(prefix.count))
                break
            }
        }
        
        // Capitalize nicely
        return cleaned
            .trimmingCharacters(in: .whitespaces)
            .split(separator: " ")
            .map { word in
                let lower = word.lowercased()
                if word.count <= 2 { return lower }
                return lower.prefix(1).uppercased() + lower.dropFirst()
            }
            .joined(separator: " ")
    }
    
    enum ImportError: LocalizedError {
        case cannotOpenPDF
        case noTextFound
        
        var errorDescription: String? {
            switch self {
            case .cannotOpenPDF:
                return "Não foi possível abrir o arquivo PDF."
            case .noTextFound:
                return "Nenhum texto foi encontrado no PDF."
            }
        }
    }
}
