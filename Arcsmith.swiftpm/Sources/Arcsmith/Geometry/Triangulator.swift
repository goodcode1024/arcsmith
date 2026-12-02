import Foundation
import simd

/// Ear-clipping triangulation for simple 2D polygons. Returns triangles as
/// index triples into the supplied polygon.
enum Triangulator {
    static func triangulate(_ polygon: [SIMD2<Float>]) -> [(Int, Int, Int)] {
        var points = polygon
        if points.count > 1, simd_distance(points.first!, points.last!) < 0.0001 {
            points.removeLast()
        }
        guard points.count >= 3 else { return [] }

        var indices = Array(0..<points.count)
        var area: Float = 0
        for i in 0..<points.count {
            let j = (i + 1) % points.count
            area += points[i].x * points[j].y - points[j].x * points[i].y
        }
        if area < 0 {
            indices.reverse()
        }

        var result: [(Int, Int, Int)] = []
        var guardCount = 0
        while indices.count > 3, guardCount < points.count * points.count {
            guardCount += 1
            var clipped = false
            for position in 0..<indices.count {
                let i0 = indices[(position + indices.count - 1) % indices.count]
                let i1 = indices[position]
                let i2 = indices[(position + 1) % indices.count]
                let a = points[i0]
                let b = points[i1]
                let c = points[i2]

                let cross = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
                if cross <= 0.00001 { continue }

                var containsPoint = false
                for other in indices where other != i0 && other != i1 && other != i2 {
                    if pointInTriangle(points[other], a, b, c) {
                        containsPoint = true
                        break
                    }
                }
                if containsPoint { continue }

                result.append((i0, i1, i2))
                indices.remove(at: position)
                clipped = true
                break
            }
            if !clipped { break }
        }

        if indices.count == 3 {
            result.append((indices[0], indices[1], indices[2]))
        }

        if result.isEmpty, points.count >= 3 {
            // Defensive fallback for a nearly-degenerate profile.
            for i in 1..<(points.count - 1) {
                result.append((0, i, i + 1))
            }
        }
        return result
    }

    private static func pointInTriangle(
        _ p: SIMD2<Float>,
        _ a: SIMD2<Float>,
        _ b: SIMD2<Float>,
        _ c: SIMD2<Float>
    ) -> Bool {
        let d1 = sign(p, a, b)
        let d2 = sign(p, b, c)
        let d3 = sign(p, c, a)
        let hasNegative = d1 < 0 || d2 < 0 || d3 < 0
        let hasPositive = d1 > 0 || d2 > 0 || d3 > 0
        return !(hasNegative && hasPositive)
    }

    private static func sign(
        _ p1: SIMD2<Float>,
        _ p2: SIMD2<Float>,
        _ p3: SIMD2<Float>
    ) -> Float {
        (p1.x - p3.x) * (p2.y - p3.y) - (p2.x - p3.x) * (p1.y - p3.y)
    }
}
