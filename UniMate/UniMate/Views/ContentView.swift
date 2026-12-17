import SwiftUI

enum AppTab: Int, CaseIterable {
    case home, schedule, tasks, attendance, more

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .schedule: return "calendar"
        case .tasks: return "doc.text"
        case .attendance: return "person.crop.circle.badge.checkmark"
        case .more: return "square.grid.2x2"
        }
    }
}

struct ContentView: View {
    @State private var tab: AppTab = .home

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .home: HomeView(tab: $tab)
                case .schedule: ScheduleView()
                case .tasks: AssignmentsView()
                case .attendance: AttendanceView()
                case .more: MoreView()
                }
            }
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 76) }

            FloatingTabBar(selection: $tab)
                .padding(.bottom, 6)
        }
        .tint(Theme.ink)
        .environment(\.locale, .mn)
        .task { await ReminderManager.requestAuthorization() }
        .onChange(of: tab) { _, newTab in
            AnalyticsService.screen(String(describing: newTab))
        }
    }
}

/// Inspo-гийн доод хэсгийн хөвөгч таб: сонгогдсон нь хар дугуй.
struct FloatingTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 10) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.snappy) { selection = tab }
                } label: {
                    Image(systemName: tab.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(selection == tab ? .white : Theme.ink.opacity(0.6))
                        .frame(width: selection == tab ? 56 : 46, height: selection == tab ? 56 : 46)
                        .background(selection == tab ? Theme.ink : Theme.background, in: Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background(.white, in: Capsule())
        .shadow(color: .black.opacity(0.08), radius: 16, y: 6)
    }
}
