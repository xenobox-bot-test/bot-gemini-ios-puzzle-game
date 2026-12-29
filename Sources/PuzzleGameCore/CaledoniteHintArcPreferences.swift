import Foundation

public enum CaledoniteHintArcStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case fine
    case arc
    case teal
}

public enum CaledoniteHintArcError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CaledoniteHintArcSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.57
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.7

    public static let defaultArcWidth: Double = 3.8
    public static let minArcWidth: Double = 0.6
    public static let maxArcWidth: Double = 16.0

    public static let defaultOpacity: Double = 0.9
    public static let minOpacity: Double = 0.18
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 25

    public var isEnabled: Bool
    public var style: CaledoniteHintArcStyle
    public var durationSeconds: Double
    public var arcWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CaledoniteHintArcStyle = .fine,
        durationSeconds: Double = Self.defaultDurationSeconds,
        arcWidth: Double = Self.defaultArcWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.arcWidth = Self.clampArcWidth(arcWidth)
        self.opacity = Self.clampOpacity(opacity)
        self.minComboCount = Self.clampMinComboCount(minComboCount)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDurationSeconds }
            if value == -.infinity { return minDurationSeconds }
            return defaultDurationSeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDurationSeconds), maxDurationSeconds)
    }

    public static func clampArcWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxArcWidth }
            if value == -.infinity { return minArcWidth }
            return defaultArcWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minArcWidth), maxArcWidth)
    }

    public static func clampOpacity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxOpacity }
            if value == -.infinity { return minOpacity }
            return defaultOpacity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minOpacity), maxOpacity)
    }

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> CaledoniteHintArcSettings {
        CaledoniteHintArcSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            arcWidth: arcWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedArc(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> CaledoniteHintArcPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CaledoniteHintArcPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                arcWidth: 0.0,
                opacity: 0.0
            )
        }

        let safeMultiplier: Double
        if scaleMultiplier.isFinite {
            let normalizedMultiplier = scaleMultiplier == 0.0 ? 0.0 : scaleMultiplier
            safeMultiplier = min(max(normalizedMultiplier, 0.5), 2.0)
        } else if scaleMultiplier == .infinity {
            safeMultiplier = 2.0
        } else if scaleMultiplier == -.infinity {
            safeMultiplier = 0.5
        } else {
            safeMultiplier = 1.0
        }

        let resolvedDimension = Self.clampArcWidth(clamped.arcWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CaledoniteHintArcPlan(
                isVisible: true,
                style: .fine,
                durationSeconds: 0.0,
                arcWidth: clamped.arcWidth,
                opacity: clamped.opacity
            )
        }

        return CaledoniteHintArcPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            arcWidth: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct CaledoniteHintArcPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CaledoniteHintArcStyle
    public let durationSeconds: Double
    public let arcWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CaledoniteHintArcStyle,
        durationSeconds: Double,
        arcWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.arcWidth = arcWidth == 0.0 ? 0.0 : arcWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class CaledoniteHintArcPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.caledoniteHintArcPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CaledoniteHintArcPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CaledoniteHintArcSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CaledoniteHintArcSettings.self, from: data) else {
            return CaledoniteHintArcSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CaledoniteHintArcSettings) -> Result<Void, CaledoniteHintArcError> {
        let normalized = settings.normalized()
        guard let data = try? encoder.encode(normalized) else {
            return .failure(.storageEncodingFailed)
        }
        userDefaults.set(data, forKey: key)
        guard userDefaults.data(forKey: key) != nil else {
            return .failure(.storageWriteFailed)
        }
        return .success(())
    }

    public func reset() {
        userDefaults.removeObject(forKey: key)
    }
}
