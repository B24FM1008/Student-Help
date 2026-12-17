import SwiftUI

@main struct UniMateApp: App {
    @StateObject private var planner = Planner()
    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(planner).task { await planner.connect() }
        }
    }
}
