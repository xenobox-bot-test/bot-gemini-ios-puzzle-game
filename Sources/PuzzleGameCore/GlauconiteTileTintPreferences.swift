import Foundation

public enum GlauconiteTileTintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case pale
    case tint
    case sage
}

public enum GlauconiteTileTintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct GlauconiteTileTintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.46
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.1

    public static let defaultTintDepth: Double = 3.6
    public static let minTintDepth: Double = 0.4
    public static let maxTintDepth: Double = 15.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: GlauconiteTileTintStyle
    public var durationSeconds: Double
    public var tintDepth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: GlauconiteTileTintStyle = .pale,
        durationSeconds: Double = Self.defaultDurationSeconds,
        tintDepth: Double = Self.defaultTintDepth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.tintDepth = Self.clampTintDepth(tintDepth)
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

    public static func clampTintDepth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTintDepth }
            if value == -.infinity { return minTintDepth }
            return defaultTintDepth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTintDepth), maxTintDepth)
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

    public func normalized() -> GlauconiteTileTintSettings {
        GlauconiteTileTintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            tintDepth: tintDepth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTint(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> GlauconiteTileTintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return GlauconiteTileTintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                tintDepth: 0.0,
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

        let resolvedDimension = Self.clampTintDepth(clamped.tintDepth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return GlauconiteTileTintPlan(
                isVisible: true,
                style: .pale,
                durationSeconds: 0.0,
                tintDepth: clamped.tintDepth,
                opacity: clamped.opacity
            )
        }

        return GlauconiteTileTintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            tintDepth: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct GlauconiteTileTintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: GlauconiteTileTintStyle
    public let durationSeconds: Double
    public let tintDepth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: GlauconiteTileTintStyle,
        durationSeconds: Double,
        tintDepth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.tintDepth = tintDepth == 0.0 ? 0.0 : tintDepth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class GlauconiteTileTintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.glauconiteTileTintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = GlauconiteTileTintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> GlauconiteTileTintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(GlauconiteTileTintSettings.self, from: data) else {
            return GlauconiteTileTintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: GlauconiteTileTintSettings) -> Result<Void, GlauconiteTileTintError> {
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
