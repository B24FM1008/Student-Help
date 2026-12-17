import SwiftUI
import SwiftData

struct NotesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Note.updatedAt, order: .reverse) private var notes: [Note]
    @State private var search = ""
    @State private var opened: Note?

    private let colors = [Theme.pink, Theme.butter, Theme.mint, Theme.lavender, Theme.sky, Theme.peach]

    private var filtered: [Note] {
        let list = search.isEmpty ? notes : notes.filter {
            $0.title.localizedCaseInsensitiveContains(search) ||
            $0.body.localizedCaseInsensitiveContains(search) ||
            $0.courseName.localizedCaseInsensitiveContains(search)
        }
        return list.filter(\.isPinned) + list.filter { !$0.isPinned }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SubScreenHeader(title: "Тэмдэглэл", trailingIcon: "square.and.pencil") { createNote() }

                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted)
                    TextField("Хайх", text: $search)
                }
                .padding(14)
                .background(Theme.card, in: Capsule())

                if filtered.isEmpty {
                    PastelCard { EmptyHint(text: search.isEmpty ? "Тэмдэглэл алга. ✎ дарж бичээрэй." : "Олдсонгүй") }
                }

                let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                LazyVGrid(columns: cols, spacing: 12) {
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { i, note in
                        Button { opened = note } label: { noteCard(note, color: colors[i % colors.count]) }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(note.isPinned ? "Тогтоосныг болиулах" : "Дээр тогтоох", systemImage: "pin") {
                                    note.isPinned.toggle()
                                    CloudSync.save(note)
                                }
                                Button("Устгах", systemImage: "trash", role: .destructive) {
                                    CloudSync.delete("notes", uid: note.uid)
                                    context.delete(note)
                                }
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
        .navigationDestination(item: $opened) { NoteEditorView(note: $0) }
    }

    private func noteCard(_ note: Note, color: Color) -> some View {
        PastelCard(color: color, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    if !note.courseName.isEmpty {
                        Text(note.courseName)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(.white, in: Capsule())
                            .lineLimit(1)
                    }
                    Spacer()
                    if note.isPinned { Image(systemName: "pin.fill").font(.caption) }
                }
                Text(note.title.isEmpty ? "Гарчиггүй" : note.title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .lineLimit(2)
                Text(note.body)
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.65))
                    .lineLimit(4)
                Spacer(minLength: 0)
                Text(note.updatedAt.formatted(.dateTime.month(.abbreviated).day().locale(.mn)))
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.5))
            }
            .foregroundStyle(Theme.ink)
            .frame(height: 170, alignment: .top)
        }
    }

    private func createNote() {
        let note = Note()
        context.insert(note)
        opened = note
    }
}

struct NoteEditorView: View {
    @Environment(\.modelContext) private var context
    @Bindable var note: Note
    @Query(sort: \Course.name) private var courses: [Course]
    @State private var showingDictionary = false

    private var courseNames: [String] { Array(Set(courses.map(\.name))).sorted() }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Гарчиг", text: $note.title)
                .font(Theme.title(26))
            Picker("Хичээл", selection: $note.courseName) {
                Text("Хичээлгүй").tag("")
                ForEach(courseNames, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
            .padding(.horizontal, 4)
            .background(Theme.lavender, in: Capsule())
            TextEditor(text: $note.body)
                .font(.system(size: 16, design: .rounded))
                .scrollContentBackground(.hidden)
                .padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .padding(20)
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingDictionary = true } label: { Image(systemName: "character.book.closed") }
            }
        }
        .sheet(isPresented: $showingDictionary) {
            NavigationStack { DictionaryView(embedded: true) }
                .presentationDetents([.medium, .large])
        }
        .onChange(of: note.title) { _, _ in note.updatedAt = .now }
        .onChange(of: note.body) { _, _ in note.updatedAt = .now }
        .onDisappear {
            if note.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                note.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                context.delete(note)               // хоосон тэмдэглэлийг хадгалахгүй
            } else {
                CloudSync.save(note)
                AnalyticsService.log("note_saved")
            }
        }
    }
}
