# ExpenseTracker

A SwiftUI-based iOS app for tracking expenses with receipts, analytics, maps, and reminders.

- **Xcode:** 12.5+
- **iOS Deployment Target:** 14.0+
- **Architecture:** SwiftUI + Core Data

---

## 1. Building & Running

### Requirements

- Xcode 12.5 or later
- iOS 14.0+ Simulator or physical device

### Open & Run

1. Open `ExpenseTracker.xcodeproj` in Xcode.
2. Select the **ExpenseTracker** scheme.
3. Choose an iOS 14+ **Simulator** (e.g. *iPhone 12*).
4. Press **Cmd+R** (Run) to build and launch the app.

If you see build errors around Core Data, make sure the model name `ExpenseTracker` matches the `NSPersistentContainer(name:)` in `Persistence.swift`.

---

## 2. Main Features

- **Expense List**
  - List of expenses sorted by date (newest first).
  - Segmented filter: **All / This Month / Last Month / This Year**.
  - Per-filter **total amount** at the top.
  - Swipe-to-delete with Core Data persistence.

- **Add / Edit Expense**
  - Fields: title, amount, category, date, currency.
  - Attach **receipt photo** from the photo library (stored as binary `Data` in Core Data).
  - 48x48 thumbnail preview in the list.
  - Capture **location** on edit and store `latitude` / `longitude`.

- **Map View**
  - `MapViewScreen` centered on Colombo by default.
  - Shows user location when permission is granted.

- **Analytics**
  - Monthly totals grouped by **category**.
  - Simple bar chart built with `GeometryReader` + `Rectangle` bars.
  - Monthly total header.
  - **Export to PDF** via `ExportService` + `ShareSheet` (UIActivityViewController).

- **Settings**
  - Monthly budget (stored in `AppStorage`).
  - Preferred currency (LKR / USD / EUR).
  - Daily reminder notifications with configurable hour.

- **Notifications**
  - `NotificationManager` requests authorization and schedules a daily reminder.

---

## 3. Testing Photos (Receipts) in Simulator

The Add screen uses the system **Photo Library** to attach receipts. On a fresh simulator there are no photos, so you must import some first.

### Import Sample Images

1. Launch the **Simulator** (e.g. iPhone 12).
2. In the Simulator menu bar: `File` → `Import…`.
3. Choose one or more image files (PNG/JPEG) from your Mac.
4. The images will be imported into the Simulator Photos app.

### Attaching a Receipt in the App

1. Run the app in the simulator.
2. Tap the **+** (or `addButton`) to open **Add Expense**.
3. Enter a title and amount.
4. Tap **Attach Photo**.
5. Select one of the imported photos.
6. A thumbnail preview should appear in the form and later in the list row.

Receipts are stored as binary `Data` in Core Data. This means **actual image files are not written to disk** outside the app container; they are persisted inside the Core Data store. When exporting PDFs, the receipt data is decoded into `UIImage` and embedded as small thumbnails.

---

## 4. Testing Map & Location in Simulator

The map screen uses `MapKit` and `CoreLocation` and can be tested with Simulator’s location features.

### Open the Map Screen

1. Run the app.
2. On the **Expenses** screen, tap the **Map** button (`mapButton`, icon: `map.circle`).
3. You should see a map centered roughly on **Colombo** (6.9271, 79.8612).

### Simulating Location

In the iOS Simulator menu bar:

1. Choose `Features` → `Location`.
2. Pick one of:
   - `Apple` / `Freeway Drive` / etc., or
   - **Custom Location…** and enter:
     - Latitude: `6.9271`
     - Longitude: `79.8612`
3. The blue user-location dot will jump to the mocked coordinate, and the map region will recenter.

Location is only used inside the app’s Core Data store (for expenses) and not sent externally.

---

## 5. External Storage Notes (Receipts)

- Receipt images are stored as **binary blobs (`Data`) within Core Data**.
- No external storage (e.g. iCloud Drive, external servers) is used.
- Deleting an expense will remove its receipt data from the Core Data store.
- Exported PDFs embed downscaled thumbnails directly from `receiptData` at export time.

If you need true external storage (e.g. local files, iCloud, or a backend), you can:

- Add a local documents directory path and write images as separate files, storing only references in Core Data, or
- Integrate a remote storage API and store URLs/tokens alongside expenses.

---

## 6. Running Tests

### Unit Tests

- Open Xcode.
- Select **Product → Test** (or press **Cmd+U**).
- This runs `ExpenseModelTests` which verifies Core Data insertion/fetch including `receiptData`.

### UI Tests

- Ensure the Simulator Photos app has at least one image (see Photos testing section).
- Run the **ExpenseTrackerUITests** target:
  - `Product → Test` or run the `ExpenseAppUITests` class.
- The UI test will:
  - Add an expense, attach a photo, verify the list row.
  - Open Analytics and tap Export, verifying the share sheet appears.

Make sure notifications and location prompts are handled by the simulator the first time you run the UI tests.
