import Foundation

public enum FayaliteSwapAuraStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case dusk
    case ember
    case shimmer
}

public enum FayaliteSwapAuraError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct FayaliteSwapAuraSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.34
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultSpreadPoints: Double = 16.0
    public static let minSpreadPoints: Double = 0.0
    public static let maxSpreadPoints: Double = 48.0

    public static let defaultOpacity: Double = 0.74
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinSwapCount: Int = 1
    public static let minAllowedSwapCount: Int = 1
    public static let maxAllowedSwapCount: Int = 10

    public var isEnabled: Bool
    public var style: FayaliteSwapAuraStyle
    public var durationSeconds: Double
    public var spreadPoints: Double
    public var opacity: Double
    public var minSwapCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: FayaliteSwapAuraStyle = .dusk,
        durationSeconds: Double = Self.defaultDurationSeconds,
        spreadPoints: Double = Self.defaultSpreadPoints,
        opacity: Double = Self.defaultOpacity,
        minSwapCount: Int = Self.defaultMinSwapCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.spreadPoints = Self.clampSpreadPoints(spreadPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minSwapCount = Self.clampMinSwapCount(minSwapCount)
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

    public static func clampSpreadPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSpreadPoints }
            if value == -.infinity { return minSpreadPoints }
            return defaultSpreadPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSpreadPoints), maxSpreadPoints)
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

    public static func clampMinSwapCount(_ value: Int) -> Int {
        min(max(value, minAllowedSwapCount), maxAllowedSwapCount)
    }

    public func normalized() -> FayaliteSwapAuraSettings {
        FayaliteSwapAuraSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            spreadPoints: spreadPoints,
            opacity: opacity,
            minSwapCount: minSwapCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedAura(
        swapCount: Int,
        spreadScale: Double,
        isReduceMotionEnabled: Bool
    ) -> FayaliteSwapAuraPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, swapCount >= clamped.minSwapCount else {
            return FayaliteSwapAuraPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                spreadPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if spreadScale.isFinite {
            let bounded = min(max(spreadScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if spreadScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedSpread = Self.clampSpreadPoints(clamped.spreadPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return FayaliteSwapAuraPlan(
                isVisible: true,
                style: .dusk,
                durationSeconds: 0.0,
                spreadPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return FayaliteSwapAuraPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            spreadPoints: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct FayaliteSwapAuraPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: FayaliteSwapAuraStyle
    public let durationSeconds: Double
    public let spreadPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: FayaliteSwapAuraStyle,
        durationSeconds: Double,
        spreadPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.spreadPoints = spreadPoints == 0.0 ? 0.0 : spreadPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class FayaliteSwapAuraPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.fayaliteSwapAuraPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = FayaliteSwapAuraPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> FayaliteSwapAuraSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(FayaliteSwapAuraSettings.self, from: data) else {
            return FayaliteSwapAuraSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: FayaliteSwapAuraSettings) -> Result<Void, FayaliteSwapAuraError> {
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
