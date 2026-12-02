import UIKit
import SceneKit
import simd

final class CADSceneView: SCNView, UIGestureRecognizerDelegate, UIPencilInteractionDelegate {
    // Callbacks into SwiftUI.
    var onSelect: ((UUID?) -> Void)?
    var onMeasurePoint: ((SIMD3<Float>) -> Void)?
    var onSketchBegan: ((SIMD2<Float>) -> Void)?
    var onSketchMoved: ((SIMD2<Float>) -> Void)?
    var onSketchEnded: ((SIMD2<Float>) -> Void)?
    var onPencilDoubleTap: (() -> Void)?

    private let worldNode = SCNNode()
    private let bodyRoot = SCNNode()
    private let sketchRoot = SCNNode()
    private let measureRoot = SCNNode()
    private let hoverRoot = SCNNode()
    private var gridNodes: [SCNNode] = []
    private var floorNode: SCNNode?
    private let cameraNode = SCNNode()

    private var bodyNodes: [UUID: SCNNode] = [:]
    private var bodyRevisions: [UUID: Int] = [:]
    private var bodyMaterials: [UUID: SCNMaterial] = [:]
    private var bodyEdgeMaterials: [UUID: SCNMaterial] = [:]

    private var yaw: Float = .pi / 4
    private var pitch: Float = 0.56
    private var distance: Float = 42
    private var target = SIMD3<Float>(0, 4, 0)
    private var lastPanTranslation: CGPoint = .zero
    private var lastCameraRequestID: UUID?
    private var didInitialFrame = false
    private var lastBounds: BoundingBox?

    private var activeTool: EditorTool = .select
    private var activePlane: SketchPlane = .ground
    private var snapCandidates: [SIMD2<Float>] = []

    private var orbitPan: UIPanGestureRecognizer!
    private var twoFingerPan: UIPanGestureRecognizer!
    private var pinch: UIPinchGestureRecognizer!
    private var sketchPan: SketchDrawGestureRecognizer!
    private var tap: UITapGestureRecognizer!
    private var doubleTap: UITapGestureRecognizer!
    private var hover: UIHoverGestureRecognizer!
    private var configured = false

    private let accent = UIColor(red: 1.0, green: 0.70, blue: 0.35, alpha: 1)
    private let sketchColor = UIColor(red: 0.43, green: 0.92, blue: 0.87, alpha: 1)

    func configure() {
        guard !configured else { return }
        configured = true

        backgroundColor = .clear
        isOpaque = false
        antialiasingMode = .multisampling4X
        preferredFramesPerSecond = 60
        rendersContinuously = true
        autoenablesDefaultLighting = false
        allowsCameraControl = false
        isJitteringEnabled = true

        let scene = SCNScene()
        scene.background.contents = UIColor.clear
        self.scene = scene
        scene.rootNode.addChildNode(worldNode)
        worldNode.addChildNode(bodyRoot)
        worldNode.addChildNode(sketchRoot)
        worldNode.addChildNode(measureRoot)
        worldNode.addChildNode(hoverRoot)

        setupCamera(in: scene)
        setupLights(in: scene)
        setupFloor(in: scene)
        setupGrid(in: scene)
        setupHoverCursor()
        setupGestures()
        applyCamera(animated: false)
    }

    // MARK: - Scene setup

    private func setupCamera(in scene: SCNScene) {
        let camera = SCNCamera()
        camera.fieldOfView = 38
        camera.zNear = 0.05
        camera.zFar = 2000
        camera.wantsHDR = true
        camera.wantsExposureAdaptation = false
        camera.bloomIntensity = 0.15
        camera.bloomThreshold = 0.85
        camera.bloomBlurRadius = 8
        cameraNode.camera = camera
        scene.rootNode.addChildNode(cameraNode)
    }

    private func setupLights(in scene: SCNScene) {
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = UIColor(red: 0.42, green: 0.47, blue: 0.56, alpha: 1)
        ambient.intensity = 420
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        let key = SCNLight()
        key.type = .directional
        key.color = UIColor(red: 1.0, green: 0.95, blue: 0.88, alpha: 1)
        key.intensity = 1550
        key.castsShadow = true
        key.shadowMode = .deferred
        key.shadowSampleCount = 16
        key.shadowRadius = 5
        key.shadowColor = UIColor.black.withAlphaComponent(0.42)
        key.orthographicScale = 140
        key.zNear = 1
        key.zFar = 400
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.eulerAngles = SCNVector3(-0.9, -0.65, 0)
        scene.rootNode.addChildNode(keyNode)

        let fill = SCNLight()
        fill.type = .omni
        fill.color = UIColor(red: 0.48, green: 0.68, blue: 1.0, alpha: 1)
        fill.intensity = 750
        fill.attenuationStartDistance = 20
        fill.attenuationEndDistance = 160
        let fillNode = SCNNode()
        fillNode.light = fill
        fillNode.position = SCNVector3(45, 48, -40)
        scene.rootNode.addChildNode(fillNode)

        let rim = SCNLight()
        rim.type = .directional
        rim.color = UIColor(red: 0.35, green: 0.85, blue: 0.85, alpha: 1)
        rim.intensity = 420
        let rimNode = SCNNode()
        rimNode.light = rim
        rimNode.eulerAngles = SCNVector3(-0.3, 2.2, 0)
        scene.rootNode.addChildNode(rimNode)
    }

    private func setupFloor(in scene: SCNScene) {
        let plane = SCNPlane(width: 900, height: 900)
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = UIColor(red: 0.045, green: 0.055, blue: 0.071, alpha: 1)
        material.roughness.contents = 0.94
        material.metalness.contents = 0.02
        material.isDoubleSided = true
        plane.materials = [material]

        let node = SCNNode(geometry: plane)
        node.eulerAngles.x = -.pi / 2
        node.position.y = -0.08
        node.castsShadow = false
        node.categoryBitMask = 0
        scene.rootNode.addChildNode(node)
        floorNode = node
    }

    private func setupGrid(in scene: SCNScene) {
        let extent: Float = 120
        let minorStep: Float = 5
        var minor: [(SIMD3<Float>, SIMD3<Float>)] = []
        var major: [(SIMD3<Float>, SIMD3<Float>)] = []
        var xAxis: [(SIMD3<Float>, SIMD3<Float>)] = []
        var zAxis: [(SIMD3<Float>, SIMD3<Float>)] = []

        var value: Float = -extent
        while value <= extent + 0.001 {
            let isMajor = abs(value.truncatingRemainder(dividingBy: 10)) < 0.001
            let isAxis = abs(value) < 0.001
            let lineZ = (SIMD3<Float>(-extent, 0, value), SIMD3<Float>(extent, 0, value))
            let lineX = (SIMD3<Float>(value, 0, -extent), SIMD3<Float>(value, 0, extent))
            if isAxis {
                xAxis.append(lineX)
                zAxis.append(lineZ)
            } else if isMajor {
                major.append(lineZ)
                major.append(lineX)
            } else {
                minor.append(lineZ)
                minor.append(lineX)
            }
            value += minorStep
        }

        let minorNode = lineNode(segments: minor, color: UIColor(red: 0.23, green: 0.27, blue: 0.33, alpha: 1), opacity: 0.30)
        let majorNode = lineNode(segments: major, color: UIColor(red: 0.38, green: 0.44, blue: 0.52, alpha: 1), opacity: 0.45)
        let xNode = lineNode(segments: xAxis, color: UIColor(red: 0.92, green: 0.38, blue: 0.35, alpha: 1), opacity: 0.85)
        let zNode = lineNode(segments: zAxis, color: UIColor(red: 0.34, green: 0.60, blue: 0.96, alpha: 1), opacity: 0.85)
        for node in [minorNode, majorNode, xNode, zNode] {
            node.renderingOrder = 2
            scene.rootNode.addChildNode(node)
            gridNodes.append(node)
        }
    }

    private func setupHoverCursor() {
        let sphere = SCNSphere(radius: 0.38)
        let material = SCNMaterial()
        material.lightingModel = .constant
        material.diffuse.contents = sketchColor
        material.emission.contents = sketchColor
        material.readsFromDepthBuffer = false
        material.writesToDepthBuffer = false
        sphere.materials = [material]
        let node = SCNNode(geometry: sphere)
        node.renderingOrder = 200
        node.isHidden = true
        hoverRoot.addChildNode(node)
    }

    private func setupGestures() {
        orbitPan = UIPanGestureRecognizer(target: self, action: #selector(handleOrbitPan(_:)))
        orbitPan.minimumNumberOfTouches = 1
        orbitPan.maximumNumberOfTouches = 1
        orbitPan.delegate = self
        addGestureRecognizer(orbitPan)

        twoFingerPan = UIPanGestureRecognizer(target: self, action: #selector(handleTwoFingerPan(_:)))
        twoFingerPan.minimumNumberOfTouches = 2
        twoFingerPan.maximumNumberOfTouches = 2
        twoFingerPan.delegate = self
        addGestureRecognizer(twoFingerPan)

        pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        pinch.delegate = self
        addGestureRecognizer(pinch)

        sketchPan = SketchDrawGestureRecognizer(target: self, action: #selector(handleSketchDraw(_:)))
        sketchPan.delegate = self
        sketchPan.isEnabled = false
        addGestureRecognizer(sketchPan)

        tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tap.delegate = self
        addGestureRecognizer(tap)

        doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        doubleTap.delegate = self
        addGestureRecognizer(doubleTap)
        tap.require(toFail: doubleTap)

        hover = UIHoverGestureRecognizer(target: self, action: #selector(handleHover(_:)))
        hover.delegate = self
        hover.cancelsTouchesInView = false
        addGestureRecognizer(hover)

        let pencil = UIPencilInteraction()
        pencil.delegate = self
        addInteraction(pencil)
    }

    // MARK: - Sync

    func sync(
        project: Project,
        selectedID: UUID?,
        sketch: SketchDraft?,
        measurement: MeasurementDraft,
        tool: EditorTool,
        showGrid: Bool
    ) {
        configure()
        activeTool = tool
        if let sketch {
            activePlane = sketch.plane
            snapCandidates = sketch.snapCandidates
        }
        sketchPan.isEnabled = tool == .sketch
        orbitPan.isEnabled = tool != .sketch

        let visibleIDs = Set(project.bodies.map(\.id))
        let staleIDs = bodyNodes.keys.filter { !visibleIDs.contains($0) }
        for id in staleIDs {
            bodyNodes[id]?.removeFromParentNode()
            bodyNodes.removeValue(forKey: id)
            bodyRevisions.removeValue(forKey: id)
            bodyMaterials.removeValue(forKey: id)
            bodyEdgeMaterials.removeValue(forKey: id)
        }

        for body in project.bodies {
            let node: SCNNode
            if let existing = bodyNodes[body.id] {
                node = existing
            } else {
                node = SCNNode()
                node.name = "body:\(body.id.uuidString)"
                bodyRoot.addChildNode(node)
                bodyNodes[body.id] = node
            }

            if bodyRevisions[body.id] != body.revision {
                rebuildBodyNode(node, body: body)
                bodyRevisions[body.id] = body.revision
            }

            node.simdTransform = body.transformMatrix
            node.isHidden = !body.isVisible
            applySelectionAppearance(node, body: body, selected: body.id == selectedID)
        }

        syncSketch(sketch)
        syncMeasurement(measurement)
        gridNodes.forEach { $0.isHidden = !showGrid }

        let bounds = project.bounds
        lastBounds = bounds
        if !didInitialFrame {
            didInitialFrame = true
            if let bounds {
                frame(bounds: bounds, animated: false)
            }
        }
    }

    func applyCameraRequest(_ request: CameraRequest) {
        guard request.id != lastCameraRequestID else { return }
        lastCameraRequestID = request.id
        switch request.preset {
        case .iso:
            yaw = .pi / 4
            pitch = 0.58
            if let bounds = lastBounds {
                target = bounds.center
                distance = max(bounds.radius * 3.4, 12)
            }
        case .top:
            yaw = 0
            pitch = 1.48
            if let bounds = lastBounds {
                target = bounds.center
                distance = max(bounds.radius * 3.6, 14)
            }
        case .front:
            yaw = 0
            pitch = 0.08
            if let bounds = lastBounds {
                target = bounds.center
                distance = max(bounds.radius * 3.4, 12)
            }
        case .right:
            yaw = .pi / 2
            pitch = 0.08
            if let bounds = lastBounds {
                target = bounds.center
                distance = max(bounds.radius * 3.4, 12)
            }
        case .frame:
            if let bounds = lastBounds {
                frame(bounds: bounds, animated: true)
                return
            }
        }
        applyCamera(animated: true)
    }

    private func frame(bounds: BoundingBox, animated: Bool) {
        target = bounds.center
        distance = max(bounds.radius * 3.2, 10)
        applyCamera(animated: animated)
    }

    // MARK: - CADBody rendering

    private func rebuildBodyNode(_ node: SCNNode, body: CADBody) {
        let render = renderGeometry(mesh: body.mesh)
        node.geometry = render
        node.categoryBitMask = 1

        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = body.color.uiColor
        material.metalness.contents = 0.16
        material.roughness.contents = 0.36
        material.isDoubleSided = false
        material.emission.contents = UIColor.black
        render.firstMaterial = material
        bodyMaterials[body.id] = material

        for child in node.childNodes where child.name == "edges" {
            child.removeFromParentNode()
        }
        let edgeMaterial = SCNMaterial()
        edgeMaterial.lightingModel = .constant
        edgeMaterial.diffuse.contents = UIColor(red: 0.06, green: 0.075, blue: 0.095, alpha: 0.9)
        edgeMaterial.readsFromDepthBuffer = true
        edgeMaterial.writesToDepthBuffer = false
        edgeMaterial.transparency = 0.9
        bodyEdgeMaterials[body.id] = edgeMaterial

        let edges = body.mesh.sharpEdges()
        if !edges.isEmpty {
            let edgeGeometry = lineGeometry(segments: edges)
            edgeGeometry.materials = [edgeMaterial]
            let edgeNode = SCNNode(geometry: edgeGeometry)
            edgeNode.name = "edges"
            edgeNode.renderingOrder = 8
            edgeNode.categoryBitMask = 0
            node.addChildNode(edgeNode)
        }
    }

    private func applySelectionAppearance(_ node: SCNNode, body: CADBody, selected: Bool) {
        if let material = bodyMaterials[body.id] {
            material.emission.contents = selected ? accent : UIColor.black
            material.emission.intensity = selected ? 0.18 : 0
            material.diffuse.contents = body.color.uiColor
        }
        if let edgeMaterial = bodyEdgeMaterials[body.id] {
            edgeMaterial.diffuse.contents = selected
                ? accent
                : UIColor(red: 0.05, green: 0.06, blue: 0.075, alpha: 0.85)
            edgeMaterial.transparency = selected ? 1 : 0.82
        }
        for child in node.childNodes where child.name == "edges" {
            child.renderingOrder = selected ? 12 : 8
        }
    }

    private func renderGeometry(mesh: Mesh) -> SCNGeometry {
        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var indices: [UInt32] = []
        vertices.reserveCapacity(mesh.triangleCount * 3)
        normals.reserveCapacity(mesh.triangleCount * 3)
        indices.reserveCapacity(mesh.triangleCount * 3)

        let n = mesh.positions.count
        var adjacentNormals = [[SIMD3<Float>]](repeating: [], count: n)
        var faceNormals: [SIMD3<Float>] = []
        faceNormals.reserveCapacity(mesh.triangleCount)

        var i = 0
        while i + 2 < mesh.indices.count {
            let a = mesh.positions[Int(mesh.indices[i])]
            let b = mesh.positions[Int(mesh.indices[i + 1])]
            let c = mesh.positions[Int(mesh.indices[i + 2])]
            let cross = simd_cross(b - a, c - a)
            if simd_length(cross) > 0.0000001 {
                let normal = simd_normalize(cross)
                faceNormals.append(normal)
                for index in [mesh.indices[i], mesh.indices[i + 1], mesh.indices[i + 2]] {
                    adjacentNormals[Int(index)].append(normal)
                }
            } else {
                faceNormals.append(SIMD3<Float>(0, 1, 0))
            }
            i += 3
        }

        // Angle-weighted smoothing keeps cylinders and spheres silky while
        // preserving the crisp 90-degree edges of boxes and extrusions.
        let creaseCosine = cos(Float(35).radians)
        i = 0
        var faceIndex = 0
        while i + 2 < mesh.indices.count {
            let ia = mesh.indices[i]
            let ib = mesh.indices[i + 1]
            let ic = mesh.indices[i + 2]
            let a = mesh.positions[Int(ia)]
            let b = mesh.positions[Int(ib)]
            let c = mesh.positions[Int(ic)]
            let faceNormal = faceNormals[faceIndex]
            faceIndex += 1

            let base = UInt32(vertices.count)
            for pair in [(ia, a), (ib, b), (ic, c)] {
                let incident = adjacentNormals[Int(pair.0)]
                var sum = SIMD3<Float>.zero
                for candidate in incident where simd_dot(candidate, faceNormal) >= creaseCosine {
                    sum += candidate
                }
                let smooth = simd_length(sum) > 0.000001 ? simd_normalize(sum) : faceNormal
                vertices.append(SCNVector3(pair.1.x, pair.1.y, pair.1.z))
                normals.append(SCNVector3(smooth.x, smooth.y, smooth.z))
            }
            indices.append(contentsOf: [base, base + 1, base + 2])
            i += 3
        }

        let positionSource = SCNGeometrySource(vertices: vertices)
        let normalSource = SCNGeometrySource(normals: normals)
        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)
        return SCNGeometry(sources: [positionSource, normalSource], elements: [element])
    }

    private func lineGeometry(segments: [(SIMD3<Float>, SIMD3<Float>)]) -> SCNGeometry {
        var vertices: [SCNVector3] = []
        var indices: [UInt32] = []
        vertices.reserveCapacity(segments.count * 2)
        indices.reserveCapacity(segments.count * 2)
        for segment in segments {
            let base = UInt32(vertices.count)
            vertices.append(SCNVector3(segment.0.x, segment.0.y, segment.0.z))
            vertices.append(SCNVector3(segment.1.x, segment.1.y, segment.1.z))
            indices.append(base)
            indices.append(base + 1)
        }
        let source = SCNGeometrySource(vertices: vertices)
        let element = SCNGeometryElement(indices: indices, primitiveType: .line)
        return SCNGeometry(sources: [source], elements: [element])
    }

    private func lineNode(segments: [(SIMD3<Float>, SIMD3<Float>)], color: UIColor, opacity: CGFloat) -> SCNNode {
        let material = SCNMaterial()
        material.lightingModel = .constant
        material.diffuse.contents = color
        material.transparency = opacity
        material.writesToDepthBuffer = false
        material.readsFromDepthBuffer = true
        let geometry = lineGeometry(segments: segments)
        geometry.materials = [material]
        return SCNNode(geometry: geometry)
    }

    // MARK: - Sketch rendering

    private func syncSketch(_ draft: SketchDraft?) {
        sketchRoot.childNodes.forEach { $0.removeFromParentNode() }
        guard let draft else {
            hoverRoot.childNodes.forEach { $0.isHidden = true }
            return
        }

        let frame = draft.plane.frame
        var committed: [(SIMD3<Float>, SIMD3<Float>)] = []
        var fills: [[SIMD2<Float>]] = []

        for shape in draft.shapes {
            let points = shape.points
            if points.count > 1 {
                for i in 0..<(points.count - 1) {
                    committed.append((frame.point(points[i], offset: 0.06), frame.point(points[i + 1], offset: 0.06)))
                }
                switch shape.kind {
                case .circle, .rectangle:
                    committed.append((frame.point(points[points.count - 1], offset: 0.06), frame.point(points[0], offset: 0.06)))
                case .line:
                    break
                }
            }
            if let profile = shape.closedProfile {
                fills.append(profile)
            }
        }

        for profile in draft.profiles where !fills.contains(where: { $0.count == profile.count && $0.first == profile.first }) {
            fills.append(profile)
        }

        if !committed.isEmpty {
            let material = SCNMaterial()
            material.lightingModel = .constant
            material.diffuse.contents = sketchColor
            material.emission.contents = sketchColor
            material.readsFromDepthBuffer = false
            material.writesToDepthBuffer = false
            let geometry = lineGeometry(segments: committed)
            geometry.materials = [material]
            let node = SCNNode(geometry: geometry)
            node.renderingOrder = 100
            sketchRoot.addChildNode(node)
        }

        for profile in fills {
            var vertices: [SCNVector3] = []
            var indices: [UInt32] = []
            for point in profile {
                let world = frame.point(point, offset: 0.02)
                vertices.append(SCNVector3(world.x, world.y, world.z))
            }
            for triangle in Triangulator.triangulate(profile) {
                indices.append(contentsOf: [UInt32(triangle.0), UInt32(triangle.1), UInt32(triangle.2)])
            }
            guard !indices.isEmpty else { continue }
            let source = SCNGeometrySource(vertices: vertices)
            let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)
            let geometry = SCNGeometry(sources: [source], elements: [element])
            let material = SCNMaterial()
            material.lightingModel = .constant
            material.diffuse.contents = sketchColor.withAlphaComponent(0.13)
            material.emission.contents = sketchColor.withAlphaComponent(0.10)
            material.isDoubleSided = true
            material.blendMode = .alpha
            material.readsFromDepthBuffer = true
            material.writesToDepthBuffer = false
            geometry.materials = [material]
            let node = SCNNode(geometry: geometry)
            node.renderingOrder = 4
            sketchRoot.addChildNode(node)
        }

        if let active = draft.activeShape {
            let points = active.points
            var previewSegments: [(SIMD3<Float>, SIMD3<Float>)] = []
            for i in 0..<(points.count - 1) {
                previewSegments.append((frame.point(points[i], offset: 0.08), frame.point(points[i + 1], offset: 0.08)))
            }
            switch active.kind {
            case .circle, .rectangle:
                if let first = points.first, let last = points.last {
                    previewSegments.append((frame.point(last, offset: 0.08), frame.point(first, offset: 0.08)))
                }
            case .line:
                break
            }
            let material = SCNMaterial()
            material.lightingModel = .constant
            material.diffuse.contents = UIColor.white
            material.emission.contents = UIColor.white
            material.readsFromDepthBuffer = false
            material.writesToDepthBuffer = false
            let geometry = lineGeometry(segments: previewSegments)
            geometry.materials = [material]
            let node = SCNNode(geometry: geometry)
            node.renderingOrder = 120
            sketchRoot.addChildNode(node)

            if let label = dimensionLabel(for: active) {
                let anchor: SIMD3<Float>
                switch active.kind {
                case let .line(a, b), let .rectangle(a, b):
                    anchor = frame.point((a + b) * 0.5, offset: 1.4)
                case let .circle(center, _):
                    anchor = frame.point(center, offset: 1.4)
                }
                label.simdPosition = anchor
                sketchRoot.addChildNode(label)
            }
        }

        // Draw small handles at the ends of the last committed sketch line.
        if let lastShape = draft.shapes.last {
            var handles: [SIMD2<Float>] = []
            switch lastShape.kind {
            case let .line(a, b):
                handles = [a, b]
            case let .rectangle(a, b):
                handles = [a, b]
            case let .circle(center, _):
                handles = [center]
            }
            for point in handles {
                let sphere = SCNSphere(radius: 0.26)
                let material = SCNMaterial()
                material.lightingModel = .constant
                material.diffuse.contents = sketchColor
                sphere.materials = [material]
                let node = SCNNode(geometry: sphere)
                let world = frame.point(point, offset: 0.1)
                node.simdPosition = world
                node.renderingOrder = 130
                sketchRoot.addChildNode(node)
            }
        }
    }

    private func dimensionLabel(for shape: SketchShape) -> SCNNode? {
        let text: String
        switch shape.kind {
        case let .line(a, b):
            text = String(format: "%.1f mm", simd_distance(a, b))
        case let .rectangle(a, b):
            text = String(format: "%.1f × %.1f mm", abs(a.x - b.x), abs(a.y - b.y))
        case let .circle(_, radius):
            text = String(format: "R %.1f mm", radius)
        }
        let label = SCNText(string: text, extrusionDepth: 0.02)
        label.font = UIFont.monospacedSystemFont(ofSize: 4.2, weight: .semibold)
        label.flatness = 0.2
        let material = SCNMaterial()
        material.lightingModel = .constant
        material.diffuse.contents = UIColor.white
        material.emission.contents = UIColor.white
        label.materials = [material]
        let node = SCNNode(geometry: label)
        node.scale = SCNVector3(0.55, 0.55, 0.55)
        node.constraints = [SCNBillboardConstraint()]
        node.renderingOrder = 140
        return node
    }

    // MARK: - Measurement rendering

    private func syncMeasurement(_ measurement: MeasurementDraft) {
        measureRoot.childNodes.forEach { $0.removeFromParentNode() }
        guard !measurement.points.isEmpty else { return }

        var segments: [(SIMD3<Float>, SIMD3<Float>)] = []
        if measurement.points.count >= 2 {
            segments.append((measurement.points[0], measurement.points[1]))
        }
        if !segments.isEmpty {
            let material = SCNMaterial()
            material.lightingModel = .constant
            material.diffuse.contents = accent
            material.emission.contents = accent
            material.readsFromDepthBuffer = false
            material.writesToDepthBuffer = false
            let geometry = lineGeometry(segments: segments)
            geometry.materials = [material]
            let node = SCNNode(geometry: geometry)
            node.renderingOrder = 160
            measureRoot.addChildNode(node)
        }

        for point in measurement.points {
            let sphere = SCNSphere(radius: 0.45)
            let material = SCNMaterial()
            material.lightingModel = .constant
            material.diffuse.contents = accent
            material.emission.contents = accent
            sphere.materials = [material]
            let node = SCNNode(geometry: sphere)
            node.simdPosition = point
            node.renderingOrder = 170
            measureRoot.addChildNode(node)
        }

        if measurement.points.count == 2, let formatted = measurement.formatted {
            let label = SCNText(string: formatted, extrusionDepth: 0.03)
            label.font = UIFont.monospacedSystemFont(ofSize: 4.5, weight: .bold)
            label.flatness = 0.2
            let material = SCNMaterial()
            material.lightingModel = .constant
            material.diffuse.contents = accent
            material.emission.contents = accent
            label.materials = [material]
            let node = SCNNode(geometry: label)
            let midpoint = (measurement.points[0] + measurement.points[1]) * 0.5
            node.simdPosition = midpoint + SIMD3<Float>(0, 2.4, 0)
            node.scale = SCNVector3(0.55, 0.55, 0.55)
            node.constraints = [SCNBillboardConstraint()]
            node.renderingOrder = 180
            measureRoot.addChildNode(node)
        }
    }

    // MARK: - Camera math

    private var cameraPosition: SIMD3<Float> {
        target + SIMD3<Float>(
            distance * cos(pitch) * sin(yaw),
            distance * sin(pitch),
            distance * cos(pitch) * cos(yaw)
        )
    }

    private func applyCamera(animated: Bool) {
        let position = cameraPosition
        var forward = (target - position).normalized
        if simd_length(forward) < 0.0001 {
            forward = SIMD3<Float>(0, 0, -1)
        }
        let worldUp = SIMD3<Float>(0, 1, 0)
        var right = simd_cross(forward, worldUp)
        if simd_length(right) < 0.001 {
            right = simd_cross(forward, SIMD3<Float>(0, 0, -1))
        }
        right = right.normalized
        let up = simd_cross(right, forward).normalized

        var matrix = matrix_identity_float4x4
        matrix.columns.0 = SIMD4<Float>(right, 0)
        matrix.columns.1 = SIMD4<Float>(up, 0)
        matrix.columns.2 = SIMD4<Float>(-forward, 0)
        matrix.columns.3 = SIMD4<Float>(position, 1)

        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 0.28 : 0
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        cameraNode.simdTransform = matrix
        SCNTransaction.commit()
        setNeedsDisplay()
    }

    private func panTarget(deltaX: CGFloat, deltaY: CGFloat) {
        let forward = (target - cameraPosition).normalized
        let right = simd_cross(forward, SIMD3<Float>(0, 1, 0)).normalized
        let up = simd_cross(right, forward).normalized
        let scale = distance * 0.00135
        target -= right * Float(deltaX) * scale
        target += up * Float(deltaY) * scale
        applyCamera(animated: false)
    }

    // MARK: - Gestures

    @objc private func handleOrbitPan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: self)
        switch gesture.state {
        case .began:
            lastPanTranslation = .zero
        case .changed:
            let deltaX = translation.x - lastPanTranslation.x
            let deltaY = translation.y - lastPanTranslation.y
            lastPanTranslation = translation
            yaw -= Float(deltaX) * 0.009
            pitch = (pitch + Float(deltaY) * 0.008).clamped(to: 0.04...1.50)
            applyCamera(animated: false)
        default:
            break
        }
    }

    @objc private func handleTwoFingerPan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: self)
        switch gesture.state {
        case .began:
            lastPanTranslation = .zero
        case .changed:
            let deltaX = translation.x - lastPanTranslation.x
            let deltaY = translation.y - lastPanTranslation.y
            lastPanTranslation = translation
            panTarget(deltaX: deltaX, deltaY: deltaY)
        default:
            break
        }
    }

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        guard gesture.state == .changed else { return }
        let factor = Float(gesture.scale)
        distance = (distance / max(factor, 0.05)).clamped(to: 4...180)
        gesture.scale = 1
        applyCamera(animated: false)
    }

    @objc private func handleSketchDraw(_ gesture: SketchDrawGestureRecognizer) {
        guard activeTool == .sketch else { return }
        let point = gesture.location(in: self)
        switch gesture.state {
        case .began:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            if let local = sketchPoint(at: point) {
                onSketchBegan?(local)
            }
        case .changed:
            if let local = sketchPoint(at: point) {
                onSketchMoved?(local)
            }
        case .ended:
            if let local = sketchPoint(at: point) {
                onSketchEnded?(local)
            }
        default:
            break
        }
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: self)
        if activeTool == .measure {
            let hit = hitTest(point, options: [
                .categoryBitMask: 1,
                .searchMode: SCNHitTestSearchMode.closest.rawValue,
                .ignoreHiddenNodes: true
            ]).first
            if let hit {
                onMeasurePoint?(SIMD3<Float>(hit.worldCoordinates.x, hit.worldCoordinates.y, hit.worldCoordinates.z))
            } else if let world = groundPoint(at: point) {
                onMeasurePoint?(world)
            }
            return
        }

        guard activeTool == .select else { return }
        let hit = hitTest(point, options: [
            .categoryBitMask: 1,
            .searchMode: SCNHitTestSearchMode.closest.rawValue,
            .ignoreHiddenNodes: true
        ]).first
        onSelect?(hit.flatMap { bodyID(from: $0.node) })
    }

    @objc private func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        if let bounds = lastBounds {
            frame(bounds: bounds, animated: true)
        }
    }

    @objc private func handleHover(_ gesture: UIHoverGestureRecognizer) {
        guard activeTool == .sketch else {
            setHoverVisible(false)
            return
        }
        let point = gesture.location(in: self)
        switch gesture.state {
        case .began, .changed:
            if let local = sketchPoint(at: point) {
                showHover(at: local)
            }
        case .ended, .cancelled:
            setHoverVisible(false)
        default:
            break
        }
    }

    // MARK: - Pencil

    func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onPencilDoubleTap?()
    }

    // MARK: - Geometry picking

    private func bodyID(from node: SCNNode?) -> UUID? {
        var current = node
        while let value = current {
            if let name = value.name, name.hasPrefix("body:") {
                return UUID(uuidString: String(name.dropFirst(5)))
            }
            current = value.parent
        }
        return nil
    }

    private func screenRay(at point: CGPoint) -> (origin: SIMD3<Float>, direction: SIMD3<Float>)? {
        guard bounds.width > 1, bounds.height > 1 else { return nil }
        let near = unprojectPoint(SCNVector3(Float(point.x), Float(point.y), 0))
        let far = unprojectPoint(SCNVector3(Float(point.x), Float(point.y), 1))
        let origin = SIMD3<Float>(near.x, near.y, near.z)
        let direction = SIMD3<Float>(far.x - near.x, far.y - near.y, far.z - near.z).normalized
        return (origin, direction)
    }

    private func groundPoint(at point: CGPoint) -> SIMD3<Float>? {
        guard let ray = screenRay(at: point) else { return nil }
        return rayPlaneIntersection(
            origin: ray.origin,
            direction: ray.direction,
            planeOrigin: .zero,
            planeNormal: SIMD3<Float>(0, 1, 0)
        )
    }

    private func sketchPoint(at point: CGPoint) -> SIMD2<Float>? {
        guard let ray = screenRay(at: point) else { return nil }
        let frame = activePlane.frame
        guard let world = rayPlaneIntersection(
            origin: ray.origin,
            direction: ray.direction,
            planeOrigin: frame.origin,
            planeNormal: frame.normal
        ) else { return nil }
        let local = frame.local(from: world)
        return snappedLocal(local)
    }

    private func snappedLocal(_ local: SIMD2<Float>) -> SIMD2<Float> {
        var result = snap(local, to: 1)
        var best = Float(2.2)
        for candidate in snapCandidates {
            let distance = simd_distance(candidate, local)
            if distance < best {
                best = distance
                result = candidate
            }
        }
        return result
    }

    private func showHover(at local: SIMD2<Float>) {
        guard let cursor = hoverRoot.childNodes.first else { return }
        let point = activePlane.frame.point(local, offset: 0.12)
        cursor.simdPosition = point
        cursor.isHidden = false
    }

    private func setHoverVisible(_ visible: Bool) {
        hoverRoot.childNodes.forEach { $0.isHidden = !visible }
    }

    // MARK: - UIGestureRecognizerDelegate

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        if (gestureRecognizer === pinch && otherGestureRecognizer === twoFingerPan) ||
            (gestureRecognizer === twoFingerPan && otherGestureRecognizer === pinch) {
            return true
        }
        return false
    }

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if gestureRecognizer === sketchPan {
            return activeTool == .sketch
        }
        if gestureRecognizer === orbitPan {
            return activeTool != .sketch
        }
        return true
    }
}

/// A one-finger drawing recognizer that reports positions in the view's
/// coordinate space. It gives Apple Pencil input precedence and leaves
/// two-finger navigation to the camera recognizers.
final class SketchDrawGestureRecognizer: UIGestureRecognizer {
    private(set) var isPencil = false
    private var currentPoint: CGPoint = .zero

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        if numberOfTouches > 1 {
            state = .cancelled
            return
        }
        guard let touch = touches.first else {
            state = .failed
            return
        }
        currentPoint = touch.location(in: view)
        isPencil = touch.type == .pencil
        state = .began
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        if numberOfTouches > 1 {
            state = .cancelled
            return
        }
        guard let touch = touches.first else { return }
        currentPoint = touch.location(in: view)
        state = .changed
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        guard touches.first != nil else {
            state = .ended
            return
        }
        currentPoint = touches.first?.location(in: view) ?? currentPoint
        state = .ended
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .cancelled
    }

    override func reset() {
        super.reset()
        isPencil = false
    }
}
