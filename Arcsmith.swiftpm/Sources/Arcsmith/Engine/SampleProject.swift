import Foundation
import simd

enum SampleProject {
    static func make() -> Project {
        var project = Project(name: "Studio Headphone Stand", isSample: true)

        let baseMesh = MeshBuilder.cylinder(radius: 47, height: 9, segments: 96)
        var base = CADBody(name: "Ink Base", mesh: baseMesh, color: BodyColor.palette[4])
        base.position = .zero
        project.bodies.append(base)

        let ringMesh = MeshBuilder.torus(majorRadius: 34, minorRadius: 2.2, segments: 72, rings: 14)
        var ring = CADBody(name: "Copper Inlay", mesh: ringMesh, color: BodyColor.palette[5])
        ring.position = SIMD3<Float>(0, 7.2, 0)
        project.bodies.append(ring)

        let postMesh = MeshBuilder.cylinder(radius: 9, height: 108, segments: 64)
        var post = CADBody(name: "Copper Spine", mesh: postMesh, color: BodyColor.palette[5])
        post.position = SIMD3<Float>(0, 9, 0)
        project.bodies.append(post)

        let barMesh = MeshBuilder.box(width: 68, height: 10, depth: 20)
        var bar = CADBody(name: "Titanium Crossbar", mesh: barMesh, color: BodyColor.palette[0])
        bar.position = SIMD3<Float>(0, 112, 0)
        project.bodies.append(bar)

        let padMesh = MeshBuilder.cylinder(radius: 21, height: 8, segments: 64)
        var leftPad = CADBody(name: "Sage Pad L", mesh: padMesh, color: BodyColor.palette[2])
        leftPad.position = SIMD3<Float>(-31, 117, 0)
        leftPad.rotation = SIMD3<Float>(0, 0, 90)
        project.bodies.append(leftPad)

        var rightPad = CADBody(name: "Sage Pad R", mesh: padMesh, color: BodyColor.palette[2])
        rightPad.position = SIMD3<Float>(31, 117, 0)
        rightPad.rotation = SIMD3<Float>(0, 0, -90)
        project.bodies.append(rightPad)

        project.features = [
            Feature(title: "Sage Pad R", detail: "Cylinder · 42 × 8 mm", kind: .primitive),
            Feature(title: "Sage Pad L", detail: "Cylinder · 42 × 8 mm", kind: .primitive),
            Feature(title: "Titanium Crossbar", detail: "Box · 68 × 10 × 20 mm", kind: .primitive),
            Feature(title: "Copper Spine", detail: "Cylinder · 18 × 108 mm", kind: .primitive),
            Feature(title: "Copper Inlay", detail: "Torus · R34 / r2.2 mm", kind: .primitive),
            Feature(title: "Ink Base", detail: "Cylinder · 94 × 9 mm", kind: .primitive)
        ]
        return project
    }
}
