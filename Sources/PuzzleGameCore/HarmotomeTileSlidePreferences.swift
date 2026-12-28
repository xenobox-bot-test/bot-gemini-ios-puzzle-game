import Foundation

public enum HarmotomeTileSlideStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case glide
    case snap
    case silk
}

public enum HarmotomeTileSlideError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct HarmotomeTileSlideSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.24
    public static let minDurationSeconds: Double = 0.06
    public static let maxDurationSeconds: Double = 1.0

    public static let defaultOvershootPoints: Double = 4.0
    public static let minOvershootPoints: Double = 0.0
    public static let maxOvershootPoints: Double = 18.0

    public static let defaultOpacity: Double = 0.92
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinDistanceCells: Int = 1
    public static let minAllowedDistanceCells: Int = 1
    public static let maxAllowedDistanceCells: Int = 10

    public var isEnabled: Bool
    public var style: HarmotomeTileSlideStyle
    public var durationSeconds: Double
    public var overshootPoints: Double
    public var opacity: Double
    public var minDistanceCells: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: HarmotomeTileSlideStyle = .glide,
        durationSeconds: Double = Self.defaultDurationSeconds,
        overshootPoints: Double = Self.defaultOvershootPoints,
        opacity: Double = Self.defaultOpacity,
        minDistanceCells: Int = Self.defaultMinDistanceCells,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.overshootPoints = Self.clampOvershootPoints(overshootPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minDistanceCells = Self.clampMinDistanceCells(minDistanceCells)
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

    public static func clampOvershootPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxOvershootPoints }
            if value == -.infinity { return minOvershootPoints }
            return defaultOvershootPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minOvershootPoints), maxOvershootPoints)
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

    public static func clampMinDistanceCells(_ value: Int) -> Int {
        min(max(value, minAllowedDistanceCells), maxAllowedDistanceCells)
    }

    public func normalized() -> HarmotomeTileSlideSettings {
        HarmotomeTileSlideSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            overshootPoints: overshootPoints,
            opacity: opacity,
            minDistanceCells: minDistanceCells,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSlide(
        distanceCells: Int,
        overshootScale: Double,
        isReduceMotionEnabled: Bool
    ) -> HarmotomeTileSlidePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, distanceCells >= clamped.minDistanceCells else {
            return HarmotomeTileSlidePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                overshootPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if overshootScale.isFinite {
            let bounded = min(max(overshootScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if overshootScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedOvershoot = Self.clampOvershootPoints(clamped.overshootPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return HarmotomeTileSlidePlan(
                isVisible: true,
                style: .snap,
                durationSeconds: 0.0,
                overshootPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return HarmotomeTileSlidePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            overshootPoints: resolvedOvershoot,
            opacity: clamped.opacity
        )
    }
}

public struct HarmotomeTileSlidePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: HarmotomeTileSlideStyle
    public let durationSeconds: Double
    public let overshootPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: HarmotomeTileSlideStyle,
        durationSeconds: Double,
        overshootPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.overshootPoints = overshootPoints == 0.0 ? 0.0 : overshootPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class HarmotomeTileSlidePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.harmotomeTileSlidePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = HarmotomeTileSlidePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> HarmotomeTileSlideSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(HarmotomeTileSlideSettings.self, from: data) else {
            return HarmotomeTileSlideSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: HarmotomeTileSlideSettings) -> Result<Void, HarmotomeTileSlideError> {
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
