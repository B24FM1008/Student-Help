import Foundation
import SwiftData

enum SampleData {
    @MainActor
    static func insert(into context: ModelContext) {
        let c = Palette.courseColors
        let courses = [
            Course(name: "Математик I", code: "MATH101", teacher: "Б. Болд", room: "1-201", kind: "Лекц", weekday: 2, startMinutes: 480, endMinutes: 570, colorHex: c[0]),
            Course(name: "Програмчлал", code: "CS102", teacher: "Д. Сараа", room: "Лаб 3", kind: "Лаб", weekday: 2, startMinutes: 600, endMinutes: 690, colorHex: c[1]),
            Course(name: "Англи хэл", code: "ENG201", teacher: "Ж. Анар", room: "2-305", kind: "Семинар", weekday: 3, startMinutes: 560, endMinutes: 650, colorHex: c[2]),
            Course(name: "Физик", code: "PHYS101", teacher: "Г. Төмөр", room: "3-110", kind: "Лекц", weekday: 4, startMinutes: 480, endMinutes: 570, colorHex: c[3]),
            Course(name: "Програмчлал", code: "CS102", teacher: "Д. Сараа", room: "1-105", kind: "Лекц", weekday: 5, startMinutes: 720, endMinutes: 810, colorHex: c[1]),
            Course(name: "Монголын түүх", code: "HIST100", teacher: "Н. Ганаа", room: "4-210", kind: "Лекц", weekday: 6, startMinutes: 640, endMinutes: 730, colorHex: c[4]),
            Course(name: "Англи хэл", code: "ENG201", teacher: "Ж. Анар", room: "2-305", kind: "Семинар", weekday: Weekday.today, startMinutes: 900, endMinutes: 990, colorHex: c[2])
        ]
        courses.forEach { context.insert($0) }

        let day: (Int) -> Date = { Calendar.current.date(byAdding: .day, value: $0, to: .now) ?? .now }
        let assignments = [
            Assignment(title: "Лаб №3 тайлан", courseName: "Програмчлал", dueDate: day(1)),
            Assignment(title: "Essay: My University", courseName: "Англи хэл", dueDate: day(3)),
            Assignment(title: "Бие даалт 2", courseName: "Математик I", dueDate: day(6)),
            Assignment(title: "Реферат", courseName: "Монголын түүх", dueDate: day(12))
        ]
        assignments.forEach {
            context.insert($0)
            ReminderManager.schedule(for: $0)
        }

        let statuses: [AttendanceStatus] = [.present, .present, .late, .present, .absent, .present, .excused, .present]
        for (i, course) in courses.prefix(4).enumerated() {
            for w in 1...4 {
                let r = AttendanceRecord(date: day(-7 * w), status: statuses[(i + w) % statuses.count], course: course)
                context.insert(r)
            }
        }

        [
            GradeEntry(courseName: "Математик I", credits: 3, score: 92, semester: "2026 Хавар"),
            GradeEntry(courseName: "Англи хэл", credits: 2, score: 88, semester: "2026 Хавар"),
            GradeEntry(courseName: "Физик", credits: 3, score: 79, semester: "2026 Хавар"),
            GradeEntry(courseName: "Програмчлалын үндэс", credits: 3, score: 97, semester: "2025 Намар")
        ].forEach { context.insert($0) }

        [
            Note(title: "Интеграл томьёо", body: "∫xⁿ dx = xⁿ⁺¹/(n+1) + C\n∫eˣ dx = eˣ + C", courseName: "Математик I"),
            Note(title: "Swift тэмдэглэл", body: "struct vs class, optional, closure-уудыг давтах", courseName: "Програмчлал")
        ].forEach { context.insert($0) }

        try? context.save()
        CloudSync.uploadAll(context: context)
        AnalyticsService.log("sample_data_added")
    }
}
