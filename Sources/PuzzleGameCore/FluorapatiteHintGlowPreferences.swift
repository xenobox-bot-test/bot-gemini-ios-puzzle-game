import Foundation

public enum FluorapatiteHintGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case ring
    case luminous
}

public enum FluorapatiteHintGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct FluorapatiteHintGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.1

    public static let defaultSpreadRadius: Double = 12.0
    public static let minSpreadRadius: Double = 0.0
    public static let maxSpreadRadius: Double = 36.0

    public static let defaultOpacity: Double = 0.7
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 5
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 30

    public var isEnabled: Bool
    public var style: FluorapatiteHintGlowStyle
    public var durationSeconds: Double
    public var spreadRadius: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: FluorapatiteHintGlowStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        spreadRadius: Double = Self.defaultSpreadRadius,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.spreadRadius = Self.clampSpreadRadius(spreadRadius)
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

    public static func clampSpreadRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSpreadRadius }
            if value == -.infinity { return minSpreadRadius }
            return defaultSpreadRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSpreadRadius), maxSpreadRadius)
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

    public func normalized() -> FluorapatiteHintGlowSettings {
        FluorapatiteHintGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            spreadRadius: spreadRadius,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        idleSeconds: Int,
        spreadScale: Double,
        isReduceMotionEnabled: Bool
    ) -> FluorapatiteHintGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return FluorapatiteHintGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                spreadRadius: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if spreadScale.isFinite {
            let bounded = min(max(spreadScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if spreadScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampSpreadRadius(clamped.spreadRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return FluorapatiteHintGlowPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                spreadRadius: 0.0,
                opacity: clamped.opacity
            )
        }

        return FluorapatiteHintGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            spreadRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct FluorapatiteHintGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: FluorapatiteHintGlowStyle
    public let durationSeconds: Double
    public let spreadRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: FluorapatiteHintGlowStyle,
        durationSeconds: Double,
        spreadRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.spreadRadius = spreadRadius == 0.0 ? 0.0 : spreadRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class FluorapatiteHintGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.fluorapatiteHintGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = FluorapatiteHintGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> FluorapatiteHintGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(FluorapatiteHintGlowSettings.self, from: data) else {
            return FluorapatiteHintGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: FluorapatiteHintGlowSettings) -> Result<Void, FluorapatiteHintGlowError> {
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
