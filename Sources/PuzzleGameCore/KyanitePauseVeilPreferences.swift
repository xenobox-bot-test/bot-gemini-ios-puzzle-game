import Foundation

public enum KyanitePauseVeilStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case frosted
    case slate
    case midnight
}

public enum KyanitePauseVeilError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct KyanitePauseVeilSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.24
    public static let minDurationSeconds: Double = 0.05
    public static let maxDurationSeconds: Double = 1.2

    public static let defaultBlurRadius: Double = 10.0
    public static let minBlurRadius: Double = 0.0
    public static let maxBlurRadius: Double = 32.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultDelayMilliseconds: Int = 120
    public static let minAllowedDelayMilliseconds: Int = 0
    public static let maxAllowedDelayMilliseconds: Int = 1000

    public var isEnabled: Bool
    public var style: KyanitePauseVeilStyle
    public var durationSeconds: Double
    public var blurRadius: Double
    public var opacity: Double
    public var delayMilliseconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: KyanitePauseVeilStyle = .frosted,
        durationSeconds: Double = Self.defaultDurationSeconds,
        blurRadius: Double = Self.defaultBlurRadius,
        opacity: Double = Self.defaultOpacity,
        delayMilliseconds: Int = Self.defaultDelayMilliseconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.blurRadius = Self.clampBlurRadius(blurRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.delayMilliseconds = Self.clampDelayMilliseconds(delayMilliseconds)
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

    public static func clampBlurRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBlurRadius }
            if value == -.infinity { return minBlurRadius }
            return defaultBlurRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBlurRadius), maxBlurRadius)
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

    public static func clampDelayMilliseconds(_ value: Int) -> Int {
        min(max(value, minAllowedDelayMilliseconds), maxAllowedDelayMilliseconds)
    }

    public func normalized() -> KyanitePauseVeilSettings {
        KyanitePauseVeilSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            blurRadius: blurRadius,
            opacity: opacity,
            delayMilliseconds: delayMilliseconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedVeil(
        isPaused: Bool,
        blurScale: Double,
        isReduceMotionEnabled: Bool
    ) -> KyanitePauseVeilPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, isPaused else {
            return KyanitePauseVeilPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                blurRadius: 0.0,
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

        let resolvedBlur = Self.clampBlurRadius(clamped.blurRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return KyanitePauseVeilPlan(
                isVisible: true,
                style: .slate,
                durationSeconds: 0.0,
                blurRadius: 0.0,
                opacity: clamped.opacity
            )
        }

        return KyanitePauseVeilPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            blurRadius: resolvedBlur,
            opacity: clamped.opacity
        )
    }
}

public struct KyanitePauseVeilPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: KyanitePauseVeilStyle
    public let durationSeconds: Double
    public let blurRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: KyanitePauseVeilStyle,
        durationSeconds: Double,
        blurRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.blurRadius = blurRadius == 0.0 ? 0.0 : blurRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class KyanitePauseVeilPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.kyanitePauseVeilPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = KyanitePauseVeilPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> KyanitePauseVeilSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(KyanitePauseVeilSettings.self, from: data) else {
            return KyanitePauseVeilSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: KyanitePauseVeilSettings) -> Result<Void, KyanitePauseVeilError> {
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
