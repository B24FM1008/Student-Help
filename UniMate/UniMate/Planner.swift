import SwiftUI
import Combine
#if canImport(FirebaseAuth)
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
import FirebaseAnalytics
import FirebaseRemoteConfig
#endif

struct Entry: Identifiable, Codable {
    enum Kind: String, Codable, CaseIterable {
        case assignment = "Даалгавар", lesson = "Хичээл", note = "Тэмдэглэл"
    }
    var id = UUID().uuidString
    var kind: Kind
    var title: String
    var detail: String
    var date: Date
    var done = false
}

@MainActor final class Planner: ObservableObject {
    @Published private(set) var entries: [Entry] = []
    @Published var status = "Энэ төхөөрөмж дээр хадгална"
    @Published var message: String?
    @Published var focus = "Өнөөдрийн нэг зорилгоо сонгоорой."
    @Published var connecting = false
    private let key = "unimate.local.entries.v1"
    #if canImport(FirebaseAuth)
    private var collection: CollectionReference?
    private var listener: ListenerRegistration?
    #endif

    init() {
        if let data = UserDefaults.standard.data(forKey: key) {
            entries = (try? JSONDecoder().decode([Entry].self, from: data)) ?? []
        }
    }

    func connect() async {
        #if canImport(FirebaseAuth)
        guard Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil,
              listener == nil, !connecting else { return }
        connecting = true
        defer { connecting = false }
        if FirebaseApp.app() == nil { FirebaseApp.configure() }
        do {
            let uid: String
            if let user = Auth.auth().currentUser { uid = user.uid }
            else { uid = try await Auth.auth().signInAnonymously().user.uid }
            let records = Firestore.firestore().collection("students").document(uid).collection("planner")
            // Complete each local transfer before removing its device copy.
            // Document IDs remain stable when a transfer is retried.
            let localEntries = collection == nil ? entries : []
            for entry in localEntries { try await records.document(entry.id).setData(fields(entry)) }
            UserDefaults.standard.removeObject(forKey: key)
            collection = records
            listener = records.addSnapshotListener(includeMetadataChanges: true) { [weak self] snapshot, error in
                guard let self else { return }
                if let error {
                    self.message = error.localizedDescription
                    self.status = "Синк хийхэд алдаа гарлаа"
                    self.listener?.remove()
                    self.listener = nil
                    return
                }
                guard let snapshot else { return }
                self.entries = snapshot.documents.compactMap { doc in
                    let d = doc.data()
                    guard let raw = d["kind"] as? String, let kind = Entry.Kind(rawValue: raw),
                          let title = d["title"] as? String, let time = d["date"] as? Timestamp else { return nil }
                    return Entry(id: doc.documentID, kind: kind, title: title, detail: d["detail"] as? String ?? "",
                                 date: time.dateValue(), done: d["done"] as? Bool ?? false)
                }
                self.status = snapshot.metadata.hasPendingWrites ? "Илгээхийг хүлээж байна" :
                    (snapshot.metadata.isFromCache ? "Хадгалсан хуулбар" : "Firebase-тэй синк хийсэн")
            }
            let config = RemoteConfig.remoteConfig()
            config.setDefaults(["focus_message": focus as NSString])
            Task {
                _ = try? await config.fetchAndActivate()
                let value: String? = config.configValue(forKey: "focus_message").stringValue
                if let value, !value.isEmpty { focus = value }
            }
        } catch { message = error.localizedDescription }
        #endif
    }

    #if canImport(FirebaseAuth)
    private func fields(_ e: Entry) -> [String: Any] {
        ["kind": e.kind.rawValue, "title": e.title, "detail": e.detail, "date": Timestamp(date: e.date), "done": e.done]
    }
    #endif

    func save(_ entry: Entry) {
        #if canImport(FirebaseAuth)
        if let collection {
            collection.document(entry.id).setData(fields(entry)) { [weak self] error in
                if let error { self?.message = error.localizedDescription }
            }
            Analytics.logEvent("planner_item_saved", parameters: ["item_type": entry.kind.rawValue])
            return
        }
        #endif
        entries.removeAll { $0.id == entry.id }
        entries.append(entry)
        persist()
    }

    func remove(_ entry: Entry) {
        #if canImport(FirebaseAuth)
        if let collection {
            collection.document(entry.id).delete { [weak self] error in
                if let error { self?.message = error.localizedDescription }
            }
            return
        }
        #endif
        entries.removeAll { $0.id == entry.id }
        persist()
    }

    private func persist() {
        do { UserDefaults.standard.set(try JSONEncoder().encode(entries), forKey: key) }
        catch { message = error.localizedDescription }
    }
}
