import Foundation

public enum YttrialiteComboFadeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case smooth
    case mist
    case swift
}

public enum YttrialiteComboFadeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct YttrialiteComboFadeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultTailRatio: Double = 0.35
    public static let minTailRatio: Double = 0.0
    public static let maxTailRatio: Double = 1.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: YttrialiteComboFadeStyle
    public var durationSeconds: Double
    public var tailRatio: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: YttrialiteComboFadeStyle = .smooth,
        durationSeconds: Double = Self.defaultDurationSeconds,
        tailRatio: Double = Self.defaultTailRatio,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.tailRatio = Self.clampTailRatio(tailRatio)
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

    public static func clampTailRatio(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTailRatio }
            if value == -.infinity { return minTailRatio }
            return defaultTailRatio
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTailRatio), maxTailRatio)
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

    public func normalized() -> YttrialiteComboFadeSettings {
        YttrialiteComboFadeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            tailRatio: tailRatio,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFade(
        comboCount: Int,
        tailScale: Double,
        isReduceMotionEnabled: Bool
    ) -> YttrialiteComboFadePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return YttrialiteComboFadePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                tailRatio: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if tailScale.isFinite {
            let bounded = min(max(tailScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if tailScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedTailRatio = Self.clampTailRatio(clamped.tailRatio * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return YttrialiteComboFadePlan(
                isVisible: true,
                style: .smooth,
                durationSeconds: 0.0,
                tailRatio: 0.0,
                opacity: clamped.opacity
            )
        }

        return YttrialiteComboFadePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            tailRatio: resolvedTailRatio,
            opacity: clamped.opacity
        )
    }
}

public struct YttrialiteComboFadePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: YttrialiteComboFadeStyle
    public let durationSeconds: Double
    public let tailRatio: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: YttrialiteComboFadeStyle,
        durationSeconds: Double,
        tailRatio: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.tailRatio = tailRatio == 0.0 ? 0.0 : tailRatio
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class YttrialiteComboFadePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.yttrialiteComboFadePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = YttrialiteComboFadePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> YttrialiteComboFadeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(YttrialiteComboFadeSettings.self, from: data) else {
            return YttrialiteComboFadeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: YttrialiteComboFadeSettings) -> Result<Void, YttrialiteComboFadeError> {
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
