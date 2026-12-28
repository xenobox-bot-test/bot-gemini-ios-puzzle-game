import Foundation

public enum XonotliteMatchGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case satin
    case radiant
}

public enum XonotliteMatchGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct XonotliteMatchGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultGlowRadius: Double = 14.0
    public static let minGlowRadius: Double = 0.0
    public static let maxGlowRadius: Double = 48.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchSize: Int = 3
    public static let minAllowedMatchSize: Int = 2
    public static let maxAllowedMatchSize: Int = 12

    public var isEnabled: Bool
    public var style: XonotliteMatchGlowStyle
    public var durationSeconds: Double
    public var glowRadius: Double
    public var opacity: Double
    public var minMatchSize: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: XonotliteMatchGlowStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glowRadius: Double = Self.defaultGlowRadius,
        opacity: Double = Self.defaultOpacity,
        minMatchSize: Int = Self.defaultMinMatchSize,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glowRadius = Self.clampGlowRadius(glowRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minMatchSize = Self.clampMinMatchSize(minMatchSize)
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

    public static func clampGlowRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlowRadius }
            if value == -.infinity { return minGlowRadius }
            return defaultGlowRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlowRadius), maxGlowRadius)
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

    public static func clampMinMatchSize(_ value: Int) -> Int {
        min(max(value, minAllowedMatchSize), maxAllowedMatchSize)
    }

    public func normalized() -> XonotliteMatchGlowSettings {
        XonotliteMatchGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glowRadius: glowRadius,
            opacity: opacity,
            minMatchSize: minMatchSize,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        matchSize: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> XonotliteMatchGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchSize >= clamped.minMatchSize else {
            return XonotliteMatchGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glowRadius: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if radiusScale.isFinite {
            let bounded = min(max(radiusScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if radiusScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampGlowRadius(clamped.glowRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return XonotliteMatchGlowPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                glowRadius: 0.0,
                opacity: clamped.opacity
            )
        }

        return XonotliteMatchGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glowRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct XonotliteMatchGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: XonotliteMatchGlowStyle
    public let durationSeconds: Double
    public let glowRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: XonotliteMatchGlowStyle,
        durationSeconds: Double,
        glowRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glowRadius = glowRadius == 0.0 ? 0.0 : glowRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class XonotliteMatchGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.xonotliteMatchGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = XonotliteMatchGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> XonotliteMatchGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(XonotliteMatchGlowSettings.self, from: data) else {
            return XonotliteMatchGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: XonotliteMatchGlowSettings) -> Result<Void, XonotliteMatchGlowError> {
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
