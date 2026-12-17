import Foundation
import SwiftData

/// Долоо хоногийн нэг хичээлийн цаг (жишээ нь: Даваа 08:00–09:30 Математик).
@Model
final class Course {
    var uid: String = UUID().uuidString
    var name: String = ""
    var code: String = ""
    var teacher: String = ""
    var room: String = ""
    var kind: String = "Лекц"
    var weekday: Int = 2
    var startMinutes: Int = 480
    var endMinutes: Int = 570
    var colorHex: String = "#5A63F4"
    var updatedAt: Date = Date.now

    @Relationship(deleteRule: .cascade, inverse: \AttendanceRecord.course)
    var attendance: [AttendanceRecord] = []

    init(name: String, code: String = "", teacher: String = "", room: String = "", kind: String = "Лекц",
         weekday: Int, startMinutes: Int, endMinutes: Int, colorHex: String) {
        self.name = name
        self.code = code
        self.teacher = teacher
        self.room = room
        self.kind = kind
        self.weekday = weekday
        self.startMinutes = startMinutes
        self.endMinutes = endMinutes
        self.colorHex = colorHex
    }

    var timeRange: String { "\(TimeUtil.text(startMinutes)) – \(TimeUtil.text(endMinutes))" }

    func record(on date: Date) -> AttendanceRecord? {
        attendance.first { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }
}

enum AttendanceStatus: String, CaseIterable, Identifiable {
    case present, late, absent, excused
    var id: String { rawValue }

    var title: String {
        switch self {
        case .present: return "Ирсэн"
        case .late: return "Хоцорсон"
        case .absent: return "Тасалсан"
        case .excused: return "Чөлөөтэй"
        }
    }

    var icon: String {
        switch self {
        case .present: return "checkmark.circle.fill"
        case .late: return "clock.fill"
        case .absent: return "xmark.circle.fill"
        case .excused: return "doc.text.fill"
        }
    }
}

@Model
final class AttendanceRecord {
    var uid: String = UUID().uuidString
    var date: Date = Date.now
    var statusRaw: String = AttendanceStatus.present.rawValue
    var course: Course?

    init(date: Date, status: AttendanceStatus, course: Course) {
        self.date = Calendar.current.startOfDay(for: date)
        self.statusRaw = status.rawValue
        self.course = course
    }

    var status: AttendanceStatus {
        get { AttendanceStatus(rawValue: statusRaw) ?? .present }
        set { statusRaw = newValue.rawValue }
    }
}

enum AttendanceMath {
    /// Ирцийн хувь: (ирсэн + хоцорсон) / (нийт − чөлөөтэй)
    static func rate(_ records: [AttendanceRecord]) -> Double? {
        let counted = records.filter { $0.status != .excused }
        guard !counted.isEmpty else { return nil }
        let attended = counted.filter { $0.status == .present || $0.status == .late }.count
        return Double(attended) / Double(counted.count)
    }
}

@Model
final class Assignment {
    var uid: String = UUID().uuidString
    var title: String = ""
    var details: String = ""
    var courseName: String = ""
    var dueDate: Date = Date.now
    var isDone: Bool = false
    /// -1 = сануулахгүй, бусад нь deadline-аас хэдэн минутын өмнө сануулах
    var reminderMinutesBefore: Int = 60
    var updatedAt: Date = Date.now

    init(title: String, details: String = "", courseName: String = "", dueDate: Date, reminderMinutesBefore: Int = 60) {
        self.title = title
        self.details = details
        self.courseName = courseName
        self.dueDate = dueDate
        self.reminderMinutesBefore = reminderMinutesBefore
    }
}

@Model
final class GradeEntry {
    var uid: String = UUID().uuidString
    var courseName: String = ""
    var credits: Int = 3
    var score: Double = 90
    var semester: String = ""
    var updatedAt: Date = Date.now

    init(courseName: String, credits: Int, score: Double, semester: String) {
        self.courseName = courseName
        self.credits = credits
        self.score = score
        self.semester = semester
    }

    var grade: (letter: String, point: Double) { GradeScale.grade(for: score) }
}

/// Монголын их сургуулиудын түгээмэл 100 онооны → 4.0 үнэлгээний шатлал.
/// Сургууль бүр бага зэрэг ялгаатай байж болох тул шаардлагатай бол энд засна.
enum GradeScale {
    static let table: [(min: Double, letter: String, point: Double)] = [
        (96, "A", 4.0), (91, "A-", 3.7), (88, "B+", 3.3), (84, "B", 3.0),
        (81, "B-", 2.7), (78, "C+", 2.3), (74, "C", 2.0), (71, "C-", 1.7),
        (68, "D+", 1.3), (64, "D", 1.0), (60, "D-", 0.7), (0, "F", 0.0)
    ]

    static func grade(for score: Double) -> (letter: String, point: Double) {
        let row = table.first { score >= $0.min } ?? (0, "F", 0)
        return (row.letter, row.point)
    }

    static func gpa(_ entries: [GradeEntry]) -> Double? {
        let credits = entries.reduce(0) { $0 + $1.credits }
        guard credits > 0 else { return nil }
        let points = entries.reduce(0.0) { $0 + $1.grade.point * Double($1.credits) }
        return points / Double(credits)
    }
}

@Model
final class Note {
    var uid: String = UUID().uuidString
    var title: String = ""
    var body: String = ""
    var courseName: String = ""
    var isPinned: Bool = false
    var updatedAt: Date = Date.now

    init(title: String = "", body: String = "", courseName: String = "") {
        self.title = title
        self.body = body
        self.courseName = courseName
    }
}
