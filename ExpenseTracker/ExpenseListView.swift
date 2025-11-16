import SwiftUI
import CoreData

struct ExpenseListView: View {
    @Environment(\.managedObjectContext) private var viewContext

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Expense.date, ascending: false)],
        animation: .default
    )
    private var expenses: FetchedResults<Expense>

    @State private var selectedFilter: String = "All"
    @State private var isShowingAddSheet: Bool = false
    @State private var isShowingAnalytics: Bool = false
    @State private var isShowingSettings: Bool = false

    private let filters = ["All", "This Month", "Last Month", "This Year"]

    private var filteredExpenses: [Expense] {
        let calendar = Calendar.current
        let now = Date()

        return expenses.filter { expense in
            guard let date = expense.date else { return false }

            switch selectedFilter {
            case "This Month":
                return calendar.isDate(date, equalTo: now, toGranularity: .month) &&
                       calendar.isDate(date, equalTo: now, toGranularity: .year)
            case "Last Month":
                guard let lastMonth = calendar.date(byAdding: .month, value: -1, to: now) else {
                    return false
                }
                return calendar.isDate(date, equalTo: lastMonth, toGranularity: .month) &&
                       calendar.isDate(date, equalTo: lastMonth, toGranularity: .year)
            case "This Year":
                return calendar.isDate(date, equalTo: now, toGranularity: .year)
            default: // "All"
                return true
            }
        }
    }

    private var totalAmountText: String {
        let total = filteredExpenses.reduce(0.0) { partial, expense in
            if let value = expense.amount as? Double {
                return partial + value
            }
            if let num = expense.amount as? NSNumber {
                return partial + num.doubleValue
            }
            return partial
        }

        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        return formatter.string(from: NSNumber(value: total)) ?? ""
    }

    var body: some View {
        NavigationView {
            VStack {
                NavigationLink(
                    destination: AnalyticsView()
                        .environment(\.managedObjectContext, viewContext),
                    isActive: $isShowingAnalytics
                ) {
                    EmptyView()
                }
                .hidden()

                NavigationLink(
                    destination: SettingsView(),
                    isActive: $isShowingSettings
                ) {
                    EmptyView()
                }
                .hidden()

                // Filter Picker
                Picker("Filter", selection: $selectedFilter) {
                    ForEach(filters, id: \.self) { filter in
                        Text(filter).tag(filter)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)
                .accessibilityIdentifier("filterSegment")

                // Highlighted total summary
                VStack(spacing: 8) {
                    Text(totalAmountText)
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity)

                    Text("Total Expenses")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(16)
                .shadow(radius: 4)
                .padding(.horizontal)

                // Expense list
                List {
                    ForEach(filteredExpenses) { expense in
                        NavigationLink(
                            destination: EditExpenseView(expense: expense)
                                .environment(\.managedObjectContext, viewContext)
                        ) {
                            ExpenseRow(expense: expense)
                        }
                    }
                    .onDelete(perform: deleteExpenses)
                }
                .listStyle(PlainListStyle())
                .padding(.top, 12)
            }
            .navigationTitle("Expenses")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationLink(
                        destination: MapViewScreen()
                    ) {
                        Image(systemName: "map.circle")
                    }
                    .accessibilityIdentifier("mapButton")
                }

                // Add Expense button
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        isShowingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityIdentifier("addButton")
                }

                // Menu for Analytics & Settings
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            isShowingAnalytics = true
                        } label: {
                            Label("Analytics", systemImage: "chart.bar")
                        }

                        Button {
                            isShowingSettings = true
                        } label: {
                            Label("Settings", systemImage: "gearshape")
                        }
                        .accessibilityIdentifier("settingsButton")
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $isShowingAddSheet) {
                AddExpenseView()
                    .environment(\.managedObjectContext, viewContext)
            }
            .animation(.default, value: selectedFilter)
            .animation(.default, value: filteredExpenses.count)
        }
    }

    private func deleteExpenses(at offsets: IndexSet) {
        let itemsToDelete = offsets.map { filteredExpenses[$0] }
        for expense in itemsToDelete {
            viewContext.delete(expense)
        }

        do {
            try viewContext.save()
        } catch {
            print("Failed to delete expenses: \(error)")
        }
    }
}
