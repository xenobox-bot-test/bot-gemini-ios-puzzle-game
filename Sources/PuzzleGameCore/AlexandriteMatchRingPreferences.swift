import Foundation

public enum AlexandriteMatchRingStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case glow
    case doubleRing
}

public enum AlexandriteMatchRingError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AlexandriteMatchRingSettings: Codable, Sendable, Equatable {
    public static let defaultThicknessPoints: Double = 3.0
    public static let minThicknessPoints: Double = 1.0
    public static let maxThicknessPoints: Double = 10.0

    public static let defaultExpansionRatio: Double = 1.45
    public static let minExpansionRatio: Double = 1.05
    public static let maxExpansionRatio: Double = 2.2

    public static let defaultDurationMs: Double = 260.0
    public static let minDurationMs: Double = 80.0
    public static let maxDurationMs: Double = 600.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public var isEnabled: Bool
    public var style: AlexandriteMatchRingStyle
    public var thicknessPoints: Double
    public var expansionRatio: Double
    public var durationMs: Double
    public var opacity: Double
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AlexandriteMatchRingStyle = .thin,
        thicknessPoints: Double = Self.defaultThicknessPoints,
        expansionRatio: Double = Self.defaultExpansionRatio,
        durationMs: Double = Self.defaultDurationMs,
        opacity: Double = Self.defaultOpacity,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.thicknessPoints = Self.clampThicknessPoints(thicknessPoints)
        self.expansionRatio = Self.clampExpansionRatio(expansionRatio)
        self.durationMs = Self.clampDurationMs(durationMs)
        self.opacity = Self.clampOpacity(opacity)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampThicknessPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxThicknessPoints }
            if value == -.infinity { return minThicknessPoints }
            return defaultThicknessPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minThicknessPoints), maxThicknessPoints)
    }

    public static func clampExpansionRatio(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxExpansionRatio }
            if value == -.infinity { return minExpansionRatio }
            return defaultExpansionRatio
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minExpansionRatio), maxExpansionRatio)
    }

    public static func clampDurationMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDurationMs }
            if value == -.infinity { return minDurationMs }
            return defaultDurationMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDurationMs), maxDurationMs)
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

    public func normalized() -> AlexandriteMatchRingSettings {
        AlexandriteMatchRingSettings(
            isEnabled: isEnabled,
            style: style,
            thicknessPoints: thicknessPoints,
            expansionRatio: expansionRatio,
            durationMs: durationMs,
            opacity: opacity,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRing(
        matchSize: Int,
        deviceScale: Double,
        isReduceMotionEnabled: Bool
    ) -> AlexandriteMatchRingPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchSize > 0 else {
            return AlexandriteMatchRingPlan(
                isVisible: false,
                style: .off,
                thicknessPoints: 0.0,
                expansionRatio: 1.0,
                durationMs: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if deviceScale.isFinite {
            let positive = min(max(deviceScale, 1.0), 4.0)
            safeScale = positive == 0.0 ? 1.0 : positive
        } else if deviceScale == .infinity {
            safeScale = 4.0
        } else {
            safeScale = 1.0
        }

        let snapped = ((clamped.thicknessPoints * safeScale).rounded()) / safeScale
        let safeThickness = Self.clampThicknessPoints(snapped == 0.0 ? 0.0 : snapped)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AlexandriteMatchRingPlan(
                isVisible: true,
                style: .thin,
                thicknessPoints: safeThickness,
                expansionRatio: 1.0,
                durationMs: min(clamped.durationMs, 150.0),
                opacity: min(clamped.opacity, 0.5)
            )
        }

        let sizeBoost = min(1.0 + Double(max(matchSize - 3, 0)) * 0.08, 1.32)
        return AlexandriteMatchRingPlan(
            isVisible: true,
            style: clamped.style,
            thicknessPoints: safeThickness,
            expansionRatio: Self.clampExpansionRatio(clamped.expansionRatio * sizeBoost),
            durationMs: clamped.durationMs,
            opacity: clamped.opacity
        )
    }
}

public struct AlexandriteMatchRingPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AlexandriteMatchRingStyle
    public let thicknessPoints: Double
    public let expansionRatio: Double
    public let durationMs: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AlexandriteMatchRingStyle,
        thicknessPoints: Double,
        expansionRatio: Double,
        durationMs: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.thicknessPoints = thicknessPoints == 0.0 ? 0.0 : thicknessPoints
        self.expansionRatio = expansionRatio == 0.0 ? 0.0 : expansionRatio
        self.durationMs = durationMs == 0.0 ? 0.0 : durationMs
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AlexandriteMatchRingPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.alexandriteMatchRingPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AlexandriteMatchRingPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AlexandriteMatchRingSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AlexandriteMatchRingSettings.self, from: data) else {
            return AlexandriteMatchRingSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AlexandriteMatchRingSettings) -> Result<Void, AlexandriteMatchRingError> {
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
