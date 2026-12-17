import SwiftUI
import SwiftData

struct GPAView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \GradeEntry.courseName) private var grades: [GradeEntry]
    @State private var showingAdd = false
    @State private var editing: GradeEntry?

    private var semesters: [String] {
        Array(Set(grades.map(\.semester))).sorted(by: >)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SubScreenHeader(title: "GPA\nтооцоолуур", trailingIcon: "plus") { showingAdd = true }

                HStack(spacing: 12) {
                    StatTile(icon: "graduationcap", label: "Нийт GPA",
                             value: GradeScale.gpa(grades).map { String(format: "%.2f", $0) } ?? "–", color: Theme.lavender)
                    StatTile(icon: "books.vertical", label: "Нийт кредит",
                             value: "\(grades.reduce(0) { $0 + $1.credits })", color: Theme.butter)
                }

                if grades.isEmpty {
                    PastelCard {
                        VStack(spacing: 12) {
                            EmptyHint(text: "Хичээлийн оноо, кредитээ нэмээд GPA-гаа тооцоол")
                            Button("Дүн нэмэх") { showingAdd = true }.buttonStyle(PillButtonStyle())
                        }
                    }
                }

                ForEach(semesters, id: \.self) { sem in
                    let list = grades.filter { $0.semester == sem }
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: sem.isEmpty ? "Улирал тодорхойгүй" : sem,
                                      action: GradeScale.gpa(list).map { String(format: "GPA %.2f", $0) })
                        PastelCard(padding: 6) {
                            VStack(spacing: 0) {
                                ForEach(list) { g in
                                    Button { editing = g } label: { gradeRow(g) }
                                        .buttonStyle(.plain)
                                        .contextMenu {
                                            Button("Устгах", systemImage: "trash", role: .destructive) {
                                                CloudSync.delete("grades", uid: g.uid)
                                                context.delete(g)
                                            }
                                        }
                                }
                            }
                        }
                    }
                }

                PastelCard(color: Theme.mint) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Үнэлгээний шатлал").font(.system(size: 15, weight: .semibold, design: .rounded))
                        Text(GradeScale.table.map { "\($0.letter) ≥\(Int($0.min)) = \(String(format: "%.1f", $0.point))" }
                                .joined(separator: " · "))
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(Theme.ink.opacity(0.65))
                    }
                    .foregroundStyle(Theme.ink)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingAdd) { GradeEditor(entry: nil, defaultSemester: semesters.first ?? "") }
        .sheet(item: $editing) { GradeEditor(entry: $0, defaultSemester: $0.semester) }
    }

    private func gradeRow(_ g: GradeEntry) -> some View {
        HStack(spacing: 12) {
            Text(g.grade.letter)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .frame(width: 44, height: 44)
                .background(g.grade.point >= 3 ? Theme.mint : (g.grade.point >= 2 ? Theme.butter : Theme.pink), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(g.courseName).font(.system(size: 15, weight: .semibold, design: .rounded))
                Text("\(g.credits) кредит · \(Int(g.score)) оноо")
                    .font(.system(size: 12, design: .rounded)).foregroundStyle(Theme.muted)
            }
            Spacer()
            Text(String(format: "%.1f", g.grade.point)).font(.system(size: 15, weight: .semibold, design: .rounded))
        }
        .padding(10)
        .foregroundStyle(Theme.ink)
        .contentShape(Rectangle())
    }
}

struct GradeEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let entry: GradeEntry?

    @State private var courseName: String
    @State private var credits: Int
    @State private var score: Double
    @State private var semester: String

    init(entry: GradeEntry?, defaultSemester: String) {
        self.entry = entry
        _courseName = State(initialValue: entry?.courseName ?? "")
        _credits = State(initialValue: entry?.credits ?? 3)
        _score = State(initialValue: entry?.score ?? 90)
        _semester = State(initialValue: entry?.semester ?? (defaultSemester.isEmpty ? "2026 Намар" : defaultSemester))
    }

    var body: some View {
        let g = GradeScale.grade(for: score)
        NavigationStack {
            Form {
                Section("Хичээл") {
                    TextField("Хичээлийн нэр", text: $courseName)
                    TextField("Улирал (ж: 2026 Намар)", text: $semester)
                    Stepper("Кредит: \(credits)", value: $credits, in: 1...10)
                }
                Section("Оноо") {
                    HStack {
                        Text("\(Int(score)) оноо").font(.system(.title3, design: .rounded).bold())
                        Spacer()
                        Text("\(g.letter) · \(String(format: "%.1f", g.point))")
                            .font(.system(.headline, design: .rounded))
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Theme.lavender, in: Capsule())
                    }
                    Slider(value: $score, in: 0...100, step: 1)
                }
            }
            .uniScreen()
            .navigationTitle(entry == nil ? "Дүн нэмэх" : "Дүн засах")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Болих") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Хадгалах", action: save)
                        .disabled(courseName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let target: GradeEntry
        if let entry {
            target = entry
        } else {
            target = GradeEntry(courseName: courseName, credits: credits, score: score, semester: semester)
            context.insert(target)
            AnalyticsService.log("grade_added")
        }
        target.courseName = courseName.trimmingCharacters(in: .whitespaces)
        target.credits = credits
        target.score = score
        target.semester = semester.trimmingCharacters(in: .whitespaces)
        target.updatedAt = .now
        CloudSync.save(target)
        dismiss()
    }
}
