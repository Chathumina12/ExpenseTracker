import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    
    private init() {}
    
    // MARK: - Authorization
    
    static func requestAuthorization(completion: ((Bool) -> Void)? = nil) {
        let center = UNUserNotificationCenter.current()
        
        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional:
                print("[NotificationManager] Notifications already authorized.")
                completion?(true)
            case .denied:
                print("[NotificationManager] Notifications denied by user.")
                completion?(false)
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
                    if let error = error {
                        print("[NotificationManager] Authorization error: \(error)")
                    } else {
                        print("[NotificationManager] Authorization granted: \(granted)")
                    }
                    completion?(granted)
                }
            @unknown default:
                print("[NotificationManager] Unknown authorization status.")
                completion?(false)
            }
        }
    }
    
    // MARK: - Scheduling
    
    static func scheduleDailyReminder(hour: Int) {
        let center = UNUserNotificationCenter.current()
        
        // Clear previous reminders of the same type to avoid duplicates
        cancelAllReminders()
        
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        
        let content = UNMutableNotificationContent()
        content.title = "Expense Reminder"
        content.body = "Don’t forget to review and add your expenses for today."
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: "daily_expense_reminder",
            content: content,
            trigger: trigger
        )
        
        center.add(request) { error in
            if let error = error {
                print("[NotificationManager] Failed to schedule daily reminder: \(error)")
            } else {
                print("[NotificationManager] Scheduled daily reminder at hour \(hour).")
            }
        }
    }
    
    static func cancelAllReminders() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        print("[NotificationManager] All scheduled reminders cancelled.")
    }
}
