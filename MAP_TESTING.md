# Map Testing Guide

This document explains how to test the map-related functionality of **ExpenseTracker** in the iOS Simulator.

---

## 1. Open the Map Screen

1. Build and run the app in Xcode (iOS 14+ Simulator).
2. On the **Expenses** screen, tap the **Map** toolbar button:
   - System image: `map.circle`.
   - Accessibility identifier: `mapButton`.
3. The `MapViewScreen` should appear, initially centered around **Colombo**:
   - Latitude: `6.9271`
   - Longitude: `79.8612`.

---

## 2. Grant Location Permission

The first time you open the map or any feature that uses location:

1. A system alert may appear asking to allow location access.
2. Choose **Allow While Using App**.
3. If you accidentally deny, reset location permissions via:
   - `Simulator` → `Device` → `Erase All Content and Settings…`, or
   - iOS Settings app inside the simulator → **Privacy** → **Location Services** → **ExpenseTracker**.

---

## 3. Simulating Location in Simulator

Use the Simulator’s **Location** menu to simulate the user’s position.

1. In the macOS menu bar, with the Simulator active:
   - Click `Features` → `Location`.
2. You can choose one of the presets (e.g. **Apple**, **Freeway Drive**), or set a **Custom Location…**:
   - Latitude: `6.9271`
   - Longitude: `79.8612`.
3. After selecting a location:
   - The blue user-location dot should move to the new coordinate.
   - The map’s region will update accordingly.

---

## 4. Edit Expense Location Capture

`EditExpenseView` includes a **Capture Location** button that stores coordinates on a specific expense.

1. From the **Expenses** list, tap a row to open **Edit**.
2. Tap **Capture Location**.
3. If necessary, set a custom location first using the steps above.
4. The app will request one location update and save `latitude` / `longitude` to Core Data.

Internally this uses `OneShotLocationManager` + `CLLocationManager.requestLocation()`.

---

## 5. Troubleshooting

- **Map doesn’t move:**
  - Ensure you selected a location under `Features → Location`.
  - Confirm that location services are enabled in the simulated iOS Settings.

- **No blue dot (user location):**
  - Make sure you granted location permission to the app.
  - Double-check that `showsUserLocation` is enabled in the map (it is, by default, in `MapViewScreen`).

- **App never asks for permission:**
  - Reset simulator permissions: `Device → Erase All Content and Settings…` and rerun.
