import SwiftUI
import CoreData
import CoreLocation
import UIKit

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
    @State private var capturedLatitude: Double?
    @State private var capturedLongitude: Double?
    @State private var locationStatusMessage: String = "Location not captured"

    private let categories = ["Food", "Travel", "Bills", "Shopping", "Other", "Other"]
    private let currencies = ["LKR", "USD", "EUR"]
    @StateObject private var locationManager = LocationManager()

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
        let latitude = expense.latitude
        let longitude = expense.longitude
        _capturedLatitude = State(initialValue: (latitude == 0 && longitude == 0) ? nil : latitude)
        _capturedLongitude = State(initialValue: (latitude == 0 && longitude == 0) ? nil : longitude)
        _locationStatusMessage = State(initialValue: (latitude == 0 && longitude == 0) ? "Location not captured" : "Location captured")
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

                Section(header: Text("Update Location")) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(locationStatusMessage)
                            .font(.footnote)
                            .foregroundColor(.secondary)

                        if let latitude = capturedLatitude,
                           let longitude = capturedLongitude {
                            Text(String(format: "Lat: %.4f, Lon: %.4f", latitude, longitude))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }

                        Button(action: captureLocation) {
                            HStack {
                                if isCapturingLocation {
                                    ProgressView()
                                }
                                Label("Update Location", systemImage: "location.circle")
                            }
                        }
                        .disabled(isCapturingLocation)

                        Text("Tap to refresh the current location for this expense.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Section(header: Text("View Location")) {
                    VStack(alignment: .leading, spacing: 8) {
                        if let latitude = capturedLatitude,
                           let longitude = capturedLongitude {
                            Text(String(format: "Lat: %.4f, Lon: %.4f", latitude, longitude))
                                .font(.caption2)
                                .foregroundColor(.secondary)

                            NavigationLink(
                                destination: ViewLocationView(latitude: latitude, longitude: longitude)
                            ) {
                                Label("Open Map", systemImage: "map")
                            }
                        } else {
                            Text("No location has been captured for this expense.")
                                .font(.caption)
                                .foregroundColor(.secondary)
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
        locationStatusMessage = "Capturing current location..."

        locationManager.onLocationFix = { coordinate in
            DispatchQueue.main.async {
                self.isCapturingLocation = false
                self.capturedLatitude = coordinate.latitude
                self.capturedLongitude = coordinate.longitude
                self.locationStatusMessage = "Location captured"
                self.expense.latitude = coordinate.latitude
                self.expense.longitude = coordinate.longitude

                do {
                    try self.viewContext.save()
                } catch {
                    print("Failed to save location: \(error)")
                }
            }
        }

        locationManager.onAuthorizationDenied = {
            DispatchQueue.main.async {
                self.isCapturingLocation = false
                self.capturedLatitude = nil
                self.capturedLongitude = nil
                self.locationStatusMessage = "Location access denied. Enable it in Settings."
            }
        }

        locationManager.onError = { error in
            DispatchQueue.main.async {
                self.isCapturingLocation = false
                self.capturedLatitude = nil
                self.capturedLongitude = nil
                self.locationStatusMessage = "Unable to fetch location: \(error.localizedDescription)"
            }
        }

        locationManager.requestLocation()
    }
}
