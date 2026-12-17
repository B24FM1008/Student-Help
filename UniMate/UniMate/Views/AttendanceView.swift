import SwiftUI
import SwiftData

struct AttendanceView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Course.startMinutes) private var courses: [Course]
    @Query private var records: [AttendanceRecord]
    @State private var date = Date.now

    private var weekDays: [Date] {
        var cal = Calendar.current
        cal.firstWeekday = 2
        let start = cal.dateInterval(of: .weekOfYear, for: date)?.start ?? date
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    private var dayClasses: [Course] {
        let wd = Calendar.current.component(.weekday, from: date)
        return courses.filter { $0.weekday == wd }
    }

    private var byCourseName: [String: [AttendanceRecord]] {
        Dictionary(grouping: records.filter { $0.course != nil }) { $0.course!.name }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    BigTitle(text: "Ирц\nбүртгэл")
                    weekStrip
                    markSection
                    summarySection
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var weekStrip: some View {
        HStack(spacing: 6) {
            Button { shift(-7) } label: { Image(systemName: "chevron.left") }
            ForEach(weekDays, id: \.self) { d in
                let selected = Calendar.current.isDate(d, inSameDayAs: date)
                Button { withAnimation(.snappy) { date = d } } label: {
                    VStack(spacing: 4) {
                        Text(Weekday.short(Calendar.current.component(.weekday, from: d)))
                            .font(.system(size: 11, design: .rounded))
                        Text("\(Calendar.current.component(.day, from: d))")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(selected ? .white : Theme.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(selected ? Theme.ink : Theme.card, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            Button { shift(7) } label: { Image(systemName: "chevron.right") }
        }
        .foregroundStyle(Theme.ink)
    }

    private var markSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: TimeUtil.shortDate(date))
            if dayClasses.isEmpty {
                PastelCard { EmptyHint(text: "Энэ өдөр хичээлгүй") }
            }
            ForEach(dayClasses) { course in
                PastelCard(color: Color(hex: course.colorHex), padding: 14) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(course.name).font(.system(size: 16, weight: .semibold, design: .rounded))
                                Text("\(course.timeRange) · \(course.kind)")
                                    .font(.system(size: 12, design: .rounded))
                                    .foregroundStyle(Theme.ink.opacity(0.6))
                            }
                            Spacer()
                            if let r = AttendanceMath.rate(course.attendance) {
                                Text("\(Int(r * 100))%")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 10).padding(.vertical, 5)
                                    .background(.white, in: Capsule())
                            }
                        }
                        HStack(spacing: 6) {
                            ForEach(AttendanceStatus.allCases) { status in
                                let isOn = course.record(on: date)?.status == status
                                Button { mark(course, status) } label: {
                                    VStack(spacing: 4) {
                                        Image(systemName: status.icon).font(.system(size: 15))
                                        Text(status.title).font(.system(size: 10, weight: .medium, design: .rounded))
                                    }
                                    .foregroundStyle(isOn ? .white : Theme.ink)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(isOn ? Theme.ink : .white.opacity(0.85),
                                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .foregroundStyle(Theme.ink)
                }
            }
        }
    }

    private var summarySection: some View {
        let names = byCourseName.keys.sorted()
        let colors = [Theme.butter, Theme.accent.opacity(0.55), Theme.mint, Theme.pink]
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "📊 Хичээл тус бүрийн ирц")
            if names.isEmpty {
                PastelCard { EmptyHint(text: "Бүртгэл хийгдээгүй байна") }
            } else {
                PastelCard(color: Theme.lavender) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(Array(names.enumerated()), id: \.element) { i, name in
                                let list = byCourseName[name] ?? []
                                let rate = AttendanceMath.rate(list) ?? 0
                                ProgressColumn(value: rate, label: name, caption: "\(Int(rate * 100))%",
                                               color: colors[i % colors.count])
                                    .frame(width: 84)
                            }
                        }
                    }
                    .frame(height: 230)
                }
                PastelCard(padding: 6) {
                    VStack(spacing: 0) {
                        ForEach(names, id: \.self) { name in
                            let list = byCourseName[name] ?? []
                            HStack {
                                Text(name).font(.system(size: 14, weight: .semibold, design: .rounded))
                                Spacer()
                                ForEach(AttendanceStatus.allCases) { s in
                                    Label("\(list.filter { $0.status == s }.count)", systemImage: s.icon)
                                        .font(.system(size: 11, design: .rounded))
                                        .foregroundStyle(Theme.muted)
                                }
                            }
                            .padding(12)
                        }
                    }
                }
            }
        }
    }

    private func shift(_ days: Int) {
        if let d = Calendar.current.date(byAdding: .day, value: days, to: date) {
            withAnimation(.snappy) { date = d }
        }
    }

    private func mark(_ course: Course, _ status: AttendanceStatus) {
        if let existing = course.record(on: date) {
            if existing.status == status {
                CloudSync.delete("attendance", uid: existing.uid)
                context.delete(existing)          // дахин дарвал цуцлах
            } else {
                existing.status = status
                CloudSync.save(existing)
            }
        } else {
            let r = AttendanceRecord(date: date, status: status, course: course)
            context.insert(r)
            CloudSync.save(r)
            AnalyticsService.log("attendance_marked", ["status": status.rawValue])
        }
    }
}
