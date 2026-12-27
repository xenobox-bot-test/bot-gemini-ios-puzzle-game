import Foundation

public enum VarisciteHintGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case outline
    case beacon
}

public enum VarisciteHintGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct VarisciteHintGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 1.0
    public static let minDurationSeconds: Double = 0.3
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultBlurRadiusPoints: Double = 12.0
    public static let minBlurRadiusPoints: Double = 2.0
    public static let maxBlurRadiusPoints: Double = 36.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.2
    public static let maxOpacity: Double = 1.0

    public static let defaultIdleDelaySeconds: Int = 6
    public static let minAllowedIdleDelaySeconds: Int = 2
    public static let maxAllowedIdleDelaySeconds: Int = 30

    public var isEnabled: Bool
    public var style: VarisciteHintGlowStyle
    public var durationSeconds: Double
    public var blurRadiusPoints: Double
    public var opacity: Double
    public var idleDelaySeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: VarisciteHintGlowStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        blurRadiusPoints: Double = Self.defaultBlurRadiusPoints,
        opacity: Double = Self.defaultOpacity,
        idleDelaySeconds: Int = Self.defaultIdleDelaySeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.blurRadiusPoints = Self.clampBlurRadiusPoints(blurRadiusPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.idleDelaySeconds = Self.clampIdleDelaySeconds(idleDelaySeconds)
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

    public static func clampBlurRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBlurRadiusPoints }
            if value == -.infinity { return minBlurRadiusPoints }
            return defaultBlurRadiusPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBlurRadiusPoints), maxBlurRadiusPoints)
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

    public static func clampIdleDelaySeconds(_ value: Int) -> Int {
        min(max(value, minAllowedIdleDelaySeconds), maxAllowedIdleDelaySeconds)
    }

    public func normalized() -> VarisciteHintGlowSettings {
        VarisciteHintGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            blurRadiusPoints: blurRadiusPoints,
            opacity: opacity,
            idleDelaySeconds: idleDelaySeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        idleSeconds: Int,
        blurScale: Double,
        isReduceMotionEnabled: Bool
    ) -> VarisciteHintGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.idleDelaySeconds else {
            return VarisciteHintGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                blurRadiusPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if blurScale.isFinite {
            let bounded = min(max(blurScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if blurScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedBlur = Self.clampBlurRadiusPoints(clamped.blurRadiusPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return VarisciteHintGlowPlan(
                isVisible: true,
                style: .outline,
                durationSeconds: 0.0,
                blurRadiusPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return VarisciteHintGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            blurRadiusPoints: resolvedBlur,
            opacity: clamped.opacity
        )
    }
}

public struct VarisciteHintGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: VarisciteHintGlowStyle
    public let durationSeconds: Double
    public let blurRadiusPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: VarisciteHintGlowStyle,
        durationSeconds: Double,
        blurRadiusPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.blurRadiusPoints = blurRadiusPoints == 0.0 ? 0.0 : blurRadiusPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class VarisciteHintGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.varisciteHintGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = VarisciteHintGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> VarisciteHintGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(VarisciteHintGlowSettings.self, from: data) else {
            return VarisciteHintGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: VarisciteHintGlowSettings) -> Result<Void, VarisciteHintGlowError> {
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
