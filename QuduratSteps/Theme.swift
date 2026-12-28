import SwiftUI
import UIKit

enum T {
    static let teal = Color(red: 0.04, green: 0.45, blue: 0.38)
    static let tealDark = Color(red: 0.02, green: 0.32, blue: 0.27)
    static let cream = Color(red: 0.98, green: 0.96, blue: 0.92)
    static let ink = Color(red: 0.10, green: 0.16, blue: 0.14)
    static let coral = Color(red: 0.96, green: 0.36, blue: 0.45)
    static let amber = Color(red: 0.95, green: 0.65, blue: 0.15)
    static let sky = Color(red: 0.20, green: 0.55, blue: 0.85)
    static let lilac = Color(red: 0.55, green: 0.45, blue: 0.90)
    static let peach = Color(red: 0.96, green: 0.62, blue: 0.38)
    static let soft = Color(red: 0.88, green: 0.95, blue: 0.92)
    static func bg(_ scheme: ColorScheme) -> Color { scheme == .dark ? Color(red: 0.05, green: 0.11, blue: 0.10) : cream }
    static func card(_ scheme: ColorScheme) -> Color { scheme == .dark ? Color(red: 0.10, green: 0.19, blue: 0.17) : .white }
    static func text(_ scheme: ColorScheme) -> Color { scheme == .dark ? .white : ink }
    static func muted(_ scheme: ColorScheme) -> Color { scheme == .dark ? Color.white.opacity(0.65) : Color(red: 0.35, green: 0.41, blue: 0.38) }
}

func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
    UIImpactFeedbackGenerator(style: style).impactOccurred()
}
func hapticSuccess() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
func hapticError() { UINotificationFeedbackGenerator().notificationOccurred(.error) }

struct PrimaryButton: View {
    let title: String
    var color: Color = T.teal
    let action: () -> Void
    var body: some View {
        Button(action: { haptic(.light); action() }) {
            Text(title).font(.headline).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 16)
                .background(color, in: RoundedRectangle(cornerRadius: 18))
                .shadow(color: color.opacity(0.35), radius: 0, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct Mascot: View {
    var size: CGFloat = 90
    var body: some View {
        Image("OwlMascot").resizable().scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }
}

struct Chip: View {
    let text: String
    var bg: Color = T.soft
    var fg: Color = T.tealDark
    var body: some View {
        Text(text).font(.caption.bold()).foregroundStyle(fg)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(bg, in: Capsule())
    }
}

struct ConfettiView: View {
    @State private var animate = false
    let colors: [Color] = [T.coral, T.amber, T.sky, T.lilac, T.peach, T.teal]
    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<42, id: \.self) { i in
                    Circle().fill(colors[i % colors.count])
                        .frame(width: 9, height: 9)
                        .position(x: geo.size.width * CGFloat((i * 37) % 100) / 100,
                                  y: animate ? geo.size.height * CGFloat((i * 53) % 90) / 100 : -20)
                        .opacity(animate ? 0.95 : 0)
                        .animation(.spring(response: 1.1, dampingFraction: 0.75).delay(Double(i % 10) * 0.05), value: animate)
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { animate = true }
        .accessibilityHidden(true)
    }
}

struct RingView: View {
    let value: Double // 0...1
    let label: String
    @State private var shown: Double = 0
    var body: some View {
        ZStack {
            Circle().stroke(T.soft, lineWidth: 16)
            Circle().trim(from: 0, to: shown)
                .stroke(T.teal, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(label).font(.system(size: 44, weight: .bold, design: .rounded))
        }
        .frame(width: 150, height: 150)
        .onAppear { withAnimation(.spring(response: 1.2, dampingFraction: 0.8)) { shown = min(max(value, 0), 1) } }
        .accessibilityLabel(label)
    }
}
