import Foundation

public enum WillemiteMatchFlashStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case flash
    case bloom
}

public enum WillemiteMatchFlashError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct WillemiteMatchFlashSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.28
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.5

    public static let defaultFlashIntensity: Double = 0.6
    public static let minFlashIntensity: Double = 0.1
    public static let maxFlashIntensity: Double = 1.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchSize: Int = 3
    public static let minAllowedMatchSize: Int = 2
    public static let maxAllowedMatchSize: Int = 15

    public var isEnabled: Bool
    public var style: WillemiteMatchFlashStyle
    public var durationSeconds: Double
    public var flashIntensity: Double
    public var opacity: Double
    public var minMatchSize: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: WillemiteMatchFlashStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        flashIntensity: Double = Self.defaultFlashIntensity,
        opacity: Double = Self.defaultOpacity,
        minMatchSize: Int = Self.defaultMinMatchSize,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.flashIntensity = Self.clampFlashIntensity(flashIntensity)
        self.opacity = Self.clampOpacity(opacity)
        self.minMatchSize = Self.clampMinMatchSize(minMatchSize)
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

    public static func clampFlashIntensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFlashIntensity }
            if value == -.infinity { return minFlashIntensity }
            return defaultFlashIntensity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFlashIntensity), maxFlashIntensity)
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

    public static func clampMinMatchSize(_ value: Int) -> Int {
        min(max(value, minAllowedMatchSize), maxAllowedMatchSize)
    }

    public func normalized() -> WillemiteMatchFlashSettings {
        WillemiteMatchFlashSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            flashIntensity: flashIntensity,
            opacity: opacity,
            minMatchSize: minMatchSize,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFlash(
        matchSize: Int,
        intensityScale: Double,
        isReduceMotionEnabled: Bool
    ) -> WillemiteMatchFlashPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchSize >= clamped.minMatchSize else {
            return WillemiteMatchFlashPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                flashIntensity: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if intensityScale.isFinite {
            let normalizedScale = intensityScale == 0.0 ? 0.0 : intensityScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if intensityScale == .infinity {
            safeScale = 2.0
        } else if intensityScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedIntensity = Self.clampFlashIntensity(clamped.flashIntensity * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return WillemiteMatchFlashPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                flashIntensity: min(clamped.flashIntensity, 0.5),
                opacity: clamped.opacity
            )
        }

        return WillemiteMatchFlashPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            flashIntensity: resolvedIntensity,
            opacity: clamped.opacity
        )
    }
}

public struct WillemiteMatchFlashPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: WillemiteMatchFlashStyle
    public let durationSeconds: Double
    public let flashIntensity: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: WillemiteMatchFlashStyle,
        durationSeconds: Double,
        flashIntensity: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.flashIntensity = flashIntensity == 0.0 ? 0.0 : flashIntensity
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class WillemiteMatchFlashPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.willemiteMatchFlashPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = WillemiteMatchFlashPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> WillemiteMatchFlashSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(WillemiteMatchFlashSettings.self, from: data) else {
            return WillemiteMatchFlashSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: WillemiteMatchFlashSettings) -> Result<Void, WillemiteMatchFlashError> {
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
