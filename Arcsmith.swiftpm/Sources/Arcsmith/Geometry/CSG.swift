import Foundation
import simd

// A compact port of Evan Wallace's BSP-based constructive solid geometry
// algorithm, adapted to Swift and SIMD. It runs entirely on the device.

private let csgEpsilon: Float = 0.0001
private let csgCoplanar = 0
private let csgFront = 1
private let csgBack = 2
private let csgSpanning = 3

struct CSGVertex {
    var position: SIMD3<Float>
    var normal: SIMD3<Float>

    func interpolated(to other: CSGVertex, _ t: Float) -> CSGVertex {
        CSGVertex(
            position: position + (other.position - position) * t,
            normal: (normal + (other.normal - normal) * t).normalized
        )
    }
}

struct CSGPlane: Equatable {
    var normal: SIMD3<Float>
    var w: Float

    init(normal: SIMD3<Float>, w: Float) {
        self.normal = normal
        self.w = w
    }

    init?(a: SIMD3<Float>, b: SIMD3<Float>, c: SIMD3<Float>) {
        let cross = simd_cross(b - a, c - a)
        let length = simd_length(cross)
        guard length > 0.0000001 else { return nil }
        normal = cross / length
        w = simd_dot(normal, a)
    }

    func flipped() -> CSGPlane {
        CSGPlane(normal: -normal, w: -w)
    }

    func splitPolygon(
        _ polygon: CSGPolygon,
        coplanarFront: inout [CSGPolygon],
        coplanarBack: inout [CSGPolygon],
        front: inout [CSGPolygon],
        back: inout [CSGPolygon]
    ) {
        var polygonType = 0
        var types: [Int] = []
        types.reserveCapacity(polygon.vertices.count)

        for vertex in polygon.vertices {
            let t = simd_dot(normal, vertex.position) - w
            let type: Int
            if t < -csgEpsilon {
                type = csgBack
            } else if t > csgEpsilon {
                type = csgFront
            } else {
                type = csgCoplanar
            }
            polygonType |= type
            types.append(type)
        }

        switch polygonType {
        case csgCoplanar:
            if simd_dot(normal, polygon.plane.normal) > 0 {
                coplanarFront.append(polygon)
            } else {
                coplanarBack.append(polygon)
            }
        case csgFront:
            front.append(polygon)
        case csgBack:
            back.append(polygon)
        case csgSpanning:
            var frontVertices: [CSGVertex] = []
            var backVertices: [CSGVertex] = []
            let count = polygon.vertices.count
            for i in 0..<count {
                let j = (i + 1) % count
                let ti = types[i]
                let tj = types[j]
                let vi = polygon.vertices[i]
                let vj = polygon.vertices[j]

                if ti != csgBack { frontVertices.append(vi) }
                if ti != csgFront { backVertices.append(vi) }

                if (ti | tj) == csgSpanning {
                    let denominator = simd_dot(normal, vj.position - vi.position)
                    if abs(denominator) > 0.0000001 {
                        let t = (w - simd_dot(normal, vi.position)) / denominator
                        let vertex = vi.interpolated(to: vj, t.clamped(to: 0...1))
                        frontVertices.append(vertex)
                        backVertices.append(vertex)
                    }
                }
            }
            if frontVertices.count >= 3, let piece = CSGPolygon(vertices: frontVertices) {
                front.append(piece)
            }
            if backVertices.count >= 3, let piece = CSGPolygon(vertices: backVertices) {
                back.append(piece)
            }
        default:
            break
        }
    }
}

struct CSGPolygon {
    var vertices: [CSGVertex]
    var plane: CSGPlane

    init?(vertices: [CSGVertex]) {
        guard vertices.count >= 3 else { return nil }
        // Clipped polygons can begin with collinear points; search for a
        // non-degenerate triangle so a valid plane is always found.
        guard let plane = CSGPolygon.plane(for: vertices) else { return nil }
        self.vertices = vertices
        self.plane = plane
    }

    private static func plane(for vertices: [CSGVertex]) -> CSGPlane? {
        let origin = vertices[0].position
        for i in 1..<(vertices.count - 1) {
            for j in (i + 1)..<vertices.count {
                if let plane = CSGPlane(
                    a: origin,
                    b: vertices[i].position,
                    c: vertices[j].position
                ) {
                    return plane
                }
            }
        }
        return nil
    }

    func flipped() -> CSGPolygon? {
        var reversed = Array(vertices.reversed())
        for index in reversed.indices {
            reversed[index].normal = -reversed[index].normal
        }
        return CSGPolygon(vertices: reversed)
    }
}

final class CSGNode {
    var plane: CSGPlane?
    var front: CSGNode?
    var back: CSGNode?
    var polygons: [CSGPolygon] = []

    init() {}

    init(polygons: [CSGPolygon]) {
        addPolygons(polygons)
    }

    func clone() -> CSGNode {
        let node = CSGNode()
        node.plane = plane
        node.front = front?.clone()
        node.back = back?.clone()
        node.polygons = polygons
        return node
    }

    func invert() {
        var flippedPolygons: [CSGPolygon] = []
        flippedPolygons.reserveCapacity(polygons.count)
        for polygon in polygons {
            if let flipped = polygon.flipped() {
                flippedPolygons.append(flipped)
            }
        }
        polygons = flippedPolygons
        plane = plane?.flipped()
        front?.invert()
        back?.invert()
        let oldFront = front
        front = back
        back = oldFront
    }

    func clipPolygons(_ input: [CSGPolygon]) -> [CSGPolygon] {
        guard let plane else { return input }
        var frontPolygons: [CSGPolygon] = []
        var backPolygons: [CSGPolygon] = []
        var coplanarFrontPolygons: [CSGPolygon] = []
        var coplanarBackPolygons: [CSGPolygon] = []
        for polygon in input {
            plane.splitPolygon(
                polygon,
                coplanarFront: &coplanarFrontPolygons,
                coplanarBack: &coplanarBackPolygons,
                front: &frontPolygons,
                back: &backPolygons
            )
        }
        frontPolygons.append(contentsOf: coplanarFrontPolygons)
        backPolygons.append(contentsOf: coplanarBackPolygons)
        if let front {
            frontPolygons = front.clipPolygons(frontPolygons)
        }
        if let back {
            backPolygons = back.clipPolygons(backPolygons)
        } else {
            backPolygons.removeAll()
        }
        return frontPolygons + backPolygons
    }

    func clipTo(_ other: CSGNode) {
        polygons = other.clipPolygons(polygons)
        front?.clipTo(other)
        back?.clipTo(other)
    }

    func allPolygons() -> [CSGPolygon] {
        var result = polygons
        result.append(contentsOf: front?.allPolygons() ?? [])
        result.append(contentsOf: back?.allPolygons() ?? [])
        return result
    }

    func addPolygons(_ input: [CSGPolygon]) {
        guard !input.isEmpty else { return }
        guard let plane else {
            self.plane = input[0].plane
            polygons = input
            return
        }

        var frontPolygons: [CSGPolygon] = []
        var backPolygons: [CSGPolygon] = []
        var coplanarFrontPolygons: [CSGPolygon] = []
        var coplanarBackPolygons: [CSGPolygon] = []
        for polygon in input {
            plane.splitPolygon(
                polygon,
                coplanarFront: &coplanarFrontPolygons,
                coplanarBack: &coplanarBackPolygons,
                front: &frontPolygons,
                back: &backPolygons
            )
        }
        polygons.append(contentsOf: coplanarFrontPolygons)
        polygons.append(contentsOf: coplanarBackPolygons)
        if !frontPolygons.isEmpty {
            if front == nil { front = CSGNode() }
            front?.addPolygons(frontPolygons)
        }
        if !backPolygons.isEmpty {
            if back == nil { back = CSGNode() }
            back?.addPolygons(backPolygons)
        }
    }
}

enum BooleanOperation: String, CaseIterable, Codable, Identifiable {
    case union
    case subtract
    case intersect

    var id: String { rawValue }

    var title: String {
        switch self {
        case .union: return "Union"
        case .subtract: return "Subtract"
        case .intersect: return "Intersect"
        }
    }

    var symbol: String {
        switch self {
        case .union: return "circle.grid.cross"
        case .subtract: return "circle.slash"
        case .intersect: return "circle.lefthalf.filled"
        }
    }

    var shortDescription: String {
        switch self {
        case .union: return "Combine two solids"
        case .subtract: return "Cut the tool out of the target"
        case .intersect: return "Keep only the overlap"
        }
    }
}

enum CSG {
    static func apply(_ operation: BooleanOperation, to a: Mesh, and b: Mesh) -> Mesh? {
        guard !a.isEmpty, !b.isEmpty else { return nil }
        guard a.triangleCount + b.triangleCount < 18000 else { return nil }

        let nodeA = CSGNode(polygons: a.csgPolygons())
        let nodeB = CSGNode(polygons: b.csgPolygons())
        guard !nodeA.polygons.isEmpty, !nodeB.polygons.isEmpty else { return nil }

        let result: CSGNode
        switch operation {
        case .union:
            result = union(nodeA, nodeB)
        case .subtract:
            result = subtract(nodeA, nodeB)
        case .intersect:
            result = intersect(nodeA, nodeB)
        }

        let mesh = result.toMesh()
        return mesh.isEmpty ? nil : mesh
    }

    private static func union(_ a: CSGNode, _ b: CSGNode) -> CSGNode {
        let left = a.clone()
        let right = b.clone()
        left.clipTo(right)
        right.clipTo(left)
        right.invert()
        right.clipTo(left)
        right.invert()
        left.addPolygons(right.allPolygons())
        return left
    }

    private static func subtract(_ a: CSGNode, _ b: CSGNode) -> CSGNode {
        let left = a.clone()
        let right = b.clone()
        left.invert()
        left.clipTo(right)
        right.clipTo(left)
        right.invert()
        right.clipTo(left)
        right.invert()
        left.addPolygons(right.allPolygons())
        left.invert()
        return left
    }

    private static func intersect(_ a: CSGNode, _ b: CSGNode) -> CSGNode {
        let left = a.clone()
        let right = b.clone()
        left.invert()
        right.clipTo(left)
        right.invert()
        left.clipTo(right)
        right.clipTo(left)
        left.addPolygons(right.allPolygons())
        left.invert()
        return left
    }
}

private extension Mesh {
    func csgPolygons() -> [CSGPolygon] {
        var result: [CSGPolygon] = []
        result.reserveCapacity(triangleCount)
        var i = 0
        while i + 2 < indices.count {
            let a = positions[Int(indices[i])]
            let b = positions[Int(indices[i + 1])]
            let c = positions[Int(indices[i + 2])]
            let normal = simd_cross(b - a, c - a)
            if simd_length(normal) > 0.0000001 {
                let n = simd_normalize(normal)
                let vertices = [
                    CSGVertex(position: a, normal: n),
                    CSGVertex(position: b, normal: n),
                    CSGVertex(position: c, normal: n)
                ]
                if let polygon = CSGPolygon(vertices: vertices) {
                    result.append(polygon)
                }
            }
            i += 3
        }
        return result
    }
}

private extension CSGNode {
    func toMesh() -> Mesh {
        var positions: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        for polygon in allPolygons() {
            guard polygon.vertices.count >= 3 else { continue }
            let first = UInt32(positions.count)
            for vertex in polygon.vertices {
                positions.append(vertex.position)
            }
            for i in 1..<(polygon.vertices.count - 1) {
                indices.append(contentsOf: [first, first + UInt32(i), first + UInt32(i + 1)])
            }
        }
        return Mesh(positions: positions, indices: indices).compacted()
    }
}
