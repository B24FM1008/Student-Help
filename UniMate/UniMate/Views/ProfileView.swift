import SwiftUI
import SwiftData

struct ProfileView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var auth: AuthService
    @AppStorage("guestMode") private var guestMode = false
    @Query private var grades: [GradeEntry]
    @Query private var records: [AttendanceRecord]
    @Query private var assignments: [Assignment]
    @Query private var notes: [Note]
    @Query private var courses: [Course]
    @State private var editing = false
    @State private var syncMessage: String?
    @State private var confirmSignOut = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SubScreenHeader(title: "Миний\nпрофайл", trailingIcon: auth.isSignedIn ? "pencil" : nil) { editing = true }
                identityCard
                statsGrid
                if auth.isSignedIn {
                    syncCard
                    settingsCard
                } else {
                    guestCard
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $editing) { ProfileEditor(profile: auth.profile) }
        .confirmationDialog("Гарах уу?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Гарах", role: .destructive) { auth.signOut() }
        } message: {
            Text("Утсан дээрх өгөгдөл хэвээр үлдэнэ.")
        }
        .onAppear { AnalyticsService.screen("profile") }
    }

    // MARK: Identity

    private var identityCard: some View {
        PastelCard(color: Theme.lavender, padding: 20) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    Text(String(auth.displayName.prefix(1)).uppercased())
                        .font(Theme.title(30))
                        .frame(width: 76, height: 76)
                        .background(.white, in: Circle())
                        .overlay(Circle().stroke(Theme.ink, lineWidth: 2).padding(-4))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(auth.displayName).font(Theme.title(22))
                        Text(auth.isSignedIn ? auth.email : "Зочин горим")
                            .font(.system(size: 13, design: .rounded))
                            .foregroundStyle(Theme.ink.opacity(0.6))
                    }
                }
                if auth.isSignedIn {
                    FlowChips(items: [
                        ("building.columns", auth.profile.university),
                        ("book", auth.profile.major),
                        ("graduationcap", "\(auth.profile.year)-р курс"),
                        ("person.text.rectangle", auth.profile.studentId)
                    ].filter { !$0.1.isEmpty })
                }
            }
            .foregroundStyle(Theme.ink)
        }
    }

    private var statsGrid: some View {
        let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        let gpa = GradeScale.gpa(grades).map { String(format: "%.2f", $0) } ?? "–"
        let att = AttendanceMath.rate(records).map { "\(Int(($0 * 100).rounded()))%" } ?? "–"
        let done = assignments.filter(\.isDone).count
        return LazyVGrid(columns: cols, spacing: 12) {
            StatTile(icon: "graduationcap", label: "GPA", value: gpa, color: Theme.butter)
            StatTile(icon: "chart.bar.fill", label: "Ирц", value: att, color: Theme.mint)
            StatTile(icon: "checkmark.circle", label: "Дууссан даалгавар", value: "\(done)/\(assignments.count)", color: Theme.pink)
            StatTile(icon: "calendar", label: "Хичээл / долоо хоног", value: "\(courses.count)", color: Theme.sky)
        }
    }

    // MARK: Signed in

    private var syncCard: some View {
        PastelCard(color: Theme.mint) {
            VStack(alignment: .leading, spacing: 12) {
                Label("Cloud синк", systemImage: "icloud.and.arrow.up")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                Text("Өөрчлөлт бүр автоматаар хадгалагдана. Шинэ утсанд орсон бол “Татах” дарна уу.")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.65))
                HStack {
                    Button("Бүгдийг илгээх") {
                        CloudSync.uploadAll(context: context)
                        syncMessage = "Бүх өгөгдлийг cloud руу илгээлээ ✓"
                    }
                    .buttonStyle(PillButtonStyle(dark: false))
                    Button("Татах") {
                        Task {
                            do {
                                let n = try await CloudSync.downloadAll(context: context)
                                syncMessage = "\(n) бичлэг татлаа ✓"
                            } catch {
                                syncMessage = error.localizedDescription
                            }
                        }
                    }
                    .buttonStyle(PillButtonStyle())
                }
                if let syncMessage {
                    Text(syncMessage).font(.system(size: 12, design: .rounded))
                }
            }
            .foregroundStyle(Theme.ink)
        }
    }

    private var settingsCard: some View {
        PastelCard(padding: 6) {
            VStack(spacing: 0) {
                row(icon: "bell.badge", title: "Push мэдэгдэл",
                    value: PushService.shared.fcmToken == nil ? "Хүлээж байна" : "Идэвхтэй") {}
                Divider().padding(.leading, 62)
                row(icon: "key", title: "Нууц үг солих", value: nil) {
                    Task { await auth.resetPassword(email: auth.email) }
                }
                Divider().padding(.leading, 62)
                row(icon: "rectangle.portrait.and.arrow.right", title: "Гарах", value: nil, destructive: true) {
                    confirmSignOut = true
                }
                if let info = auth.infoMessage ?? auth.errorMessage {
                    Text(info)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Theme.muted)
                        .padding(12)
                }
            }
        }
    }

    private func row(icon: String, title: String, value: String?, destructive: Bool = false,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .frame(width: 42, height: 42)
                    .background(destructive ? Theme.pink : Theme.background, in: Circle())
                Text(title).font(.system(size: 15, weight: .medium, design: .rounded))
                Spacer()
                if let value {
                    Text(value).font(.system(size: 13, design: .rounded)).foregroundStyle(Theme.muted)
                } else {
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
                }
            }
            .padding(10)
            .foregroundStyle(destructive ? .red : Theme.ink)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: Guest

    private var guestCard: some View {
        PastelCard(color: Theme.butter) {
            VStack(alignment: .leading, spacing: 12) {
                Label("Нэвтрээгүй байна", systemImage: "person.crop.circle.badge.exclamationmark")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                if FirebaseBootstrap.isConfigured {
                    Text("Нэвтэрвэл өгөгдөл тань cloud-д хадгалагдаж, өөр утсан дээр ч харагдана.")
                        .font(.system(size: 13, design: .rounded))
                    Button("Нэвтрэх / Бүртгүүлэх") { guestMode = false }
                        .buttonStyle(PillButtonStyle())
                } else {
                    Text("Firebase тохируулаагүй тул апп локал горимд ажиллаж байна. GoogleService-Info.plist-ийг UniMate хавтсанд нэмнэ үү (README-г үз).")
                        .font(.system(size: 13, design: .rounded))
                }
            }
            .foregroundStyle(Theme.ink)
        }
    }
}

/// Мэдээллийн жижиг chip-ууд (мөр дүүрвэл доош шилжинэ).
struct FlowChips: View {
    let items: [(String, String)]
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { chips }
            VStack(alignment: .leading, spacing: 8) { chips }
        }
    }

    @ViewBuilder private var chips: some View {
        ForEach(items.indices, id: \.self) { i in
            Label(items[i].1, systemImage: items[i].0)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .lineLimit(1)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(.white, in: Capsule())
        }
    }
}

struct ProfileEditor: View {
    @EnvironmentObject private var auth: AuthService
    @Environment(\.dismiss) private var dismiss
    @State var profile: UserProfile
    @State private var saving = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Хувийн мэдээлэл") {
                    TextField("Нэр", text: $profile.name)
                    TextField("Оюутны код (ж: B24FM1008)", text: $profile.studentId)
                        .textInputAutocapitalization(.characters)
                }
                Section("Сургууль") {
                    TextField("Сургууль", text: $profile.university)
                    TextField("Мэргэжил", text: $profile.major)
                    Picker("Курс", selection: $profile.year) {
                        ForEach(1...6, id: \.self) { Text("\($0)-р курс").tag($0) }
                    }
                }
            }
            .uniScreen()
            .navigationTitle("Профайл засах")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Болих") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(saving ? "..." : "Хадгалах") {
                        Task {
                            saving = true
                            await auth.saveProfile(profile)
                            saving = false
                            dismiss()
                        }
                    }
                    .disabled(profile.name.trimmingCharacters(in: .whitespaces).isEmpty || saving)
                }
            }
        }
    }
}
