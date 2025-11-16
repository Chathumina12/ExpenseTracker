import SwiftUI
import CoreData
import UIKit

struct AnalyticsView: View {
    @Environment(\.managedObjectContext) private var viewContext

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Expense.date, ascending: false)],
        animation: .default
    )
    private var expenses: FetchedResults<Expense>

    @State private var shareItem: ShareItem?
    @State private var exportAlert: ExportAlert?

    private var currentMonthExpenses: [Expense] {
        let calendar = Calendar.current
        let now = Date()

        return expenses.filter { expense in
            guard let date = expense.date else { return false }
            return calendar.isDate(date, equalTo: now, toGranularity: .month) &&
                   calendar.isDate(date, equalTo: now, toGranularity: .year)
        }
    }

    private var totalsByCategory: [(category: String, total: Double)] {
        var dict: [String: Double] = [:]

        for expense in currentMonthExpenses {
            let category = expense.category ?? "Other"
            let value: Double

            if let amount = expense.amount as? Double {
                value = amount
            } else if let num = expense.amount as? NSNumber {
                value = num.doubleValue
            } else {
                value = 0
            }

            dict[category, default: 0] += value
        }

        return dict
            .map { ($0.key, $0.value) }
            .sorted { $0.category < $1.category }
    }

    private var monthlyTotal: Double {
        totalsByCategory.reduce(0) { $0 + $1.total }
    }

    private var monthlyTotalText: String {
        formatAmount(monthlyTotal)
    }

    private func formatAmount(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        return formatter.string(from: NSNumber(value: value)) ?? ""
    }

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("This Month Total")
                        .font(.headline)
                    Text(monthlyTotalText)
                        .font(.largeTitle)
                        .bold()
                }
                .padding(.horizontal)

                if totalsByCategory.isEmpty {
                    Spacer()
                    Text("No expenses recorded for this month.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                    Spacer()
                } else {
                    GeometryReader { geometry in
                        VStack(alignment: .leading, spacing: 12) {
                            let maxValue = totalsByCategory.map { $0.total }.max() ?? 1
                            let barMaxHeight = geometry.size.height * 0.6

                            ForEach(totalsByCategory, id: \.category) { item in
                                HStack(alignment: .center, spacing: 8) {
                                    Text(item.category)
                                        .font(.caption)
                                        .frame(width: 80, alignment: .leading)

                                    let ratio = maxValue > 0 ? item.total / maxValue : 0
                                    let barWidth = max(CGFloat(ratio) * (geometry.size.width - 160), 0)

                                    Rectangle()
                                        .fill(Color.accentColor.opacity(0.7))
                                        .frame(width: barWidth, height: barMaxHeight / CGFloat(totalsByCategory.count))
                                        .cornerRadius(4)

                                    Spacer()

                                    Text(formatAmount(item.total))
                                        .font(.caption)
                                        .frame(width: 80, alignment: .trailing)
                                }
                            }
                            Spacer()
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.top)
            .navigationTitle("Analytics")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        exportAnalytics()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityIdentifier("exportButton")
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(url: item.url)
            }
            .alert(item: $exportAlert) { alert in
                Alert(
                    title: Text("Export Failed"),
                    message: Text(alert.message),
                    dismissButton: .default(Text("OK"))
                )
            }
        }
    }

    private func exportAnalytics() {
        let expensesArray = Array(currentMonthExpenses)
        if let url = ExportService.shared.exportExpensesToPDF(expenses: expensesArray) {
            shareItem = ShareItem(url: url)
        } else {
            exportAlert = ExportAlert(
                message: "We couldn't generate the PDF. Please try again after adding at least one expense and ensure you have storage space available."
            )
        }
    }
}

// MARK: - Helpers

private struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

private struct ExportAlert: Identifiable {
    let id = UUID()
    let message: String
}
