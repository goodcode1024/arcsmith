import Foundation
import simd

// Small, dependency-free math helpers used throughout the modeller.

extension SIMD3 where Scalar == Float {
    var length: Float { simd_length(self) }

    var normalized: SIMD3<Float> {
        let l = simd_length(self)
        return l > 0.000001 ? self / l : SIMD3<Float>(0, 1, 0)
    }

    func clamped(min lower: SIMD3<Float>, max upper: SIMD3<Float>) -> SIMD3<Float> {
        SIMD3<Float>(
            Swift.max(lower.x, Swift.min(upper.x, x)),
            Swift.max(lower.y, Swift.min(upper.y, y)),
            Swift.max(lower.z, Swift.min(upper.z, z))
        )
    }
}

extension SIMD2 where Scalar == Float {
    var length: Float { simd_length(self) }
}

extension Float {
    var radians: Float { self * .pi / 180 }
    var degrees: Float { self * 180 / .pi }

    func clamped(to range: ClosedRange<Float>) -> Float {
        Swift.max(range.lowerBound, Swift.min(range.upperBound, self))
    }
}

extension simd_float4x4 {
    static func translation(_ value: SIMD3<Float>) -> simd_float4x4 {
        var matrix = matrix_identity_float4x4
        matrix.columns.3 = SIMD4<Float>(value.x, value.y, value.z, 1)
        return matrix
    }

    static func uniformScale(_ value: Float) -> simd_float4x4 {
        var matrix = matrix_identity_float4x4
        matrix.columns.0.x = value
        matrix.columns.1.y = value
        matrix.columns.2.z = value
        return matrix
    }

    static func rotation(radians: Float, axis: SIMD3<Float>) -> simd_float4x4 {
        simd_float4x4(simd_quatf(angle: radians, axis: axis.normalized))
    }

    static func euler(degrees value: SIMD3<Float>) -> simd_float4x4 {
        let rx = simd_float4x4.rotation(radians: value.x.radians, axis: SIMD3<Float>(1, 0, 0))
        let ry = simd_float4x4.rotation(radians: value.y.radians, axis: SIMD3<Float>(0, 1, 0))
        let rz = simd_float4x4.rotation(radians: value.z.radians, axis: SIMD3<Float>(0, 0, 1))
        return ry * rx * rz
    }

    func transform(point: SIMD3<Float>) -> SIMD3<Float> {
        let result = self * SIMD4<Float>(point.x, point.y, point.z, 1)
        guard abs(result.w) > 0.000001 else { return SIMD3<Float>(result.x, result.y, result.z) }
        return SIMD3<Float>(result.x, result.y, result.z) / result.w
    }

    func transform(direction: SIMD3<Float>) -> SIMD3<Float> {
        let result = self * SIMD4<Float>(direction.x, direction.y, direction.z, 0)
        return SIMD3<Float>(result.x, result.y, result.z)
    }
}

func snap(_ value: Float, to step: Float) -> Float {
    guard step > 0 else { return value }
    return (value / step).rounded() * step
}

func snap(_ value: SIMD2<Float>, to step: Float) -> SIMD2<Float> {
    SIMD2<Float>(snap(value.x, to: step), snap(value.y, to: step))
}

func lerp(_ a: Float, _ b: Float, _ t: Float) -> Float {
    a + (b - a) * t
}

func rayPlaneIntersection(
    origin: SIMD3<Float>,
    direction: SIMD3<Float>,
    planeOrigin: SIMD3<Float>,
    planeNormal: SIMD3<Float>
) -> SIMD3<Float>? {
    let denominator = simd_dot(direction, planeNormal)
    guard abs(denominator) > 0.00001 else { return nil }
    let t = simd_dot(planeOrigin - origin, planeNormal) / denominator
    guard t > 0 else { return nil }
    return origin + direction * t
}
