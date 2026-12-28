import Foundation

public enum NephriteBoardFrameStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case steady
    case breathe
    case pulse
}

public enum NephriteBoardFrameError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct NephriteBoardFrameSettings: Codable, Sendable, Equatable {
    public static let defaultCycleDurationSeconds: Double = 1.6
    public static let minCycleDurationSeconds: Double = 0.2
    public static let maxCycleDurationSeconds: Double = 6.0

    public static let defaultBorderWidth: Double = 3.0
    public static let minBorderWidth: Double = 0.5
    public static let maxBorderWidth: Double = 12.0

    public static let defaultOpacity: Double = 0.7
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinStreakCount: Int = 3
    public static let minAllowedStreakCount: Int = 1
    public static let maxAllowedStreakCount: Int = 25

    public var isEnabled: Bool
    public var style: NephriteBoardFrameStyle
    public var cycleDurationSeconds: Double
    public var borderWidth: Double
    public var opacity: Double
    public var minStreakCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: NephriteBoardFrameStyle = .steady,
        cycleDurationSeconds: Double = Self.defaultCycleDurationSeconds,
        borderWidth: Double = Self.defaultBorderWidth,
        opacity: Double = Self.defaultOpacity,
        minStreakCount: Int = Self.defaultMinStreakCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.cycleDurationSeconds = Self.clampCycleDurationSeconds(cycleDurationSeconds)
        self.borderWidth = Self.clampBorderWidth(borderWidth)
        self.opacity = Self.clampOpacity(opacity)
        self.minStreakCount = Self.clampMinStreakCount(minStreakCount)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampCycleDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxCycleDurationSeconds }
            if value == -.infinity { return minCycleDurationSeconds }
            return defaultCycleDurationSeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minCycleDurationSeconds), maxCycleDurationSeconds)
    }

    public static func clampBorderWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBorderWidth }
            if value == -.infinity { return minBorderWidth }
            return defaultBorderWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBorderWidth), maxBorderWidth)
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

    public static func clampMinStreakCount(_ value: Int) -> Int {
        min(max(value, minAllowedStreakCount), maxAllowedStreakCount)
    }

    public func normalized() -> NephriteBoardFrameSettings {
        NephriteBoardFrameSettings(
            isEnabled: isEnabled,
            style: style,
            cycleDurationSeconds: cycleDurationSeconds,
            borderWidth: borderWidth,
            opacity: opacity,
            minStreakCount: minStreakCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFrame(
        streakCount: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> NephriteBoardFramePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, streakCount >= clamped.minStreakCount else {
            return NephriteBoardFramePlan(
                isVisible: false,
                style: .off,
                cycleDurationSeconds: 0.0,
                borderWidth: 0.0,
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

        let resolvedWidth = Self.clampBorderWidth(clamped.borderWidth * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return NephriteBoardFramePlan(
                isVisible: true,
                style: .steady,
                cycleDurationSeconds: 0.0,
                borderWidth: clamped.borderWidth,
                opacity: clamped.opacity
            )
        }

        return NephriteBoardFramePlan(
            isVisible: true,
            style: clamped.style,
            cycleDurationSeconds: clamped.cycleDurationSeconds,
            borderWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct NephriteBoardFramePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: NephriteBoardFrameStyle
    public let cycleDurationSeconds: Double
    public let borderWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: NephriteBoardFrameStyle,
        cycleDurationSeconds: Double,
        borderWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.cycleDurationSeconds = cycleDurationSeconds == 0.0 ? 0.0 : cycleDurationSeconds
        self.borderWidth = borderWidth == 0.0 ? 0.0 : borderWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class NephriteBoardFramePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.nephriteBoardFramePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = NephriteBoardFramePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> NephriteBoardFrameSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(NephriteBoardFrameSettings.self, from: data) else {
            return NephriteBoardFrameSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: NephriteBoardFrameSettings) -> Result<Void, NephriteBoardFrameError> {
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
