import Foundation
import simd

/// A local 2D coordinate frame in 3D. `normal` is u x v.
struct PlaneFrame {
    var origin: SIMD3<Float>
    var u: SIMD3<Float>
    var v: SIMD3<Float>

    var normal: SIMD3<Float> { simd_normalize(simd_cross(u, v)) }

    func point(_ local: SIMD2<Float>, offset: Float = 0) -> SIMD3<Float> {
        origin + u * local.x + v * local.y + normal * offset
    }

    func local(from world: SIMD3<Float>) -> SIMD2<Float> {
        let delta = world - origin
        return SIMD2<Float>(simd_dot(delta, u), simd_dot(delta, v))
    }

    static let ground = PlaneFrame(
        origin: .zero,
        u: SIMD3<Float>(1, 0, 0),
        v: SIMD3<Float>(0, 0, -1)
    )

    static let front = PlaneFrame(
        origin: .zero,
        u: SIMD3<Float>(1, 0, 0),
        v: SIMD3<Float>(0, 1, 0)
    )

    static let side = PlaneFrame(
        origin: .zero,
        u: SIMD3<Float>(0, 0, -1),
        v: SIMD3<Float>(0, 1, 0)
    )
}
