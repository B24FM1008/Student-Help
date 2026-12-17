import Foundation
import SwiftUI
import SwiftData
import UIKit
import UserNotifications
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
import FirebaseMessaging
import FirebaseAnalytics

// MARK: - 0. Firebase эхлүүлэх

/// GoogleService-Info.plist байхгүй үед апп Firebase-гүйгээр (зөвхөн локал) ажиллана.
enum FirebaseBootstrap {
    private(set) static var isConfigured = false

    static func configure() {
        guard !isConfigured,
              Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            print("⚠️ GoogleService-Info.plist олдсонгүй. Firebase идэвхгүй, апп локал горимд ажиллана.")
            return
        }
        FirebaseApp.configure()
        isConfigured = true
    }
}

// MARK: - 1. Firebase Authentication (+ профайл)

struct UserProfile: Equatable {
    var name = ""
    var university = ""
    var major = ""
    var studentId = ""
    var year = 1
}

@MainActor
final class AuthService: ObservableObject {
    @Published private(set) var user: User?
    @Published var profile = UserProfile()
    @Published var errorMessage: String?
    @Published var infoMessage: String?
    private var handle: AuthStateDidChangeListenerHandle?

    init() {
        guard FirebaseBootstrap.isConfigured else { return }
        user = Auth.auth().currentUser
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                guard let self else { return }
                self.user = user
                if let user {
                    PushService.shared.saveTokenIfPossible(uid: user.uid)
                    await self.loadProfile()
                } else {
                    self.profile = UserProfile()
                }
            }
        }
    }

    var isSignedIn: Bool { user != nil }
    var email: String { user?.email ?? "" }
    var displayName: String {
        if !profile.name.isEmpty { return profile.name }
        if let name = user?.displayName, !name.isEmpty { return name }
        if let email = user?.email { return String(email.split(separator: "@").first ?? "") }
        return "Оюутан"
    }

    private func profileDoc() -> DocumentReference? {
        guard FirebaseBootstrap.isConfigured, let uid = user?.uid else { return nil }
        return Firestore.firestore().collection("users").document(uid)
    }

    // MARK: Нэвтрэх / бүртгүүлэх

    @discardableResult
    func signIn(email: String, password: String) async -> Bool {
        guard FirebaseBootstrap.isConfigured else { errorMessage = "Firebase тохируулаагүй байна."; return false }
        do {
            try await Auth.auth().signIn(withEmail: email.trimmingCharacters(in: .whitespaces), password: password)
            AnalyticsService.log("login", ["method": "email"])
            errorMessage = nil
            return true
        } catch {
            errorMessage = Self.friendly(error)
            return false
        }
    }

    @discardableResult
    func signUp(email: String, password: String, profile newProfile: UserProfile) async -> Bool {
        guard FirebaseBootstrap.isConfigured else { errorMessage = "Firebase тохируулаагүй байна."; return false }
        do {
            let result = try await Auth.auth().createUser(withEmail: email.trimmingCharacters(in: .whitespaces), password: password)
            let change = result.user.createProfileChangeRequest()
            change.displayName = newProfile.name
            try await change.commitChanges()
            user = Auth.auth().currentUser
            await saveProfile(newProfile)
            AnalyticsService.log("sign_up", ["method": "email"])
            errorMessage = nil
            return true
        } catch {
            errorMessage = Self.friendly(error)
            return false
        }
    }

    func resetPassword(email: String) async {
        guard FirebaseBootstrap.isConfigured else { return }
        let trimmed = email.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { errorMessage = "Эхлээд имэйлээ бичнэ үү."; return }
        do {
            try await Auth.auth().sendPasswordReset(withEmail: trimmed)
            errorMessage = nil
            infoMessage = "Нууц үг сэргээх линк \(trimmed) хаяг руу илгээгдлээ."
        } catch { errorMessage = Self.friendly(error) }
    }

    func signOut() {
        guard FirebaseBootstrap.isConfigured else { return }
        try? Auth.auth().signOut()
        AnalyticsService.log("logout")
    }

    // MARK: Профайл (Firestore: users/{uid})

    func loadProfile() async {
        guard let doc = profileDoc() else { return }
        guard let data = try? await doc.getDocument().data() else { return }
        profile = UserProfile(
            name: data["name"] as? String ?? (user?.displayName ?? ""),
            university: data["university"] as? String ?? "",
            major: data["major"] as? String ?? "",
            studentId: data["studentId"] as? String ?? "",
            year: data["year"] as? Int ?? 1
        )
    }

    func saveProfile(_ p: UserProfile) async {
        profile = p
        guard let doc = profileDoc() else { return }
        do {
            try await doc.setData([
                "name": p.name, "university": p.university, "major": p.major,
                "studentId": p.studentId, "year": p.year, "email": email,
                "updatedAt": Timestamp(date: .now)
            ], merge: true)
            if let user, user.displayName != p.name {
                let change = user.createProfileChangeRequest()
                change.displayName = p.name
                try await change.commitChanges()
            }
            AnalyticsService.log("profile_updated")
        } catch { errorMessage = Self.friendly(error) }
    }

    /// Firebase-ийн алдааг монголоор.
    static func friendly(_ error: Error) -> String {
        let code = AuthErrorCode(rawValue: (error as NSError).code)
        switch code {
        case .invalidEmail: return "Имэйл хаяг буруу байна."
        case .emailAlreadyInUse: return "Энэ имэйлээр бүртгэл аль хэдийн үүссэн байна."
        case .weakPassword: return "Нууц үг хэт сул байна (6+ тэмдэгт)."
        case .wrongPassword, .invalidCredential: return "Имэйл эсвэл нууц үг буруу байна."
        case .userNotFound: return "Ийм хэрэглэгч олдсонгүй."
        case .networkError: return "Интернэт холболтоо шалгана уу."
        case .tooManyRequests: return "Хэт олон оролдлого хийлээ. Түр хүлээгээд дахин оролдоно уу."
        default: return error.localizedDescription
        }
    }
}

// MARK: - 2. Cloud Firestore (өгөгдөл синк)

/// Бүтэц: users/{uid}/{courses|assignments|grades|notes|attendance}/{doc uid}
enum CloudSync {
    private static var uid: String? {
        guard FirebaseBootstrap.isConfigured else { return nil }
        return Auth.auth().currentUser?.uid
    }

    private static func collection(_ name: String) -> CollectionReference? {
        guard let uid else { return nil }
        return Firestore.firestore().collection("users").document(uid).collection(name)
    }

    // Хадгалах
    static func save(_ c: Course) {
        collection("courses")?.document(c.uid).setData([
            "name": c.name, "code": c.code, "teacher": c.teacher, "room": c.room, "kind": c.kind,
            "weekday": c.weekday, "startMinutes": c.startMinutes, "endMinutes": c.endMinutes,
            "colorHex": c.colorHex, "updatedAt": Timestamp(date: .now)
        ], merge: true)
    }

    static func save(_ a: Assignment) {
        collection("assignments")?.document(a.uid).setData([
            "title": a.title, "details": a.details, "courseName": a.courseName,
            "dueDate": Timestamp(date: a.dueDate), "isDone": a.isDone,
            "reminderMinutesBefore": a.reminderMinutesBefore, "updatedAt": Timestamp(date: .now)
        ], merge: true)
    }

    static func save(_ g: GradeEntry) {
        collection("grades")?.document(g.uid).setData([
            "courseName": g.courseName, "credits": g.credits, "score": g.score,
            "semester": g.semester, "updatedAt": Timestamp(date: .now)
        ], merge: true)
    }

    static func save(_ n: Note) {
        collection("notes")?.document(n.uid).setData([
            "title": n.title, "body": n.body, "courseName": n.courseName,
            "isPinned": n.isPinned, "updatedAt": Timestamp(date: n.updatedAt)
        ], merge: true)
    }

    static func save(_ r: AttendanceRecord) {
        collection("attendance")?.document(r.uid).setData([
            "date": Timestamp(date: r.date), "status": r.statusRaw,
            "courseUid": r.course?.uid ?? "", "updatedAt": Timestamp(date: .now)
        ], merge: true)
    }

    // Устгах
    static func delete(_ name: String, uid docId: String) {
        collection(name)?.document(docId).delete()
    }

    /// Бүх локал өгөгдлийг cloud руу илгээх.
    @MainActor
    static func uploadAll(context: ModelContext) {
        ((try? context.fetch(FetchDescriptor<Course>())) ?? []).forEach { save($0) }
        ((try? context.fetch(FetchDescriptor<Assignment>())) ?? []).forEach { save($0) }
        ((try? context.fetch(FetchDescriptor<GradeEntry>())) ?? []).forEach { save($0) }
        ((try? context.fetch(FetchDescriptor<Note>())) ?? []).forEach { save($0) }
        ((try? context.fetch(FetchDescriptor<AttendanceRecord>())) ?? []).forEach { save($0) }
        AnalyticsService.log("cloud_upload")
    }

    /// Cloud-аас татаж локал өгөгдөлтэй uid-аар нийлүүлэх. Буцаах утга: татсан бичлэгийн тоо.
    @MainActor
    static func downloadAll(context: ModelContext) async throws -> Int {
        guard uid != nil else { return 0 }
        var count = 0

        var coursesByUid: [String: Course] = [:]
        for c in (try? context.fetch(FetchDescriptor<Course>())) ?? [] { coursesByUid[c.uid] = c }
        for doc in try await collection("courses")!.getDocuments().documents {
            let d = doc.data()
            let c = coursesByUid[doc.documentID] ?? { () -> Course in
                let new = Course(name: "", weekday: 2, startMinutes: 480, endMinutes: 570, colorHex: Palette.courseColors[0])
                new.uid = doc.documentID
                context.insert(new)
                return new
            }()
            c.name = d["name"] as? String ?? c.name
            c.code = d["code"] as? String ?? c.code
            c.teacher = d["teacher"] as? String ?? c.teacher
            c.room = d["room"] as? String ?? c.room
            c.kind = d["kind"] as? String ?? c.kind
            c.weekday = d["weekday"] as? Int ?? c.weekday
            c.startMinutes = d["startMinutes"] as? Int ?? c.startMinutes
            c.endMinutes = d["endMinutes"] as? Int ?? c.endMinutes
            c.colorHex = d["colorHex"] as? String ?? c.colorHex
            coursesByUid[c.uid] = c
            count += 1
        }

        let assignments = Dictionary(((try? context.fetch(FetchDescriptor<Assignment>())) ?? []).map { ($0.uid, $0) }, uniquingKeysWith: { a, _ in a })
        for doc in try await collection("assignments")!.getDocuments().documents {
            let d = doc.data()
            let a = assignments[doc.documentID] ?? { () -> Assignment in
                let new = Assignment(title: "", dueDate: .now)
                new.uid = doc.documentID
                context.insert(new)
                return new
            }()
            a.title = d["title"] as? String ?? a.title
            a.details = d["details"] as? String ?? a.details
            a.courseName = d["courseName"] as? String ?? a.courseName
            a.dueDate = (d["dueDate"] as? Timestamp)?.dateValue() ?? a.dueDate
            a.isDone = d["isDone"] as? Bool ?? a.isDone
            a.reminderMinutesBefore = d["reminderMinutesBefore"] as? Int ?? a.reminderMinutesBefore
            ReminderManager.schedule(for: a)
            count += 1
        }

        let grades = Dictionary(((try? context.fetch(FetchDescriptor<GradeEntry>())) ?? []).map { ($0.uid, $0) }, uniquingKeysWith: { a, _ in a })
        for doc in try await collection("grades")!.getDocuments().documents {
            let d = doc.data()
            let g = grades[doc.documentID] ?? { () -> GradeEntry in
                let new = GradeEntry(courseName: "", credits: 3, score: 0, semester: "")
                new.uid = doc.documentID
                context.insert(new)
                return new
            }()
            g.courseName = d["courseName"] as? String ?? g.courseName
            g.credits = d["credits"] as? Int ?? g.credits
            g.score = (d["score"] as? NSNumber)?.doubleValue ?? g.score
            g.semester = d["semester"] as? String ?? g.semester
            count += 1
        }

        let notes = Dictionary(((try? context.fetch(FetchDescriptor<Note>())) ?? []).map { ($0.uid, $0) }, uniquingKeysWith: { a, _ in a })
        for doc in try await collection("notes")!.getDocuments().documents {
            let d = doc.data()
            let n = notes[doc.documentID] ?? { () -> Note in
                let new = Note()
                new.uid = doc.documentID
                context.insert(new)
                return new
            }()
            n.title = d["title"] as? String ?? n.title
            n.body = d["body"] as? String ?? n.body
            n.courseName = d["courseName"] as? String ?? n.courseName
            n.isPinned = d["isPinned"] as? Bool ?? n.isPinned
            n.updatedAt = (d["updatedAt"] as? Timestamp)?.dateValue() ?? n.updatedAt
            count += 1
        }

        let records = Dictionary(((try? context.fetch(FetchDescriptor<AttendanceRecord>())) ?? []).map { ($0.uid, $0) }, uniquingKeysWith: { a, _ in a })
        for doc in try await collection("attendance")!.getDocuments().documents {
            let d = doc.data()
            guard let courseUid = d["courseUid"] as? String, let course = coursesByUid[courseUid] else { continue }
            let date = (d["date"] as? Timestamp)?.dateValue() ?? .now
            let status = AttendanceStatus(rawValue: d["status"] as? String ?? "") ?? .present
            if let r = records[doc.documentID] {
                r.date = date
                r.status = status
            } else {
                let new = AttendanceRecord(date: date, status: status, course: course)
                new.uid = doc.documentID
                context.insert(new)
            }
            count += 1
        }

        try? context.save()
        AnalyticsService.log("cloud_download", ["items": count])
        return count
    }
}

// MARK: - 3. Firebase Cloud Messaging (push мэдэгдэл)

final class PushService: NSObject, MessagingDelegate, UNUserNotificationCenterDelegate {
    static let shared = PushService()
    private(set) var fcmToken: String?

    func start() {
        UNUserNotificationCenter.current().delegate = self
        guard FirebaseBootstrap.isConfigured else { return }
        Messaging.messaging().delegate = self
        DispatchQueue.main.async { UIApplication.shared.registerForRemoteNotifications() }
    }

    func setAPNSToken(_ token: Data) {
        guard FirebaseBootstrap.isConfigured else { return }
        Messaging.messaging().apnsToken = token
    }

    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        self.fcmToken = fcmToken
        if let uid = Auth.auth().currentUser?.uid { saveTokenIfPossible(uid: uid) }
    }

    /// FCM token-ийг users/{uid} документод хадгална. Сервер (Cloud Functions г.м.) эндээс уншиж push илгээнэ.
    func saveTokenIfPossible(uid: String) {
        guard FirebaseBootstrap.isConfigured, let fcmToken else { return }
        Firestore.firestore().collection("users").document(uid).setData([
            "fcmTokens": FieldValue.arrayUnion([fcmToken]),
            "platform": "ios",
            "lastSeen": Timestamp(date: .now)
        ], merge: true)
    }

    // Апп нээлттэй үед ч мэдэгдлийг харуулах
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        AnalyticsService.log("notification_open")
        completionHandler()
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        FirebaseBootstrap.configure()
        PushService.shared.start()
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        PushService.shared.setAPNSToken(deviceToken)
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("APNs бүртгэл амжилтгүй: \(error.localizedDescription)")
    }
}

// MARK: - 4. Google Analytics for Firebase

enum AnalyticsService {
    static func log(_ event: String, _ params: [String: Any]? = nil) {
        guard FirebaseBootstrap.isConfigured else { return }
        Analytics.logEvent(event, parameters: params)
    }

    static func screen(_ name: String) {
        log(AnalyticsEventScreenView, [AnalyticsParameterScreenName: name])
    }
}
