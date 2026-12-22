import Foundation

public enum PuzzleFeedbackEvent: Equatable, Sendable {
    case move
    case merge(highestValue: Int)
    case undo
    case gameOver
    case invalidMove
    case newGame
}

public enum PuzzleSoundEffect: Equatable, Sendable {
    case slide
    case merge
    case undo
    case gameOver
    case bump
}

public enum PuzzleHapticStyle: Equatable, Sendable {
    case light
    case medium
    case heavy
    case warning
}

public struct PuzzleFeedbackPlan: Equatable, Sendable {
    public let sound: PuzzleSoundEffect?
    public let haptic: PuzzleHapticStyle?
    public let animationDuration: Double
    public let isMotionReduced: Bool

    public init(
        sound: PuzzleSoundEffect?,
        haptic: PuzzleHapticStyle?,
        animationDuration: Double,
        isMotionReduced: Bool
    ) {
        self.sound = sound
        self.haptic = haptic
        self.animationDuration = animationDuration
        self.isMotionReduced = isMotionReduced
    }
}

public final class PuzzleFeedbackDispatcher {
    public static let defaultMoveDuration: Double = 0.14
    public static let defaultMergeDuration: Double = 0.18
    public static let defaultResetDuration: Double = 0.12

    private let onSound: ((PuzzleSoundEffect) -> Void)?
    private let onHaptic: ((PuzzleHapticStyle) -> Void)?

    public init(
        onSound: ((PuzzleSoundEffect) -> Void)? = nil,
        onHaptic: ((PuzzleHapticStyle) -> Void)? = nil
    ) {
        self.onSound = onSound
        self.onHaptic = onHaptic
    }

    public static func plan(for event: PuzzleFeedbackEvent, settings: PuzzleSettings) -> PuzzleFeedbackPlan {
        let rawSound: PuzzleSoundEffect?
        let rawHaptic: PuzzleHapticStyle?
        let rawDuration: Double

        switch event {
        case .move:
            rawSound = .slide
            rawHaptic = .light
            rawDuration = defaultMoveDuration
        case .merge(let highestValue):
            rawSound = .merge
            rawHaptic = highestValue >= 512 ? .heavy : .medium
            rawDuration = defaultMergeDuration
        case .undo:
            rawSound = .undo
            rawHaptic = .light
            rawDuration = defaultResetDuration
        case .gameOver:
            rawSound = .gameOver
            rawHaptic = .warning
            rawDuration = defaultResetDuration
        case .invalidMove:
            rawSound = .bump
            rawHaptic = .warning
            rawDuration = 0.08
        case .newGame:
            rawSound = .slide
            rawHaptic = .light
            rawDuration = defaultResetDuration
        }

        let sound = settings.soundEnabled ? rawSound : nil
        let haptic = settings.hapticsEnabled ? rawHaptic : nil
        let duration = settings.reducedMotion ? 0.0 : rawDuration

        return PuzzleFeedbackPlan(
            sound: sound,
            haptic: haptic,
            animationDuration: duration,
            isMotionReduced: settings.reducedMotion
        )
    }

    @discardableResult
    public func dispatch(_ event: PuzzleFeedbackEvent, settings: PuzzleSettings) -> PuzzleFeedbackPlan {
        let feedbackPlan = Self.plan(for: event, settings: settings)
        if let sound = feedbackPlan.sound {
            onSound?(sound)
        }
        if let haptic = feedbackPlan.haptic {
            onHaptic?(haptic)
        }
        return feedbackPlan
    }
}
