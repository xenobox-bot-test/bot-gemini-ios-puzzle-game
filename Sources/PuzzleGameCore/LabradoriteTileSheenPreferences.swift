import Foundation

public enum LabradoriteTileSheenStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case satin
    case iris
    case chrome
}

public enum LabradoriteTileSheenError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct LabradoriteTileSheenSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.48
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultAngleDegrees: Double = 35.0
    public static let minAngleDegrees: Double = 0.0
    public static let maxAngleDegrees: Double = 90.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchCount: Int = 3
    public static let minAllowedMatchCount: Int = 1
    public static let maxAllowedMatchCount: Int = 12

    public var isEnabled: Bool
    public var style: LabradoriteTileSheenStyle
    public var durationSeconds: Double
    public var angleDegrees: Double
    public var opacity: Double
    public var minMatchCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: LabradoriteTileSheenStyle = .satin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        angleDegrees: Double = Self.defaultAngleDegrees,
        opacity: Double = Self.defaultOpacity,
        minMatchCount: Int = Self.defaultMinMatchCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.angleDegrees = Self.clampAngleDegrees(angleDegrees)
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

    public static func clampAngleDegrees(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAngleDegrees }
            if value == -.infinity { return minAngleDegrees }
            return defaultAngleDegrees
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minAngleDegrees), maxAngleDegrees)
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

    public func normalized() -> LabradoriteTileSheenSettings {
        LabradoriteTileSheenSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            angleDegrees: angleDegrees,
            opacity: opacity,
            minMatchCount: minMatchCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSheen(
        matchCount: Int,
        angleScale: Double,
        isReduceMotionEnabled: Bool
    ) -> LabradoriteTileSheenPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchCount >= clamped.minMatchCount else {
            return LabradoriteTileSheenPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                angleDegrees: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if angleScale.isFinite {
            let bounded = min(max(angleScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if angleScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedAngle = Self.clampAngleDegrees(clamped.angleDegrees * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return LabradoriteTileSheenPlan(
                isVisible: true,
                style: .satin,
                durationSeconds: 0.0,
                angleDegrees: 0.0,
                opacity: clamped.opacity
            )
        }

        return LabradoriteTileSheenPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            angleDegrees: resolvedAngle,
            opacity: clamped.opacity
        )
    }
}

public struct LabradoriteTileSheenPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: LabradoriteTileSheenStyle
    public let durationSeconds: Double
    public let angleDegrees: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: LabradoriteTileSheenStyle,
        durationSeconds: Double,
        angleDegrees: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.angleDegrees = angleDegrees == 0.0 ? 0.0 : angleDegrees
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class LabradoriteTileSheenPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.labradoriteTileSheenPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = LabradoriteTileSheenPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> LabradoriteTileSheenSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(LabradoriteTileSheenSettings.self, from: data) else {
            return LabradoriteTileSheenSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: LabradoriteTileSheenSettings) -> Result<Void, LabradoriteTileSheenError> {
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
