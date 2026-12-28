import Foundation

public enum AenigmatiteBoardFlashStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case edge
    case strobe
}

public enum AenigmatiteBoardFlashError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AenigmatiteBoardFlashSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.28
    public static let minDurationSeconds: Double = 0.06
    public static let maxDurationSeconds: Double = 1.2

    public static let defaultIntensity: Double = 0.65
    public static let minIntensity: Double = 0.0
    public static let maxIntensity: Double = 1.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: AenigmatiteBoardFlashStyle
    public var durationSeconds: Double
    public var intensity: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AenigmatiteBoardFlashStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        intensity: Double = Self.defaultIntensity,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.intensity = Self.clampIntensity(intensity)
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

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> AenigmatiteBoardFlashSettings {
        AenigmatiteBoardFlashSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            intensity: intensity,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFlash(
        comboCount: Int,
        intensityScale: Double,
        isReduceMotionEnabled: Bool
    ) -> AenigmatiteBoardFlashPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AenigmatiteBoardFlashPlan(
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
            return AenigmatiteBoardFlashPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                intensity: 0.0,
                opacity: clamped.opacity
            )
        }

        return AenigmatiteBoardFlashPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            intensity: resolvedIntensity,
            opacity: clamped.opacity
        )
    }
}

public struct AenigmatiteBoardFlashPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AenigmatiteBoardFlashStyle
    public let durationSeconds: Double
    public let intensity: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AenigmatiteBoardFlashStyle,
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

public final class AenigmatiteBoardFlashPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.aenigmatiteBoardFlashPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AenigmatiteBoardFlashPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AenigmatiteBoardFlashSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AenigmatiteBoardFlashSettings.self, from: data) else {
            return AenigmatiteBoardFlashSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AenigmatiteBoardFlashSettings) -> Result<Void, AenigmatiteBoardFlashError> {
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
