import Foundation

public enum MicroclineHintGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case pale
    case glow
    case teal
}

public enum MicroclineHintGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct MicroclineHintGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultGlowThickness: Double = 4.6
    public static let minGlowThickness: Double = 0.6
    public static let maxGlowThickness: Double = 19.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: MicroclineHintGlowStyle
    public var durationSeconds: Double
    public var glowThickness: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: MicroclineHintGlowStyle = .pale,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glowThickness: Double = Self.defaultGlowThickness,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glowThickness = Self.clampGlowThickness(glowThickness)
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

    public static func clampGlowThickness(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlowThickness }
            if value == -.infinity { return minGlowThickness }
            return defaultGlowThickness
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlowThickness), maxGlowThickness)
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

    public func normalized() -> MicroclineHintGlowSettings {
        MicroclineHintGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glowThickness: glowThickness,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> MicroclineHintGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return MicroclineHintGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glowThickness: 0.0,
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

        let resolvedDimension = Self.clampGlowThickness(clamped.glowThickness * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return MicroclineHintGlowPlan(
                isVisible: true,
                style: .pale,
                durationSeconds: 0.0,
                glowThickness: clamped.glowThickness,
                opacity: clamped.opacity
            )
        }

        return MicroclineHintGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glowThickness: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct MicroclineHintGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: MicroclineHintGlowStyle
    public let durationSeconds: Double
    public let glowThickness: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: MicroclineHintGlowStyle,
        durationSeconds: Double,
        glowThickness: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glowThickness = glowThickness == 0.0 ? 0.0 : glowThickness
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class MicroclineHintGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.microclineHintGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = MicroclineHintGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> MicroclineHintGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(MicroclineHintGlowSettings.self, from: data) else {
            return MicroclineHintGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: MicroclineHintGlowSettings) -> Result<Void, MicroclineHintGlowError> {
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
