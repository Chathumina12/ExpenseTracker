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
    @State private var capturedCoordinate: CLLocationCoordinate2D?
    @State private var locationMessage: String = "Location not captured"

    @StateObject private var locationManager = AddExpenseLocationManager()

    private let categories = ["Food", "Travel", "Bills", "Shopping", "Other", "Other"]
    private let currencies = ["LKR", "USD", "EUR"]

    private var isFormValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Double(amountText.replacingOccurrences(of: ",", with: ".")) != nil
    }

// MARK: - Location Support

final class AddExpenseLocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var coordinate: CLLocationCoordinate2D?
    @Published var errorMessage: String?

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestLocation() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            errorMessage = "Location access denied. Enable it in Settings."
        @unknown default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            errorMessage = "Location access denied. Enable it in Settings."
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        coordinate = location.coordinate
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        errorMessage = "Unable to fetch location: \(error.localizedDescription)"
    }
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
                        if let coordinate = capturedCoordinate {
                            Text("Lat: \(coordinate.latitude, specifier: "%.4f"), Lon: \(coordinate.longitude, specifier: "%.4f")")
                                .font(.footnote)
                                .foregroundColor(.secondary)
                        } else {
                            Text(locationMessage)
                                .font(.footnote)
                                .foregroundColor(.secondary)
                        }

                        Button {
                            locationManager.requestLocation()
                        } label: {
                            Label("Capture Current Location", systemImage: "location.circle")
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
            .onReceive(locationManager.$coordinate) { coordinate in
                guard let coordinate = coordinate else { return }
                capturedCoordinate = coordinate
                locationMessage = "Location captured"
            }
            .onReceive(locationManager.$errorMessage) { message in
                guard let message = message else { return }
                capturedCoordinate = nil
                locationMessage = message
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
        if let coordinate = capturedCoordinate {
            expense.latitude = coordinate.latitude
            expense.longitude = coordinate.longitude
        }

        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Failed to save expense: \(error)")
        }
    }
}
