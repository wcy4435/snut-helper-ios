import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func scheduleTodoReminder(todo: TodoItem, minutesBefore: Int = 15) {
        guard let due = todo.dueDate else { return }
        let fireDate = due.addingTimeInterval(TimeInterval(-minutesBefore * 60))
        guard fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "待办提醒 · \(todo.title)"
        content.body = todo.note.isEmpty ? "即将到达设定截止时间" : todo.note
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let req = UNNotificationRequest(identifier: "todo_\(todo.id.uuidString)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req)
    }

    func cancelTodoReminder(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["todo_\(id.uuidString)"])
    }
}
