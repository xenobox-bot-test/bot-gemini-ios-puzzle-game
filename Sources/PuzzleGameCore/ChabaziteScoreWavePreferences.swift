import Foundation

public enum ChabaziteScoreWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case wave
    case surge
}

public enum ChabaziteScoreWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ChabaziteScoreWaveSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.66
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 2.9

    public static let defaultWaveHeight: Double = 6.5
    public static let minWaveHeight: Double = 1.2
    public static let maxWaveHeight: Double = 24.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: ChabaziteScoreWaveStyle
    public var durationSeconds: Double
    public var waveHeight: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ChabaziteScoreWaveStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        waveHeight: Double = Self.defaultWaveHeight,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.waveHeight = Self.clampWaveHeight(waveHeight)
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

    public static func clampWaveHeight(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxWaveHeight }
            if value == -.infinity { return minWaveHeight }
            return defaultWaveHeight
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minWaveHeight), maxWaveHeight)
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

    public func normalized() -> ChabaziteScoreWaveSettings {
        ChabaziteScoreWaveSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            waveHeight: waveHeight,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ChabaziteScoreWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ChabaziteScoreWavePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                waveHeight: 0.0,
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

        let resolvedHeight = Self.clampWaveHeight(clamped.waveHeight * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ChabaziteScoreWavePlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                waveHeight: clamped.waveHeight,
                opacity: clamped.opacity
            )
        }

        return ChabaziteScoreWavePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            waveHeight: resolvedHeight,
            opacity: clamped.opacity
        )
    }
}

public struct ChabaziteScoreWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ChabaziteScoreWaveStyle
    public let durationSeconds: Double
    public let waveHeight: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ChabaziteScoreWaveStyle,
        durationSeconds: Double,
        waveHeight: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.waveHeight = waveHeight == 0.0 ? 0.0 : waveHeight
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ChabaziteScoreWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.chabaziteScoreWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ChabaziteScoreWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ChabaziteScoreWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ChabaziteScoreWaveSettings.self, from: data) else {
            return ChabaziteScoreWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ChabaziteScoreWaveSettings) -> Result<Void, ChabaziteScoreWaveError> {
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
