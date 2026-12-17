import SwiftUI
import SwiftData

@main
struct UniMateApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var auth: AuthService

    init() {
        FirebaseBootstrap.configure()          // AuthService-ээс өмнө ажиллах ёстой
        _auth = StateObject(wrappedValue: AuthService())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(auth)
        }
        .modelContainer(for: [Course.self, AttendanceRecord.self, Assignment.self, GradeEntry.self, Note.self])
    }
}
