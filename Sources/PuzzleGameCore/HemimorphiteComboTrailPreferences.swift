import Foundation

public enum HemimorphiteComboTrailStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case wisp
    case ribbon
    case comet
}

public enum HemimorphiteComboTrailError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct HemimorphiteComboTrailSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.72
    public static let minDurationSeconds: Double = 0.2
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultWidthPoints: Double = 6.0
    public static let minWidthPoints: Double = 1.5
    public static let maxWidthPoints: Double = 18.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboLength: Int = 2
    public static let minAllowedComboLength: Int = 1
    public static let maxAllowedComboLength: Int = 15

    public var isEnabled: Bool
    public var style: HemimorphiteComboTrailStyle
    public var durationSeconds: Double
    public var widthPoints: Double
    public var opacity: Double
    public var minComboLength: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: HemimorphiteComboTrailStyle = .wisp,
        durationSeconds: Double = Self.defaultDurationSeconds,
        widthPoints: Double = Self.defaultWidthPoints,
        opacity: Double = Self.defaultOpacity,
        minComboLength: Int = Self.defaultMinComboLength,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.widthPoints = Self.clampWidthPoints(widthPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minComboLength = Self.clampMinComboLength(minComboLength)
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

    public static func clampMinComboLength(_ value: Int) -> Int {
        min(max(value, minAllowedComboLength), maxAllowedComboLength)
    }

    public func normalized() -> HemimorphiteComboTrailSettings {
        HemimorphiteComboTrailSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            widthPoints: widthPoints,
            opacity: opacity,
            minComboLength: minComboLength,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTrail(
        comboLength: Int,
        durationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> HemimorphiteComboTrailPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboLength >= clamped.minComboLength else {
            return HemimorphiteComboTrailPlan(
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
            return HemimorphiteComboTrailPlan(
                isVisible: true,
                style: .wisp,
                durationSeconds: 0.0,
                widthPoints: clamped.widthPoints,
                opacity: clamped.opacity
            )
        }

        return HemimorphiteComboTrailPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: resolvedDuration,
            widthPoints: clamped.widthPoints,
            opacity: clamped.opacity
        )
    }
}

public struct HemimorphiteComboTrailPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: HemimorphiteComboTrailStyle
    public let durationSeconds: Double
    public let widthPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: HemimorphiteComboTrailStyle,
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

public final class HemimorphiteComboTrailPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.hemimorphiteComboTrailPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = HemimorphiteComboTrailPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> HemimorphiteComboTrailSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(HemimorphiteComboTrailSettings.self, from: data) else {
            return HemimorphiteComboTrailSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: HemimorphiteComboTrailSettings) -> Result<Void, HemimorphiteComboTrailError> {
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
