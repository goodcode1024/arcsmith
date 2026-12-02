import Foundation
import SwiftUI
import simd

enum EditorTool: String, CaseIterable, Identifiable {
    case select
    case sketch
    case measure

    var id: String { rawValue }

    var title: String {
        switch self {
        case .select: return "Select"
        case .sketch: return "Sketch"
        case .measure: return "Measure"
        }
    }

    var symbol: String {
        switch self {
        case .select: return "cursorarrow"
        case .sketch: return "pencil.and.ruler"
        case .measure: return "ruler"
        }
    }
}

enum CameraPreset: String, CaseIterable, Identifiable {
    case iso
    case top
    case front
    case right
    case frame

    var id: String { rawValue }

    var title: String {
        switch self {
        case .iso: return "Isometric"
        case .top: return "Top"
        case .front: return "Front"
        case .right: return "Right"
        case .frame: return "Frame All"
        }
    }

    var symbol: String {
        switch self {
        case .iso: return "cube"
        case .top: return "square.grid.2x2"
        case .front: return "rectangle"
        case .right: return "rectangle.portrait"
        case .frame: return "arrow.up.left.and.arrow.down.right"
        }
    }
}

struct CameraRequest: Equatable {
    var id: UUID = UUID()
    var preset: CameraPreset
}

struct MeasurementDraft: Equatable {
    var points: [SIMD3<Float>] = []

    var distance: Float? {
        guard points.count >= 2 else { return nil }
        return simd_distance(points[0], points[1])
    }

    var formatted: String? {
        guard let distance else { return nil }
        return String(format: "%.2f mm", distance)
    }

    mutating func add(_ point: SIMD3<Float>) {
        if points.count >= 2 { points.removeAll() }
        points.append(point)
    }
}

struct ToastMessage: Identifiable, Equatable {
    var id: UUID = UUID()
    var text: String
    var symbol: String = "checkmark.circle.fill"
}

@MainActor
final class CADModel: ObservableObject {
    @Published var project: Project
    @Published var selectedBodyID: UUID?
    @Published var activeTool: EditorTool = .select
    @Published var sketchDraft: SketchDraft?
    @Published var measurement = MeasurementDraft()
    @Published var toast: ToastMessage?
    @Published var cameraRequest: CameraRequest?
    @Published var showGrid = true

    let store: DocumentStore
    private var undoStack: [Project] = []
    private var redoStack: [Project] = []
    private var saveTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?
    private var lastTransformUndo = Date.distantPast

    init(project: Project, store: DocumentStore = DocumentStore()) {
        self.project = project
        self.store = store
        try? store.prepare()
    }

    var selectedBody: CADBody? {
        guard let id = selectedBodyID else { return nil }
        return project.bodies.first { $0.id == id }
    }

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }
    var isSketching: Bool { activeTool == .sketch }

    // MARK: - Tool state

    func setTool(_ tool: EditorTool) {
        if tool == .sketch, sketchDraft == nil {
            sketchDraft = SketchDraft()
        }
        if tool != .measure {
            measurement.points.removeAll()
        }
        activeTool = tool
        if tool != .select {
            selectedBodyID = nil
        }
    }

    func setSketchPlane(_ plane: SketchPlane) {
        guard var draft = sketchDraft else { return }
        if draft.plane != plane {
            if !draft.shapes.isEmpty {
                draft.shapes.removeAll()
                showToast("Plane changed · sketch cleared", symbol: "square.dashed")
            }
            draft.plane = plane
            sketchDraft = draft
        }
    }

    func setSketchTool(_ tool: SketchTool) {
        guard var draft = sketchDraft else { return }
        draft.tool = tool
        draft.dragStart = nil
        draft.dragCurrent = nil
        sketchDraft = draft
    }

    func clearSketch() {
        guard var draft = sketchDraft else { return }
        draft.shapes.removeAll()
        draft.dragStart = nil
        draft.dragCurrent = nil
        sketchDraft = draft
    }

    func finishSketch() {
        sketchDraft = nil
        activeTool = .select
    }

    // MARK: - Selection

    func select(_ id: UUID?) {
        if let id, project.bodies.contains(where: { $0.id == id }) {
            selectedBodyID = id
        } else {
            selectedBodyID = nil
        }
    }

    func body(with id: UUID) -> CADBody? {
        project.bodies.first { $0.id == id }
    }

    func renameProject(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != project.name else { return }
        recordUndo()
        project.name = trimmed
        touch()
    }

    func loadSampleIntoProject() {
        guard project.bodies.isEmpty else { return }
        let sample = SampleProject.make()
        recordUndo()
        project.bodies = sample.bodies
        project.features = sample.features
        project.isSample = true
        selectedBodyID = project.bodies.first?.id
        touch()
        requestCamera(.frame)
        showToast("Studio sample loaded", symbol: "sparkles")
    }

    // MARK: - Primitives

    @discardableResult
    func addPrimitive(_ kind: PrimitiveKind, parameters: PrimitiveParameters) -> UUID? {
        let mesh = MeshBuilder.primitive(kind: kind, parameters: parameters)
        guard !mesh.isEmpty else {
            showToast("Could not build that shape", symbol: "exclamationmark.triangle")
            return nil
        }
        recordUndo()
        let color = BodyColor.palette[project.bodies.count % BodyColor.palette.count]
        let body = CADBody(
            name: uniqueName(kind.title),
            mesh: mesh,
            color: color
        )
        project.bodies.append(body)
        project.log(kind.title, detail: body.sizeDescription, kind: .primitive)
        selectedBodyID = body.id
        activeTool = .select
        touch()
        showToast("\(kind.title) added", symbol: kind.symbol)
        return body.id
    }

    // MARK: - Sketch to solid

    @discardableResult
    func extrudeSketch(
        distance: Float,
        symmetric: Bool,
        operation: BooleanOperation?
    ) -> Bool {
        guard let draft = sketchDraft else { return false }
        let profiles = draft.profiles
        guard !profiles.isEmpty else {
            showToast("Close a profile first", symbol: "exclamationmark.triangle")
            return false
        }

        let frame = draft.plane.frame
        var toolMesh: Mesh?
        for profile in profiles {
            let prism = MeshBuilder.extrude(
                polygon: profile,
                frame: frame,
                distance: distance,
                symmetric: symmetric
            )
            guard !prism.isEmpty else { continue }
            if let current = toolMesh {
                if let union = CSG.apply(.union, to: current, and: prism) {
                    toolMesh = union
                } else {
                    toolMesh = Mesh.merged([current, prism])
                }
            } else {
                toolMesh = prism
            }
        }
        guard let extruded = toolMesh, !extruded.isEmpty else {
            showToast("The sketch did not produce a solid", symbol: "exclamationmark.triangle")
            return false
        }

        if let operation {
            guard let target = selectedBody else {
                showToast("Select a target body first", symbol: "cursorarrow.rays")
                return false
            }
            guard let result = CSG.apply(operation, to: target.worldMesh, and: extruded) else {
                showToast("Boolean failed · simplify the sketch", symbol: "exclamationmark.triangle")
                return false
            }
            recordUndo()
            updateBodyMesh(target.id, mesh: result, clearTransform: true)
            project.log(
                "\(operation.title) extrude",
                detail: "\(String(format: "%.1f mm", distance)) · \(target.name)",
                kind: .extrude
            )
        } else {
            recordUndo()
            let body = CADBody(
                name: uniqueName("Extrusion"),
                mesh: extruded,
                color: BodyColor.palette[project.bodies.count % BodyColor.palette.count]
            )
            project.bodies.append(body)
            project.log(
                "Extrude",
                detail: String(format: "%.1f mm · %d profile%@", distance, profiles.count, profiles.count == 1 ? "" : "s"),
                kind: .extrude
            )
            selectedBodyID = body.id
        }

        sketchDraft = nil
        activeTool = .select
        touch()
        showToast("Extrusion created", symbol: "cube.fill")
        return true
    }

    // MARK: - Booleans

    @discardableResult
    func applyBoolean(_ operation: BooleanOperation, toolID: UUID) -> Bool {
        guard let target = selectedBody else {
            showToast("Select the target body first", symbol: "cursorarrow.rays")
            return false
        }
        guard target.id != toolID, let tool = body(with: toolID) else {
            showToast("Choose a different tool body", symbol: "exclamationmark.triangle")
            return false
        }
        guard target.triangleCount + tool.triangleCount < 18000 else {
            showToast("These bodies are too dense for a boolean", symbol: "exclamationmark.triangle")
            return false
        }
        guard let result = CSG.apply(operation, to: target.worldMesh, and: tool.worldMesh) else {
            showToast("Boolean failed · try a cleaner overlap", symbol: "exclamationmark.triangle")
            return false
        }

        recordUndo()
        updateBodyMesh(target.id, mesh: result, clearTransform: true)
        project.bodies.removeAll { $0.id == toolID }
        project.log(operation.title, detail: "\(target.name) ← \(tool.name)", kind: .boolean)
        touch()
        showToast("\(operation.title) complete", symbol: operation.symbol)
        return true
    }

    // MARK: - CADBody editing

    func renameBody(_ id: UUID, to newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let index = project.bodies.firstIndex(where: { $0.id == id }),
              project.bodies[index].name != trimmed else { return }
        recordUndo()
        project.bodies[index].name = trimmed
        project.bodies[index].revision += 1
        touch()
    }

    func setColor(_ color: BodyColor, for id: UUID) {
        guard let index = project.bodies.firstIndex(where: { $0.id == id }) else { return }
        recordUndo()
        project.bodies[index].color = color
        project.bodies[index].revision += 1
        touch()
    }

    func toggleVisibility(_ id: UUID) {
        guard let index = project.bodies.firstIndex(where: { $0.id == id }) else { return }
        recordUndo()
        project.bodies[index].isVisible.toggle()
        project.bodies[index].revision += 1
        touch()
    }

    func toggleLock(_ id: UUID) {
        guard let index = project.bodies.firstIndex(where: { $0.id == id }) else { return }
        recordUndo()
        project.bodies[index].isLocked.toggle()
        project.bodies[index].revision += 1
        touch()
    }

    func setPosition(_ position: SIMD3<Float>, for id: UUID) {
        guard let index = project.bodies.firstIndex(where: { $0.id == id }),
              !project.bodies[index].isLocked else { return }
        recordTransformUndo()
        project.bodies[index].position = position
        project.bodies[index].revision += 1
        touch()
    }

    func setRotation(_ rotation: SIMD3<Float>, for id: UUID) {
        guard let index = project.bodies.firstIndex(where: { $0.id == id }),
              !project.bodies[index].isLocked else { return }
        recordTransformUndo()
        project.bodies[index].rotation = rotation
        project.bodies[index].revision += 1
        touch()
    }

    func setScale(_ scale: Float, for id: UUID) {
        guard let index = project.bodies.firstIndex(where: { $0.id == id }),
              !project.bodies[index].isLocked else { return }
        recordTransformUndo()
        project.bodies[index].scale = scale.clamped(to: 0.05...10)
        project.bodies[index].revision += 1
        touch()
    }

    func nudgeSelected(by delta: SIMD3<Float>) {
        guard let body = selectedBody, !body.isLocked else { return }
        setPosition(body.position + delta, for: body.id)
    }

    func rotateSelected(by degrees: Float) {
        guard let body = selectedBody, !body.isLocked else { return }
        setRotation(body.rotation + SIMD3<Float>(0, degrees, 0), for: body.id)
    }

    func dropSelectedToFloor() {
        guard let body = selectedBody, !body.isLocked else { return }
        let minY = body.worldMesh.bounds.min.y
        setPosition(body.position - SIMD3<Float>(0, minY, 0), for: body.id)
        showToast("Placed on the floor", symbol: "arrow.down.to.line")
    }

    func duplicateSelected() {
        guard var body = selectedBody else { return }
        recordUndo()
        body = body.duplicated()
        body.color = BodyColor.palette[project.bodies.count % BodyColor.palette.count]
        project.bodies.append(body)
        project.log("Duplicate", detail: body.name, kind: .transform)
        selectedBodyID = body.id
        touch()
        showToast("CADBody duplicated", symbol: "square.on.square")
    }

    func deleteSelected() {
        guard let body = selectedBody, !body.isLocked else {
            showToast("Unlock the body to delete it", symbol: "lock.fill")
            return
        }
        recordUndo()
        project.bodies.removeAll { $0.id == body.id }
        project.log("Delete", detail: body.name, kind: .transform)
        selectedBodyID = nil
        touch()
        showToast("CADBody deleted", symbol: "trash")
    }

    private func updateBodyMesh(_ id: UUID, mesh: Mesh, clearTransform: Bool) {
        guard let index = project.bodies.firstIndex(where: { $0.id == id }) else { return }
        project.bodies[index].mesh = mesh
        project.bodies[index].revision += 1
        if clearTransform {
            project.bodies[index].position = .zero
            project.bodies[index].rotation = .zero
            project.bodies[index].scale = 1
        }
    }

    // MARK: - Sketch input

    func sketchBegan(at point: SIMD2<Float>) {
        guard var draft = sketchDraft else { return }
        let snapped = draft.snapped(point)
        draft.dragStart = snapped
        draft.dragCurrent = snapped
        sketchDraft = draft
    }

    func sketchMoved(to point: SIMD2<Float>) {
        guard var draft = sketchDraft, draft.dragStart != nil else { return }
        draft.dragCurrent = draft.snapped(point)
        sketchDraft = draft
    }

    func sketchEnded(at point: SIMD2<Float>) {
        guard var draft = sketchDraft, draft.dragStart != nil else { return }
        draft.dragCurrent = draft.snapped(point)
        draft.commitActiveShape()
        sketchDraft = draft
    }

    func undoLastSketchShape() {
        guard var draft = sketchDraft, !draft.shapes.isEmpty else { return }
        draft.shapes.removeLast()
        sketchDraft = draft
    }

    // MARK: - Measurement

    func addMeasurementPoint(_ point: SIMD3<Float>) {
        measurement.add(point)
        if measurement.points.count == 2, let formatted = measurement.formatted {
            showToast("Distance \(formatted)", symbol: "ruler")
        }
    }

    func clearMeasurement() {
        measurement.points.removeAll()
    }

    // MARK: - Camera

    func requestCamera(_ preset: CameraPreset) {
        cameraRequest = CameraRequest(preset: preset)
    }

    // MARK: - Undo & persistence

    private func recordUndo() {
        undoStack.append(project)
        if undoStack.count > 40 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    private func recordTransformUndo() {
        let now = Date()
        if now.timeIntervalSince(lastTransformUndo) > 0.7 {
            recordUndo()
        }
        lastTransformUndo = now
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(project)
        project = previous
        normalizeSelection()
        touch()
        showToast("Undone", symbol: "arrow.uturn.backward")
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(project)
        project = next
        normalizeSelection()
        touch()
        showToast("Redone", symbol: "arrow.uturn.forward")
    }

    private func normalizeSelection() {
        if let id = selectedBodyID, !project.bodies.contains(where: { $0.id == id }) {
            selectedBodyID = nil
        }
        if let id = selectedBodyID, project.bodies.first(where: { $0.id == id })?.isLocked == true {
            selectedBodyID = nil
        }
    }

    private func touch() {
        project.modifiedAt = Date()
        scheduleSave()
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 550_000_000)
            guard !Task.isCancelled, let self else { return }
            self.saveNow()
        }
    }

    func saveNow() {
        saveTask?.cancel()
        do {
            try store.save(project)
        } catch {
            showToast(error.localizedDescription, symbol: "exclamationmark.triangle")
        }
    }

    func showToast(_ text: String, symbol: String = "checkmark.circle.fill") {
        toastTask?.cancel()
        toast = ToastMessage(text: text, symbol: symbol)
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self?.toast = nil
            }
        }
    }

    private func uniqueName(_ base: String) -> String {
        let names = Set(project.bodies.map(\.name))
        if !names.contains(base) { return base }
        var index = 2
        while names.contains("\(base) \(index)") {
            index += 1
        }
        return "\(base) \(index)"
    }
}
