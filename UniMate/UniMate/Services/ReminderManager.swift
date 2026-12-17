import Foundation
import UserNotifications

/// Deadline сануулга (локал мэдэгдэл).
enum ReminderManager {
    static let options: [(minutes: Int, label: String)] = [
        (-1, "Сануулахгүй"), (0, "Deadline болоход"), (15, "15 минутын өмнө"),
        (60, "1 цагийн өмнө"), (180, "3 цагийн өмнө"), (1440, "1 хоногийн өмнө"), (2880, "2 хоногийн өмнө")
    ]

    @discardableResult
    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func schedule(for assignment: Assignment) {
        cancel(for: assignment)
        guard assignment.reminderMinutesBefore >= 0, !assignment.isDone else { return }
        let fireDate = assignment.dueDate.addingTimeInterval(-Double(assignment.reminderMinutesBefore) * 60)
        guard fireDate > .now else { return }

        let content = UNMutableNotificationContent()
        content.title = "⏰ \(assignment.title)"
        let course = assignment.courseName.isEmpty ? "" : "\(assignment.courseName) · "
        content.body = "\(course)Deadline: \(TimeUtil.shortDateTime(assignment.dueDate))"
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: assignment.uid, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    static func cancel(for assignment: Assignment) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [assignment.uid])
    }
}
