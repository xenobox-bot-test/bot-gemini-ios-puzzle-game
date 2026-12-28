import Foundation

public enum JarositeMatchSweepStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case band
    case shimmer
    case glide
}

public enum JarositeMatchSweepError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct JarositeMatchSweepSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.44
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultSweepWidth: Double = 0.35
    public static let minSweepWidth: Double = 0.05
    public static let maxSweepWidth: Double = 1.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchLength: Int = 3
    public static let minAllowedMatchLength: Int = 2
    public static let maxAllowedMatchLength: Int = 12

    public var isEnabled: Bool
    public var style: JarositeMatchSweepStyle
    public var durationSeconds: Double
    public var sweepWidth: Double
    public var opacity: Double
    public var minMatchLength: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: JarositeMatchSweepStyle = .band,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sweepWidth: Double = Self.defaultSweepWidth,
        opacity: Double = Self.defaultOpacity,
        minMatchLength: Int = Self.defaultMinMatchLength,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sweepWidth = Self.clampSweepWidth(sweepWidth)
        self.opacity = Self.clampOpacity(opacity)
        self.minMatchLength = Self.clampMinMatchLength(minMatchLength)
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

    public static func clampSweepWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSweepWidth }
            if value == -.infinity { return minSweepWidth }
            return defaultSweepWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSweepWidth), maxSweepWidth)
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

    public static func clampMinMatchLength(_ value: Int) -> Int {
        min(max(value, minAllowedMatchLength), maxAllowedMatchLength)
    }

    public func normalized() -> JarositeMatchSweepSettings {
        JarositeMatchSweepSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sweepWidth: sweepWidth,
            opacity: opacity,
            minMatchLength: minMatchLength,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSweep(
        matchLength: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> JarositeMatchSweepPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchLength >= clamped.minMatchLength else {
            return JarositeMatchSweepPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sweepWidth: 0.0,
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

        let resolvedWidth = Self.clampSweepWidth(clamped.sweepWidth * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return JarositeMatchSweepPlan(
                isVisible: true,
                style: .band,
                durationSeconds: 0.0,
                sweepWidth: clamped.sweepWidth,
                opacity: clamped.opacity
            )
        }

        return JarositeMatchSweepPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sweepWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct JarositeMatchSweepPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: JarositeMatchSweepStyle
    public let durationSeconds: Double
    public let sweepWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: JarositeMatchSweepStyle,
        durationSeconds: Double,
        sweepWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sweepWidth = sweepWidth == 0.0 ? 0.0 : sweepWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class JarositeMatchSweepPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.jarositeMatchSweepPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = JarositeMatchSweepPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> JarositeMatchSweepSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(JarositeMatchSweepSettings.self, from: data) else {
            return JarositeMatchSweepSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: JarositeMatchSweepSettings) -> Result<Void, JarositeMatchSweepError> {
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
