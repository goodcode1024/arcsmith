import SwiftUI

@ViewBuilder
func sheetHeader(title: String, subtitle: String, onClose: (() -> Void)? = nil) -> some View {
    HStack(spacing: 12) {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.arc(20, weight: .semibold, rounded: true))
                .foregroundStyle(Arc.text)
            Text(subtitle)
                .font(.arc(11))
                .foregroundStyle(Arc.textSecondary)
        }
        Spacer()
        if let onClose {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Arc.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(Color.white.opacity(0.06)))
            }
            .buttonStyle(.plain)
        }
    }
    .padding(.horizontal, 20)
    .padding(.top, 20)
    .padding(.bottom, 16)
}

struct ParameterSlider: View {
    let title: String
    let unit: String
    @Binding var value: Float
    let range: ClosedRange<Float>

    var body: some View {
        VStack(spacing: 5) {
            HStack {
                Text(title)
                    .font(.arc(11, weight: .medium))
                    .foregroundStyle(Arc.textSecondary)
                Spacer()
                Text(String(format: "%.1f %@", value, unit))
                    .font(.arcMono(10))
                    .foregroundStyle(Arc.text)
            }
            Slider(value: $value, in: range)
                .tint(Arc.accent)
        }
    }
}

struct PrimitiveSheet: View {
    @ObservedObject var model: CADModel
    @Environment(\.dismiss) private var dismiss
    @State private var kind: PrimitiveKind = .box
    @State private var parameters = PrimitiveParameters()

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader(
                title: "Add a solid",
                subtitle: "Parametric primitives, ready for direct editing.",
                onClose: { dismiss() }
            )
            DividerLine()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    HStack(spacing: 8) {
                        ForEach(PrimitiveKind.allCases) { item in
                            Button {
                                kind = item
                                Haptic.select()
                            } label: {
                                VStack(spacing: 8) {
                                    Image(systemName: item.symbol)
                                        .font(.system(size: 22, weight: .light))
                                        .frame(height: 26)
                                    Text(item.title)
                                        .font(.arc(9, weight: .medium, rounded: true))
                                        .lineLimit(1)
                                }
                                .foregroundStyle(kind == item ? Arc.accent : Arc.textSecondary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 66)
                                .background(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(kind == item ? Arc.accent.opacity(0.10) : Color.white.opacity(0.035))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .strokeBorder(
                                            kind == item ? Arc.accent.opacity(0.5) : Arc.stroke,
                                            lineWidth: 1
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(spacing: 16) {
                        switch kind {
                        case .box:
                            ParameterSlider(title: "Width", unit: "mm", value: $parameters.width, range: 1...200)
                            ParameterSlider(title: "Height", unit: "mm", value: $parameters.height, range: 1...200)
                            ParameterSlider(title: "Depth", unit: "mm", value: $parameters.depth, range: 1...200)
                        case .cylinder:
                            ParameterSlider(title: "Radius", unit: "mm", value: $parameters.radius, range: 1...100)
                            ParameterSlider(title: "Height", unit: "mm", value: $parameters.height, range: 1...200)
                        case .sphere:
                            ParameterSlider(title: "Radius", unit: "mm", value: $parameters.radius, range: 1...100)
                        case .cone:
                            ParameterSlider(title: "Radius", unit: "mm", value: $parameters.radius, range: 1...100)
                            ParameterSlider(title: "Height", unit: "mm", value: $parameters.height, range: 1...200)
                        case .torus:
                            ParameterSlider(title: "Major radius", unit: "mm", value: $parameters.radius, range: 3...100)
                            ParameterSlider(title: "Tube radius", unit: "mm", value: $parameters.minorRadius, range: 0.5...30)
                        }
                    }

                    HStack(spacing: 10) {
                        Image(systemName: "cube.transparent")
                            .font(.system(size: 16, weight: .light))
                            .foregroundStyle(Arc.cyan)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Arc.cyan.opacity(0.09)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Smooth by default")
                                .font(.arc(11, weight: .medium))
                                .foregroundStyle(Arc.text)
                            Text("Primitives use 48–96 segments and a crisp edge overlay.")
                                .font(.arc(10))
                                .foregroundStyle(Arc.textTertiary)
                        }
                        Spacer()
                    }
                }
                .padding(20)
            }
            DividerLine()
            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(ArcSecondaryButtonStyle())
                Spacer()
                Button {
                    if model.addPrimitive(kind, parameters: parameters) != nil {
                        dismiss()
                    }
                } label: {
                    Label("Add \(kind.title)", systemImage: "plus")
                }
                .buttonStyle(ArcPrimaryButtonStyle())
            }
            .padding(16)
        }
        .background(Arc.backgroundRaised)
        .presentationDetents([.height(610)])
        .presentationDragIndicator(.visible)
    }
}
