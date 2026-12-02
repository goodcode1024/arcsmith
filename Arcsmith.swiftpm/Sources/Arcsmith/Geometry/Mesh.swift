import Foundation
import simd

struct BoundingBox {
    var min: SIMD3<Float>
    var max: SIMD3<Float>

    var center: SIMD3<Float> { (min + max) * 0.5 }
    var size: SIMD3<Float> { max - min }
    var radius: Float { Swift.max(0.001, simd_length(size) * 0.5) }
    var isEmpty: Bool { min.x > max.x || min.y > max.y || min.z > max.z }

    static let zero = BoundingBox(min: .zero, max: .zero)
}

/// A triangle mesh in millimetres.
struct Mesh: Codable, Equatable {
    var positions: [SIMD3<Float>]
    var indices: [UInt32]

    init(positions: [SIMD3<Float>] = [], indices: [UInt32] = []) {
        self.positions = positions
        self.indices = indices
    }

    var isEmpty: Bool { positions.isEmpty || indices.isEmpty }
    var triangleCount: Int { indices.count / 3 }

    var bounds: BoundingBox {
        guard let first = positions.first else { return .zero }
        var low = first
        var high = first
        for point in positions.dropFirst() {
            low = simd_min(low, point)
            high = simd_max(high, point)
        }
        return BoundingBox(min: low, max: high)
    }

    func transformed(by matrix: simd_float4x4) -> Mesh {
        var result = self
        result.positions = positions.map { matrix.transform(point: $0) }
        return result
    }

    /// Merges coincident vertices so that edges can be detected across the surface.
    func compacted(tolerance: Float = 0.0005) -> Mesh {
        guard !positions.isEmpty else { return self }
        let scale = 1.0 / max(tolerance, 0.00001)

        struct Key: Hashable {
            let x: Int
            let y: Int
            let z: Int
        }

        var lookup: [Key: UInt32] = [:]
        var outputPositions: [SIMD3<Float>] = []
        var outputIndices: [UInt32] = []
        outputPositions.reserveCapacity(positions.count)
        outputIndices.reserveCapacity(indices.count)

        for index in indices {
            let sourceIndex = Int(index)
            guard sourceIndex >= 0, sourceIndex < positions.count else { continue }
            let p = positions[sourceIndex]
            guard p.x.isFinite, p.y.isFinite, p.z.isFinite else { continue }
            let key = Key(
                x: Int((p.x * scale).rounded()),
                y: Int((p.y * scale).rounded()),
                z: Int((p.z * scale).rounded())
            )
            if let existing = lookup[key] {
                outputIndices.append(existing)
            } else {
                let newIndex = UInt32(outputPositions.count)
                lookup[key] = newIndex
                outputPositions.append(p)
                outputIndices.append(newIndex)
            }
        }

        // Drop degenerate triangles.
        var clean: [UInt32] = []
        clean.reserveCapacity(outputIndices.count)
        var i = 0
        while i + 2 < outputIndices.count {
            let a = outputIndices[i]
            let b = outputIndices[i + 1]
            let c = outputIndices[i + 2]
            if a != b, b != c, a != c {
                let ab = outputPositions[Int(b)] - outputPositions[Int(a)]
                let ac = outputPositions[Int(c)] - outputPositions[Int(a)]
                if simd_length(simd_cross(ab, ac)) > 0.0000001 {
                    clean.append(a)
                    clean.append(b)
                    clean.append(c)
                }
            }
            i += 3
        }

        return Mesh(positions: outputPositions, indices: clean)
    }

    /// Flip all faces if the closed volume is wound inward.
    func orientedOutward() -> Mesh {
        guard !isEmpty else { return self }
        var volume: Float = 0
        var i = 0
        while i + 2 < indices.count {
            let a = positions[Int(indices[i])]
            let b = positions[Int(indices[i + 1])]
            let c = positions[Int(indices[i + 2])]
            volume += simd_dot(a, simd_cross(b, c))
            i += 3
        }
        guard volume < 0 else { return self }
        var flipped = indices
        i = 0
        while i + 2 < flipped.count {
            flipped.swapAt(i + 1, i + 2)
            i += 3
        }
        return Mesh(positions: positions, indices: flipped)
    }

    static func merged(_ meshes: [Mesh]) -> Mesh {
        var positions: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        for mesh in meshes where !mesh.isEmpty {
            let base = UInt32(positions.count)
            positions.append(contentsOf: mesh.positions)
            indices.append(contentsOf: mesh.indices.map { $0 + base })
        }
        return Mesh(positions: positions, indices: indices)
    }

    struct EdgeKey: Hashable {
        let a: UInt32
        let b: UInt32

        init(_ first: UInt32, _ second: UInt32) {
            a = min(first, second)
            b = max(first, second)
        }
    }

    /// Boundary and crease edges, suitable for a crisp CAD overlay.
    func sharpEdges(angleThreshold: Float = 24) -> [(SIMD3<Float>, SIMD3<Float>)] {
        guard !isEmpty else { return [] }
        var edgeNormals: [EdgeKey: [SIMD3<Float>]] = [:]
        var edgeFaces: [EdgeKey: Int] = [:]

        var i = 0
        while i + 2 < indices.count {
            let ia = indices[i]
            let ib = indices[i + 1]
            let ic = indices[i + 2]
            let a = positions[Int(ia)]
            let b = positions[Int(ib)]
            let c = positions[Int(ic)]
            let normal = simd_cross(b - a, c - a)
            if simd_length(normal) > 0.0000001 {
                let n = simd_normalize(normal)
                for pair in [(ia, ib), (ib, ic), (ic, ia)] {
                    let key = EdgeKey(pair.0, pair.1)
                    edgeNormals[key, default: []].append(n)
                    edgeFaces[key, default: 0] += 1
                }
            }
            i += 3
        }

        let cosine = cos(angleThreshold.radians)
        var result: [(SIMD3<Float>, SIMD3<Float>)] = []
        for (key, faces) in edgeFaces {
            let normals = edgeNormals[key] ?? []
            var visible = faces == 1
            if !visible, normals.count >= 2 {
                for index in 1..<normals.count {
                    if simd_dot(normals[0], normals[index]) < cosine {
                        visible = true
                        break
                    }
                }
            }
            if visible, Int(key.a) < positions.count, Int(key.b) < positions.count {
                result.append((positions[Int(key.a)], positions[Int(key.b)]))
            }
        }
        return result
    }
}
