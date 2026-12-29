import Foundation

public enum SmithsoniteHintWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case wave
    case teal
}

public enum SmithsoniteHintWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SmithsoniteHintWaveSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultWaveWidth: Double = 5.0
    public static let minWaveWidth: Double = 0.6
    public static let maxWaveWidth: Double = 20.0

    public static let defaultOpacity: Double = 0.87
    public static let minOpacity: Double = 0.18
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: SmithsoniteHintWaveStyle
    public var durationSeconds: Double
    public var waveWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SmithsoniteHintWaveStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        waveWidth: Double = Self.defaultWaveWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.waveWidth = Self.clampWaveWidth(waveWidth)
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

    public static func clampWaveWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxWaveWidth }
            if value == -.infinity { return minWaveWidth }
            return defaultWaveWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minWaveWidth), maxWaveWidth)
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

    public func normalized() -> SmithsoniteHintWaveSettings {
        SmithsoniteHintWaveSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            waveWidth: waveWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> SmithsoniteHintWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return SmithsoniteHintWavePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                waveWidth: 0.0,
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

        let resolvedDimension = Self.clampWaveWidth(clamped.waveWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SmithsoniteHintWavePlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                waveWidth: clamped.waveWidth,
                opacity: clamped.opacity
            )
        }

        return SmithsoniteHintWavePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            waveWidth: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct SmithsoniteHintWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SmithsoniteHintWaveStyle
    public let durationSeconds: Double
    public let waveWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SmithsoniteHintWaveStyle,
        durationSeconds: Double,
        waveWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.waveWidth = waveWidth == 0.0 ? 0.0 : waveWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class SmithsoniteHintWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.smithsoniteHintWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SmithsoniteHintWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SmithsoniteHintWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SmithsoniteHintWaveSettings.self, from: data) else {
            return SmithsoniteHintWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SmithsoniteHintWaveSettings) -> Result<Void, SmithsoniteHintWaveError> {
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
