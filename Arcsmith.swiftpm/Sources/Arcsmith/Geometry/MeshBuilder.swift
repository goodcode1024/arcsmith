import Foundation
import simd

enum PrimitiveKind: String, CaseIterable, Codable, Identifiable {
    case box
    case cylinder
    case sphere
    case cone
    case torus

    var id: String { rawValue }

    var title: String {
        switch self {
        case .box: return "Box"
        case .cylinder: return "Cylinder"
        case .sphere: return "Sphere"
        case .cone: return "Cone"
        case .torus: return "Torus"
        }
    }

    var symbol: String {
        switch self {
        case .box: return "cube"
        case .cylinder: return "cylinder"
        case .sphere: return "globe"
        case .cone: return "cone"
        case .torus: return "circle.dashed"
        }
    }
}

struct PrimitiveParameters: Equatable {
    var width: Float = 40
    var height: Float = 40
    var depth: Float = 40
    var radius: Float = 20
    var minorRadius: Float = 7
    var segments: Int = 64

    static let `default` = PrimitiveParameters()
}

enum MeshBuilder {
    // MARK: - Primitives

    static func box(width: Float, height: Float, depth: Float) -> Mesh {
        let x = max(width, 0.1) * 0.5
        let z = max(depth, 0.1) * 0.5
        let h = max(height, 0.1)
        let positions: [SIMD3<Float>] = [
            SIMD3<Float>(-x, 0, -z),
            SIMD3<Float>(x, 0, -z),
            SIMD3<Float>(x, 0, z),
            SIMD3<Float>(-x, 0, z),
            SIMD3<Float>(-x, h, -z),
            SIMD3<Float>(x, h, -z),
            SIMD3<Float>(x, h, z),
            SIMD3<Float>(-x, h, z)
        ]
        let indices: [UInt32] = [
            0, 1, 2, 0, 2, 3,
            4, 7, 6, 4, 6, 5,
            0, 4, 5, 0, 5, 1,
            3, 2, 6, 3, 6, 7,
            0, 3, 7, 0, 7, 4,
            1, 5, 6, 1, 6, 2
        ]
        return Mesh(positions: positions, indices: indices).compacted()
    }

    static func cylinder(radius: Float, height: Float, segments: Int = 64) -> Mesh {
        let r = max(radius, 0.1)
        let h = max(height, 0.1)
        let n = max(segments, 8)
        var positions: [SIMD3<Float>] = []
        var indices: [UInt32] = []

        for i in 0..<n {
            let angle = Float(i) / Float(n) * 2 * .pi
            positions.append(SIMD3<Float>(r * cos(angle), 0, r * sin(angle)))
        }
        for i in 0..<n {
            let angle = Float(i) / Float(n) * 2 * .pi
            positions.append(SIMD3<Float>(r * cos(angle), h, r * sin(angle)))
        }
        let bottomCenter = UInt32(positions.count)
        positions.append(SIMD3<Float>(0, 0, 0))
        let topCenter = UInt32(positions.count)
        positions.append(SIMD3<Float>(0, h, 0))

        for i in 0..<n {
            let j = (i + 1) % n
            let b0 = UInt32(i)
            let b1 = UInt32(j)
            let t0 = UInt32(n + i)
            let t1 = UInt32(n + j)
            indices.append(contentsOf: [b0, t0, t1, b0, t1, b1])
            indices.append(contentsOf: [topCenter, t1, t0])
            indices.append(contentsOf: [bottomCenter, b0, b1])
        }
        return Mesh(positions: positions, indices: indices).compacted().orientedOutward()
    }

    static func sphere(radius: Float, segments: Int = 48, rings: Int = 24) -> Mesh {
        let r = max(radius, 0.1)
        let n = max(segments, 12)
        let stacks = max(rings, 8)
        var positions: [SIMD3<Float>] = []
        var indices: [UInt32] = []

        let top = UInt32(positions.count)
        positions.append(SIMD3<Float>(0, r, 0))
        var ringStart: [UInt32] = []
        for ring in 1..<stacks {
            ringStart.append(UInt32(positions.count))
            let phi = Float(ring) / Float(stacks) * .pi
            let y = r * cos(phi)
            let ringRadius = r * sin(phi)
            for segment in 0..<n {
                let theta = Float(segment) / Float(n) * 2 * .pi
                positions.append(SIMD3<Float>(ringRadius * cos(theta), y, ringRadius * sin(theta)))
            }
        }
        let bottom = UInt32(positions.count)
        positions.append(SIMD3<Float>(0, -r, 0))

        if let first = ringStart.first {
            for segment in 0..<n {
                let next = (segment + 1) % n
                indices.append(contentsOf: [top, first + UInt32(segment), first + UInt32(next)])
            }
        }

        if ringStart.count > 1 {
            for ring in 0..<(ringStart.count - 1) {
                let a0 = ringStart[ring]
                let b0 = ringStart[ring + 1]
                for segment in 0..<n {
                    let next = (segment + 1) % n
                    let a = a0 + UInt32(segment)
                    let an = a0 + UInt32(next)
                    let b = b0 + UInt32(segment)
                    let bn = b0 + UInt32(next)
                    indices.append(contentsOf: [a, b, bn, a, bn, an])
                }
            }
        }

        if let last = ringStart.last {
            for segment in 0..<n {
                let next = (segment + 1) % n
                indices.append(contentsOf: [bottom, last + UInt32(next), last + UInt32(segment)])
            }
        }

        var mesh = Mesh(positions: positions, indices: indices).compacted().orientedOutward()
        mesh.positions = mesh.positions.map { $0 + SIMD3<Float>(0, r, 0) }
        return mesh
    }

    static func cone(radius: Float, height: Float, segments: Int = 64) -> Mesh {
        let r = max(radius, 0.1)
        let h = max(height, 0.1)
        let n = max(segments, 8)
        var positions: [SIMD3<Float>] = []
        var indices: [UInt32] = []

        for i in 0..<n {
            let angle = Float(i) / Float(n) * 2 * .pi
            positions.append(SIMD3<Float>(r * cos(angle), 0, r * sin(angle)))
        }
        let center = UInt32(positions.count)
        positions.append(.zero)
        let apex = UInt32(positions.count)
        positions.append(SIMD3<Float>(0, h, 0))

        for i in 0..<n {
            let j = (i + 1) % n
            let a = UInt32(i)
            let b = UInt32(j)
            indices.append(contentsOf: [a, apex, b])
            indices.append(contentsOf: [center, b, a])
        }
        return Mesh(positions: positions, indices: indices).compacted().orientedOutward()
    }

    static func torus(majorRadius: Float, minorRadius: Float, segments: Int = 48, rings: Int = 24) -> Mesh {
        let major = max(majorRadius, 0.5)
        let minor = max(minorRadius, 0.1)
        let n = max(segments, 12)
        let m = max(rings, 8)
        var positions: [SIMD3<Float>] = []
        var indices: [UInt32] = []

        for i in 0..<n {
            let u = Float(i) / Float(n) * 2 * .pi
            for j in 0..<m {
                let v = Float(j) / Float(m) * 2 * .pi
                let ringRadius = major + minor * cos(v)
                positions.append(SIMD3<Float>(
                    ringRadius * cos(u),
                    minor * sin(v),
                    ringRadius * sin(u)
                ))
            }
        }

        for i in 0..<n {
            let ni = (i + 1) % n
            for j in 0..<m {
                let nj = (j + 1) % m
                let a = UInt32(i * m + j)
                let b = UInt32(ni * m + j)
                let c = UInt32(ni * m + nj)
                let d = UInt32(i * m + nj)
                indices.append(contentsOf: [a, b, c, a, c, d])
            }
        }

        var mesh = Mesh(positions: positions, indices: indices).compacted().orientedOutward()
        let low = mesh.bounds.min.y
        mesh.positions = mesh.positions.map { $0 - SIMD3<Float>(0, low, 0) }
        return mesh
    }

    static func primitive(kind: PrimitiveKind, parameters: PrimitiveParameters) -> Mesh {
        switch kind {
        case .box:
            return box(width: parameters.width, height: parameters.height, depth: parameters.depth)
        case .cylinder:
            return cylinder(radius: parameters.radius, height: parameters.height, segments: parameters.segments)
        case .sphere:
            return sphere(radius: parameters.radius, segments: parameters.segments, rings: max(8, parameters.segments / 2))
        case .cone:
            return cone(radius: parameters.radius, height: parameters.height, segments: parameters.segments)
        case .torus:
            return torus(majorRadius: parameters.radius, minorRadius: parameters.minorRadius, segments: parameters.segments, rings: max(8, parameters.segments / 2))
        }
    }

    // MARK: - Sketch extrusion

    static func extrude(
        polygon: [SIMD2<Float>],
        frame: PlaneFrame,
        distance: Float,
        symmetric: Bool = false
    ) -> Mesh {
        var points: [SIMD2<Float>] = []
        for point in polygon {
            if points.last.map({ simd_distance($0, point) > 0.0001 }) ?? true {
                points.append(point)
            }
        }
        if points.count > 1, simd_distance(points.first!, points.last!) < 0.0001 {
            points.removeLast()
        }
        guard points.count >= 3 else { return Mesh() }

        let area = signedArea(points)
        guard abs(area) > 0.0001 else { return Mesh() }
        if area < 0 { points.reverse() }

        let extrusion = max(abs(distance), 0.1)
        let startOffset: Float = symmetric ? -extrusion * 0.5 : 0
        let bottomOrigin = frame.origin + frame.normal * startOffset
        let topOrigin = bottomOrigin + frame.normal * extrusion

        var positions: [SIMD3<Float>] = []
        var indices: [UInt32] = []

        for point in points {
            positions.append(bottomOrigin + frame.u * point.x + frame.v * point.y)
        }
        for point in points {
            positions.append(topOrigin + frame.u * point.x + frame.v * point.y)
        }

        let triangles = Triangulator.triangulate(points)
        let count = points.count
        for triangle in triangles {
            // Bottom faces point against the extrusion normal.
            indices.append(contentsOf: [
                UInt32(triangle.2),
                UInt32(triangle.1),
                UInt32(triangle.0)
            ])
            // Top faces point with the extrusion normal.
            indices.append(contentsOf: [
                UInt32(count + triangle.0),
                UInt32(count + triangle.1),
                UInt32(count + triangle.2)
            ])
        }

        for i in 0..<count {
            let j = (i + 1) % count
            let b0 = UInt32(i)
            let b1 = UInt32(j)
            let t0 = UInt32(count + i)
            let t1 = UInt32(count + j)
            indices.append(contentsOf: [b0, b1, t1, b0, t1, t0])
        }

        return Mesh(positions: positions, indices: indices).compacted().orientedOutward()
    }

    static func signedArea(_ polygon: [SIMD2<Float>]) -> Float {
        guard polygon.count >= 3 else { return 0 }
        var area: Float = 0
        for i in 0..<polygon.count {
            let j = (i + 1) % polygon.count
            area += polygon[i].x * polygon[j].y - polygon[j].x * polygon[i].y
        }
        return area * 0.5
    }
}
