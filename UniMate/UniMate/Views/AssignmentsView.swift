import SwiftUI
import SwiftData

struct AssignmentsView: View {
    enum Filter: Hashable { case todo, done, all }

    @Environment(\.modelContext) private var context
    @Query(sort: \Assignment.dueDate) private var assignments: [Assignment]
    @Query private var courses: [Course]
    @State private var filter: Filter = .todo
    @State private var showingAdd = false
    @State private var editing: Assignment?

    private var shown: [Assignment] {
        switch filter {
        case .todo: return assignments.filter { !$0.isDone }
        case .done: return assignments.filter { $0.isDone }.reversed()
        case .all: return assignments
        }
    }

    private func color(for courseName: String) -> Color {
        if let hex = courses.first(where: { $0.name == courseName })?.colorHex { return Color(hex: hex) }
        return Theme.card
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top) {
                        BigTitle(text: "Даалгавар\nба deadline")
                        Button { showingAdd = true } label: { CircleIcon(systemName: "plus", filled: true) }
                            .buttonStyle(.plain)
                    }
                    ChipPicker(options: [(Filter.todo, "Хийх (\(assignments.filter { !$0.isDone }.count))"),
                                         (.done, "Дууссан"), (.all, "Бүгд")],
                               selection: $filter)

                    if shown.isEmpty {
                        PastelCard {
                            VStack(spacing: 14) {
                                EmptyHint(text: filter == .done ? "Дууссан даалгавар алга" : "Даалгавар алга 🎉")
                                Button("Даалгавар нэмэх") { showingAdd = true }
                                    .buttonStyle(PillButtonStyle())
                            }
                        }
                    }

                    let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                    LazyVGrid(columns: cols, spacing: 12) {
                        ForEach(shown) { a in
                            AssignmentCard(assignment: a, color: color(for: a.courseName)) { toggle(a) }
                                .onTapGesture { editing = a }
                                .contextMenu {
                                    Button(a.isDone ? "Буцааж нээх" : "Дууссан болгох", systemImage: "checkmark") { toggle(a) }
                                    Button("Устгах", systemImage: "trash", role: .destructive) { delete(a) }
                                }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingAdd) { AssignmentEditor(assignment: nil) }
            .sheet(item: $editing) { AssignmentEditor(assignment: $0) }
        }
    }

    private func toggle(_ a: Assignment) {
        withAnimation(.snappy) { a.isDone.toggle() }
        a.updatedAt = .now
        ReminderManager.schedule(for: a)       // дууссан бол цуцлагдана
        CloudSync.save(a)
        if a.isDone { AnalyticsService.log("assignment_completed") }
    }

    private func delete(_ a: Assignment) {
        ReminderManager.cancel(for: a)
        CloudSync.delete("assignments", uid: a.uid)
        context.delete(a)
    }
}

/// "Culture / History / Math" маягийн pastel карт.
struct AssignmentCard: View {
    let assignment: Assignment
    let color: Color
    let onToggle: () -> Void

    var body: some View {
        PastelCard(color: color, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Button(action: onToggle) {
                        Image(systemName: assignment.isDone ? "checkmark" : "circle")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(assignment.isDone ? .white : Theme.ink)
                            .frame(width: 32, height: 32)
                            .background(assignment.isDone ? Theme.ink : .white, in: Circle())
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    if assignment.reminderMinutesBefore >= 0 && !assignment.isDone {
                        Image(systemName: "bell.fill").font(.system(size: 12))
                    }
                }
                Spacer(minLength: 18)
                HStack(alignment: .bottom) {
                    Text(assignment.title)
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .strikethrough(assignment.isDone)
                        .lineLimit(2)
                    Spacer(minLength: 0)
                    ArrowBadge(size: 30)
                }
                Text(assignment.courseName.isEmpty ? "Ерөнхий" : assignment.courseName)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.6))
                    .lineLimit(1)
                Text(assignment.isDone ? "Дууссан ✓" : TimeUtil.dueText(assignment.dueDate))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.white.opacity(0.8), in: Capsule())
            }
            .foregroundStyle(Theme.ink)
            .frame(minHeight: 170, alignment: .top)
        }
        .opacity(assignment.isDone ? 0.6 : 1)
    }
}

struct AssignmentEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Course.name) private var courses: [Course]
    let assignment: Assignment?

    @State private var title: String
    @State private var details: String
    @State private var courseName: String
    @State private var dueDate: Date
    @State private var reminder: Int

    init(assignment: Assignment?) {
        self.assignment = assignment
        _title = State(initialValue: assignment?.title ?? "")
        _details = State(initialValue: assignment?.details ?? "")
        _courseName = State(initialValue: assignment?.courseName ?? "")
        let defaultDue = Calendar.current.date(byAdding: .day, value: 3, to: .now) ?? .now
        _dueDate = State(initialValue: assignment?.dueDate ?? defaultDue)
        _reminder = State(initialValue: assignment?.reminderMinutesBefore ?? 60)
    }

    private var courseNames: [String] { Array(Set(courses.map(\.name))).sorted() }

    var body: some View {
        NavigationStack {
            Form {
                Section("Даалгавар") {
                    TextField("Гарчиг (ж: Лаб №3 тайлан)", text: $title)
                    Picker("Хичээл", selection: $courseName) {
                        Text("Ерөнхий").tag("")
                        ForEach(courseNames, id: \.self) { Text($0).tag($0) }
                    }
                    TextField("Тайлбар", text: $details, axis: .vertical)
                        .lineLimit(3...8)
                }
                Section("Deadline") {
                    DatePicker("Хугацаа", selection: $dueDate)
                    Picker("Сануулга", selection: $reminder) {
                        ForEach(ReminderManager.options, id: \.minutes) { Text($0.label).tag($0.minutes) }
                    }
                }
            }
            .uniScreen()
            .navigationTitle(assignment == nil ? "Даалгавар нэмэх" : "Даалгавар засах")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Болих") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Хадгалах", action: save)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let target: Assignment
        if let assignment {
            target = assignment
        } else {
            target = Assignment(title: title, dueDate: dueDate)
            context.insert(target)
            AnalyticsService.log("assignment_added", ["has_reminder": reminder >= 0 ? 1 : 0])
        }
        target.title = title.trimmingCharacters(in: .whitespaces)
        target.details = details
        target.courseName = courseName
        target.dueDate = dueDate
        target.reminderMinutesBefore = reminder
        target.updatedAt = .now
        ReminderManager.schedule(for: target)
        CloudSync.save(target)
        dismiss()
    }
}
