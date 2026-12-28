import Foundation

public enum AmmoliteMatchPrismStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case prism
    case vivid
}

public enum AmmoliteMatchPrismError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AmmoliteMatchPrismSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.68
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.1

    public static let defaultPrismRadius: Double = 8.5
    public static let minPrismRadius: Double = 1.5
    public static let maxPrismRadius: Double = 30.0

    public static let defaultOpacity: Double = 0.86
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: AmmoliteMatchPrismStyle
    public var durationSeconds: Double
    public var prismRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AmmoliteMatchPrismStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        prismRadius: Double = Self.defaultPrismRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.prismRadius = Self.clampPrismRadius(prismRadius)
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

    public static func clampPrismRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxPrismRadius }
            if value == -.infinity { return minPrismRadius }
            return defaultPrismRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minPrismRadius), maxPrismRadius)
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

    public func normalized() -> AmmoliteMatchPrismSettings {
        AmmoliteMatchPrismSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            prismRadius: prismRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPrism(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AmmoliteMatchPrismPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AmmoliteMatchPrismPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                prismRadius: 0.0,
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

        let resolvedRadius = Self.clampPrismRadius(clamped.prismRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AmmoliteMatchPrismPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                prismRadius: clamped.prismRadius,
                opacity: clamped.opacity
            )
        }

        return AmmoliteMatchPrismPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            prismRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct AmmoliteMatchPrismPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AmmoliteMatchPrismStyle
    public let durationSeconds: Double
    public let prismRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AmmoliteMatchPrismStyle,
        durationSeconds: Double,
        prismRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.prismRadius = prismRadius == 0.0 ? 0.0 : prismRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AmmoliteMatchPrismPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.ammoliteMatchPrismPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AmmoliteMatchPrismPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AmmoliteMatchPrismSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AmmoliteMatchPrismSettings.self, from: data) else {
            return AmmoliteMatchPrismSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AmmoliteMatchPrismSettings) -> Result<Void, AmmoliteMatchPrismError> {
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
