import Foundation

public enum AugiteMatchWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case wave
    case basalt
}

public enum AugiteMatchWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AugiteMatchWaveSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultWaveRadius: Double = 4.3
    public static let minWaveRadius: Double = 0.5
    public static let maxWaveRadius: Double = 17.0

    public static let defaultOpacity: Double = 0.83
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: AugiteMatchWaveStyle
    public var durationSeconds: Double
    public var waveRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AugiteMatchWaveStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        waveRadius: Double = Self.defaultWaveRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.waveRadius = Self.clampWaveRadius(waveRadius)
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

    public static func clampWaveRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxWaveRadius }
            if value == -.infinity { return minWaveRadius }
            return defaultWaveRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minWaveRadius), maxWaveRadius)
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

    public func normalized() -> AugiteMatchWaveSettings {
        AugiteMatchWaveSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            waveRadius: waveRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AugiteMatchWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AugiteMatchWavePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                waveRadius: 0.0,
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

        let resolvedDimension = Self.clampWaveRadius(clamped.waveRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AugiteMatchWavePlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                waveRadius: clamped.waveRadius,
                opacity: clamped.opacity
            )
        }

        return AugiteMatchWavePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            waveRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct AugiteMatchWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AugiteMatchWaveStyle
    public let durationSeconds: Double
    public let waveRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AugiteMatchWaveStyle,
        durationSeconds: Double,
        waveRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.waveRadius = waveRadius == 0.0 ? 0.0 : waveRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AugiteMatchWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.augiteMatchWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AugiteMatchWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AugiteMatchWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AugiteMatchWaveSettings.self, from: data) else {
            return AugiteMatchWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AugiteMatchWaveSettings) -> Result<Void, AugiteMatchWaveError> {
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
