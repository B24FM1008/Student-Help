import SwiftUI
import SwiftData

struct MoreView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var auth: AuthService
    @Query private var grades: [GradeEntry]
    @Query private var notes: [Note]
    @State private var sampleAdded = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    BigTitle(text: "Хэрэгслүүд")
                    let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                    LazyVGrid(columns: cols, spacing: 12) {
                        NavigationLink { GPAView() } label: {
                            ToolTile(icon: "graduationcap.fill", title: "GPA тооцоолуур",
                                     subtitle: GradeScale.gpa(grades).map { String(format: "GPA %.2f", $0) } ?? "Дүнгээ нэмэх",
                                     color: Theme.butter)
                        }
                        NavigationLink { NotesView() } label: {
                            ToolTile(icon: "note.text", title: "Тэмдэглэл", subtitle: "\(notes.count) тэмдэглэл", color: Theme.pink)
                        }
                        NavigationLink { DictionaryView() } label: {
                            ToolTile(icon: "character.book.closed.fill", title: "Англи толь", subtitle: "Үгийн тайлбар", color: Theme.sky)
                        }
                        NavigationLink { ProfileView() } label: {
                            ToolTile(icon: "person.crop.circle.fill", title: "Профайл",
                                     subtitle: auth.isSignedIn ? "Нэвтэрсэн" : "Нэвтрээгүй", color: Theme.mint)
                        }
                    }
                    .buttonStyle(.plain)

                    PastelCard(color: Theme.lavender) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Жишээ өгөгдөл").font(.system(size: 17, weight: .semibold, design: .rounded))
                            Text("Аппыг туршиж үзэхэд зориулж хуваарь, даалгавар, дүн, тэмдэглэл нэмнэ.")
                                .font(.system(size: 13, design: .rounded)).foregroundStyle(Theme.ink.opacity(0.65))
                            Button(sampleAdded ? "Нэмэгдлээ ✓" : "Жишээ өгөгдөл нэмэх") {
                                SampleData.insert(into: context)
                                sampleAdded = true
                            }
                            .buttonStyle(PillButtonStyle())
                            .disabled(sampleAdded)
                        }
                        .foregroundStyle(Theme.ink)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

struct ToolTile: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        PastelCard(color: color, padding: 14) {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .frame(width: 40, height: 40)
                    .background(.white, in: Circle())
                Spacer(minLength: 40)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(.system(size: 16, weight: .semibold, design: .rounded))
                        Text(subtitle).font(.system(size: 12, design: .rounded)).foregroundStyle(Theme.ink.opacity(0.6))
                    }
                    Spacer(minLength: 0)
                    ArrowBadge(size: 30)
                }
            }
            .foregroundStyle(Theme.ink)
            .frame(minHeight: 150, alignment: .top)
        }
    }
}

/// Дэд дэлгэцүүдийн нийтлэг толгой (буцах товчтой).
struct SubScreenHeader: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    var trailingIcon: String? = nil
    var onTrailing: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button { dismiss() } label: { CircleIcon(systemName: "arrow.left") }
                Spacer()
                if let trailingIcon {
                    Button { onTrailing?() } label: { CircleIcon(systemName: trailingIcon, filled: true) }
                }
            }
            .buttonStyle(.plain)
            BigTitle(text: title)
        }
    }
}
