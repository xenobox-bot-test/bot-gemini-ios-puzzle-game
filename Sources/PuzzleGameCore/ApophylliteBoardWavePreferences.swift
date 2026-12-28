import Foundation

public enum ApophylliteBoardWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case ripple
    case surge
}

public enum ApophylliteBoardWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ApophylliteBoardWaveSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultWaveAmplitude: Double = 5.0
    public static let minWaveAmplitude: Double = 0.8
    public static let maxWaveAmplitude: Double = 20.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: ApophylliteBoardWaveStyle
    public var durationSeconds: Double
    public var waveAmplitude: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ApophylliteBoardWaveStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        waveAmplitude: Double = Self.defaultWaveAmplitude,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.waveAmplitude = Self.clampWaveAmplitude(waveAmplitude)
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

    public static func clampWaveAmplitude(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxWaveAmplitude }
            if value == -.infinity { return minWaveAmplitude }
            return defaultWaveAmplitude
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minWaveAmplitude), maxWaveAmplitude)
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

    public func normalized() -> ApophylliteBoardWaveSettings {
        ApophylliteBoardWaveSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            waveAmplitude: waveAmplitude,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ApophylliteBoardWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ApophylliteBoardWavePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                waveAmplitude: 0.0,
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

        let resolvedAmplitude = Self.clampWaveAmplitude(clamped.waveAmplitude * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ApophylliteBoardWavePlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                waveAmplitude: clamped.waveAmplitude,
                opacity: clamped.opacity
            )
        }

        return ApophylliteBoardWavePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            waveAmplitude: resolvedAmplitude,
            opacity: clamped.opacity
        )
    }
}

public struct ApophylliteBoardWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ApophylliteBoardWaveStyle
    public let durationSeconds: Double
    public let waveAmplitude: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ApophylliteBoardWaveStyle,
        durationSeconds: Double,
        waveAmplitude: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.waveAmplitude = waveAmplitude == 0.0 ? 0.0 : waveAmplitude
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ApophylliteBoardWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.apophylliteBoardWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ApophylliteBoardWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ApophylliteBoardWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ApophylliteBoardWaveSettings.self, from: data) else {
            return ApophylliteBoardWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ApophylliteBoardWaveSettings) -> Result<Void, ApophylliteBoardWaveError> {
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
