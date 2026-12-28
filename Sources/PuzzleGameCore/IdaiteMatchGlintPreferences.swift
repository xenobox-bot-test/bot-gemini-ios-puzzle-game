import Foundation

public enum IdaiteMatchGlintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case crisp
    case vivid
}

public enum IdaiteMatchGlintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct IdaiteMatchGlintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.68
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.9

    public static let defaultGlintSpread: Double = 2.8
    public static let minGlintSpread: Double = 0.5
    public static let maxGlintSpread: Double = 11.5

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 30

    public var isEnabled: Bool
    public var style: IdaiteMatchGlintStyle
    public var durationSeconds: Double
    public var glintSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: IdaiteMatchGlintStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glintSpread: Double = Self.defaultGlintSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glintSpread = Self.clampGlintSpread(glintSpread)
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

    public static func clampGlintSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlintSpread }
            if value == -.infinity { return minGlintSpread }
            return defaultGlintSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlintSpread), maxGlintSpread)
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

    public func normalized() -> IdaiteMatchGlintSettings {
        IdaiteMatchGlintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glintSpread: glintSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlint(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> IdaiteMatchGlintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return IdaiteMatchGlintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glintSpread: 0.0,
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

        let resolvedWidth = Self.clampGlintSpread(clamped.glintSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return IdaiteMatchGlintPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                glintSpread: clamped.glintSpread,
                opacity: clamped.opacity
            )
        }

        return IdaiteMatchGlintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glintSpread: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct IdaiteMatchGlintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: IdaiteMatchGlintStyle
    public let durationSeconds: Double
    public let glintSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: IdaiteMatchGlintStyle,
        durationSeconds: Double,
        glintSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glintSpread = glintSpread == 0.0 ? 0.0 : glintSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class IdaiteMatchGlintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.idaiteMatchGlintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = IdaiteMatchGlintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> IdaiteMatchGlintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(IdaiteMatchGlintSettings.self, from: data) else {
            return IdaiteMatchGlintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: IdaiteMatchGlintSettings) -> Result<Void, IdaiteMatchGlintError> {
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
