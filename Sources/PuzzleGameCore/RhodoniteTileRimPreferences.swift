import Foundation

public enum RhodoniteTileRimStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case rose
    case bevel
    case sheen
}

public enum RhodoniteTileRimError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct RhodoniteTileRimSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.4
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultWidthPoints: Double = 2.0
    public static let minWidthPoints: Double = 0.0
    public static let maxWidthPoints: Double = 10.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinSelectionCount: Int = 1
    public static let minAllowedSelectionCount: Int = 1
    public static let maxAllowedSelectionCount: Int = 12

    public var isEnabled: Bool
    public var style: RhodoniteTileRimStyle
    public var durationSeconds: Double
    public var widthPoints: Double
    public var opacity: Double
    public var minSelectionCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: RhodoniteTileRimStyle = .rose,
        durationSeconds: Double = Self.defaultDurationSeconds,
        widthPoints: Double = Self.defaultWidthPoints,
        opacity: Double = Self.defaultOpacity,
        minSelectionCount: Int = Self.defaultMinSelectionCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.widthPoints = Self.clampWidthPoints(widthPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minSelectionCount = Self.clampMinSelectionCount(minSelectionCount)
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

    public static func clampMinSelectionCount(_ value: Int) -> Int {
        min(max(value, minAllowedSelectionCount), maxAllowedSelectionCount)
    }

    public func normalized() -> RhodoniteTileRimSettings {
        RhodoniteTileRimSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            widthPoints: widthPoints,
            opacity: opacity,
            minSelectionCount: minSelectionCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRim(
        selectionCount: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> RhodoniteTileRimPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, selectionCount >= clamped.minSelectionCount else {
            return RhodoniteTileRimPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                widthPoints: 0.0,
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

        let resolvedWidth = Self.clampWidthPoints(clamped.widthPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return RhodoniteTileRimPlan(
                isVisible: true,
                style: .rose,
                durationSeconds: 0.0,
                widthPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return RhodoniteTileRimPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            widthPoints: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct RhodoniteTileRimPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: RhodoniteTileRimStyle
    public let durationSeconds: Double
    public let widthPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: RhodoniteTileRimStyle,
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

public final class RhodoniteTileRimPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.rhodoniteTileRimPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = RhodoniteTileRimPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> RhodoniteTileRimSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(RhodoniteTileRimSettings.self, from: data) else {
            return RhodoniteTileRimSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: RhodoniteTileRimSettings) -> Result<Void, RhodoniteTileRimError> {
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
