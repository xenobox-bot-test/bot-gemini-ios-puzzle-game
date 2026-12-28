import Foundation

public enum OrthoclaseScorePopStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case crisp
    case bounce
}

public enum OrthoclaseScorePopError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct OrthoclaseScorePopSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.42
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultPopScale: Double = 1.25
    public static let minPopScale: Double = 1.0
    public static let maxPopScale: Double = 2.0

    public static let defaultOpacity: Double = 0.9
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 50
    public static let minAllowedScoreDelta: Int = 1
    public static let maxAllowedScoreDelta: Int = 10000

    public var isEnabled: Bool
    public var style: OrthoclaseScorePopStyle
    public var durationSeconds: Double
    public var popScale: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: OrthoclaseScorePopStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        popScale: Double = Self.defaultPopScale,
        opacity: Double = Self.defaultOpacity,
        minScoreDelta: Int = Self.defaultMinScoreDelta,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.popScale = Self.clampPopScale(popScale)
        self.opacity = Self.clampOpacity(opacity)
        self.minScoreDelta = Self.clampMinScoreDelta(minScoreDelta)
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

    public static func clampPopScale(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxPopScale }
            if value == -.infinity { return minPopScale }
            return defaultPopScale
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minPopScale), maxPopScale)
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

    public static func clampMinScoreDelta(_ value: Int) -> Int {
        min(max(value, minAllowedScoreDelta), maxAllowedScoreDelta)
    }

    public func normalized() -> OrthoclaseScorePopSettings {
        OrthoclaseScorePopSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            popScale: popScale,
            opacity: opacity,
            minScoreDelta: minScoreDelta,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPop(
        scoreDelta: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> OrthoclaseScorePopPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return OrthoclaseScorePopPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                popScale: 1.0,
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

        let resolvedScale = Self.clampPopScale(clamped.popScale * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return OrthoclaseScorePopPlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                popScale: 1.0,
                opacity: clamped.opacity
            )
        }

        return OrthoclaseScorePopPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            popScale: resolvedScale,
            opacity: clamped.opacity
        )
    }
}

public struct OrthoclaseScorePopPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: OrthoclaseScorePopStyle
    public let durationSeconds: Double
    public let popScale: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: OrthoclaseScorePopStyle,
        durationSeconds: Double,
        popScale: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.popScale = popScale == 0.0 ? 0.0 : popScale
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class OrthoclaseScorePopPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.orthoclaseScorePopPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = OrthoclaseScorePopPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> OrthoclaseScorePopSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(OrthoclaseScorePopSettings.self, from: data) else {
            return OrthoclaseScorePopSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: OrthoclaseScorePopSettings) -> Result<Void, OrthoclaseScorePopError> {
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
