import Foundation

public enum PhenakiteMatchBeamStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case line
    case laser
    case ribbon
}

public enum PhenakiteMatchBeamError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct PhenakiteMatchBeamSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.45
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 1.5

    public static let defaultWidthPoints: Double = 6.0
    public static let minWidthPoints: Double = 2.0
    public static let maxWidthPoints: Double = 18.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.2
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchCount: Int = 3
    public static let minAllowedMatchCount: Int = 2
    public static let maxAllowedMatchCount: Int = 10

    public var isEnabled: Bool
    public var style: PhenakiteMatchBeamStyle
    public var durationSeconds: Double
    public var widthPoints: Double
    public var opacity: Double
    public var minMatchCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: PhenakiteMatchBeamStyle = .line,
        durationSeconds: Double = Self.defaultDurationSeconds,
        widthPoints: Double = Self.defaultWidthPoints,
        opacity: Double = Self.defaultOpacity,
        minMatchCount: Int = Self.defaultMinMatchCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.widthPoints = Self.clampWidthPoints(widthPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minMatchCount = Self.clampMinMatchCount(minMatchCount)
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

    public static func clampWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxWidthPoints }
            if value == -.infinity { return minWidthPoints }
            return defaultWidthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minWidthPoints), maxWidthPoints)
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

    public static func clampMinMatchCount(_ value: Int) -> Int {
        min(max(value, minAllowedMatchCount), maxAllowedMatchCount)
    }

    public func normalized() -> PhenakiteMatchBeamSettings {
        PhenakiteMatchBeamSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            widthPoints: widthPoints,
            opacity: opacity,
            minMatchCount: minMatchCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBeam(
        matchCount: Int,
        durationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> PhenakiteMatchBeamPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchCount >= clamped.minMatchCount else {
            return PhenakiteMatchBeamPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                widthPoints: 0.0,
                opacity: 0.0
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
            return PhenakiteMatchBeamPlan(
                isVisible: true,
                style: .line,
                durationSeconds: 0.0,
                widthPoints: clamped.widthPoints,
                opacity: clamped.opacity
            )
        }

        return PhenakiteMatchBeamPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: resolvedDuration,
            widthPoints: clamped.widthPoints,
            opacity: clamped.opacity
        )
    }
}

public struct PhenakiteMatchBeamPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: PhenakiteMatchBeamStyle
    public let durationSeconds: Double
    public let widthPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: PhenakiteMatchBeamStyle,
        durationSeconds: Double,
        widthPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.widthPoints = widthPoints == 0.0 ? 0.0 : widthPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class PhenakiteMatchBeamPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.phenakiteMatchBeamPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = PhenakiteMatchBeamPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> PhenakiteMatchBeamSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(PhenakiteMatchBeamSettings.self, from: data) else {
            return PhenakiteMatchBeamSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: PhenakiteMatchBeamSettings) -> Result<Void, PhenakiteMatchBeamError> {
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
