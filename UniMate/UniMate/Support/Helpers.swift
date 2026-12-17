import SwiftUI

extension Locale {
    static let mn = Locale(identifier: "mn_MN")
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

/// Inspo-гийн дагуу зөөлөн pastel өнгөнүүд.
enum Theme {
    static let background = Color(hex: "#F4F3F8")
    static let card = Color.white
    static let ink = Color(hex: "#16161A")
    static let muted = Color(hex: "#8A8A96")
    static let lavender = Color(hex: "#DCD5F5")
    static let mint = Color(hex: "#D3E6DF")
    static let butter = Color(hex: "#F8EBB2")
    static let pink = Color(hex: "#F6D5E5")
    static let sky = Color(hex: "#D6E3F8")
    static let peach = Color(hex: "#F9DCC8")
    static let accent = Color(hex: "#9B8AE0")

    static func title(_ size: CGFloat = 32) -> Font { .system(size: size, weight: .bold, design: .rounded) }
}

enum Palette {
    static let courseColors = ["#DCD5F5", "#D3E6DF", "#F8EBB2", "#F6D5E5", "#D6E3F8", "#F9DCC8", "#E3E3E8", "#CFE8F2"]
}

/// Гарагийн нэр. Calendar-ийн weekday: 1 = Ням, 2 = Даваа ... 7 = Бямба.
enum Weekday {
    static let ordered = [2, 3, 4, 5, 6, 7, 1]

    static func name(_ weekday: Int) -> String {
        switch weekday {
        case 1: return "Ням"
        case 2: return "Даваа"
        case 3: return "Мягмар"
        case 4: return "Лхагва"
        case 5: return "Пүрэв"
        case 6: return "Баасан"
        case 7: return "Бямба"
        default: return "?"
        }
    }

    static func short(_ weekday: Int) -> String {
        String(name(weekday).prefix(2))
    }

    static var today: Int { Calendar.current.component(.weekday, from: .now) }
}

enum TimeUtil {
    /// Өдрийн эхнээс хойшх минутыг "08:30" болгоно.
    static func text(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    static func date(fromMinutes minutes: Int) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
    }

    static func minutes(from date: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    static var nowMinutes: Int { minutes(from: .now) }

    static func dueText(_ date: Date) -> String {
        let seconds = date.timeIntervalSinceNow
        if seconds < 0 { return "Хугацаа хэтэрсэн" }
        let hours = Int(seconds / 3600)
        if hours < 1 { return "\(max(1, Int(seconds / 60))) минут үлдсэн" }
        if hours < 24 { return "\(hours) цаг үлдсэн" }
        return "\(hours / 24) хоног үлдсэн"
    }

    static func dueColor(_ date: Date) -> Color {
        let seconds = date.timeIntervalSinceNow
        if seconds < 0 { return .red }
        if seconds < 86_400 { return .orange }
        if seconds < 3 * 86_400 { return .yellow }
        return .green
    }

    static func shortDateTime(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(.mn))
    }

    static func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.year().month(.abbreviated).day().weekday(.abbreviated).locale(.mn))
    }
}

// MARK: - Дахин ашиглах UI хэсгүүд (inspo загвар)

/// Том, хоёр мөр гарчиг: "Your Progress Today" маягийн.
struct BigTitle: View {
    let text: String
    var body: some View {
        Text(text)
            .font(Theme.title(32))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Цагаан дугуй icon товч (хонх, хайлт, буцах).
struct CircleIcon: View {
    let systemName: String
    var filled: Bool = false
    var size: CGFloat = 44
    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.38, weight: .semibold))
            .foregroundStyle(filled ? .white : Theme.ink)
            .frame(width: size, height: size)
            .background(filled ? Theme.ink : Theme.card, in: Circle())
    }
}

/// Хар дугуй ↗ сум.
struct ArrowBadge: View {
    var size: CGFloat = 34
    var body: some View {
        Image(systemName: "arrow.up.right")
            .font(.system(size: size * 0.4, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Theme.ink, in: Circle())
    }
}

/// Хар pill товч ("Get Started").
struct PillButtonStyle: ButtonStyle {
    var dark = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(dark ? .white : Theme.ink)
            .padding(.horizontal, 20)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background(dark ? Theme.ink : Theme.card, in: Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// "Lessons / Forum / Add. classes" маягийн сонголтын chip-ууд.
struct ChipPicker<T: Hashable>: View {
    let options: [(T, String)]
    @Binding var selection: T
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options.indices, id: \.self) { i in
                    let value = options[i].0
                    Button {
                        withAnimation(.snappy) { selection = value }
                    } label: {
                        Text(options[i].1)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(selection == value ? .white : Theme.ink)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 11)
                            .background(selection == value ? Theme.ink : Theme.card, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

/// Pastel өнгөтэй том бөөрөнхий карт.
struct PastelCard<Content: View>: View {
    var color: Color = Theme.card
    var padding: CGFloat = 18
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

struct SectionHeader: View {
    let title: String
    var action: String? = nil
    var onTap: (() -> Void)? = nil
    var body: some View {
        HStack {
            Text(title).font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
            Spacer()
            if let action {
                Button(action) { onTap?() }
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
        }
    }
}

/// "Lessons 60 / Hours 32" маягийн статистик карт.
struct StatTile: View {
    let icon: String
    let label: String
    let value: String
    let color: Color
    var body: some View {
        PastelCard(color: color, padding: 14) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 30, height: 30)
                        .background(.white, in: Circle())
                    Text(label).font(.system(size: 13, weight: .medium, design: .rounded))
                }
                HStack(alignment: .bottom) {
                    Text(value).font(Theme.title(30))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .bold))
                        .frame(width: 32, height: 32)
                        .background(.white, in: Circle())
                }
            }
            .foregroundStyle(Theme.ink)
        }
    }
}

/// Ташуу судалтай дэвсгэр (Progress багануудын хоосон хэсэг).
struct HatchPattern: View {
    var body: some View {
        Canvas { ctx, size in
            var path = Path()
            var x: CGFloat = -size.height
            while x < size.width {
                path.move(to: CGPoint(x: x, y: size.height))
                path.addLine(to: CGPoint(x: x + size.height, y: 0))
                x += 7
            }
            ctx.stroke(path, with: .color(.black.opacity(0.07)), lineWidth: 1.2)
        }
        .background(Color.white.opacity(0.55))
    }
}

/// Босоо progress багана (ирцийн хувь).
struct ProgressColumn: View {
    let value: Double      // 0...1
    let label: String
    let caption: String
    let color: Color
    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                ZStack(alignment: .bottom) {
                    HatchPattern()
                    VStack(spacing: 6) {
                        Text(caption)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Theme.ink, in: Capsule())
                        Spacer(minLength: 0)
                    }
                    .frame(height: max(44, geo.size.height * value))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .background(color, in: Capsule())
                }
                .clipShape(Capsule())
            }
            Text(label)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .lineLimit(1)
                .foregroundStyle(Theme.ink)
        }
    }
}

struct EmptyHint: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 14, design: .rounded))
            .foregroundStyle(Theme.muted)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 14)
    }
}

/// Жагсаалтын формыг pastel дэвсгэр дээр харуулах.
extension View {
    func uniScreen() -> some View {
        self.scrollContentBackground(.hidden).background(Theme.background.ignoresSafeArea())
    }
}
