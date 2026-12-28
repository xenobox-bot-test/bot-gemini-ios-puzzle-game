import Foundation

public enum CopaliteBoardTintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case warm
    case tint
    case amber
}

public enum CopaliteBoardTintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CopaliteBoardTintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.44
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultTintStrength: Double = 3.4
    public static let minTintStrength: Double = 0.4
    public static let maxTintStrength: Double = 14.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: CopaliteBoardTintStyle
    public var durationSeconds: Double
    public var tintStrength: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CopaliteBoardTintStyle = .warm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        tintStrength: Double = Self.defaultTintStrength,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.tintStrength = Self.clampTintStrength(tintStrength)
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

    public static func clampTintStrength(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTintStrength }
            if value == -.infinity { return minTintStrength }
            return defaultTintStrength
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTintStrength), maxTintStrength)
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

    public func normalized() -> CopaliteBoardTintSettings {
        CopaliteBoardTintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            tintStrength: tintStrength,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTint(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> CopaliteBoardTintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CopaliteBoardTintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                tintStrength: 0.0,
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

        let resolvedDimension = Self.clampTintStrength(clamped.tintStrength * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CopaliteBoardTintPlan(
                isVisible: true,
                style: .warm,
                durationSeconds: 0.0,
                tintStrength: clamped.tintStrength,
                opacity: clamped.opacity
            )
        }

        return CopaliteBoardTintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            tintStrength: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct CopaliteBoardTintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CopaliteBoardTintStyle
    public let durationSeconds: Double
    public let tintStrength: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CopaliteBoardTintStyle,
        durationSeconds: Double,
        tintStrength: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.tintStrength = tintStrength == 0.0 ? 0.0 : tintStrength
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class CopaliteBoardTintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.copaliteBoardTintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CopaliteBoardTintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CopaliteBoardTintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CopaliteBoardTintSettings.self, from: data) else {
            return CopaliteBoardTintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CopaliteBoardTintSettings) -> Result<Void, CopaliteBoardTintError> {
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
