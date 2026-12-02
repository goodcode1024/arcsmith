import SwiftUI

struct InspectorPanel: View {
    @ObservedObject var model: CADModel
    @State private var nameDraft = ""
    @State private var showDeleteConfirmation = false
    @State private var renameTarget: CADBody?

    var body: some View {
        VStack(spacing: 0) {
            header
            DividerLine()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    if let body = model.selectedBody {
                        bodyDetails(body)
                    } else {
                        selectionHint
                    }
                    sceneTree
                    featureHistory
                }
                .padding(16)
            }
        }
        .frame(width: 300)
        .arcPanel(radius: 24)
        .alert("Rename CADBody", isPresented: Binding(
            get: { renameTarget != nil },
            set: { if !$0 { renameTarget = nil } }
        )) {
            TextField("CADBody name", text: $nameDraft)
            Button("Cancel", role: .cancel) { renameTarget = nil }
            Button("Rename") {
                if let target = renameTarget {
                    model.renameBody(target.id, to: nameDraft)
                }
                renameTarget = nil
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.selectedBody == nil ? "Design" : "Inspector")
                    .font(.arc(15, weight: .semibold, rounded: true))
                    .foregroundStyle(Arc.text)
                Text(model.selectedBody == nil ? "\(model.project.bodies.count) bodies in scene" : "Direct body editing")
                    .font(.arc(10))
                    .foregroundStyle(Arc.textTertiary)
            }
            Spacer()
            if let body = model.selectedBody, body.isLocked {
                ArcPill(text: "LOCKED", color: Arc.accent, filled: true)
            } else if model.selectedBody != nil {
                ArcPill(text: "SOLID", color: Arc.cyan, filled: true)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 58)
    }

    private var selectionHint: some View {
        HStack(spacing: 10) {
            Image(systemName: "cursorarrow.rays")
                .font(.system(size: 17, weight: .light))
                .foregroundStyle(Arc.accent)
                .frame(width: 34, height: 34)
                .background(Circle().fill(Arc.accent.opacity(0.10)))
            VStack(alignment: .leading, spacing: 2) {
                Text("Select a body")
                    .font(.arc(12, weight: .medium, rounded: true))
                    .foregroundStyle(Arc.text)
                Text("Tap a solid to inspect and transform it.")
                    .font(.arc(10))
                    .foregroundStyle(Arc.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.white.opacity(0.035)))
    }

    @ViewBuilder
    private func bodyDetails(_ body: CADBody) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 11) {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [body.color.color, body.color.color.opacity(0.55)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 38, height: 38)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Button {
                        nameDraft = body.name
                        renameTarget = body
                    } label: {
                        HStack(spacing: 4) {
                            Text(body.name)
                                .font(.arc(14, weight: .semibold, rounded: true))
                                .foregroundStyle(Arc.text)
                                .lineLimit(1)
                            Image(systemName: "pencil")
                                .font(.system(size: 8, weight: .semibold))
                                .foregroundStyle(Arc.textTertiary)
                        }
                    }
                    .buttonStyle(.plain)
                    Text(body.sizeDescription)
                        .font(.arcMono(9))
                        .foregroundStyle(Arc.textTertiary)
                }
                Spacer()
            }

            VStack(spacing: 10) {
                SectionLabel(text: "Transform")
                transformRow(
                    axis: "X",
                    color: Color(hex: 0xE06B63),
                    value: binding(for: body, axis: 0),
                    range: -150...150
                )
                transformRow(
                    axis: "Y",
                    color: Color(hex: 0x7BD88F),
                    value: binding(for: body, axis: 1),
                    range: 0...200
                )
                transformRow(
                    axis: "Z",
                    color: Color(hex: 0x5E8FE8),
                    value: binding(for: body, axis: 2),
                    range: -150...150
                )
                transformRow(
                    axis: "R",
                    color: Arc.accent,
                    value: rotationBinding(for: body),
                    range: 0...360,
                    suffix: "°"
                )
                transformRow(
                    axis: "S",
                    color: Arc.cyan,
                    value: scaleBinding(for: body),
                    range: 0.2...3,
                    suffix: "×",
                    precision: 2
                )
            }

            HStack(spacing: 7) {
                Button {
                    model.dropSelectedToFloor()
                } label: {
                    Label("Floor", systemImage: "arrow.down.to.line")
                        .font(.arc(11, weight: .medium, rounded: true))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ArcSecondaryButtonStyle(compact: true))

                Button {
                    model.duplicateSelected()
                } label: {
                    Image(systemName: "square.on.square")
                }
                .buttonStyle(ArcSecondaryButtonStyle(compact: true))
                .frame(width: 40)

                Button {
                    showDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(ArcSecondaryButtonStyle(compact: true))
                .frame(width: 40)
                .foregroundStyle(Arc.danger)
            }

            VStack(alignment: .leading, spacing: 9) {
                SectionLabel(text: "Material")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                    ForEach(BodyColor.palette) { color in
                        Button {
                            model.setColor(color, for: body.id)
                            Haptic.select()
                        } label: {
                            Circle()
                                .fill(color.color)
                                .frame(height: 22)
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            body.color == color ? Arc.text : Color.white.opacity(0.12),
                                            lineWidth: body.color == color ? 2 : 1
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(color.name)
                    }
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "triangle")
                    .font(.system(size: 9))
                Text("\(body.triangleCount.formatted()) triangles")
                Spacer()
                Text(body.isVisible ? "VISIBLE" : "HIDDEN")
            }
            .font(.arcMono(9))
            .foregroundStyle(Arc.textTertiary)
        }
        .alert("Delete \(body.name)?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                model.deleteSelected()
            }
        } message: {
            Text("This removes the body from the project. You can undo it with ⌘Z.")
        }
    }

    private func transformRow(
        axis: String,
        color: Color,
        value: Binding<Float>,
        range: ClosedRange<Float>,
        suffix: String = "",
        precision: Int = 1
    ) -> some View {
        HStack(spacing: 9) {
            Text(axis)
                .font(.arcMono(9, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 12)
            Slider(value: value, in: range) { editing in
                if !editing { model.saveNow() }
            }
            .tint(color)
            Text(String(format: "%.\(precision)f\(suffix)", value.wrappedValue))
                .font(.arcMono(9))
                .foregroundStyle(Arc.textSecondary)
                .frame(width: 48, alignment: .trailing)
        }
    }

    private func binding(for body: CADBody, axis: Int) -> Binding<Float> {
        Binding(
            get: {
                guard let current = model.body(with: body.id) else { return 0 }
                return current.position[axis]
            },
            set: { newValue in
                guard var current = model.body(with: body.id) else { return }
                var position = current.position
                position[axis] = newValue
                current.position = position
                model.setPosition(position, for: body.id)
            }
        )
    }

    private func rotationBinding(for body: CADBody) -> Binding<Float> {
        Binding(
            get: { model.body(with: body.id)?.rotation.y ?? 0 },
            set: { newValue in
                guard var rotation = model.body(with: body.id)?.rotation else { return }
                rotation.y = newValue
                model.setRotation(rotation, for: body.id)
            }
        )
    }

    private func scaleBinding(for body: CADBody) -> Binding<Float> {
        Binding(
            get: { model.body(with: body.id)?.scale ?? 1 },
            set: { model.setScale($0, for: body.id) }
        )
    }

    private var sceneTree: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                SectionLabel(text: "Scene")
                Spacer()
                Text("\(model.project.bodies.count)")
                    .font(.arcMono(9))
                    .foregroundStyle(Arc.textTertiary)
            }
            if model.project.bodies.isEmpty {
                Text("No bodies yet.")
                    .font(.arc(11))
                    .foregroundStyle(Arc.textTertiary)
                    .padding(.vertical, 4)
            }
            VStack(spacing: 3) {
                ForEach(model.project.bodies) { body in
                    sceneRow(body)
                }
            }
        }
    }

    private func sceneRow(_ body: CADBody) -> some View {
        HStack(spacing: 8) {
            Button {
                model.select(body.id)
                Haptic.select()
            } label: {
                HStack(spacing: 8) {
                    Circle()
                        .fill(body.color.color)
                        .frame(width: 7, height: 7)
                    Text(body.name)
                        .font(.arc(11, weight: model.selectedBodyID == body.id ? .semibold : .regular, rounded: true))
                        .foregroundStyle(model.selectedBodyID == body.id ? Arc.text : Arc.textSecondary)
                        .lineLimit(1)
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                model.toggleVisibility(body.id)
            } label: {
                Image(systemName: body.isVisible ? "eye" : "eye.slash")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(body.isVisible ? Arc.textTertiary : Arc.textTertiary.opacity(0.45))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)

            Button {
                model.toggleLock(body.id)
            } label: {
                Image(systemName: body.isLocked ? "lock.fill" : "lock.open")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(body.isLocked ? Arc.accent : Arc.textTertiary.opacity(0.55))
                    .frame(width: 20, height: 22)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .frame(height: 32)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(model.selectedBodyID == body.id ? Arc.accent.opacity(0.10) : Color.clear)
        )
    }

    private var featureHistory: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                SectionLabel(text: "History")
                Spacer()
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 10))
                    .foregroundStyle(Arc.textTertiary)
            }
            VStack(spacing: 0) {
                ForEach(Array(model.project.features.prefix(6).enumerated()), id: \.element.id) { item in
                    let index = item.offset
                    let feature = item.element
                    HStack(alignment: .top, spacing: 9) {
                        VStack(spacing: 0) {
                            Circle()
                                .fill(index == 0 ? Arc.accent : Arc.textTertiary.opacity(0.45))
                                .frame(width: 6, height: 6)
                                .padding(.top, 4)
                            if index < min(model.project.features.count, 6) - 1 {
                                Rectangle()
                                    .fill(Arc.stroke)
                                    .frame(width: 1)
                                    .frame(maxHeight: .infinity)
                            }
                        }
                        .frame(width: 8)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(feature.title)
                                .font(.arc(10, weight: .medium))
                                .foregroundStyle(Arc.textSecondary)
                                .lineLimit(1)
                            Text(feature.detail)
                                .font(.arc(9))
                                .foregroundStyle(Arc.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                    .padding(.bottom, 9)
                }
            }
        }
    }
}
