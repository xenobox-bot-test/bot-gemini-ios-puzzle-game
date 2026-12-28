import Foundation

public enum VanadiniteVictoryPulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case crimson
    case radiant
    case starburst
}

public enum VanadiniteVictoryPulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct VanadiniteVictoryPulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.9
    public static let minDurationSeconds: Double = 0.2
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultExpansionRatio: Double = 0.55
    public static let minExpansionRatio: Double = 0.0
    public static let maxExpansionRatio: Double = 1.0

    public static let defaultOpacity: Double = 0.88
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinStarsEarned: Int = 1
    public static let minAllowedStarsEarned: Int = 1
    public static let maxAllowedStarsEarned: Int = 3

    public var isEnabled: Bool
    public var style: VanadiniteVictoryPulseStyle
    public var durationSeconds: Double
    public var expansionRatio: Double
    public var opacity: Double
    public var minStarsEarned: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: VanadiniteVictoryPulseStyle = .crimson,
        durationSeconds: Double = Self.defaultDurationSeconds,
        expansionRatio: Double = Self.defaultExpansionRatio,
        opacity: Double = Self.defaultOpacity,
        minStarsEarned: Int = Self.defaultMinStarsEarned,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.expansionRatio = Self.clampExpansionRatio(expansionRatio)
        self.opacity = Self.clampOpacity(opacity)
        self.minStarsEarned = Self.clampMinStarsEarned(minStarsEarned)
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

    public static func clampExpansionRatio(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxExpansionRatio }
            if value == -.infinity { return minExpansionRatio }
            return defaultExpansionRatio
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minExpansionRatio), maxExpansionRatio)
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

    public static func clampMinStarsEarned(_ value: Int) -> Int {
        min(max(value, minAllowedStarsEarned), maxAllowedStarsEarned)
    }

    public func normalized() -> VanadiniteVictoryPulseSettings {
        VanadiniteVictoryPulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            expansionRatio: expansionRatio,
            opacity: opacity,
            minStarsEarned: minStarsEarned,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        starsEarned: Int,
        expansionScale: Double,
        isReduceMotionEnabled: Bool
    ) -> VanadiniteVictoryPulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, starsEarned >= clamped.minStarsEarned else {
            return VanadiniteVictoryPulsePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                expansionRatio: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if expansionScale.isFinite {
            let bounded = min(max(expansionScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if expansionScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedExpansion = Self.clampExpansionRatio(clamped.expansionRatio * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return VanadiniteVictoryPulsePlan(
                isVisible: true,
                style: .crimson,
                durationSeconds: 0.0,
                expansionRatio: 0.0,
                opacity: clamped.opacity
            )
        }

        return VanadiniteVictoryPulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            expansionRatio: resolvedExpansion,
            opacity: clamped.opacity
        )
    }
}

public struct VanadiniteVictoryPulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: VanadiniteVictoryPulseStyle
    public let durationSeconds: Double
    public let expansionRatio: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: VanadiniteVictoryPulseStyle,
        durationSeconds: Double,
        expansionRatio: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.expansionRatio = expansionRatio == 0.0 ? 0.0 : expansionRatio
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class VanadiniteVictoryPulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.vanadiniteVictoryPulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = VanadiniteVictoryPulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> VanadiniteVictoryPulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(VanadiniteVictoryPulseSettings.self, from: data) else {
            return VanadiniteVictoryPulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: VanadiniteVictoryPulseSettings) -> Result<Void, VanadiniteVictoryPulseError> {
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
