import SwiftUI

struct ToolRail: View {
    @ObservedObject var model: CADModel
    var onShapes: () -> Void
    var onBooleans: () -> Void
    var onHelp: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            railTool(.select)
            railTool(.sketch)
            railTool(.measure)

            railDivider

            railAction(title: "Solid", symbol: "cube", action: onShapes)
            railAction(title: "Boolean", symbol: "circle.grid.cross", action: onBooleans)

            Spacer(minLength: 12)

            Button(action: onHelp) {
                VStack(spacing: 4) {
                    Image(systemName: "questionmark")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Help")
                        .font(.arc(8, weight: .semibold))
                }
                .foregroundStyle(Arc.textTertiary)
                .frame(width: 48, height: 46)
            }
            .buttonStyle(.plain)

            VStack(spacing: 3) {
                Image(systemName: "pencil.tip")
                    .font(.system(size: 12, weight: .medium))
                Text("PENCIL")
                    .font(.arc(7, weight: .bold))
                    .tracking(0.6)
            }
            .foregroundStyle(Arc.cyan.opacity(0.8))
            .padding(.bottom, 10)
            .accessibilityLabel("Apple Pencil ready")
        }
        .padding(.vertical, 12)
        .frame(width: 64)
        .frame(maxHeight: 520)
        .arcPanel(radius: 27)
    }

    private func railTool(_ tool: EditorTool) -> some View {
        Button {
            Haptic.tap()
            model.setTool(tool)
            if tool == .sketch {
                model.requestCamera(model.sketchDraft?.plane == .front ? .front : (model.sketchDraft?.plane == .side ? .right : .iso))
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tool.symbol)
                    .font(.system(size: 16, weight: .semibold))
                Text(tool.title)
                    .font(.arc(8, weight: .semibold))
            }
            .foregroundStyle(model.activeTool == tool ? Color(hex: 0x1C1408) : Arc.textSecondary)
            .frame(width: 48, height: 50)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(model.activeTool == tool ? Arc.accent : Color.clear)
            )
            .overlay(alignment: .leading) {
                if model.activeTool == tool {
                    Capsule()
                        .fill(Color.white.opacity(0.55))
                        .frame(width: 2, height: 18)
                        .offset(x: -6)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tool.title)
    }

    private func railAction(title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptic.tap()
            action()
        } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .semibold))
                Text(title)
                    .font(.arc(8, weight: .semibold))
            }
            .foregroundStyle(Arc.textSecondary)
            .frame(width: 48, height: 48)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private var railDivider: some View {
        Rectangle()
            .fill(Arc.stroke)
            .frame(width: 30, height: 1)
            .padding(.vertical, 3)
    }
}
