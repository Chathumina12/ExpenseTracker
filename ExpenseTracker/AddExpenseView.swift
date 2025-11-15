import SwiftUI
import CoreData
import UIKit

struct AddExpenseView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) private var presentationMode

    @State private var title: String = ""
    @State private var amountText: String = ""
    @State private var selectedCategory: String = "Food"
    @State private var date: Date = Date()
    @State private var selectedCurrency: String = "LKR"
    @State private var receiptData: Data? = nil

    @State private var isShowingImagePicker: Bool = false

    private let categories = ["Food", "Travel", "Bills", "Shopping", "Other", "Other"]
    private let currencies = ["LKR", "USD", "EUR"]

    private var isFormValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Double(amountText.replacingOccurrences(of: ",", with: ".")) != nil
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Details")) {
                    TextField("Title", text: $title)

                    TextField("Amount", text: $amountText)
                        .keyboardType(.decimalPad)

                    Picker("Category", selection: $selectedCategory) {
                        ForEach(categories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }

                    DatePicker("Date", selection: $date, displayedComponents: .date)

                    Picker("Currency", selection: $selectedCurrency) {
                        ForEach(currencies, id: \.self) { currency in
                            Text(currency).tag(currency)
                        }
                    }
                }

                Section(header: Text("Receipt")) {
                    HStack {
                        if let data = receiptData,
                           let uiImage = UIImage(data: data) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 60, height: 60)
                                .clipped()
                                .cornerRadius(8)
                        } else {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.secondary.opacity(0.1))
                                .frame(width: 60, height: 60)
                                .overlay(
                                    Image(systemName: "photo")
                                        .foregroundColor(.secondary)
                                )
                        }

                        Spacer()

                        Button("Attach Photo") {
                            isShowingImagePicker = true
                        }
                    }
                }
            }
            .navigationTitle("Add Expense")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveExpense()
                    }
                    .accessibilityIdentifier("addButton")
                    .disabled(!isFormValid)
                }
            }
            .sheet(isPresented: $isShowingImagePicker) {
                ImagePicker(imageData: $receiptData, isPresented: $isShowingImagePicker)
            }
        }
    }

    private func saveExpense() {
        guard let amount = Double(
            amountText.replacingOccurrences(of: ",", with: ".")
        ) else { return }

        let expense = Expense(context: viewContext)
        expense.id = UUID()
        expense.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        expense.amount = amount
        expense.category = selectedCategory
        expense.date = date
        expense.receiptData = receiptData
        expense.currency = selectedCurrency

        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Failed to save expense: \(error)")
        }
    }
}
