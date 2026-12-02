import SwiftUI
import UIKit

enum Arc {
    static let background = Color(hex: 0x080A0E)
    static let backgroundRaised = Color(hex: 0x0D1117)
    static let panel = Color(hex: 0x11161E)
    static let panelRaised = Color(hex: 0x171E28)
    static let stroke = Color.white.opacity(0.075)
    static let strokeStrong = Color.white.opacity(0.14)
    static let text = Color(hex: 0xF2F4F7)
    static let textSecondary = Color(hex: 0x98A2B3)
    static let textTertiary = Color(hex: 0x667085)
    static let accent = Color(hex: 0xFFB35C)
    static let accentSoft = Color(hex: 0xFFD7A8)
    static let cyan = Color(hex: 0x6FE7DD)
    static let danger = Color(hex: 0xFF6B6B)
    static let success = Color(hex: 0x7BD88F)
    static let grid = Color(hex: 0x2A323D)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(red: red, green: green, blue: blue, opacity: alpha)
    }
}

extension Font {
    static func arc(_ size: CGFloat, weight: Font.Weight = .regular, rounded: Bool = false) -> Font {
        .system(size: size, weight: weight, design: rounded ? .rounded : .default)
    }

    static func arcMono(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

struct PanelBackground: ViewModifier {
    var radius: CGFloat = 22
    var raised: Bool = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(raised ? Arc.panelRaised : Arc.panel)
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.035), Color.clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Arc.stroke, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.28), radius: 22, y: 10)
    }
}

extension View {
    func arcPanel(radius: CGFloat = 22, raised: Bool = false) -> some View {
        modifier(PanelBackground(radius: radius, raised: raised))
    }

    func arcGlow(_ color: Color = Arc.accent, radius: CGFloat = 18) -> some View {
        shadow(color: color.opacity(0.35), radius: radius)
    }
}

struct ArcPrimaryButtonStyle: ButtonStyle {
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.arc(compact ? 13 : 14, weight: .semibold, rounded: true))
            .foregroundStyle(Color(hex: 0x1C1408))
            .padding(.horizontal, compact ? 14 : 20)
            .frame(height: compact ? 34 : 44)
            .background(
                RoundedRectangle(cornerRadius: compact ? 10 : 13, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Arc.accentSoft, Arc.accent],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .shadow(color: Arc.accent.opacity(configuration.isPressed ? 0.1 : 0.28), radius: 14, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct ArcSecondaryButtonStyle: ButtonStyle {
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.arc(compact ? 13 : 14, weight: .medium, rounded: true))
            .foregroundStyle(Arc.text)
            .padding(.horizontal, compact ? 13 : 18)
            .frame(height: compact ? 34 : 42)
            .background(
                RoundedRectangle(cornerRadius: compact ? 10 : 13, style: .continuous)
                    .fill(Color.white.opacity(configuration.isPressed ? 0.12 : 0.065))
            )
            .overlay(
                RoundedRectangle(cornerRadius: compact ? 10 : 13, style: .continuous)
                    .strokeBorder(Arc.stroke, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct ArcIconButtonStyle: ButtonStyle {
    var selected = false
    var size: CGFloat = 34

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(selected ? Color(hex: 0x1C1408) : Arc.textSecondary)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? Arc.accent : Color.white.opacity(configuration.isPressed ? 0.12 : 0.0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(selected ? Color.clear : Arc.stroke, lineWidth: 1)
            )
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct Haptic {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func select() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
