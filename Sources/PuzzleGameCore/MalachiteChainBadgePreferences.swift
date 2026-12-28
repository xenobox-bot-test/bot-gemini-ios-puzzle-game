import Foundation

public enum MalachiteChainBadgeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case pill
    case diamond
    case emerald
}

public enum MalachiteChainBadgeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct MalachiteChainBadgeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.7
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 2.5

    public static let defaultScaleFactor: Double = 1.0
    public static let minScaleFactor: Double = 0.5
    public static let maxScaleFactor: Double = 2.0

    public static let defaultOpacity: Double = 0.88
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinChainLength: Int = 2
    public static let minAllowedChainLength: Int = 1
    public static let maxAllowedChainLength: Int = 15

    public var isEnabled: Bool
    public var style: MalachiteChainBadgeStyle
    public var durationSeconds: Double
    public var scaleFactor: Double
    public var opacity: Double
    public var minChainLength: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: MalachiteChainBadgeStyle = .pill,
        durationSeconds: Double = Self.defaultDurationSeconds,
        scaleFactor: Double = Self.defaultScaleFactor,
        opacity: Double = Self.defaultOpacity,
        minChainLength: Int = Self.defaultMinChainLength,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.scaleFactor = Self.clampScaleFactor(scaleFactor)
        self.opacity = Self.clampOpacity(opacity)
        self.minChainLength = Self.clampMinChainLength(minChainLength)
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

    public static func clampScaleFactor(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxScaleFactor }
            if value == -.infinity { return minScaleFactor }
            return defaultScaleFactor
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minScaleFactor), maxScaleFactor)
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

    public static func clampMinChainLength(_ value: Int) -> Int {
        min(max(value, minAllowedChainLength), maxAllowedChainLength)
    }

    public func normalized() -> MalachiteChainBadgeSettings {
        MalachiteChainBadgeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            scaleFactor: scaleFactor,
            opacity: opacity,
            minChainLength: minChainLength,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBadge(
        chainLength: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> MalachiteChainBadgePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, chainLength >= clamped.minChainLength else {
            return MalachiteChainBadgePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                scaleFactor: 0.0,
                opacity: 0.0
            )
        }

        let safeMultiplier: Double
        if scaleMultiplier.isFinite {
            let bounded = min(max(scaleMultiplier, 0.5), 2.0)
            safeMultiplier = bounded == 0.0 ? 0.5 : bounded
        } else if scaleMultiplier == .infinity {
            safeMultiplier = 2.0
        } else {
            safeMultiplier = 1.0
        }

        let resolvedScale = Self.clampScaleFactor(clamped.scaleFactor * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return MalachiteChainBadgePlan(
                isVisible: true,
                style: .pill,
                durationSeconds: 0.0,
                scaleFactor: 1.0,
                opacity: clamped.opacity
            )
        }

        return MalachiteChainBadgePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            scaleFactor: resolvedScale,
            opacity: clamped.opacity
        )
    }
}

public struct MalachiteChainBadgePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: MalachiteChainBadgeStyle
    public let durationSeconds: Double
    public let scaleFactor: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: MalachiteChainBadgeStyle,
        durationSeconds: Double,
        scaleFactor: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.scaleFactor = scaleFactor == 0.0 ? 0.0 : scaleFactor
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class MalachiteChainBadgePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.malachiteChainBadgePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = MalachiteChainBadgePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> MalachiteChainBadgeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(MalachiteChainBadgeSettings.self, from: data) else {
            return MalachiteChainBadgeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: MalachiteChainBadgeSettings) -> Result<Void, MalachiteChainBadgeError> {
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
