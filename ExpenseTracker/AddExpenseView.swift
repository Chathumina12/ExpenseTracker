import SwiftUI
import CoreData
import UIKit
import CoreLocation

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
    @State private var capturedLatitude: Double?
    @State private var capturedLongitude: Double?
    @State private var locationMessage: String = "Location not captured"
    @State private var isCapturingLocation: Bool = false

    @StateObject private var locationManager = LocationManager()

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

                Section(header: Text("Location")) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(locationMessage)
                            .font(.footnote)
                            .foregroundColor(.secondary)

                        if let latitude = capturedLatitude,
                           let longitude = capturedLongitude {
                            Text("Lat: \(latitude, specifier: "%.4f"), Lon: \(longitude, specifier: "%.4f")")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }

                        Button(action: captureLocation) {
                            HStack {
                                if isCapturingLocation {
                                    ProgressView()
                                }
                                Label("Capture Location", systemImage: "location.circle")
                            }
                        }
                        .disabled(isCapturingLocation)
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
        if let latitude = capturedLatitude,
           let longitude = capturedLongitude {
            expense.latitude = latitude
            expense.longitude = longitude
        }

        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Failed to save expense: \(error)")
        }
    }

    private func captureLocation() {
        isCapturingLocation = true
        locationMessage = "Capturing current location..."

        locationManager.onLocationFix = { coordinate in
            DispatchQueue.main.async {
                self.isCapturingLocation = false
                self.capturedLatitude = coordinate.latitude
                self.capturedLongitude = coordinate.longitude
                self.locationMessage = "Location captured"
            }
        }

        locationManager.onAuthorizationDenied = {
            DispatchQueue.main.async {
                self.isCapturingLocation = false
                self.capturedLatitude = nil
                self.capturedLongitude = nil
                self.locationMessage = "Location access denied. Enable it in Settings."
            }
        }

        locationManager.onError = { error in
            DispatchQueue.main.async {
                self.isCapturingLocation = false
                self.capturedLatitude = nil
                self.capturedLongitude = nil
                self.locationMessage = "Unable to fetch location: \(error.localizedDescription)"
            }
        }

        locationManager.requestLocation()
    }
}
