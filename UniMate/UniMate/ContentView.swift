import SwiftUI

private let ink = Color(red: 0.16, green: 0.15, blue: 0.31)
private let iris = Color(red: 0.32, green: 0.25, blue: 0.67)
private let paper = Color(red: 0.97, green: 0.97, blue: 0.99)

struct ContentView: View {
    @EnvironmentObject var planner: Planner
    @AppStorage("studentName") var name = "Оюутан"
    @State private var page = 0
    @State private var editor: Entry?
    @State private var kind = Entry.Kind.assignment
    var sorted: [Entry] { planner.entries.sorted { $0.date < $1.date } }
    var today: [Entry] { sorted.filter { $0.kind == .lesson && Calendar.current.isDateInToday($0.date) } }
    var pending: [Entry] { sorted.filter { $0.kind == .assignment && !$0.done } }

    var body: some View {
        TabView(selection: $page) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        HStack {
                            Label("UniMate", systemImage: "graduationcap.fill").font(.headline)
                            Spacer()
                            Text(Date.now, format: .dateTime.month().day()).font(.subheadline)
                        }
                        VStack(alignment: .leading, spacing: 12) {
                            Image(systemName: "sun.horizon.fill").font(.largeTitle).foregroundStyle(.yellow)
                            Text("Сайн уу, " + name).font(.largeTitle.bold())
                            Text(planner.focus).font(.subheadline)
                            Divider().overlay(.white.opacity(0.3))
                            HStack {
                                Label("\(today.count) хичээл", systemImage: "calendar")
                                Spacer()
                                Label("\(pending.count) даалгавар", systemImage: "checklist")
                            }.font(.subheadline.weight(.medium))
                        }
                        .padding(22).frame(maxWidth: .infinity, alignment: .leading)
                        .foregroundStyle(.white)
                        .background(LinearGradient(colors: [ink, iris], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 26))
                        group("Өнөөдрийн хичээл", entries: today, kind: .lesson, empty: "Өнөөдөр хичээл төлөвлөөгүй байна.")
                        group("Ойрын даалгавар", entries: Array(pending.prefix(3)), kind: .assignment, empty: "Хүлээгдэж буй даалгавар алга.")
                    }.padding()
                }.background(paper)
            }.tabItem { Label("Нүүр", systemImage: "house") }.tag(0)

            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Picker("Төрөл", selection: $kind) {
                            ForEach(Entry.Kind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }.pickerStyle(.segmented)
                        group(kind.rawValue, entries: sorted.filter { $0.kind == kind }, kind: kind, empty: "Эхний бичлэгээ нэмээрэй.")
                    }.padding()
                }.background(paper).navigationTitle("Төлөвлөгөө")
            }.tabItem { Label("Төлөвлөгөө", systemImage: "calendar") }.tag(1)

            NavigationStack {
                Form {
                    Section("Миний профайл") { TextField("Дуудах нэр", text: $name) }
                    Section("Суралцах явц") {
                        LabeledContent("Дуусгасан даалгавар", value: String(sorted.filter { $0.kind == .assignment && $0.done }.count))
                        LabeledContent("Суусан хичээл", value: String(sorted.filter { $0.kind == .lesson && $0.done }.count))
                        NavigationLink("Голч дүн тооцоолох") { GradeCalculator() }
                    }
                    Section("Өгөгдөл хадгалалт") {
                        Label(planner.status, systemImage: "externaldrive")
                        if Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil {
                            Button("Холболт шалгах") { Task { await planner.connect() } }
                        }
                    }
                }.navigationTitle("Профайл")
            }.tabItem { Label("Профайл", systemImage: "person.crop.circle") }.tag(2)
        }.tint(iris).preferredColorScheme(.light)
        .sheet(item: $editor) { item in
            EntryEditor(item: item, existing: sorted.contains { $0.id == item.id })
                .environmentObject(planner)
        }
        .disabled(planner.connecting)
        .overlay { if planner.connecting { ProgressView("Холбож байна…").padding().background(.regularMaterial, in: Capsule()) } }
        .alert("UniMate", isPresented: Binding(get: { planner.message != nil }, set: { if !$0 { planner.message = nil } })) {
            Button("Хаах") { planner.message = nil }
        } message: { Text(planner.message ?? "") }
    }

    private func group(_ title: String, entries: [Entry], kind: Entry.Kind, empty: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.title3.bold()).foregroundStyle(ink)
                Spacer()
                Button { editor = Entry(kind: kind, title: "", detail: "", date: .now) } label: {
                    Image(systemName: "plus.circle.fill").font(.title2).frame(width: 44, height: 44)
                }.accessibilityLabel(title + " нэмэх")
            }
            if entries.isEmpty { Text(empty).font(.subheadline).foregroundStyle(.secondary).padding(.bottom, 8) }
            ForEach(entries) { item in
                HStack(spacing: 14) {
                    if item.kind != .note {
                        Button {
                            var changed = item
                            changed.done.toggle()
                            planner.save(changed)
                        } label: {
                            Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                                .font(.title2).frame(width: 44, height: 44)
                        }.accessibilityLabel(item.kind == .lesson ? "Ирц тэмдэглэх" : "Даалгаврын төлөв солих")
                    }
                    Button { editor = item } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title).font(.headline).foregroundStyle(ink)
                            Text(item.date, format: .dateTime.month().day().hour().minute()).font(.caption).foregroundStyle(iris)
                            if !item.detail.isEmpty { Text(item.detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(2) }
                        }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }.padding(14).background(.white, in: RoundedRectangle(cornerRadius: 18))
            }
        }
    }
}

private struct EntryEditor: View {
    @EnvironmentObject var planner: Planner
    @Environment(\.dismiss) var dismiss
    @State var item: Entry
    var existing: Bool
    @State private var confirm = false
    var body: some View {
        NavigationStack {
            Form {
                TextField("Гарчиг", text: $item.title)
                DatePicker(item.kind == .assignment ? "Дуусах хугацаа" : "Огноо", selection: $item.date)
                TextField(item.kind == .lesson ? "Танхим, багш" : "Дэлгэрэнгүй", text: $item.detail, axis: .vertical).lineLimit(3...8)
                if existing { Button("Устгах", role: .destructive) { confirm = true } }
            }.navigationTitle(item.kind.rawValue)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Болих") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Хадгалах") { planner.save(item); dismiss() }
                            .disabled(item.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .confirmationDialog("Энэ бичлэгийг устгах уу?", isPresented: $confirm, titleVisibility: .visible) {
                    Button("Устгах", role: .destructive) { planner.remove(item); dismiss() }
                }
        }
    }
}

private struct GradeCalculator: View {
    struct Grade: Identifiable {
        let id = UUID()
        var points = 4.0
        var credits = 3
    }
    @State private var grades = [Grade()]
    var body: some View {
        Form {
            let credits = grades.reduce(0) { $0 + $1.credits }
            let sum = grades.reduce(0.0) { $0 + $1.points * Double($1.credits) }
            LabeledContent("Жигнэсэн голч", value: String(format: "%.2f", credits == 0 ? 0 : sum / Double(credits)))
            ForEach($grades) { $grade in
                Section {
                    Stepper("Дүн  " + String(format: "%.1f", grade.points), value: $grade.points, in: 0...4, step: 0.1)
                    Stepper("Кредит  \(grade.credits)", value: $grade.credits, in: 1...20)
                }
            }.onDelete { grades.remove(atOffsets: $0) }
            Button("Хичээл нэмэх") { grades.append(Grade()) }
        }.navigationTitle("Голч дүн")
    }
}
