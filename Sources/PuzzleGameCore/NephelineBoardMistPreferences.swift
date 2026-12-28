import Foundation

public enum NephelineBoardMistStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case haze
    case veil
    case frost
}

public enum NephelineBoardMistError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct NephelineBoardMistSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.8
    public static let minDurationSeconds: Double = 0.2
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultDensity: Double = 0.42
    public static let minDensity: Double = 0.0
    public static let maxDensity: Double = 1.0

    public static let defaultOpacity: Double = 0.68
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 5
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 60

    public var isEnabled: Bool
    public var style: NephelineBoardMistStyle
    public var durationSeconds: Double
    public var density: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: NephelineBoardMistStyle = .haze,
        durationSeconds: Double = Self.defaultDurationSeconds,
        density: Double = Self.defaultDensity,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.density = Self.clampDensity(density)
        self.opacity = Self.clampOpacity(opacity)
        self.minIdleSeconds = Self.clampMinIdleSeconds(minIdleSeconds)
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

    public static func clampDensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDensity }
            if value == -.infinity { return minDensity }
            return defaultDensity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDensity), maxDensity)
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

    public static func clampMinIdleSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedIdleSeconds), maxAllowedIdleSeconds)
    }

    public func normalized() -> NephelineBoardMistSettings {
        NephelineBoardMistSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            density: density,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedMist(
        idleSeconds: Int,
        densityScale: Double,
        isReduceMotionEnabled: Bool
    ) -> NephelineBoardMistPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return NephelineBoardMistPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                density: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if densityScale.isFinite {
            let bounded = min(max(densityScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if densityScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedDensity = Self.clampDensity(clamped.density * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return NephelineBoardMistPlan(
                isVisible: true,
                style: .haze,
                durationSeconds: 0.0,
                density: 0.0,
                opacity: clamped.opacity
            )
        }

        return NephelineBoardMistPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            density: resolvedDensity,
            opacity: clamped.opacity
        )
    }
}

public struct NephelineBoardMistPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: NephelineBoardMistStyle
    public let durationSeconds: Double
    public let density: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: NephelineBoardMistStyle,
        durationSeconds: Double,
        density: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.density = density == 0.0 ? 0.0 : density
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class NephelineBoardMistPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.nephelineBoardMistPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = NephelineBoardMistPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> NephelineBoardMistSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(NephelineBoardMistSettings.self, from: data) else {
            return NephelineBoardMistSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: NephelineBoardMistSettings) -> Result<Void, NephelineBoardMistError> {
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
