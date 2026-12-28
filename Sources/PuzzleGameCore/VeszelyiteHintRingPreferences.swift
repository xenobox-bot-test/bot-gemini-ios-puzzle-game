import Foundation

public enum VeszelyiteHintRingStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case delicate
    case crisp
    case beacon
}

public enum VeszelyiteHintRingError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct VeszelyiteHintRingSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.54
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultStrokeWidthPoints: Double = 2.5
    public static let minStrokeWidthPoints: Double = 0.0
    public static let maxStrokeWidthPoints: Double = 12.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 5
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 30

    public var isEnabled: Bool
    public var style: VeszelyiteHintRingStyle
    public var durationSeconds: Double
    public var strokeWidthPoints: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: VeszelyiteHintRingStyle = .delicate,
        durationSeconds: Double = Self.defaultDurationSeconds,
        strokeWidthPoints: Double = Self.defaultStrokeWidthPoints,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.strokeWidthPoints = Self.clampStrokeWidthPoints(strokeWidthPoints)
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

    public static func clampStrokeWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxStrokeWidthPoints }
            if value == -.infinity { return minStrokeWidthPoints }
            return defaultStrokeWidthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minStrokeWidthPoints), maxStrokeWidthPoints)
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

    public func normalized() -> VeszelyiteHintRingSettings {
        VeszelyiteHintRingSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            strokeWidthPoints: strokeWidthPoints,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRing(
        idleSeconds: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> VeszelyiteHintRingPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return VeszelyiteHintRingPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                strokeWidthPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if widthScale.isFinite {
            let bounded = min(max(widthScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if widthScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedWidth = Self.clampStrokeWidthPoints(clamped.strokeWidthPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return VeszelyiteHintRingPlan(
                isVisible: true,
                style: .delicate,
                durationSeconds: 0.0,
                strokeWidthPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return VeszelyiteHintRingPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            strokeWidthPoints: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct VeszelyiteHintRingPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: VeszelyiteHintRingStyle
    public let durationSeconds: Double
    public let strokeWidthPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: VeszelyiteHintRingStyle,
        durationSeconds: Double,
        strokeWidthPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.strokeWidthPoints = strokeWidthPoints == 0.0 ? 0.0 : strokeWidthPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class VeszelyiteHintRingPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.veszelyiteHintRingPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = VeszelyiteHintRingPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> VeszelyiteHintRingSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(VeszelyiteHintRingSettings.self, from: data) else {
            return VeszelyiteHintRingSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: VeszelyiteHintRingSettings) -> Result<Void, VeszelyiteHintRingError> {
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
