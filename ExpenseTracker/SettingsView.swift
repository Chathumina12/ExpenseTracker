import SwiftUI

struct SettingsView: View {
    @AppStorage("monthlyBudget") private var monthlyBudget: Double = 0.0
    @AppStorage("currency") private var currency: String = "LKR"
    @AppStorage("notificationsEnabled") private var notificationsEnabled: Bool = false
    @AppStorage("reminderHour") private var reminderHour: Int = 9

    private let currencies = ["LKR", "USD", "EUR"]
    private let numberFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Budget")) {
                    HStack {
                        Text("Monthly Budget")
                        Spacer()
                        TextField(
                            "0.00",
                            value: $monthlyBudget,
                            formatter: numberFormatter
                        )
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 120)
                    }

                    Stepper(
                        value: $monthlyBudget,
                        in: 0...1_000_000,
                        step: 100
                    ) {
                        Text("Adjust Budget: \(formattedBudget)")
                    }
                }

                Section(header: Text("Currency")) {
                    Picker("Currency", selection: $currency) {
                        ForEach(currencies, id: \.self) { curr in
                            Text(curr).tag(curr)
                        }
                    }
                }

                Section(header: Text("Notifications")) {
                    Toggle(isOn: $notificationsEnabled) {
                        Text("Daily Reminders")
                    }

                    Picker("Reminder Hour", selection: $reminderHour) {
                        ForEach(0..<24) { hour in
                            Text(String(format: "%02d:00", hour)).tag(hour)
                        }
                    }
                    .disabled(!notificationsEnabled)
                }
            }
            .navigationTitle("Settings")
            .onChange(of: notificationsEnabled) { enabled in
                if enabled {
                    NotificationManager.requestAuthorization()
                    NotificationManager.scheduleDailyReminder(hour: reminderHour)
                } else {
                    NotificationManager.cancelAllReminders()
                }
            }
            .onChange(of: reminderHour) { newHour in
                if notificationsEnabled {
                    NotificationManager.scheduleDailyReminder(hour: newHour)
                }
            }
        }
    }

    private var formattedBudget: String {
        numberFormatter.string(from: NSNumber(value: monthlyBudget)) ?? "0"
    }
}
