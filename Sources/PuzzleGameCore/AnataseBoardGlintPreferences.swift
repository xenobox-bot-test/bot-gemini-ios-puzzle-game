import Foundation

public enum AnataseBoardGlintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case glint
    case flash
}

public enum AnataseBoardGlintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AnataseBoardGlintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.58
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultGlintSpread: Double = 7.0
    public static let minGlintSpread: Double = 1.2
    public static let maxGlintSpread: Double = 25.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: AnataseBoardGlintStyle
    public var durationSeconds: Double
    public var glintSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AnataseBoardGlintStyle = .soft,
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

    public func normalized() -> AnataseBoardGlintSettings {
        AnataseBoardGlintSettings(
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
    ) -> AnataseBoardGlintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AnataseBoardGlintPlan(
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

        let resolvedSpread = Self.clampGlintSpread(clamped.glintSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AnataseBoardGlintPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                glintSpread: clamped.glintSpread,
                opacity: clamped.opacity
            )
        }

        return AnataseBoardGlintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glintSpread: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct AnataseBoardGlintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AnataseBoardGlintStyle
    public let durationSeconds: Double
    public let glintSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AnataseBoardGlintStyle,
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

public final class AnataseBoardGlintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.anataseBoardGlintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AnataseBoardGlintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AnataseBoardGlintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AnataseBoardGlintSettings.self, from: data) else {
            return AnataseBoardGlintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AnataseBoardGlintSettings) -> Result<Void, AnataseBoardGlintError> {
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
