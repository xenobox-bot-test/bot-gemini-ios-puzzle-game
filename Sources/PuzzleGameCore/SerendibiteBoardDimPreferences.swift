import Foundation

public enum SerendibiteBoardDimStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case focus
    case deep
}

public enum SerendibiteBoardDimError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SerendibiteBoardDimSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultDimFactor: Double = 0.35
    public static let minDimFactor: Double = 0.05
    public static let maxDimFactor: Double = 0.9

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.08
    public static let maxOpacity: Double = 1.0

    public static let defaultMinPauseSeconds: Int = 2
    public static let minAllowedPauseSeconds: Int = 1
    public static let maxAllowedPauseSeconds: Int = 30

    public var isEnabled: Bool
    public var style: SerendibiteBoardDimStyle
    public var durationSeconds: Double
    public var dimFactor: Double
    public var opacity: Double
    public var minPauseSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SerendibiteBoardDimStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        dimFactor: Double = Self.defaultDimFactor,
        opacity: Double = Self.defaultOpacity,
        minPauseSeconds: Int = Self.defaultMinPauseSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.dimFactor = Self.clampDimFactor(dimFactor)
        self.opacity = Self.clampOpacity(opacity)
        self.minPauseSeconds = Self.clampMinPauseSeconds(minPauseSeconds)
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

    public static func clampDimFactor(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDimFactor }
            if value == -.infinity { return minDimFactor }
            return defaultDimFactor
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDimFactor), maxDimFactor)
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

    public static func clampMinPauseSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedPauseSeconds), maxAllowedPauseSeconds)
    }

    public func normalized() -> SerendibiteBoardDimSettings {
        SerendibiteBoardDimSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            dimFactor: dimFactor,
            opacity: opacity,
            minPauseSeconds: minPauseSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedDim(
        pauseSeconds: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> SerendibiteBoardDimPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, pauseSeconds >= clamped.minPauseSeconds else {
            return SerendibiteBoardDimPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                dimFactor: 0.0,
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

        let resolvedFactor = Self.clampDimFactor(clamped.dimFactor * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SerendibiteBoardDimPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                dimFactor: clamped.dimFactor,
                opacity: clamped.opacity
            )
        }

        return SerendibiteBoardDimPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            dimFactor: resolvedFactor,
            opacity: clamped.opacity
        )
    }
}

public struct SerendibiteBoardDimPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SerendibiteBoardDimStyle
    public let durationSeconds: Double
    public let dimFactor: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SerendibiteBoardDimStyle,
        durationSeconds: Double,
        dimFactor: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.dimFactor = dimFactor == 0.0 ? 0.0 : dimFactor
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class SerendibiteBoardDimPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.serendibiteBoardDimPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SerendibiteBoardDimPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SerendibiteBoardDimSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SerendibiteBoardDimSettings.self, from: data) else {
            return SerendibiteBoardDimSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SerendibiteBoardDimSettings) -> Result<Void, SerendibiteBoardDimError> {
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
