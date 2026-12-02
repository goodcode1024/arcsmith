import SwiftUI

struct TopBar: View {
    @ObservedObject var model: CADModel
    @Binding var showInspector: Bool
    var onBack: () -> Void
    var onRename: () -> Void
    var onExport: () -> Void
    var onHelp: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Arc.textSecondary)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color.white.opacity(0.055)))
                    .overlay(Circle().strokeBorder(Arc.stroke, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Projects")

            BrandMark(size: 30, showBorder: false)

            Button(action: onRename) {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(model.project.name)
                            .font(.arc(14, weight: .semibold, rounded: true))
                            .foregroundStyle(Arc.text)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 7, weight: .semibold))
                            .foregroundStyle(Arc.textTertiary)
                    }
                    HStack(spacing: 5) {
                        Circle()
                            .fill(Arc.success)
                            .frame(width: 4, height: 4)
                        Text("SAVED LOCALLY")
                            .font(.arc(8, weight: .semibold))
                            .tracking(0.8)
                            .foregroundStyle(Arc.textTertiary)
                        Text("·")
                            .font(.arc(8))
                            .foregroundStyle(Arc.textTertiary)
                        Text("\(model.project.bodies.count) BODIES")
                            .font(.arc(8, weight: .semibold))
                            .tracking(0.6)
                            .foregroundStyle(Arc.textTertiary)
                    }
                }
            }
            .buttonStyle(.plain)
            .frame(minWidth: 140, alignment: .leading)

            Spacer(minLength: 8)

            HStack(spacing: 3) {
                Button {
                    model.undo()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .buttonStyle(ArcIconButtonStyle(size: 32))
                .disabled(!model.canUndo)
                .opacity(model.canUndo ? 1 : 0.32)
                .keyboardShortcut("z", modifiers: .command)

                Button {
                    model.redo()
                } label: {
                    Image(systemName: "arrow.uturn.forward")
                }
                .buttonStyle(ArcIconButtonStyle(size: 32))
                .disabled(!model.canRedo)
                .opacity(model.canRedo ? 1 : 0.32)
                .keyboardShortcut("z", modifiers: [.command, .shift])
            }

            Rectangle()
                .fill(Arc.stroke)
                .frame(width: 1, height: 20)
                .padding(.horizontal, 2)

            Menu {
                ForEach(CameraPreset.allCases) { preset in
                    Button {
                        model.requestCamera(preset)
                    } label: {
                        Label(preset.title, systemImage: preset.symbol)
                    }
                }
            } label: {
                Image(systemName: "view.3d")
            }
            .buttonStyle(ArcIconButtonStyle(size: 32))
            .accessibilityLabel("Camera views")

            Button {
                model.showGrid.toggle()
                Haptic.tap()
            } label: {
                Image(systemName: model.showGrid ? "grid" : "grid.circle")
            }
            .buttonStyle(ArcIconButtonStyle(size: 32))
            .opacity(model.showGrid ? 1 : 0.5)
            .accessibilityLabel("Toggle grid")

            Button(action: onExport) {
                Image(systemName: "square.and.arrow.up")
            }
            .buttonStyle(ArcIconButtonStyle(size: 32))
            .accessibilityLabel("Export")

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showInspector.toggle()
                }
            } label: {
                Image(systemName: "sidebar.trailing")
            }
            .buttonStyle(ArcIconButtonStyle(selected: showInspector, size: 32))
            .accessibilityLabel("Inspector")

            Menu {
                Button {
                    onRename()
                } label: {
                    Label("Rename Project", systemImage: "pencil")
                }
                Button {
                    onExport()
                } label: {
                    Label("Export Mesh", systemImage: "square.and.arrow.up")
                }
                Divider()
                Button(action: onHelp) {
                    Label("Gestures & Help", systemImage: "questionmark.circle")
                }
            } label: {
                Image(systemName: "ellipsis")
            }
            .buttonStyle(ArcIconButtonStyle(size: 32))
            .accessibilityLabel("More")
        }
        .padding(.horizontal, 13)
        .frame(height: 54)
        .arcPanel(radius: 17)
    }
}
