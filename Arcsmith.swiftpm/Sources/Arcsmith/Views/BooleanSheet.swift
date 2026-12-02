import SwiftUI

struct BooleanSheet: View {
    @ObservedObject var model: CADModel
    @Environment(\.dismiss) private var dismiss
    @State private var operation: BooleanOperation = .subtract
    @State private var toolID: UUID?

    private var candidates: [CADBody] {
        model.project.bodies.filter { $0.id != model.selectedBodyID }
    }

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader(
                title: "Boolean",
                subtitle: "Combine two solids with the local mesh kernel.",
                onClose: { dismiss() }
            )
            DividerLine()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    targetCard
                    operationPicker
                    toolPicker
                    if let tool = toolID.flatMap({ model.body(with: $0) }), let target = model.selectedBody {
                        resultSummary(target: target, tool: tool)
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
                    guard let toolID else { return }
                    if model.applyBoolean(operation, toolID: toolID) {
                        dismiss()
                    }
                } label: {
                    Label(operation.title, systemImage: operation.symbol)
                }
                .buttonStyle(ArcPrimaryButtonStyle())
                .disabled(toolID == nil || model.selectedBody == nil)
                .opacity(toolID == nil || model.selectedBody == nil ? 0.4 : 1)
            }
            .padding(16)
        }
        .background(Arc.backgroundRaised)
        .presentationDetents([.height(610)])
        .presentationDragIndicator(.visible)
        .onAppear {
            if toolID == nil { toolID = candidates.first?.id }
        }
    }

    private var targetCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionLabel(text: "Target")
            if let target = model.selectedBody {
                HStack(spacing: 10) {
                    Circle()
                        .fill(target.color.color)
                        .frame(width: 12, height: 12)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(target.name)
                            .font(.arc(12, weight: .semibold, rounded: true))
                            .foregroundStyle(Arc.text)
                        Text("\(target.triangleCount.formatted()) triangles")
                            .font(.arcMono(9))
                            .foregroundStyle(Arc.textTertiary)
                    }
                    Spacer()
                    Image(systemName: "scope")
                        .font(.system(size: 12))
                        .foregroundStyle(Arc.accent)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Arc.accent.opacity(0.07)))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Arc.accent.opacity(0.22), lineWidth: 1)
                )
            } else {
                Text("Select a body in the viewport first. That body becomes the target.")
                    .font(.arc(11))
                    .foregroundStyle(Arc.accent)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Arc.accent.opacity(0.07)))
            }
        }
    }

    private var operationPicker: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionLabel(text: "Operation")
            HStack(spacing: 7) {
                ForEach(BooleanOperation.allCases) { item in
                    ChoiceChip(title: item.title, symbol: item.symbol, selected: operation == item) {
                        operation = item
                    }
                }
            }
            Text(operation.shortDescription)
                .font(.arc(10))
                .foregroundStyle(Arc.textTertiary)
        }
    }

    private var toolPicker: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionLabel(text: "Tool body")
            if candidates.isEmpty {
                Text("Add another solid to use as the tool.")
                    .font(.arc(11))
                    .foregroundStyle(Arc.textTertiary)
                    .padding(.vertical, 6)
            } else {
                VStack(spacing: 4) {
                    ForEach(candidates) { body in
                        Button {
                            toolID = body.id
                            Haptic.select()
                        } label: {
                            HStack(spacing: 9) {
                                Circle()
                                    .fill(body.color.color)
                                    .frame(width: 9, height: 9)
                                Text(body.name)
                                    .font(.arc(11, weight: .medium, rounded: true))
                                    .foregroundStyle(Arc.text)
                                    .lineLimit(1)
                                Spacer()
                                Text("\(body.triangleCount.formatted())")
                                    .font(.arcMono(9))
                                    .foregroundStyle(Arc.textTertiary)
                                Image(systemName: toolID == body.id ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(toolID == body.id ? Arc.accent : Arc.textTertiary)
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(toolID == body.id ? Color.white.opacity(0.06) : Color.clear)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func resultSummary(target: CADBody, tool: CADBody) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
                .font(.system(size: 11))
                .foregroundStyle(Arc.textTertiary)
            Text("\(target.name) \(operation == .subtract ? "−" : "+") \(tool.name)")
                .font(.arc(10))
                .foregroundStyle(Arc.textSecondary)
                .lineLimit(1)
            Spacer()
            Text("≈ \(max(0, target.triangleCount + tool.triangleCount).formatted()) tris input")
                .font(.arcMono(9))
                .foregroundStyle(Arc.textTertiary)
        }
    }
}
