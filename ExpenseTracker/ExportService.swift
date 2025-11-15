import Foundation
import SwiftUI
import UIKit
import CoreData

final class ExportService {
    static let shared = ExportService()
    
    private init() {}

    // MARK: - Public API
    
    /// Generates a simple PDF report for the given expenses and returns a file URL in the temporary directory.
    func exportExpensesToPDF(expenses: [Expense]) -> URL? {
        let sortedExpenses = expenses.sorted { (lhs, rhs) -> Bool in
            (lhs.date ?? .distantPast) > (rhs.date ?? .distantPast)
        }
        
        let pageWidth: CGFloat = 612   // 8.5 * 72
        let pageHeight: CGFloat = 792  // 11 * 72
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        
        let fileName = "ExpensesReport_\(Int(Date().timeIntervalSince1970)).pdf"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        
        do {
            try renderer.writePDF(to: tempURL, withActions: { context in
                // Title page
                context.beginPage()
                drawTitlePage(in: context.cgContext, pageRect: pageRect)
                
                // Content pages
                var currentY: CGFloat = 60
                let leftMargin: CGFloat = 40
                let rightMargin: CGFloat = 40
                let contentWidth = pageRect.width - leftMargin - rightMargin
                let rowHeight: CGFloat = 60
                let topMargin: CGFloat = 40
                let bottomMargin: CGFloat = 40
                
                let dateFormatter = DateFormatter()
                dateFormatter.dateStyle = .medium
                dateFormatter.timeStyle = .none
                
                let titleFont = UIFont.systemFont(ofSize: 12, weight: .semibold)
                let normalFont = UIFont.systemFont(ofSize: 10)
                
                func startNewPage() {
                    context.beginPage()
                    currentY = topMargin
                    drawTableHeader(in: context.cgContext,
                                    y: currentY,
                                    pageRect: pageRect,
                                    leftMargin: leftMargin,
                                    contentWidth: contentWidth)
                    currentY += 24
                }
                
                startNewPage()
                
                for expense in sortedExpenses {
                    // Check for page break
                    if currentY + rowHeight > pageRect.height - bottomMargin {
                        startNewPage()
                    }
                    
                    let cgContext = context.cgContext
                    
                    // Draw a subtle separator line
                    cgContext.setStrokeColor(UIColor.lightGray.cgColor)
                    cgContext.setLineWidth(0.5)
                    cgContext.move(to: CGPoint(x: leftMargin, y: currentY))
                    cgContext.addLine(to: CGPoint(x: pageRect.width - rightMargin, y: currentY))
                    cgContext.strokePath()
                    
                    let rowTop = currentY + 4
                    let textX = leftMargin + 4
                    var xCursor = textX
                    
                    // Date
                    if let date = expense.date {
                        let dateString = dateFormatter.string(from: date)
                        draw(text: dateString,
                             font: normalFont,
                             in: CGRect(x: xCursor,
                                        y: rowTop,
                                        width: 90,
                                        height: rowHeight - 8))
                    }
                    xCursor += 95
                    
                    // Title
                    let titleString = expense.title ?? ""
                    draw(text: titleString,
                         font: titleFont,
                         in: CGRect(x: xCursor,
                                    y: rowTop,
                                    width: 160,
                                    height: rowHeight - 8))
                    xCursor += 165
                    
                    // Category
                    let categoryString = expense.category ?? ""
                    draw(text: categoryString,
                         font: normalFont,
                         in: CGRect(x: xCursor,
                                    y: rowTop,
                                    width: 90,
                                    height: rowHeight - 8))
                    xCursor += 95
                    
                    // Amount
                    let amount = (expense.amount as? Double)
                        ?? (expense.amount as? NSNumber)?.doubleValue
                        ?? 0.0
                    
                    let amountFormatter = NumberFormatter()
                    amountFormatter.numberStyle = .currency
                    let amountString = amountFormatter.string(from: NSNumber(value: amount)) ?? ""
                    
                    draw(text: amountString,
                         font: normalFont,
                         in: CGRect(x: xCursor,
                                    y: rowTop,
                                    width: 90,
                                    height: rowHeight - 8),
                         alignment: .right)
                    
                    // Thumbnail (if any)
                    if let data = expense.receiptData,
                       let image = UIImage(data: data) {
                        let thumbSize: CGFloat = 36
                        let thumbRect = CGRect(
                            x: pageRect.width - rightMargin - thumbSize,
                            y: rowTop + (rowHeight - thumbSize) / 2,
                            width: thumbSize,
                            height: thumbSize
                        )
                        drawThumbnail(image: image, in: thumbRect, context: cgContext)
                    }
                    
                    currentY += rowHeight
                }
            })
            
            return tempURL
        } catch {
            print("Failed to create PDF: \(error)")
            return nil
        }
    }
    
    // MARK: - Drawing Helpers
    
    private func drawTitlePage(in context: CGContext, pageRect: CGRect) {
        let title = "Expenses Report"
        let subtitle = DateFormatter.localizedString(
            from: Date(),
            dateStyle: .long,
            timeStyle: .none
        )
        
        let titleFont = UIFont.systemFont(ofSize: 32, weight: .bold)
        let subtitleFont = UIFont.systemFont(ofSize: 16, weight: .regular)
        
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: titleFont,
            .foregroundColor: UIColor.label
        ]
        let subtitleAttributes: [NSAttributedString.Key: Any] = [
            .font: subtitleFont,
            .foregroundColor: UIColor.secondaryLabel
        ]
        
        let titleSize = title.size(withAttributes: titleAttributes)
        let subtitleSize = subtitle.size(withAttributes: subtitleAttributes)
        
        let titleOrigin = CGPoint(
            x: (pageRect.width - titleSize.width) / 2,
            y: pageRect.height / 3
        )
        let subtitleOrigin = CGPoint(
            x: (pageRect.width - subtitleSize.width) / 2,
            y: titleOrigin.y + titleSize.height + 16
        )
        
        title.draw(at: titleOrigin, withAttributes: titleAttributes)
        subtitle.draw(at: subtitleOrigin, withAttributes: subtitleAttributes)
    }
    
    private func drawTableHeader(
        in context: CGContext,
        y: CGFloat,
        pageRect: CGRect,
        leftMargin: CGFloat,
        contentWidth: CGFloat
    ) {
        let headerFont = UIFont.systemFont(ofSize: 12, weight: .bold)
        let headerY = y
        
        var xCursor = leftMargin + 4
        
        draw(text: "Date",
             font: headerFont,
             in: CGRect(x: xCursor, y: headerY, width: 90, height: 20))
        xCursor += 95
        
        draw(text: "Title",
             font: headerFont,
             in: CGRect(x: xCursor, y: headerY, width: 160, height: 20))
        xCursor += 165
        
        draw(text: "Category",
             font: headerFont,
             in: CGRect(x: xCursor, y: headerY, width: 90, height: 20))
        xCursor += 95
        
        draw(text: "Amount",
             font: headerFont,
             in: CGRect(x: xCursor, y: headerY, width: 90, height: 20),
             alignment: .right)
        
        context.setStrokeColor(UIColor.black.cgColor)
        context.setLineWidth(1.0)
        context.move(to: CGPoint(x: leftMargin, y: headerY + 22))
        context.addLine(to: CGPoint(x: pageRect.width - (pageRect.width - leftMargin - contentWidth), y: headerY + 22))
        context.strokePath()
    }
    
    private func draw(
        text: String,
        font: UIFont,
        in rect: CGRect,
        alignment: NSTextAlignment = .left
    ) {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = alignment
        
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .paragraphStyle: paragraphStyle,
            .foregroundColor: UIColor.label
        ]
        
        let attributedText = NSAttributedString(string: text, attributes: attributes)
        attributedText.draw(in: rect)
    }
    
    private func drawThumbnail(image: UIImage, in rect: CGRect, context: CGContext) {
        context.saveGState()
        let path = UIBezierPath(roundedRect: rect, cornerRadius: 4)
        path.addClip()
        image.draw(in: rect)
        context.restoreGState()
    }
}

// MARK: - SwiftUI Share Sheet Wrapper

struct ShareSheet: UIViewControllerRepresentable {
    let url: URL
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // No dynamic updates required
    }
}
