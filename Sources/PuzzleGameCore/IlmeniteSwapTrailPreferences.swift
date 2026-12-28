import Foundation

public enum IlmeniteSwapTrailStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case streak
    case ribbon
    case comet
}

public enum IlmeniteSwapTrailError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct IlmeniteSwapTrailSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.28
    public static let minDurationSeconds: Double = 0.06
    public static let maxDurationSeconds: Double = 1.4

    public static let defaultLengthPoints: Double = 24.0
    public static let minLengthPoints: Double = 0.0
    public static let maxLengthPoints: Double = 80.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinSwapDistance: Int = 1
    public static let minAllowedSwapDistance: Int = 1
    public static let maxAllowedSwapDistance: Int = 6

    public var isEnabled: Bool
    public var style: IlmeniteSwapTrailStyle
    public var durationSeconds: Double
    public var lengthPoints: Double
    public var opacity: Double
    public var minSwapDistance: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: IlmeniteSwapTrailStyle = .streak,
        durationSeconds: Double = Self.defaultDurationSeconds,
        lengthPoints: Double = Self.defaultLengthPoints,
        opacity: Double = Self.defaultOpacity,
        minSwapDistance: Int = Self.defaultMinSwapDistance,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.lengthPoints = Self.clampLengthPoints(lengthPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minSwapDistance = Self.clampMinSwapDistance(minSwapDistance)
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

    public static func clampLengthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxLengthPoints }
            if value == -.infinity { return minLengthPoints }
            return defaultLengthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minLengthPoints), maxLengthPoints)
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

    public static func clampMinSwapDistance(_ value: Int) -> Int {
        min(max(value, minAllowedSwapDistance), maxAllowedSwapDistance)
    }

    public func normalized() -> IlmeniteSwapTrailSettings {
        IlmeniteSwapTrailSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            lengthPoints: lengthPoints,
            opacity: opacity,
            minSwapDistance: minSwapDistance,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTrail(
        swapDistance: Int,
        lengthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> IlmeniteSwapTrailPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, swapDistance >= clamped.minSwapDistance else {
            return IlmeniteSwapTrailPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                lengthPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if lengthScale.isFinite {
            let bounded = min(max(lengthScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if lengthScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedLength = Self.clampLengthPoints(clamped.lengthPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return IlmeniteSwapTrailPlan(
                isVisible: true,
                style: .streak,
                durationSeconds: 0.0,
                lengthPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return IlmeniteSwapTrailPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            lengthPoints: resolvedLength,
            opacity: clamped.opacity
        )
    }
}

public struct IlmeniteSwapTrailPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: IlmeniteSwapTrailStyle
    public let durationSeconds: Double
    public let lengthPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: IlmeniteSwapTrailStyle,
        durationSeconds: Double,
        lengthPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.lengthPoints = lengthPoints == 0.0 ? 0.0 : lengthPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class IlmeniteSwapTrailPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.ilmeniteSwapTrailPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = IlmeniteSwapTrailPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> IlmeniteSwapTrailSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(IlmeniteSwapTrailSettings.self, from: data) else {
            return IlmeniteSwapTrailSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: IlmeniteSwapTrailSettings) -> Result<Void, IlmeniteSwapTrailError> {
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
