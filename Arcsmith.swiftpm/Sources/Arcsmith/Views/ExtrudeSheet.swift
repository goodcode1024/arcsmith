import SwiftUI

enum ExtrudeOperation: String, CaseIterable, Identifiable {
    case newBody
    case union
    case subtract
    case intersect

    var id: String { rawValue }

    var title: String {
        switch self {
        case .newBody: return "New body"
        case .union: return "Union"
        case .subtract: return "Subtract"
        case .intersect: return "Intersect"
        }
    }

    var boolean: BooleanOperation? {
        switch self {
        case .newBody: return nil
        case .union: return .union
        case .subtract: return .subtract
        case .intersect: return .intersect
        }
    }
}

struct ExtrudeSheet: View {
    @ObservedObject var model: CADModel
    @Environment(\.dismiss) private var dismiss
    @State private var distance: Float = 24
    @State private var symmetric = false
    @State private var operation: ExtrudeOperation = .newBody

    private var profiles: Int { model.sketchDraft?.profiles.count ?? 0 }

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader(title: "Extrude", subtitle: "Turn the closed sketch profile into a solid.")
            DividerLine()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(Arc.cyan.opacity(0.10))
                                .frame(width: 48, height: 48)
                            Image(systemName: "square.3.layers.3d")
                                .font(.system(size: 19, weight: .light))
                                .foregroundStyle(Arc.cyan)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(profiles) closed profile\(profiles == 1 ? "" : "s")")
                                .font(.arc(13, weight: .semibold, rounded: true))
                                .foregroundStyle(Arc.text)
                            Text(model.sketchDraft?.plane.title ?? "Ground")
                                .font(.arc(10))
                                .foregroundStyle(Arc.textTertiary)
                        }
                        Spacer()
                    }

                    VStack(alignment: .leading, spacing: 9) {
                        HStack {
                            SectionLabel(text: "Distance")
                            Spacer()
                            Text(String(format: "%.1f mm", distance))
                                .font(.arcMono(11))
                                .foregroundStyle(Arc.accent)
                        }
                        Slider(value: $distance, in: 1...160)
                            .tint(Arc.accent)
                        Toggle(isOn: $symmetric) {
                            Text("Symmetric about plane")
                                .font(.arc(11))
                                .foregroundStyle(Arc.textSecondary)
                        }
                        .tint(Arc.accent)
                    }

                    VStack(alignment: .leading, spacing: 9) {
                        SectionLabel(text: "Result")
                        HStack(spacing: 7) {
                            ForEach(ExtrudeOperation.allCases) { op in
                                ChoiceChip(title: op.title, selected: operation == op) {
                                    operation = op
                                }
                            }
                        }
                        if operation != .newBody {
                            if let target = model.selectedBody {
                                Text("Applies to \(target.name). The selection becomes the result body.")
                                    .font(.arc(10))
                                    .foregroundStyle(Arc.textTertiary)
                            } else {
                                Text("Select a target body first, or choose New body.")
                                    .font(.arc(10))
                                    .foregroundStyle(Arc.accent)
                            }
                        }
                    }

                    HStack(spacing: 9) {
                        Image(systemName: "info.circle")
                            .font(.system(size: 11))
                            .foregroundStyle(Arc.textTertiary)
                        Text("Extrusions run the local mesh kernel. No network or cloud service is involved.")
                            .font(.arc(10))
                            .foregroundStyle(Arc.textTertiary)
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
                    if model.extrudeSketch(distance: distance, symmetric: symmetric, operation: operation.boolean) {
                        dismiss()
                    }
                } label: {
                    Label("Create solid", systemImage: "checkmark")
                }
                .buttonStyle(ArcPrimaryButtonStyle())
                .disabled(profiles == 0 || (operation != .newBody && model.selectedBody == nil))
                .opacity(profiles == 0 || (operation != .newBody && model.selectedBody == nil) ? 0.4 : 1)
            }
            .padding(16)
        }
        .background(Arc.backgroundRaised)
        .presentationDetents([.height(560)])
        .presentationDragIndicator(.visible)
    }
}
