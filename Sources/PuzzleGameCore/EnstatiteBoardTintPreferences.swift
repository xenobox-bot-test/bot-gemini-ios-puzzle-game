import Foundation

public enum EnstatiteBoardTintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case slate
    case warmth
    case cool
}

public enum EnstatiteBoardTintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct EnstatiteBoardTintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultIntensity: Double = 0.35
    public static let minIntensity: Double = 0.0
    public static let maxIntensity: Double = 1.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMoveCount: Int = 5
    public static let minAllowedMoveCount: Int = 1
    public static let maxAllowedMoveCount: Int = 100

    public var isEnabled: Bool
    public var style: EnstatiteBoardTintStyle
    public var durationSeconds: Double
    public var intensity: Double
    public var opacity: Double
    public var minMoveCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: EnstatiteBoardTintStyle = .slate,
        durationSeconds: Double = Self.defaultDurationSeconds,
        intensity: Double = Self.defaultIntensity,
        opacity: Double = Self.defaultOpacity,
        minMoveCount: Int = Self.defaultMinMoveCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.intensity = Self.clampIntensity(intensity)
        self.opacity = Self.clampOpacity(opacity)
        self.minMoveCount = Self.clampMinMoveCount(minMoveCount)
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

    public static func clampIntensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxIntensity }
            if value == -.infinity { return minIntensity }
            return defaultIntensity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minIntensity), maxIntensity)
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

    public static func clampMinMoveCount(_ value: Int) -> Int {
        min(max(value, minAllowedMoveCount), maxAllowedMoveCount)
    }

    public func normalized() -> EnstatiteBoardTintSettings {
        EnstatiteBoardTintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            intensity: intensity,
            opacity: opacity,
            minMoveCount: minMoveCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTint(
        moveCount: Int,
        intensityScale: Double,
        isReduceMotionEnabled: Bool
    ) -> EnstatiteBoardTintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, moveCount >= clamped.minMoveCount else {
            return EnstatiteBoardTintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                intensity: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if intensityScale.isFinite {
            let bounded = min(max(intensityScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if intensityScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedIntensity = Self.clampIntensity(clamped.intensity * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return EnstatiteBoardTintPlan(
                isVisible: true,
                style: .slate,
                durationSeconds: 0.0,
                intensity: 0.0,
                opacity: clamped.opacity
            )
        }

        return EnstatiteBoardTintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            intensity: resolvedIntensity,
            opacity: clamped.opacity
        )
    }
}

public struct EnstatiteBoardTintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: EnstatiteBoardTintStyle
    public let durationSeconds: Double
    public let intensity: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: EnstatiteBoardTintStyle,
        durationSeconds: Double,
        intensity: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.intensity = intensity == 0.0 ? 0.0 : intensity
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class EnstatiteBoardTintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.enstatiteBoardTintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = EnstatiteBoardTintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> EnstatiteBoardTintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(EnstatiteBoardTintSettings.self, from: data) else {
            return EnstatiteBoardTintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: EnstatiteBoardTintSettings) -> Result<Void, EnstatiteBoardTintError> {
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
