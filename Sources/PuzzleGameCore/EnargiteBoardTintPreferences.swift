import Foundation

public enum EnargiteBoardTintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case cool
    case slate
    case deep
}

public enum EnargiteBoardTintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct EnargiteBoardTintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultTintIntensity: Double = 0.35
    public static let minTintIntensity: Double = 0.05
    public static let maxTintIntensity: Double = 0.9

    public static let defaultOpacity: Double = 0.7
    public static let minOpacity: Double = 0.08
    public static let maxOpacity: Double = 1.0

    public static let defaultMinPauseSeconds: Int = 2
    public static let minAllowedPauseSeconds: Int = 1
    public static let maxAllowedPauseSeconds: Int = 30

    public var isEnabled: Bool
    public var style: EnargiteBoardTintStyle
    public var durationSeconds: Double
    public var tintIntensity: Double
    public var opacity: Double
    public var minPauseSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: EnargiteBoardTintStyle = .cool,
        durationSeconds: Double = Self.defaultDurationSeconds,
        tintIntensity: Double = Self.defaultTintIntensity,
        opacity: Double = Self.defaultOpacity,
        minPauseSeconds: Int = Self.defaultMinPauseSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.tintIntensity = Self.clampTintIntensity(tintIntensity)
        self.opacity = Self.clampOpacity(opacity)
        self.minPauseSeconds = Self.clampMinPauseSeconds(minPauseSeconds)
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

    public static func clampTintIntensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTintIntensity }
            if value == -.infinity { return minTintIntensity }
            return defaultTintIntensity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTintIntensity), maxTintIntensity)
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

    public static func clampMinPauseSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedPauseSeconds), maxAllowedPauseSeconds)
    }

    public func normalized() -> EnargiteBoardTintSettings {
        EnargiteBoardTintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            tintIntensity: tintIntensity,
            opacity: opacity,
            minPauseSeconds: minPauseSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTint(
        pauseSeconds: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> EnargiteBoardTintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, pauseSeconds >= clamped.minPauseSeconds else {
            return EnargiteBoardTintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                tintIntensity: 0.0,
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

        let resolvedIntensity = Self.clampTintIntensity(clamped.tintIntensity * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return EnargiteBoardTintPlan(
                isVisible: true,
                style: .cool,
                durationSeconds: 0.0,
                tintIntensity: clamped.tintIntensity,
                opacity: clamped.opacity
            )
        }

        return EnargiteBoardTintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            tintIntensity: resolvedIntensity,
            opacity: clamped.opacity
        )
    }
}

public struct EnargiteBoardTintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: EnargiteBoardTintStyle
    public let durationSeconds: Double
    public let tintIntensity: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: EnargiteBoardTintStyle,
        durationSeconds: Double,
        tintIntensity: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.tintIntensity = tintIntensity == 0.0 ? 0.0 : tintIntensity
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class EnargiteBoardTintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.enargiteBoardTintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = EnargiteBoardTintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> EnargiteBoardTintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(EnargiteBoardTintSettings.self, from: data) else {
            return EnargiteBoardTintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: EnargiteBoardTintSettings) -> Result<Void, EnargiteBoardTintError> {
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
