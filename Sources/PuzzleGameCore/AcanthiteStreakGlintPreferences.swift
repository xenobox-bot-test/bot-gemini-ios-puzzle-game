import Foundation

public enum AcanthiteStreakGlintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case fine
    case sharp
    case flash
}

public enum AcanthiteStreakGlintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AcanthiteStreakGlintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultGlintWidth: Double = 2.4
    public static let minGlintWidth: Double = 0.5
    public static let maxGlintWidth: Double = 10.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 25

    public var isEnabled: Bool
    public var style: AcanthiteStreakGlintStyle
    public var durationSeconds: Double
    public var glintWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AcanthiteStreakGlintStyle = .fine,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glintWidth: Double = Self.defaultGlintWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glintWidth = Self.clampGlintWidth(glintWidth)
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

    public static func clampGlintWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlintWidth }
            if value == -.infinity { return minGlintWidth }
            return defaultGlintWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlintWidth), maxGlintWidth)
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

    public func normalized() -> AcanthiteStreakGlintSettings {
        AcanthiteStreakGlintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glintWidth: glintWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlint(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AcanthiteStreakGlintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AcanthiteStreakGlintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glintWidth: 0.0,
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

        let resolvedWidth = Self.clampGlintWidth(clamped.glintWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AcanthiteStreakGlintPlan(
                isVisible: true,
                style: .fine,
                durationSeconds: 0.0,
                glintWidth: clamped.glintWidth,
                opacity: clamped.opacity
            )
        }

        return AcanthiteStreakGlintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glintWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct AcanthiteStreakGlintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AcanthiteStreakGlintStyle
    public let durationSeconds: Double
    public let glintWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AcanthiteStreakGlintStyle,
        durationSeconds: Double,
        glintWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glintWidth = glintWidth == 0.0 ? 0.0 : glintWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AcanthiteStreakGlintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.acanthiteStreakGlintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AcanthiteStreakGlintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AcanthiteStreakGlintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AcanthiteStreakGlintSettings.self, from: data) else {
            return AcanthiteStreakGlintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AcanthiteStreakGlintSettings) -> Result<Void, AcanthiteStreakGlintError> {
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
