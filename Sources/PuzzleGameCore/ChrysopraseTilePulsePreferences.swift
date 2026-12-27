import Foundation

public enum ChrysopraseTilePulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case bounce
    case glow
}

public enum ChrysopraseTilePulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ChrysopraseTilePulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.42
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 1.4

    public static let defaultScaleAmount: Double = 1.08
    public static let minScaleAmount: Double = 1.0
    public static let maxScaleAmount: Double = 1.35

    public static let defaultOpacity: Double = 0.92
    public static let minOpacity: Double = 0.25
    public static let maxOpacity: Double = 1.0

    public static let defaultRepeatCount: Int = 1
    public static let minAllowedRepeatCount: Int = 1
    public static let maxAllowedRepeatCount: Int = 4

    public var isEnabled: Bool
    public var style: ChrysopraseTilePulseStyle
    public var durationSeconds: Double
    public var scaleAmount: Double
    public var opacity: Double
    public var repeatCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ChrysopraseTilePulseStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        scaleAmount: Double = Self.defaultScaleAmount,
        opacity: Double = Self.defaultOpacity,
        repeatCount: Int = Self.defaultRepeatCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.scaleAmount = Self.clampScaleAmount(scaleAmount)
        self.opacity = Self.clampOpacity(opacity)
        self.repeatCount = Self.clampRepeatCount(repeatCount)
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

    public static func clampScaleAmount(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxScaleAmount }
            if value == -.infinity { return minScaleAmount }
            return defaultScaleAmount
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minScaleAmount), maxScaleAmount)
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

    public static func clampRepeatCount(_ value: Int) -> Int {
        min(max(value, minAllowedRepeatCount), maxAllowedRepeatCount)
    }

    public func normalized() -> ChrysopraseTilePulseSettings {
        ChrysopraseTilePulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            scaleAmount: scaleAmount,
            opacity: opacity,
            repeatCount: repeatCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        durationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> ChrysopraseTilePulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off else {
            return ChrysopraseTilePulsePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                scaleAmount: 1.0,
                opacity: 0.0,
                repeatCount: 0
            )
        }

        let safeScale: Double
        if durationScale.isFinite {
            let bounded = min(max(durationScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if durationScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedDuration = Self.clampDurationSeconds(clamped.durationSeconds * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ChrysopraseTilePulsePlan(
                isVisible: true,
                style: .glow,
                durationSeconds: 0.0,
                scaleAmount: 1.0,
                opacity: clamped.opacity,
                repeatCount: 1
            )
        }

        return ChrysopraseTilePulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: resolvedDuration,
            scaleAmount: clamped.scaleAmount,
            opacity: clamped.opacity,
            repeatCount: clamped.repeatCount
        )
    }
}

public struct ChrysopraseTilePulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ChrysopraseTilePulseStyle
    public let durationSeconds: Double
    public let scaleAmount: Double
    public let opacity: Double
    public let repeatCount: Int

    public init(
        isVisible: Bool,
        style: ChrysopraseTilePulseStyle,
        durationSeconds: Double,
        scaleAmount: Double,
        opacity: Double,
        repeatCount: Int
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.scaleAmount = scaleAmount == 0.0 ? 0.0 : scaleAmount
        self.opacity = opacity == 0.0 ? 0.0 : opacity
        self.repeatCount = max(repeatCount, 0)
    }
}

public final class ChrysopraseTilePulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.chrysopraseTilePulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ChrysopraseTilePulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ChrysopraseTilePulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ChrysopraseTilePulseSettings.self, from: data) else {
            return ChrysopraseTilePulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ChrysopraseTilePulseSettings) -> Result<Void, ChrysopraseTilePulseError> {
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
