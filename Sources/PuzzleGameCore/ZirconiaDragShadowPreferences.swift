import Foundation

public enum ZirconiaDragShadowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case crisp
    case ambient
}

public enum ZirconiaDragShadowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZirconiaDragShadowSettings: Codable, Sendable, Equatable {
    public static let defaultBlurRadiusPoints: Double = 12.0
    public static let minBlurRadiusPoints: Double = 0.0
    public static let maxBlurRadiusPoints: Double = 36.0

    public static let defaultOffsetYPoints: Double = 8.0
    public static let minOffsetYPoints: Double = 0.0
    public static let maxOffsetYPoints: Double = 24.0

    public static let defaultOpacity: Double = 0.32
    public static let minOpacity: Double = 0.05
    public static let maxOpacity: Double = 0.75

    public var isEnabled: Bool
    public var style: ZirconiaDragShadowStyle
    public var blurRadiusPoints: Double
    public var offsetYPoints: Double
    public var opacity: Double
    public var respectsReduceMotion: Bool
    public var tracksLiftProgress: Bool

    public init(
        isEnabled: Bool = true,
        style: ZirconiaDragShadowStyle = .soft,
        blurRadiusPoints: Double = Self.defaultBlurRadiusPoints,
        offsetYPoints: Double = Self.defaultOffsetYPoints,
        opacity: Double = Self.defaultOpacity,
        respectsReduceMotion: Bool = true,
        tracksLiftProgress: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.blurRadiusPoints = Self.clampBlurRadiusPoints(blurRadiusPoints)
        self.offsetYPoints = Self.clampOffsetYPoints(offsetYPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.respectsReduceMotion = respectsReduceMotion
        self.tracksLiftProgress = tracksLiftProgress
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

    public static func clampOffsetYPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxOffsetYPoints }
            if value == -.infinity { return minOffsetYPoints }
            return defaultOffsetYPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minOffsetYPoints), maxOffsetYPoints)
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

    public func normalized() -> ZirconiaDragShadowSettings {
        ZirconiaDragShadowSettings(
            isEnabled: isEnabled,
            style: style,
            blurRadiusPoints: blurRadiusPoints,
            offsetYPoints: offsetYPoints,
            opacity: opacity,
            respectsReduceMotion: respectsReduceMotion,
            tracksLiftProgress: tracksLiftProgress
        )
    }

    public func resolvedShadow(
        liftProgress: Double,
        isReduceMotionEnabled: Bool
    ) -> ZirconiaDragShadowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off else {
            return ZirconiaDragShadowPlan(
                isVisible: false,
                style: .off,
                blurRadiusPoints: 0.0,
                offsetYPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeProgress: Double
        if !clamped.tracksLiftProgress {
            safeProgress = 1.0
        } else if liftProgress.isFinite {
            let bounded = min(max(liftProgress, 0.0), 1.0)
            safeProgress = bounded == 0.0 ? 0.0 : bounded
        } else if liftProgress == .infinity {
            safeProgress = 1.0
        } else {
            safeProgress = 0.0
        }

        if safeProgress == 0.0 {
            return ZirconiaDragShadowPlan(
                isVisible: false,
                style: .off,
                blurRadiusPoints: 0.0,
                offsetYPoints: 0.0,
                opacity: 0.0
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ZirconiaDragShadowPlan(
                isVisible: true,
                style: .crisp,
                blurRadiusPoints: min(clamped.blurRadiusPoints, 6.0),
                offsetYPoints: min(clamped.offsetYPoints, 3.0),
                opacity: min(clamped.opacity, 0.22)
            )
        }

        return ZirconiaDragShadowPlan(
            isVisible: true,
            style: clamped.style,
            blurRadiusPoints: Self.clampBlurRadiusPoints(clamped.blurRadiusPoints * safeProgress),
            offsetYPoints: Self.clampOffsetYPoints(clamped.offsetYPoints * safeProgress),
            opacity: Self.clampOpacity(clamped.opacity * (0.4 + safeProgress * 0.6))
        )
    }
}

public struct ZirconiaDragShadowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZirconiaDragShadowStyle
    public let blurRadiusPoints: Double
    public let offsetYPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZirconiaDragShadowStyle,
        blurRadiusPoints: Double,
        offsetYPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.blurRadiusPoints = blurRadiusPoints == 0.0 ? 0.0 : blurRadiusPoints
        self.offsetYPoints = offsetYPoints == 0.0 ? 0.0 : offsetYPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ZirconiaDragShadowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zirconiaDragShadowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZirconiaDragShadowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZirconiaDragShadowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZirconiaDragShadowSettings.self, from: data) else {
            return ZirconiaDragShadowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZirconiaDragShadowSettings) -> Result<Void, ZirconiaDragShadowError> {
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
