import Foundation
import simd

enum SketchPlane: String, CaseIterable, Codable, Identifiable {
    case ground
    case front
    case side

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ground: return "Ground"
        case .front: return "Front"
        case .side: return "Side"
        }
    }

    var symbol: String {
        switch self {
        case .ground: return "square.grid.2x2"
        case .front: return "rectangle"
        case .side: return "rectangle.portrait"
        }
    }

    var frame: PlaneFrame {
        switch self {
        case .ground: return .ground
        case .front: return .front
        case .side: return .side
        }
    }
}

enum SketchTool: String, CaseIterable, Identifiable {
    case line
    case rectangle
    case circle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .line: return "Line"
        case .rectangle: return "Rectangle"
        case .circle: return "Circle"
        }
    }

    var symbol: String {
        switch self {
        case .line: return "pencil.line"
        case .rectangle: return "rectangle.dashed"
        case .circle: return "circle.dashed"
        }
    }

    var instruction: String {
        switch self {
        case .line: return "Drag on the plane to draw a line. Repeat to close a profile."
        case .rectangle: return "Drag corner to corner."
        case .circle: return "Drag from the centre outwards."
        }
    }
}

struct SketchShape: Identifiable, Equatable {
    enum Kind: Equatable {
        case line(SIMD2<Float>, SIMD2<Float>)
        case rectangle(SIMD2<Float>, SIMD2<Float>)
        case circle(center: SIMD2<Float>, radius: Float)
    }

    var id: UUID = UUID()
    var kind: Kind

    var points: [SIMD2<Float>] {
        switch kind {
        case let .line(a, b):
            return [a, b]
        case let .rectangle(a, b):
            let low = SIMD2<Float>(min(a.x, b.x), min(a.y, b.y))
            let high = SIMD2<Float>(max(a.x, b.x), max(a.y, b.y))
            return [
                SIMD2<Float>(low.x, low.y),
                SIMD2<Float>(high.x, low.y),
                SIMD2<Float>(high.x, high.y),
                SIMD2<Float>(low.x, high.y)
            ]
        case let .circle(center, radius):
            let segments = 72
            return (0..<segments).map { index in
                let angle = Float(index) / Float(segments) * 2 * .pi
                return center + SIMD2<Float>(cos(angle), sin(angle)) * max(radius, 0.01)
            }
        }
    }

    var closedProfile: [SIMD2<Float>]? {
        switch kind {
        case .line:
            return nil
        case .rectangle, .circle:
            return points
        }
    }
}

struct SketchDraft: Equatable {
    var plane: SketchPlane = .ground
    var tool: SketchTool = .rectangle
    var shapes: [SketchShape] = []
    var dragStart: SIMD2<Float>?
    var dragCurrent: SIMD2<Float>?

    var isEmpty: Bool { shapes.isEmpty }

    var activeShape: SketchShape? {
        guard let start = dragStart, let current = dragCurrent else { return nil }
        switch tool {
        case .line:
            guard simd_distance(start, current) > 0.1 else { return nil }
            return SketchShape(kind: .line(start, current))
        case .rectangle:
            let delta = abs(current.x - start.x) + abs(current.y - start.y)
            guard delta > 0.1 else { return nil }
            return SketchShape(kind: .rectangle(start, current))
        case .circle:
            let radius = simd_distance(start, current)
            guard radius > 0.1 else { return nil }
            return SketchShape(kind: .circle(center: start, radius: radius))
        }
    }

    mutating func commitActiveShape() {
        guard let shape = activeShape else {
            dragStart = nil
            dragCurrent = nil
            return
        }
        switch shape.kind {
        case let .line(a, b):
            if simd_distance(a, b) >= 0.5 { shapes.append(shape) }
        case let .rectangle(a, b):
            if abs(a.x - b.x) >= 0.5, abs(a.y - b.y) >= 0.5 { shapes.append(shape) }
        case let .circle(_, radius):
            if radius >= 0.5 { shapes.append(shape) }
        }
        dragStart = nil
        dragCurrent = nil
    }

    var profiles: [[SIMD2<Float>]] {
        var result: [[SIMD2<Float>]] = []
        for shape in shapes {
            if let profile = shape.closedProfile {
                result.append(profile)
            }
        }
        result.append(contentsOf: closedLineLoops())
        return result.filter { $0.count >= 3 && abs(MeshBuilder.signedArea($0)) > 0.01 }
    }

    var hasClosedProfile: Bool { !profiles.isEmpty }

    var snapCandidates: [SIMD2<Float>] {
        var points: [SIMD2<Float>] = []
        for shape in shapes {
            switch shape.kind {
            case let .line(a, b):
                points.append(a)
                points.append(b)
            case let .rectangle(a, b):
                points.append(contentsOf: shape.points)
                points.append((a + b) * 0.5)
            case let .circle(center, _):
                points.append(center)
            }
        }
        return points
    }

    func snapped(_ point: SIMD2<Float>, grid: Float = 1, vertexTolerance: Float = 2.2) -> SIMD2<Float> {
        var best = snap(point, to: grid)
        var bestDistance = vertexTolerance
        for candidate in snapCandidates {
            let distance = simd_distance(candidate, point)
            if distance < bestDistance {
                bestDistance = distance
                best = candidate
            }
        }
        return best
    }

    private func closedLineLoops() -> [[SIMD2<Float>]] {
        let tolerance: Float = 0.35
        var segments: [(SIMD2<Float>, SIMD2<Float>)] = []
        for shape in shapes {
            if case let .line(a, b) = shape.kind {
                segments.append((a, b))
            }
        }
        guard segments.count >= 3 else { return [] }

        var unused = Array(segments.indices)
        var loops: [[SIMD2<Float>]] = []

        while let firstIndex = unused.first {
            unused.removeAll { $0 == firstIndex }
            let firstSegment = segments[firstIndex]
            var chain: [SIMD2<Float>] = [firstSegment.0, firstSegment.1]
            var closed = false

            for _ in 0..<segments.count {
                guard let tail = chain.last else { break }
                if chain.count >= 4, simd_distance(tail, chain[0]) < tolerance {
                    closed = true
                    break
                }
                var found: (Int, SIMD2<Float>)?
                for index in unused {
                    let segment = segments[index]
                    if simd_distance(segment.0, tail) < tolerance {
                        found = (index, segment.1)
                        break
                    }
                    if simd_distance(segment.1, tail) < tolerance {
                        found = (index, segment.0)
                        break
                    }
                }
                guard let found else { break }
                unused.removeAll { $0 == found.0 }
                chain.append(found.1)
            }

            if closed {
                chain.removeLast()
                if chain.count >= 3 {
                    loops.append(chain)
                }
            }
        }
        return loops
    }
}
