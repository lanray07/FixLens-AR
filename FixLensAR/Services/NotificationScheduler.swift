import Foundation
import UserNotifications

final class NotificationScheduler {
    func requestAuthorization() async {
        do {
            _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            // Notification permission failure should not block the maintenance app.
        }
    }

    func scheduleReminder(for task: MaintenanceTask) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [task.id.uuidString])
        guard !task.completed, task.dueDate > Date.now, UserDefaults.standard.bool(forKey: "maintenanceNotificationsEnabled") else { return }
        let content = UNMutableNotificationContent()
        content.title = tr("Maintenance due")
        content.body = task.title
        content.sound = .default

        let triggerDate = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: task.dueDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDate, repeats: false)
        let request = UNNotificationRequest(identifier: task.id.uuidString, content: content, trigger: trigger)

        try? await UNUserNotificationCenter.current().add(request)
    }
}
