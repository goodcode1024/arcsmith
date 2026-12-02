import Foundation
import SwiftUI
import simd

struct BodyColor: Codable, Equatable, Hashable, Identifiable {
    var name: String
    var red: Double
    var green: Double
    var blue: Double

    var id: String { name }

    var color: Color {
        Color(red: red, green: green, blue: blue)
    }

    var uiColor: UIColor {
        UIColor(red: red, green: green, blue: blue, alpha: 1)
    }

    static let palette: [BodyColor] = [
        BodyColor(name: "Titanium", red: 0.73, green: 0.76, blue: 0.80),
        BodyColor(name: "Clay", red: 0.85, green: 0.47, blue: 0.29),
        BodyColor(name: "Sage", red: 0.44, green: 0.61, blue: 0.52),
        BodyColor(name: "Porcelain", red: 0.91, green: 0.89, blue: 0.84),
        BodyColor(name: "Ink", red: 0.20, green: 0.24, blue: 0.31),
        BodyColor(name: "Copper", red: 0.81, green: 0.53, blue: 0.31),
        BodyColor(name: "Glacier", red: 0.42, green: 0.68, blue: 0.78),
        BodyColor(name: "Plum", red: 0.51, green: 0.36, blue: 0.54)
    ]

    static let defaultColor = BodyColor(name: "Titanium", red: 0.73, green: 0.76, blue: 0.80)
}

struct CADBody: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var mesh: Mesh
    var color: BodyColor
    var position: SIMD3<Float>
    var rotation: SIMD3<Float>
    var scale: Float
    var isVisible: Bool
    var isLocked: Bool
    var createdAt: Date
    var revision: Int

    init(
        id: UUID = UUID(),
        name: String,
        mesh: Mesh,
        color: BodyColor = .defaultColor,
        position: SIMD3<Float> = .zero
    ) {
        self.id = id
        self.name = name
        self.mesh = mesh
        self.color = color
        self.position = position
        self.rotation = .zero
        self.scale = 1
        self.isVisible = true
        self.isLocked = false
        self.createdAt = Date()
        self.revision = 1
    }

    var transformMatrix: simd_float4x4 {
        simd_float4x4.translation(position)
            * simd_float4x4.euler(degrees: rotation)
            * simd_float4x4.uniformScale(max(scale, 0.01))
    }

    var worldMesh: Mesh {
        mesh.transformed(by: transformMatrix)
    }

    var triangleCount: Int { mesh.triangleCount }

    var sizeDescription: String {
        let bounds = worldMesh.bounds
        let size = bounds.size
        return String(format: "%.1f × %.1f × %.1f mm", size.x, size.y, size.z)
    }

    func duplicated() -> CADBody {
        var copy = self
        copy.id = UUID()
        copy.name = "\(name) copy"
        copy.position = position + SIMD3<Float>(10, 0, 10)
        copy.createdAt = Date()
        copy.revision = 1
        return copy
    }
}

enum FeatureKind: String, Codable {
    case primitive
    case sketch
    case extrude
    case boolean
    case transform
    case file
}

struct Feature: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var detail: String
    var kind: FeatureKind
    var date: Date = Date()
}

struct Project: Identifiable, Codable, Equatable {
    var schemaVersion: Int = 1
    var id: UUID
    var name: String
    var createdAt: Date
    var modifiedAt: Date
    var bodies: [CADBody]
    var features: [Feature]
    var isSample: Bool = false

    init(id: UUID = UUID(), name: String, isSample: Bool = false) {
        self.id = id
        self.name = name
        self.createdAt = Date()
        self.modifiedAt = Date()
        self.bodies = []
        self.features = []
        self.isSample = isSample
    }

    var triangleCount: Int {
        bodies.reduce(0) { $0 + $1.triangleCount }
    }

    var bounds: BoundingBox? {
        let meshes = bodies.filter(\.isVisible).map(\.worldMesh)
        guard let first = meshes.first(where: { !$0.isEmpty }) else { return nil }
        var low = first.bounds.min
        var high = first.bounds.max
        for mesh in meshes.dropFirst() where !mesh.isEmpty {
            low = simd_min(low, mesh.bounds.min)
            high = simd_max(high, mesh.bounds.max)
        }
        return BoundingBox(min: low, max: high)
    }

    mutating func log(_ title: String, detail: String, kind: FeatureKind) {
        features.insert(Feature(title: title, detail: detail, kind: kind), at: 0)
        if features.count > 40 {
            features.removeLast(features.count - 40)
        }
    }
}

struct ProjectSummary: Identifiable, Equatable {
    var id: UUID
    var name: String
    var modifiedAt: Date
    var createdAt: Date
    var bodyCount: Int
    var triangleCount: Int
    var isSample: Bool

    var relativeDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: modifiedAt, relativeTo: Date())
    }
}
