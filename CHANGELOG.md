# Changelog

All notable changes to this project are documented in this file.

## [1.0.0] - Initial SwiftUI + Core Data Upgrade

**Target Environment:**
- Xcode 12.5+
- iOS 14+

### Added

- **Core UI & Navigation**
  - `ExpenseListView` as the main expenses screen with date-based filtering and total summary.
  - `ExpenseRow` SwiftUI component showing thumbnail, title, category badge, date, and amount.
  - `AddExpenseView` for creating expenses with:
    - Title, amount, category, date, currency.
    - Receipt photo attachment via photo library.
  - `EditExpenseView` for editing existing expenses, updating receipts, and capturing location.

- **Data & Persistence**
  - Core Data `Expense` entity with:
    - `id`, `title`, `amount`, `category`, `date`, `currency`.
    - `receiptData` (binary image data).
    - `latitude` / `longitude` for optional location.
  - In-memory Core Data tests in `ExpenseModelTests`.

- **Map & Location**
  - `MapViewScreen` using `MapKit` to show a map centered on Colombo.
  - `MapLocationManager` and `OneShotLocationManager` wrappers around `CLLocationManager`.
  - Ability to capture and persist location for an expense.

- **Analytics & Export**
  - `AnalyticsView` with:
    - Monthly totals grouped by category.
    - Simple bar chart using `GeometryReader` and `Rectangle` bars.
    - Monthly total header.
  - `ExportService` using `UIGraphicsPDFRenderer` to generate a PDF report of expenses:
    - Title page.
    - Rows including date, title, category, amount, and optional receipt thumbnails.
  - `ShareSheet` wrapper to present `UIActivityViewController` for exporting the PDF.

- **Settings & Notifications**
  - `SettingsView` using `AppStorage` for:
    - `monthlyBudget` (Double).
    - `currency` (String, default `LKR`).
    - `notificationsEnabled` (Bool) and `reminderHour` (Int).
  - `NotificationManager` singleton with:
    - Authorization requests.
    - Daily reminder scheduling via `UNCalendarNotificationTrigger`.
    - Cancellation of pending reminders.

- **Accessibility & UI Tests**
  - Accessibility identifiers on key interactive elements:
    - `addButton`, `updateButton`, `mapButton`, `filterSegment`, `exportButton`, `settingsButton`, `expenseRow_<uuid>`.
  - `ExpenseAppUITests` covering:
    - Adding an expense with a receipt from the photo library.
    - Verifying the row appears in the list.
    - Opening Analytics and exporting via the share sheet.

### Notes

- Receipts are stored internally as binary `Data` in the Core Data store; no external storage or network upload is performed.
- Map and location behaviors are designed and tested using the iOS 14 Simulator with custom locations.
