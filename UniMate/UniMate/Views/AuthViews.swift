import SwiftUI

/// Нэвтрээгүй бол Welcome → Login / Signup, нэвтэрсэн (эсвэл зочин) бол үндсэн апп.
struct RootView: View {
    @EnvironmentObject private var auth: AuthService
    @AppStorage("guestMode") private var guestMode = false

    var body: some View {
        Group {
            if !FirebaseBootstrap.isConfigured || auth.isSignedIn || guestMode {
                ContentView()
            } else {
                AuthFlowView()
            }
        }
        .animation(.snappy, value: auth.isSignedIn)
        .animation(.snappy, value: guestMode)
        .onChange(of: auth.isSignedIn) { _, signedIn in
            if signedIn { guestMode = false }
        }
    }
}

struct AuthFlowView: View {
    var body: some View {
        NavigationStack { WelcomeView() }
            .tint(Theme.ink)
            .environment(\.locale, .mn)
    }
}

// MARK: - Welcome ("Start Learning Today" inspo)

struct WelcomeView: View {
    @AppStorage("guestMode") private var guestMode = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Theme.lavender.ignoresSafeArea()
                sparkle(18).offset(x: -110, y: -150)
                sparkle(34).offset(x: 40, y: -120)
                sparkle(14).offset(x: 120, y: -40)
                sparkle(22).offset(x: -130, y: 10)
                VStack(spacing: -14) {
                    bookStack(width: 170, color: Theme.sky, rotation: -6)
                    bookStack(width: 200, color: Color(hex: "#8FB1F0"), rotation: 4)
                    bookStack(width: 185, color: Theme.sky, rotation: -3)
                    bookStack(width: 220, color: Color(hex: "#7FA2E8"), rotation: 0)
                }
                .offset(y: 40)
            }
            .frame(maxHeight: .infinity)

            VStack(spacing: 14) {
                Text("Сурахаа\nөнөөдөр эхлүүл")
                    .font(Theme.title(32))
                    .multilineTextAlignment(.center)
                Text("Хуваарь, даалгавар, deadline, ирц, GPA-гаа нэг дор зохион байгуул.")
                    .font(.system(size: 15, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.65))
                    .multilineTextAlignment(.center)
                HStack(spacing: 12) {
                    NavigationLink { SignUpView() } label: { Text("Эхлэх") }
                        .buttonStyle(PillButtonStyle())
                    NavigationLink { LoginView() } label: {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                            .background(Theme.accent, in: Circle())
                            .overlay(Circle().stroke(Theme.ink, lineWidth: 2).padding(-3))
                    }
                }
                NavigationLink { LoginView() } label: {
                    Text("Бүртгэлтэй юу? **Нэвтрэх**").font(.system(size: 14, design: .rounded))
                }
                Button("Зочноор үргэлжлүүлэх") { guestMode = true }
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
            .foregroundStyle(Theme.ink)
            .padding(24)
            .padding(.bottom, 8)
            .background(.white, in: UnevenRoundedRectangle(topLeadingRadius: 36, topTrailingRadius: 36))
            .ignoresSafeArea(edges: .bottom)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func sparkle(_ size: CGFloat) -> some View {
        Image(systemName: "sparkle").font(.system(size: size)).foregroundStyle(.white)
    }

    private func bookStack(width: CGFloat, color: Color, rotation: Double) -> some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(color)
            .frame(width: width, height: 42)
            .overlay(alignment: .trailing) {
                RoundedRectangle(cornerRadius: 6).fill(.white).frame(width: width * 0.82, height: 12).padding(.trailing, 8).offset(y: -12)
            }
            .overlay(alignment: .leading) {
                HStack(spacing: 4) {
                    Rectangle().fill(.white.opacity(0.6)).frame(width: 4)
                    Rectangle().fill(.white.opacity(0.6)).frame(width: 4)
                }
                .padding(.leading, 28)
            }
            .rotationEffect(.degrees(rotation))
            .shadow(color: .black.opacity(0.08), radius: 4, y: 3)
    }
}

// MARK: - Нийтлэг талбар

struct AuthField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var secure = false
    var keyboard: UIKeyboardType = .default
    @State private var reveal = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(Theme.muted).frame(width: 20)
            Group {
                if secure && !reveal {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                        .keyboardType(keyboard)
                }
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            if secure {
                Button { reveal.toggle() } label: {
                    Image(systemName: reveal ? "eye.slash" : "eye").foregroundStyle(Theme.muted)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(Theme.card, in: Capsule())
    }
}

struct AuthMessage: View {
    let text: String
    var isError = true
    var body: some View {
        Label(text, systemImage: isError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
            .font(.system(size: 13, design: .rounded))
            .foregroundStyle(Theme.ink)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isError ? Theme.pink : Theme.mint, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Login

struct LoginView: View {
    @EnvironmentObject private var auth: AuthService
    @State private var email = ""
    @State private var password = ""
    @State private var busy = false

    private var valid: Bool { email.contains("@") && password.count >= 6 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SubScreenHeader(title: "Тавтай\nморил 👋")
                Text("UniMate бүртгэлээрээ нэвтэрнэ үү.")
                    .font(.system(size: 15, design: .rounded))
                    .foregroundStyle(Theme.muted)
                    .padding(.bottom, 6)

                AuthField(icon: "envelope", placeholder: "Имэйл", text: $email, keyboard: .emailAddress)
                AuthField(icon: "lock", placeholder: "Нууц үг", text: $password, secure: true)

                HStack {
                    Spacer()
                    Button("Нууц үгээ мартсан уу?") { Task { await auth.resetPassword(email: email) } }
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.ink)
                }

                if let e = auth.errorMessage { AuthMessage(text: e) }
                if let i = auth.infoMessage { AuthMessage(text: i, isError: false) }

                Button {
                    Task {
                        busy = true
                        await auth.signIn(email: email, password: password)
                        busy = false
                    }
                } label: {
                    if busy { ProgressView().tint(.white) } else { Text("Нэвтрэх") }
                }
                .buttonStyle(PillButtonStyle())
                .disabled(!valid || busy)
                .opacity(valid ? 1 : 0.5)

                NavigationLink { SignUpView() } label: {
                    Text("Бүртгэлгүй юу? **Бүртгүүлэх**")
                        .font(.system(size: 14, design: .rounded))
                        .frame(maxWidth: .infinity)
                }
                .padding(.top, 4)
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { auth.errorMessage = nil; auth.infoMessage = nil }
    }
}

// MARK: - Sign up

struct SignUpView: View {
    @EnvironmentObject private var auth: AuthService
    @State private var profile = UserProfile()
    @State private var email = ""
    @State private var password = ""
    @State private var confirm = ""
    @State private var busy = false
    @State private var localError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SubScreenHeader(title: "Бүртгэл\nүүсгэх ✨")

                Text("Оюутны мэдээлэл").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(Theme.muted)
                AuthField(icon: "person", placeholder: "Нэр", text: $profile.name)
                AuthField(icon: "building.columns", placeholder: "Сургууль (ж: МУИС)", text: $profile.university)
                AuthField(icon: "book", placeholder: "Мэргэжил", text: $profile.major)
                HStack {
                    Text("Курс").font(.system(size: 14, weight: .medium, design: .rounded))
                    ChipPicker(options: (1...5).map { ($0, "\($0)") }, selection: $profile.year)
                }

                Text("Нэвтрэх мэдээлэл").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(Theme.muted)
                    .padding(.top, 6)
                AuthField(icon: "envelope", placeholder: "Имэйл", text: $email, keyboard: .emailAddress)
                AuthField(icon: "lock", placeholder: "Нууц үг (6+ тэмдэгт)", text: $password, secure: true)
                AuthField(icon: "lock.rotation", placeholder: "Нууц үг давтах", text: $confirm, secure: true)

                if let e = localError ?? auth.errorMessage { AuthMessage(text: e) }

                Button {
                    Task { await submit() }
                } label: {
                    if busy { ProgressView().tint(.white) } else { Text("Бүртгүүлэх") }
                }
                .buttonStyle(PillButtonStyle())
                .disabled(busy)
                .padding(.top, 4)

                NavigationLink { LoginView() } label: {
                    Text("Бүртгэлтэй юу? **Нэвтрэх**")
                        .font(.system(size: 14, design: .rounded))
                        .frame(maxWidth: .infinity)
                }
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { auth.errorMessage = nil }
    }

    private func submit() async {
        localError = nil
        if profile.name.trimmingCharacters(in: .whitespaces).isEmpty { localError = "Нэрээ оруулна уу."; return }
        if !email.contains("@") { localError = "Зөв имэйл оруулна уу."; return }
        if password.count < 6 { localError = "Нууц үг хамгийн багадаа 6 тэмдэгт байна."; return }
        if password != confirm { localError = "Нууц үг таарахгүй байна."; return }
        busy = true
        await auth.signUp(email: email, password: password, profile: profile)
        busy = false
    }
}
