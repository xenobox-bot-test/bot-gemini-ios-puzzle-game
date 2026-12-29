import Foundation

public enum AndraditeScoreMistStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case mist
    case olive
}

public enum AndraditeScoreMistError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AndraditeScoreMistSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultMistRadius: Double = 4.2
    public static let minMistRadius: Double = 0.5
    public static let maxMistRadius: Double = 17.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: AndraditeScoreMistStyle
    public var durationSeconds: Double
    public var mistRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AndraditeScoreMistStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        mistRadius: Double = Self.defaultMistRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.mistRadius = Self.clampMistRadius(mistRadius)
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

    public static func clampMistRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxMistRadius }
            if value == -.infinity { return minMistRadius }
            return defaultMistRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minMistRadius), maxMistRadius)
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

    public func normalized() -> AndraditeScoreMistSettings {
        AndraditeScoreMistSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            mistRadius: mistRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedMist(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AndraditeScoreMistPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AndraditeScoreMistPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                mistRadius: 0.0,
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

        let resolvedDimension = Self.clampMistRadius(clamped.mistRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AndraditeScoreMistPlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                mistRadius: clamped.mistRadius,
                opacity: clamped.opacity
            )
        }

        return AndraditeScoreMistPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            mistRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct AndraditeScoreMistPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AndraditeScoreMistStyle
    public let durationSeconds: Double
    public let mistRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AndraditeScoreMistStyle,
        durationSeconds: Double,
        mistRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.mistRadius = mistRadius == 0.0 ? 0.0 : mistRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AndraditeScoreMistPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.andraditeScoreMistPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AndraditeScoreMistPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AndraditeScoreMistSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AndraditeScoreMistSettings.self, from: data) else {
            return AndraditeScoreMistSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AndraditeScoreMistSettings) -> Result<Void, AndraditeScoreMistError> {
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
