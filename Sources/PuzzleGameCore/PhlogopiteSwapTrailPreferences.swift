import Foundation

public enum PhlogopiteSwapTrailStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case trace
    case arc
    case comet
}

public enum PhlogopiteSwapTrailError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct PhlogopiteSwapTrailSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.34
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultTrailWidth: Double = 5.0
    public static let minTrailWidth: Double = 1.0
    public static let maxTrailWidth: Double = 20.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinSwapDistance: Int = 1
    public static let minAllowedSwapDistance: Int = 1
    public static let maxAllowedSwapDistance: Int = 8

    public var isEnabled: Bool
    public var style: PhlogopiteSwapTrailStyle
    public var durationSeconds: Double
    public var trailWidth: Double
    public var opacity: Double
    public var minSwapDistance: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: PhlogopiteSwapTrailStyle = .trace,
        durationSeconds: Double = Self.defaultDurationSeconds,
        trailWidth: Double = Self.defaultTrailWidth,
        opacity: Double = Self.defaultOpacity,
        minSwapDistance: Int = Self.defaultMinSwapDistance,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.trailWidth = Self.clampTrailWidth(trailWidth)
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

    public static func clampTrailWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTrailWidth }
            if value == -.infinity { return minTrailWidth }
            return defaultTrailWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTrailWidth), maxTrailWidth)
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

    public func normalized() -> PhlogopiteSwapTrailSettings {
        PhlogopiteSwapTrailSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            trailWidth: trailWidth,
            opacity: opacity,
            minSwapDistance: minSwapDistance,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTrail(
        swapDistance: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> PhlogopiteSwapTrailPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, swapDistance >= clamped.minSwapDistance else {
            return PhlogopiteSwapTrailPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                trailWidth: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if widthScale.isFinite {
            let normalizedScale = widthScale == 0.0 ? 0.0 : widthScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if widthScale == .infinity {
            safeScale = 2.0
        } else if widthScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedWidth = Self.clampTrailWidth(clamped.trailWidth * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return PhlogopiteSwapTrailPlan(
                isVisible: true,
                style: .trace,
                durationSeconds: 0.0,
                trailWidth: clamped.trailWidth,
                opacity: clamped.opacity
            )
        }

        return PhlogopiteSwapTrailPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            trailWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct PhlogopiteSwapTrailPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: PhlogopiteSwapTrailStyle
    public let durationSeconds: Double
    public let trailWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: PhlogopiteSwapTrailStyle,
        durationSeconds: Double,
        trailWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.trailWidth = trailWidth == 0.0 ? 0.0 : trailWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class PhlogopiteSwapTrailPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.phlogopiteSwapTrailPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = PhlogopiteSwapTrailPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> PhlogopiteSwapTrailSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(PhlogopiteSwapTrailSettings.self, from: data) else {
            return PhlogopiteSwapTrailSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: PhlogopiteSwapTrailSettings) -> Result<Void, PhlogopiteSwapTrailError> {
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
