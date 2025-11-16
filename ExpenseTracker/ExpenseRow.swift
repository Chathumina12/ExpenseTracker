import SwiftUI
import UIKit

struct ExpenseRow: View {
    @ObservedObject var expense: Expense

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private var formattedDate: String {
        if let date = expense.date {
            return Self.dateFormatter.string(from: date)
        } else {
            return Self.dateFormatter.string(from: Date())
        }
    }

    private var formattedAmount: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency

        if let amountNumber = expense.amount as? NSNumber,
           let string = formatter.string(from: amountNumber) {
            return string
        }

        if let doubleAmount = expense.amount as? Double,
           let string = formatter.string(from: NSNumber(value: doubleAmount)) {
            return string
        }

        return ""
    }

    private var thumbnailImage: UIImage? {
        guard let data = expense.receiptData else { return nil }
        return UIImage(data: data)
    }

    private var hasLocation: Bool {
        expense.latitude != 0 && expense.longitude != 0
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            // 48x48 thumbnail (if receiptData exists)
            if let image = thumbnailImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 48, height: 48)
                    .cornerRadius(8)
                    .clipped()
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 48, height: 48)
            }

            VStack(alignment: .leading, spacing: 4) {
                // Title + location indicator
                HStack(spacing: 6) {
                    Text(expense.title ?? "")
                        .font(.headline)
                        .lineLimit(1)

                    if hasLocation {
                        Image(systemName: "mappin.circle.fill")
                            .foregroundColor(.blue)
                            .imageScale(.small)
                            .accessibilityHidden(true)
                    }
                }

                // Category badge + formatted date
                HStack(spacing: 8) {
                    if let category = expense.category, !category.isEmpty {
                        Text(category)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(Color.accentColor.opacity(0.15))
                            )
                            .foregroundColor(.accentColor)
                    }

                    Text(formattedDate)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Amount right-aligned
            Text(formattedAmount)
                .font(.headline)
                .foregroundColor(.primary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 8)
        // Accessibility identifier
        .accessibilityIdentifier("expenseRow_\(expense.id?.uuidString ?? "")")
    }
}
