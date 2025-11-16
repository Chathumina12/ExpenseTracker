import SwiftUI
import CoreData
import CoreLocation
import UIKit

final class OneShotLocationManager: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var completion: ((CLLocationCoordinate2D?) -> Void)?

    func requestLocationOnce(_ completion: @escaping (CLLocationCoordinate2D?) -> Void) {
        self.completion = completion
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters

        let status = manager.authorizationStatus
        switch status {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            completion(nil)
        }
    }

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            completion?(nil)
            completion = nil
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        completion?(locations.first?.coordinate)
        completion = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        completion?(nil)
        completion = nil
    }
}

struct EditExpenseView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) private var presentationMode

    @ObservedObject var expense: Expense

    @State private var title: String = ""
    @State private var amountText: String = ""
    @State private var selectedCategory: String = "Food"
    @State private var date: Date = Date()
    @State private var selectedCurrency: String = "LKR"
    @State private var receiptData: Data? = nil

    @State private var isShowingImagePicker: Bool = false
    @State private var isShowingDeleteAlert: Bool = false
    @State private var isCapturingLocation: Bool = false

    private let categories = ["Food", "Travel", "Bills", "Shopping", "Other", "Other"]
    private let currencies = ["LKR", "USD", "EUR"]
    private let locationManager = OneShotLocationManager()

    private var isFormValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Double(amountText.replacingOccurrences(of: ",", with: ".")) != nil
    }

    init(expense: Expense) {
        self.expense = expense
        _title = State(initialValue: expense.title ?? "")
        _amountText = State(initialValue: {
            if let amount = expense.amount as? Double {
                return String(amount)
            } else if let amountNumber = expense.amount as? NSNumber {
                return amountNumber.stringValue
            } else {
                return ""
            }
        }())
        _selectedCategory = State(initialValue: expense.category ?? "Food")
        _date = State(initialValue: expense.date ?? Date())
        _selectedCurrency = State(initialValue: expense.currency ?? "LKR")
        _receiptData = State(initialValue: expense.receiptData)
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

                        Button("Replace Photo") {
                            isShowingImagePicker = true
                        }

                        if receiptData != nil {
                            Button("Remove") {
                                receiptData = nil
                            }
                            .foregroundColor(.red)
                        }
                    }
                }

                Section {
                    Button(action: captureLocation) {
                        HStack {
                            if isCapturingLocation {
                                ProgressView()
                            }
                            Text("Capture Location")
                        }
                    }
                    .disabled(isCapturingLocation)
                }

                Section {
                    Button {
                        isShowingDeleteAlert = true
                    } label: {
                        Text("Delete Expense")
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Edit Expense")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Update") {
                        updateExpense()
                    }
                    .accessibilityIdentifier("updateButton")
                    .disabled(!isFormValid)
                }
            }
            .sheet(isPresented: $isShowingImagePicker) {
                ImagePicker(imageData: $receiptData, isPresented: $isShowingImagePicker)
            }
            .alert(isPresented: $isShowingDeleteAlert) {
                Alert(
                    title: Text("Delete Expense"),
                    message: Text("Are you sure you want to delete this expense?"),
                    primaryButton: .destructive(Text("Delete")) {
                        deleteExpense()
                    },
                    secondaryButton: .cancel()
                )
            }
        }
    }

    private func updateExpense() {
        guard let amount = Double(
            amountText.replacingOccurrences(of: ",", with: ".")
        ) else { return }

        expense.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        expense.amount = amount
        expense.category = selectedCategory
        expense.date = date
        expense.currency = selectedCurrency
        expense.receiptData = receiptData

        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Failed to update expense: \(error)")
        }
    }

    private func deleteExpense() {
        viewContext.delete(expense)

        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Failed to delete expense: \(error)")
        }
    }

    private func captureLocation() {
        isCapturingLocation = true
        locationManager.requestLocationOnce { coordinate in
            DispatchQueue.main.async {
                self.isCapturingLocation = false
                guard let coordinate = coordinate else { return }
                self.expense.latitude = coordinate.latitude
                self.expense.longitude = coordinate.longitude

                do {
                    try self.viewContext.save()
                } catch {
                    print("Failed to save location: \(error)")
                }
            }
        }
    }
}
