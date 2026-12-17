import SwiftUI
import SwiftData

/// "Lesson Schedule" маягийн календарьтай хуваарь.
struct ScheduleView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Course.startMinutes) private var courses: [Course]
    @Query(sort: \Assignment.dueDate) private var assignments: [Assignment]

    @State private var month = Date.now
    @State private var selected = Date.now
    @State private var showingAdd = false
    @State private var editing: Course?

    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2      // Даваа гарагаас эхэлнэ
        c.locale = .mn
        return c
    }

    private var selectedWeekday: Int { calendar.component(.weekday, from: selected) }
    private var dayClasses: [Course] { courses.filter { $0.weekday == selectedWeekday } }
    private var dayDeadlines: [Assignment] { assignments.filter { calendar.isDate($0.dueDate, inSameDayAs: selected) } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top) {
                        BigTitle(text: "Хичээлийн\nхуваарь")
                        Button { showingAdd = true } label: { CircleIcon(systemName: "plus", filled: true) }
                            .buttonStyle(.plain)
                    }
                    calendarCard
                    daySection
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingAdd) { CourseEditor(course: nil, defaultWeekday: selectedWeekday) }
            .sheet(item: $editing) { CourseEditor(course: $0, defaultWeekday: $0.weekday) }
        }
    }

    // MARK: Calendar

    private var gridDays: [Date] {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return [] }
        let first = interval.start
        let leading = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        let daysInMonth = calendar.range(of: .day, in: .month, for: month)?.count ?? 30
        let total = Int(ceil(Double(leading + daysInMonth) / 7.0)) * 7
        let start = calendar.date(byAdding: .day, value: -leading, to: first) ?? first
        return (0..<total).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private var calendarCard: some View {
        PastelCard(padding: 14) {
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "calendar")
                        .frame(width: 36, height: 36)
                        .background(Theme.background, in: Circle())
                    Text(month.formatted(.dateTime.year().month(.wide).locale(.mn)))
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                    Spacer()
                    Button { shiftMonth(-1) } label: { Image(systemName: "chevron.left") }
                    Button { shiftMonth(1) } label: { Image(systemName: "chevron.right") }
                        .padding(.leading, 12)
                }
                .foregroundStyle(Theme.ink)

                let cols = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
                LazyVGrid(columns: cols, spacing: 8) {
                    ForEach(Weekday.ordered, id: \.self) { wd in
                        Text(Weekday.short(wd))
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(Theme.muted)
                    }
                    ForEach(gridDays, id: \.self) { day in
                        dayCell(day)
                    }
                }
            }
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let inMonth = calendar.isDate(day, equalTo: month, toGranularity: .month)
        let isSelected = calendar.isDate(day, inSameDayAs: selected)
        let isToday = calendar.isDateInToday(day)
        let hasDeadline = assignments.contains { !$0.isDone && calendar.isDate($0.dueDate, inSameDayAs: day) }
        let hasClass = courses.contains { $0.weekday == calendar.component(.weekday, from: day) }

        return Button {
            withAnimation(.snappy) { selected = day }
        } label: {
            ZStack {
                if !inMonth {
                    HatchPattern().clipShape(Circle())
                } else if isSelected {
                    Circle().fill(Theme.ink)
                } else if hasDeadline {
                    Circle().fill(Theme.pink)
                } else if hasClass {
                    Circle().fill(Theme.mint)
                } else {
                    Circle().stroke(Color.black.opacity(0.08))
                }
                if inMonth {
                    Text("\(calendar.component(.day, from: day))")
                        .font(.system(size: 13, weight: isToday ? .bold : .regular, design: .rounded))
                        .foregroundStyle(isSelected ? .white : Theme.ink)
                }
            }
            .frame(height: 38)
            .overlay {
                if isToday && !isSelected { Circle().stroke(Theme.ink, lineWidth: 1.5) }
            }
        }
        .buttonStyle(.plain)
        .disabled(!inMonth)
    }

    private func shiftMonth(_ value: Int) {
        if let m = calendar.date(byAdding: .month, value: value, to: month) {
            withAnimation(.snappy) { month = m }
        }
    }

    // MARK: Selected day

    private var daySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: TimeUtil.shortDate(selected))
            if dayClasses.isEmpty && dayDeadlines.isEmpty {
                PastelCard { EmptyHint(text: "Энэ өдөр хичээл, deadline алга. + дарж нэмээрэй.") }
            }
            if !dayClasses.isEmpty {
                PastelCard(color: Theme.mint, padding: 8) {
                    VStack(spacing: 0) {
                        ForEach(Array(dayClasses.enumerated()), id: \.element.id) { i, course in
                            if i > 0 { Divider().padding(.horizontal, 12) }
                            Button { editing = course } label: { lessonRow(course) }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("Засах", systemImage: "pencil") { editing = course }
                                    Button("Устгах", systemImage: "trash", role: .destructive) { delete(course) }
                                }
                        }
                    }
                }
            }
            if !dayDeadlines.isEmpty {
                PastelCard(color: Theme.pink, padding: 6) {
                    VStack(spacing: 0) {
                        ForEach(dayDeadlines) { DeadlineRow(assignment: $0) }
                    }
                }
            }
        }
        .padding(.bottom, 12)
    }

    private func lessonRow(_ c: Course) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "book.fill")
                .frame(width: 42, height: 42)
                .background(.white, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(c.name).font(.system(size: 15, weight: .semibold, design: .rounded))
                Text([c.timeRange, c.kind, c.room].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.6))
            }
            Spacer()
            Circle().fill(Color(hex: c.colorHex)).frame(width: 14, height: 14)
                .overlay(Circle().stroke(.white, lineWidth: 2))
        }
        .padding(10)
        .foregroundStyle(Theme.ink)
        .contentShape(Rectangle())
    }

    private func delete(_ c: Course) {
        CloudSync.delete("courses", uid: c.uid)
        context.delete(c)
    }
}

struct CourseEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let course: Course?

    @State private var name: String
    @State private var code: String
    @State private var teacher: String
    @State private var room: String
    @State private var kind: String
    @State private var weekday: Int
    @State private var start: Date
    @State private var end: Date
    @State private var colorHex: String

    private let kinds = ["Лекц", "Семинар", "Лаб"]

    init(course: Course?, defaultWeekday: Int) {
        self.course = course
        _name = State(initialValue: course?.name ?? "")
        _code = State(initialValue: course?.code ?? "")
        _teacher = State(initialValue: course?.teacher ?? "")
        _room = State(initialValue: course?.room ?? "")
        _kind = State(initialValue: course?.kind ?? "Лекц")
        _weekday = State(initialValue: course?.weekday ?? defaultWeekday)
        _start = State(initialValue: TimeUtil.date(fromMinutes: course?.startMinutes ?? 8 * 60))
        _end = State(initialValue: TimeUtil.date(fromMinutes: course?.endMinutes ?? 9 * 60 + 30))
        _colorHex = State(initialValue: course?.colorHex ?? Palette.courseColors.randomElement()!)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Хичээл") {
                    TextField("Нэр (ж: Математик I)", text: $name)
                    TextField("Код (ж: MATH101)", text: $code)
                    TextField("Багш", text: $teacher)
                    TextField("Анги / Танхим", text: $room)
                    Picker("Төрөл", selection: $kind) {
                        ForEach(kinds, id: \.self) { Text($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Цаг") {
                    Picker("Гараг", selection: $weekday) {
                        ForEach(Weekday.ordered, id: \.self) { Text(Weekday.name($0)).tag($0) }
                    }
                    DatePicker("Эхлэх", selection: $start, displayedComponents: .hourAndMinute)
                    DatePicker("Дуусах", selection: $end, displayedComponents: .hourAndMinute)
                }
                Section("Өнгө") {
                    HStack {
                        ForEach(Palette.courseColors, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 32, height: 32)
                                .overlay(Circle().stroke(Theme.ink, lineWidth: colorHex == hex ? 2.5 : 0))
                                .onTapGesture { colorHex = hex }
                        }
                    }
                }
            }
            .uniScreen()
            .navigationTitle(course == nil ? "Хичээл нэмэх" : "Хичээл засах")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Болих") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Хадгалах", action: save)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let s = TimeUtil.minutes(from: start)
        let e = max(TimeUtil.minutes(from: end), s + 10)
        let target: Course
        if let course {
            target = course
        } else {
            target = Course(name: name, weekday: weekday, startMinutes: s, endMinutes: e, colorHex: colorHex)
            context.insert(target)
            AnalyticsService.log("course_added", ["kind": kind])
        }
        target.name = name.trimmingCharacters(in: .whitespaces)
        target.code = code
        target.teacher = teacher
        target.room = room
        target.kind = kind
        target.weekday = weekday
        target.startMinutes = s
        target.endMinutes = e
        target.colorHex = colorHex
        target.updatedAt = .now
        CloudSync.save(target)
        dismiss()
    }
}
