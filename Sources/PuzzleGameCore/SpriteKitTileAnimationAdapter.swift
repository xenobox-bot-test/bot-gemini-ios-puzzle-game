#if canImport(SpriteKit)
import SpriteKit

public struct SpriteKitTileAnimationConfig: Equatable, Sendable {
    public let slideDuration: TimeInterval
    public let mergePopScale: CGFloat
    public let mergePopDuration: TimeInterval
    public let spawnDuration: TimeInterval

    public init(
        slideDuration: TimeInterval = 0.12,
        mergePopScale: CGFloat = 1.15,
        mergePopDuration: TimeInterval = 0.08,
        spawnDuration: TimeInterval = 0.10
    ) {
        self.slideDuration = slideDuration
        self.mergePopScale = mergePopScale
        self.mergePopDuration = mergePopDuration
        self.spawnDuration = spawnDuration
    }
}

public enum SpriteKitTileActionFactory {
    public static func slideAction(to targetPoint: CGPoint, config: SpriteKitTileAnimationConfig = SpriteKitTileAnimationConfig()) -> SKAction {
        let action = SKAction.move(to: targetPoint, duration: config.slideDuration)
        action.timingMode = .easeOut
        return action
    }

    public static func mergePopAction(config: SpriteKitTileAnimationConfig = SpriteKitTileAnimationConfig()) -> SKAction {
        let half = config.mergePopDuration / 2.0
        let grow = SKAction.scale(to: config.mergePopScale, duration: half)
        grow.timingMode = .easeOut
        let shrink = SKAction.scale(to: 1.0, duration: half)
        shrink.timingMode = .easeIn
        return SKAction.sequence([grow, shrink])
    }

    public static func spawnAction(config: SpriteKitTileAnimationConfig = SpriteKitTileAnimationConfig()) -> SKAction {
        let reset = SKAction.scale(to: 0.1, duration: 0)
        let popIn = SKAction.scale(to: 1.0, duration: config.spawnDuration)
        popIn.timingMode = .easeOut
        return SKAction.sequence([reset, popIn])
    }
}
#endif
