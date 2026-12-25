public struct SwipeVector: Equatable, Sendable {
    public let dx: Double
    public let dy: Double

    public init(dx: Double, dy: Double) {
        self.dx = dx
        self.dy = dy
    }
}

public struct SwipeGestureMapper: Equatable, Sendable {
    public let minimumDistance: Double
    public let axisDominanceRatio: Double
    public let invertedVerticalAxis: Bool

    public init(
        minimumDistance: Double = 24.0,
        axisDominanceRatio: Double = 1.2,
        invertedVerticalAxis: Bool = false
    ) {
        precondition(minimumDistance >= 0)
        precondition(axisDominanceRatio >= 1.0)
        self.minimumDistance = minimumDistance
        self.axisDominanceRatio = axisDominanceRatio
        self.invertedVerticalAxis = invertedVerticalAxis
    }

    public func direction(for vector: SwipeVector) -> MoveDirection? {
        let absX = abs(vector.dx)
        let absY = abs(vector.dy)

        guard max(absX, absY) >= minimumDistance else {
            return nil
        }

        let dominant = max(absX, absY)
        let subordinate = min(absX, absY)
        if subordinate > 0 && dominant < subordinate * axisDominanceRatio {
            return nil
        }

        if absX > absY {
            return vector.dx > 0 ? .right : .left
        }

        let effectiveDy = invertedVerticalAxis ? -vector.dy : vector.dy
        return effectiveDy > 0 ? .up : .down
    }

    public func direction(for vector: SwipeVector, sensitivity: SwipeSensitivitySnapshot) -> MoveDirection? {
        guard sensitivity.acceptsTranslation(dx: vector.dx, dy: vector.dy) else {
            return nil
        }
        let effectiveMapper = SwipeGestureMapper(
            minimumDistance: sensitivity.minimumDistance,
            axisDominanceRatio: axisDominanceRatio,
            invertedVerticalAxis: invertedVerticalAxis
        )
        return effectiveMapper.direction(for: vector)
    }
}
