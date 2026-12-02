import Foundation
import simd

enum MeshExportFormat: String, CaseIterable, Identifiable {
    case stl
    case obj

    var id: String { rawValue }

    var title: String {
        switch self {
        case .stl: return "STL"
        case .obj: return "OBJ"
        }
    }

    var detail: String {
        switch self {
        case .stl: return "Binary STL · slicers & 3D printing"
        case .obj: return "Wavefront OBJ · mesh editing"
        }
    }

    var fileExtension: String { rawValue }
}

enum MeshIO {
    static func data(for format: MeshExportFormat, bodies: [CADBody], projectName: String) -> Data {
        switch format {
        case .stl:
            return binarySTL(bodies: bodies, name: projectName)
        case .obj:
            return obj(bodies: bodies, name: projectName)
        }
    }

    static func write(
        format: MeshExportFormat,
        bodies: [CADBody],
        projectName: String,
        to url: URL
    ) throws {
        let data = data(for: format, bodies: bodies, projectName: projectName)
        try data.write(to: url, options: .atomic)
    }

    private static func binarySTL(bodies: [CADBody], name: String) -> Data {
        var triangles: [(SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)] = []
        for body in bodies where body.isVisible {
            let mesh = body.worldMesh
            var index = 0
            while index + 2 < mesh.indices.count {
                let a = mesh.positions[Int(mesh.indices[index])]
                let b = mesh.positions[Int(mesh.indices[index + 1])]
                let c = mesh.positions[Int(mesh.indices[index + 2])]
                let cross = simd_cross(b - a, c - a)
                if simd_length(cross) > 0.0000001 {
                    triangles.append((a, b, c))
                }
                index += 3
            }
        }

        var data = Data()
        var header = Array("Arcsmith / 弧匠 · \(name)".utf8.prefix(80))
        header.append(contentsOf: Array(repeating: 0, count: max(0, 80 - header.count)))
        data.append(contentsOf: header)
        data.appendLE(UInt32(triangles.count))

        for triangle in triangles {
            let normal = simd_cross(triangle.1 - triangle.0, triangle.2 - triangle.0).normalized
            data.appendLE(normal.x)
            data.appendLE(normal.y)
            data.appendLE(normal.z)
            for vertex in [triangle.0, triangle.1, triangle.2] {
                data.appendLE(vertex.x)
                data.appendLE(vertex.y)
                data.appendLE(vertex.z)
            }
            data.appendLE(UInt16(0))
        }
        return data
    }

    private static func obj(bodies: [CADBody], name: String) -> Data {
        var lines: [String] = [
            "# Arcsmith / 弧匠",
            "# Project: \(name)",
            "# Units: millimetres"
        ]
        var vertexOffset = 1

        for (bodyIndex, body) in bodies.enumerated() where body.isVisible {
            let mesh = body.worldMesh
            lines.append("g body_\(bodyIndex + 1)_\(body.name.replacingOccurrences(of: " ", with: "_"))")
            for position in mesh.positions {
                lines.append(String(format: "v %.4f %.4f %.4f", position.x, position.y, position.z))
            }
            var index = 0
            while index + 2 < mesh.indices.count {
                let a = Int(mesh.indices[index]) + vertexOffset
                let b = Int(mesh.indices[index + 1]) + vertexOffset
                let c = Int(mesh.indices[index + 2]) + vertexOffset
                lines.append("f \(a) \(b) \(c)")
                index += 3
            }
            vertexOffset += mesh.positions.count
        }

        return Data((lines.joined(separator: "\n") + "\n").utf8)
    }
}

private extension Data {
    mutating func appendLE<T: FixedWidthInteger>(_ value: T) {
        var little = value.littleEndian
        Swift.withUnsafeBytes(of: &little) { buffer in
            append(contentsOf: buffer)
        }
    }

    mutating func appendLE(_ value: Float) {
        var bits = value.bitPattern.littleEndian
        Swift.withUnsafeBytes(of: &bits) { buffer in
            append(contentsOf: buffer)
        }
    }
}
