import SwiftUI

struct BrandMark: View {
    var size: CGFloat = 40
    var showBorder = true

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x1B222C), Color(hex: 0x0A0D12)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)

            GeometryReader { geometry in
                let w = geometry.size.width
                let h = geometry.size.height
                let c = CGPoint(x: w * 0.5, y: h * 0.5)

                Path { path in
                    path.move(to: CGPoint(x: c.x, y: h * 0.19))
                    path.addLine(to: CGPoint(x: w * 0.80, y: h * 0.36))
                    path.addLine(to: CGPoint(x: c.x, y: h * 0.53))
                    path.addLine(to: CGPoint(x: w * 0.20, y: h * 0.36))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [Arc.accentSoft, Arc.accent],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

                Path { path in
                    path.move(to: CGPoint(x: w * 0.20, y: h * 0.38))
                    path.addLine(to: CGPoint(x: c.x, y: h * 0.55))
                    path.addLine(to: CGPoint(x: c.x, y: h * 0.83))
                    path.addLine(to: CGPoint(x: w * 0.20, y: h * 0.66))
                    path.closeSubpath()
                }
                .fill(Color(hex: 0xC77832))

                Path { path in
                    path.move(to: CGPoint(x: w * 0.80, y: h * 0.38))
                    path.addLine(to: CGPoint(x: c.x, y: h * 0.55))
                    path.addLine(to: CGPoint(x: c.x, y: h * 0.83))
                    path.addLine(to: CGPoint(x: w * 0.80, y: h * 0.66))
                    path.closeSubpath()
                }
                .fill(Color(hex: 0xE09244))

                Path { path in
                    let radius = w * 0.28
                    path.addArc(
                        center: CGPoint(x: c.x, y: h * 0.53),
                        radius: radius,
                        startAngle: .degrees(14),
                        endAngle: .degrees(166),
                        clockwise: false
                    )
                }
                .stroke(Arc.cyan, style: StrokeStyle(lineWidth: max(1.4, w * 0.035), lineCap: .round))
                .opacity(0.9)
            }
            .padding(size * 0.16)
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .strokeBorder(Arc.accent.opacity(showBorder ? 0.22 : 0), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.35), radius: size * 0.16, y: size * 0.06)
    }
}

struct ArcWordmark: View {
    var compact = false

    var body: some View {
        HStack(spacing: compact ? 8 : 10) {
            BrandMark(size: compact ? 28 : 34, showBorder: false)
            VStack(alignment: .leading, spacing: compact ? 0 : 1) {
                Text("Arcsmith")
                    .font(.arc(compact ? 15 : 17, weight: .semibold, rounded: true))
                    .foregroundStyle(Arc.text)
                    .tracking(compact ? 0.2 : 0.4)
                if !compact {
                    Text("弧匠 · PRECISION CAD")
                        .font(.arc(8, weight: .semibold))
                        .foregroundStyle(Arc.textTertiary)
                        .tracking(1.2)
                }
            }
        }
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.arc(10, weight: .semibold))
            .foregroundStyle(Arc.textTertiary)
            .tracking(1.4)
    }
}

struct ArcPill: View {
    let text: String
    var color: Color = Arc.textSecondary
    var filled = false

    var body: some View {
        Text(text)
            .font(.arc(11, weight: .medium, rounded: true))
            .foregroundStyle(color)
            .padding(.horizontal, 9)
            .frame(height: 22)
            .background(
                Capsule()
                    .fill(filled ? color.opacity(0.16) : Color.white.opacity(0.05))
            )
            .overlay(
                Capsule()
                    .strokeBorder(color.opacity(filled ? 0.22 : 0.10), lineWidth: 1)
            )
    }
}

struct ChoiceChip: View {
    let title: String
    var symbol: String?
    let selected: Bool
    var action: () -> Void

    var body: some View {
        Button {
            Haptic.select()
            action()
        } label: {
            HStack(spacing: 6) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 11, weight: .semibold))
                }
                Text(title)
                    .font(.arc(12, weight: .medium, rounded: true))
            }
            .foregroundStyle(selected ? Color(hex: 0x1C1408) : Arc.textSecondary)
            .padding(.horizontal, 11)
            .frame(height: 30)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(selected ? Arc.accent : Color.white.opacity(0.045))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(selected ? Color.clear : Arc.stroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct DividerLine: View {
    var body: some View {
        Rectangle()
            .fill(Arc.stroke)
            .frame(height: 1)
    }
}

struct ToastView: View {
    let toast: ToastMessage

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: toast.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Arc.accent)
            Text(toast.text)
                .font(.arc(13, weight: .medium, rounded: true))
                .foregroundStyle(Arc.text)
        }
        .padding(.horizontal, 15)
        .frame(height: 42)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Arc.strokeStrong, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.4), radius: 18, y: 8)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}

struct EmptySceneHint: View {
    var onAdd: () -> Void
    var onSample: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Arc.accent.opacity(0.09))
                    .frame(width: 62, height: 62)
                Image(systemName: "cube.transparent")
                    .font(.system(size: 25, weight: .light))
                    .foregroundStyle(Arc.accent)
            }
            VStack(spacing: 4) {
                Text("A quiet canvas")
                    .font(.arc(18, weight: .semibold, rounded: true))
                    .foregroundStyle(Arc.text)
                Text("Add your first solid, then refine it with sketches and booleans.")
                    .font(.arc(12))
                    .foregroundStyle(Arc.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 280)
            }
            HStack(spacing: 8) {
                Button("Add a shape", action: onAdd)
                    .buttonStyle(ArcPrimaryButtonStyle(compact: true))
                Button("Load sample", action: onSample)
                    .buttonStyle(ArcSecondaryButtonStyle(compact: true))
            }
        }
        .padding(24)
        .arcPanel(radius: 24)
    }
}
