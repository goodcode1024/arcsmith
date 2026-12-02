import SwiftUI

struct ContextBar: View {
    @ObservedObject var model: CADModel
    var onAdd: () -> Void
    var onExtrude: () -> Void

    var body: some View {
        Group {
            if model.isSketching {
                sketchBar
            } else if model.activeTool == .measure {
                measureBar
            } else {
                selectBar
            }
        }
        .frame(maxWidth: 820)
        .arcPanel(radius: 18)
    }

    private var sketchBar: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(Arc.cyan)
                        .frame(width: 5, height: 5)
                    Text("SKETCH")
                        .font(.arc(9, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(Arc.cyan)
                }

                Rectangle()
                    .fill(Arc.stroke)
                    .frame(width: 1, height: 16)

                ForEach(SketchPlane.allCases) { plane in
                    ChoiceChip(
                        title: plane.title,
                        symbol: plane.symbol,
                        selected: model.sketchDraft?.plane == plane
                    ) {
                        model.setSketchPlane(plane)
                        switch plane {
                        case .ground:
                            model.requestCamera(.iso)
                        case .front:
                            model.requestCamera(.front)
                        case .side:
                            model.requestCamera(.right)
                        }
                    }
                }

                Spacer(minLength: 4)

                Button {
                    model.undoLastSketchShape()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .buttonStyle(ArcIconButtonStyle(size: 30))
                .disabled(model.sketchDraft?.shapes.isEmpty ?? true)
                .opacity((model.sketchDraft?.shapes.isEmpty ?? true) ? 0.35 : 1)

                Button {
                    model.clearSketch()
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(ArcIconButtonStyle(size: 30))
                .disabled(model.sketchDraft?.shapes.isEmpty ?? true)
                .opacity((model.sketchDraft?.shapes.isEmpty ?? true) ? 0.35 : 1)

                Button("Exit") {
                    model.finishSketch()
                }
                .buttonStyle(ArcSecondaryButtonStyle(compact: true))
            }

            HStack(spacing: 8) {
                ForEach(SketchTool.allCases) { tool in
                    ChoiceChip(title: tool.title, symbol: tool.symbol, selected: model.sketchDraft?.tool == tool) {
                        model.setSketchTool(tool)
                    }
                }

                Text(model.sketchDraft?.tool.instruction ?? "")
                    .font(.arc(10))
                    .foregroundStyle(Arc.textTertiary)
                    .lineLimit(1)
                    .padding(.leading, 3)

                Spacer(minLength: 8)

                Button {
                    onExtrude()
                } label: {
                    Label("Extrude", systemImage: "arrow.up.to.line.compact")
                        .font(.arc(12, weight: .semibold, rounded: true))
                }
                .buttonStyle(ArcPrimaryButtonStyle(compact: true))
                .disabled(!(model.sketchDraft?.hasClosedProfile ?? false))
                .opacity((model.sketchDraft?.hasClosedProfile ?? false) ? 1 : 0.4)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    private var measureBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "ruler")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Arc.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(model.measurement.formatted ?? "Measure a distance")
                    .font(.arc(13, weight: .semibold, rounded: true))
                    .foregroundStyle(Arc.text)
                Text(model.measurement.points.isEmpty ? "Tap a surface or the grid to place the first point." : "Tap a second point. Measurements stay in millimetres.")
                    .font(.arc(10))
                    .foregroundStyle(Arc.textTertiary)
            }
            Spacer()
            if !model.measurement.points.isEmpty {
                Button("Clear") {
                    model.clearMeasurement()
                }
                .buttonStyle(ArcSecondaryButtonStyle(compact: true))
            }
            Button("Done") {
                model.setTool(.select)
            }
            .buttonStyle(ArcPrimaryButtonStyle(compact: true))
        }
        .padding(.horizontal, 16)
        .frame(height: 58)
    }

    private var selectBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "hand.draw")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Arc.textTertiary)
            Text("Drag to orbit  ·  Pinch to zoom  ·  Two fingers to pan")
                .font(.arc(11))
                .foregroundStyle(Arc.textTertiary)
                .lineLimit(1)

            Rectangle()
                .fill(Arc.stroke)
                .frame(width: 1, height: 16)
                .padding(.horizontal, 2)

            ForEach([CameraPreset.iso, .top, .front, .right], id: \.id) { preset in
                Button(preset.title) {
                    model.requestCamera(preset)
                }
                .font(.arc(10, weight: .medium, rounded: true))
                .foregroundStyle(Arc.textSecondary)
                .buttonStyle(.plain)
            }

            Spacer(minLength: 8)

            HStack(spacing: 4) {
                Image(systemName: "pencil.tip")
                    .font(.system(size: 10))
                Text("Pencil: double-tap to sketch")
                    .font(.arc(9))
            }
            .foregroundStyle(Arc.cyan.opacity(0.85))
            .lineLimit(1)

            Button {
                onAdd()
            } label: {
                Label("Add solid", systemImage: "plus")
                    .font(.arc(12, weight: .semibold, rounded: true))
            }
            .buttonStyle(ArcPrimaryButtonStyle(compact: true))
        }
        .padding(.horizontal, 16)
        .frame(height: 54)
    }
}
