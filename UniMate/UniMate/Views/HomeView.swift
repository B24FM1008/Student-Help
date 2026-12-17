import SwiftUI
import SwiftData

struct HomeView: View {
    @Binding var tab: AppTab
    @EnvironmentObject private var auth: AuthService
    @Query(sort: \Course.startMinutes) private var courses: [Course]
    @Query(filter: #Predicate<Assignment> { $0.isDone == false }, sort: \Assignment.dueDate) private var pending: [Assignment]
    @Query private var records: [AttendanceRecord]
    @State private var weather: Weather?

    private var todaysClasses: [Course] { courses.filter { $0.weekday == Weekday.today } }

    private var upcoming: [Assignment] {
        let limit = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
        return pending.filter { $0.dueDate <= limit }
    }

    private var finishedToday: Double {
        guard !todaysClasses.isEmpty else { return 0 }
        let done = todaysClasses.filter { $0.endMinutes <= TimeUtil.nowMinutes }.count
        return Double(done) / Double(todaysClasses.count)
    }

    private var attendanceText: String {
        guard let r = AttendanceMath.rate(records) else { return "–" }
        return "\(Int((r * 100).rounded()))%"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    BigTitle(text: "Өнөөдрийн\nахиц 📚")
                    if let weather { weatherCard(weather) }
                    stats
                    todaySection
                    deadlineSection
                    attendanceSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .task {
                weather = try? await WeatherAPI.current()
            }
        }
    }

    // MARK: Header — "Hello Alex" + progress + хонх

    private var header: some View {
        HStack(spacing: 12) {
            NavigationLink { ProfileView() } label: {
                Text(String(auth.displayName.prefix(1)).uppercased())
                    .font(Theme.title(20))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 50, height: 50)
                    .background(Theme.lavender, in: Circle())
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 6) {
                Text("Сайн уу, \(auth.displayName)")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                HStack(spacing: 6) {
                    Image(systemName: "book.closed.fill").font(.caption).foregroundStyle(Theme.accent)
                    ProgressView(value: finishedToday)
                        .tint(Theme.accent)
                        .frame(width: 120)
                }
            }
            Spacer()
            Button { tab = .tasks } label: {
                CircleIcon(systemName: "bell")
                    .overlay(alignment: .topTrailing) {
                        if !upcoming.isEmpty {
                            Circle().fill(.red).frame(width: 10, height: 10).offset(x: -8, y: 8)
                        }
                    }
            }
            .buttonStyle(.plain)
        }
    }

    private func weatherCard(_ w: Weather) -> some View {
        PastelCard(color: Theme.sky, padding: 16) {
            HStack(spacing: 14) {
                Image(systemName: w.symbol)
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: 26))
                    .frame(width: 52, height: 52)
                    .background(.white, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Улаанбаатар · \(w.description)").font(.system(size: 13, design: .rounded)).foregroundStyle(Theme.muted)
                    Text(w.tip).font(.system(size: 15, weight: .semibold, design: .rounded))
                }
                Spacer()
                Text("\(Int(w.temperature.rounded()))°").font(Theme.title(28))
            }
            .foregroundStyle(Theme.ink)
        }
    }

    // MARK: Stat tiles

    private var stats: some View {
        let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return LazyVGrid(columns: cols, spacing: 12) {
            Button { tab = .schedule } label: {
                StatTile(icon: "calendar", label: "Өнөөдрийн хичээл", value: "\(todaysClasses.count)", color: Theme.mint)
            }
            Button { tab = .tasks } label: {
                StatTile(icon: "doc.text", label: "Даалгавар", value: "\(pending.count)", color: Theme.butter)
            }
            Button { tab = .tasks } label: {
                StatTile(icon: "alarm", label: "7 хоногт deadline", value: "\(upcoming.count)", color: Theme.pink)
            }
            Button { tab = .attendance } label: {
                StatTile(icon: "chart.bar.fill", label: "Ирц", value: attendanceText, color: Theme.lavender)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: 📅 Today's classes

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "📅 Өнөөдрийн хичээл", action: "Бүгд") { tab = .schedule }
            if todaysClasses.isEmpty {
                PastelCard { EmptyHint(text: "Өнөөдөр хичээлгүй 🎉") }
            } else {
                ForEach(todaysClasses) { course in
                    ClassCard(course: course)
                }
            }
        }
    }

    // MARK: ⏰ Upcoming deadlines

    private var deadlineSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "⏰ Ойрын deadline", action: "Бүгд") { tab = .tasks }
            if upcoming.isEmpty {
                PastelCard { EmptyHint(text: "Ойрын 7 хоногт deadline алга") }
            } else {
                PastelCard(padding: 6) {
                    VStack(spacing: 0) {
                        ForEach(Array(upcoming.prefix(5).enumerated()), id: \.element.id) { index, a in
                            if index > 0 { Divider().padding(.leading, 62) }
                            DeadlineRow(assignment: a)
                        }
                    }
                }
            }
        }
    }

    // MARK: 📊 Attendance

    private var attendanceSection: some View {
        let byCourse = Dictionary(grouping: records.filter { $0.course != nil }) { $0.course!.name }
        let top = byCourse.keys.sorted().prefix(3)
        let colors = [Theme.butter, Theme.accent.opacity(0.55), Theme.mint]
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "📊 Ирц", action: "Бүртгэх") { tab = .attendance }
            if top.isEmpty {
                PastelCard { EmptyHint(text: "Ирц бүртгэгдээгүй байна") }
            } else {
                PastelCard(color: Theme.lavender) {
                    HStack(spacing: 12) {
                        ForEach(Array(top.enumerated()), id: \.element) { i, name in
                            let rate = AttendanceMath.rate(byCourse[name] ?? []) ?? 0
                            ProgressColumn(value: rate, label: name, caption: "\(Int(rate * 100))%", color: colors[i % colors.count])
                        }
                    }
                    .frame(height: 220)
                }
            }
        }
        .padding(.bottom, 12)
    }
}

/// "Tech & Software / Designing Seamless..." маягийн хичээлийн карт.
struct ClassCard: View {
    let course: Course

    private var isNow: Bool {
        course.weekday == Weekday.today &&
        (course.startMinutes...course.endMinutes).contains(TimeUtil.nowMinutes)
    }

    var body: some View {
        PastelCard(color: Color(hex: course.colorHex)) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: course.kind == "Лаб" ? "flask" : (course.kind == "Семинар" ? "person.3" : "display"))
                        .font(.system(size: 17))
                        .frame(width: 44, height: 44)
                        .background(.white, in: Circle())
                    Spacer()
                    Label(course.timeRange, systemImage: "clock")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(.white, in: Capsule())
                }
                Text([course.kind, course.code].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.6))
                Text(course.name)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                HStack {
                    if !course.room.isEmpty { Label(course.room, systemImage: "mappin.and.ellipse") }
                    if !course.teacher.isEmpty { Label(course.teacher, systemImage: "person") }
                    Spacer()
                    if isNow {
                        Text("Одоо")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Theme.ink, in: Capsule())
                    } else {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(width: 40, height: 40)
                            .background(.white, in: Circle())
                    }
                }
                .font(.system(size: 13, design: .rounded))
            }
            .foregroundStyle(Theme.ink)
        }
    }
}

struct DeadlineRow: View {
    let assignment: Assignment

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "book.closed.fill")
                .font(.system(size: 15))
                .foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44)
                .background(Theme.mint, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(assignment.title).font(.system(size: 15, weight: .semibold, design: .rounded)).lineLimit(1)
                Text(assignment.courseName.isEmpty ? TimeUtil.shortDateTime(assignment.dueDate)
                     : "\(assignment.courseName) · \(TimeUtil.shortDateTime(assignment.dueDate))")
                    .font(.system(size: 12, design: .rounded)).foregroundStyle(Theme.muted).lineLimit(1)
            }
            Spacer()
            Text(TimeUtil.dueText(assignment.dueDate))
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 8).padding(.vertical, 5)
                .background(TimeUtil.dueColor(assignment.dueDate).opacity(0.25), in: Capsule())
        }
        .padding(10)
        .foregroundStyle(Theme.ink)
    }
}
