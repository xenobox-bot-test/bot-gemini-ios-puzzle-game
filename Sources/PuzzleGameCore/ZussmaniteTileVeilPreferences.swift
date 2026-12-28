import Foundation

public enum ZussmaniteTileVeilStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case sheer
    case veil
    case dense
}

public enum ZussmaniteTileVeilError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZussmaniteTileVeilSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultVeilDepth: Double = 5.5
    public static let minVeilDepth: Double = 0.8
    public static let maxVeilDepth: Double = 22.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: ZussmaniteTileVeilStyle
    public var durationSeconds: Double
    public var veilDepth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ZussmaniteTileVeilStyle = .sheer,
        durationSeconds: Double = Self.defaultDurationSeconds,
        veilDepth: Double = Self.defaultVeilDepth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.veilDepth = Self.clampVeilDepth(veilDepth)
        self.opacity = Self.clampOpacity(opacity)
        self.minComboCount = Self.clampMinComboCount(minComboCount)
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

    public static func clampVeilDepth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxVeilDepth }
            if value == -.infinity { return minVeilDepth }
            return defaultVeilDepth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minVeilDepth), maxVeilDepth)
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

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> ZussmaniteTileVeilSettings {
        ZussmaniteTileVeilSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            veilDepth: veilDepth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedVeil(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ZussmaniteTileVeilPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ZussmaniteTileVeilPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                veilDepth: 0.0,
                opacity: 0.0
            )
        }

        let safeMultiplier: Double
        if scaleMultiplier.isFinite {
            let normalizedMultiplier = scaleMultiplier == 0.0 ? 0.0 : scaleMultiplier
            safeMultiplier = min(max(normalizedMultiplier, 0.5), 2.0)
        } else if scaleMultiplier == .infinity {
            safeMultiplier = 2.0
        } else if scaleMultiplier == -.infinity {
            safeMultiplier = 0.5
        } else {
            safeMultiplier = 1.0
        }

        let resolvedDepth = Self.clampVeilDepth(clamped.veilDepth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ZussmaniteTileVeilPlan(
                isVisible: true,
                style: .sheer,
                durationSeconds: 0.0,
                veilDepth: clamped.veilDepth,
                opacity: clamped.opacity
            )
        }

        return ZussmaniteTileVeilPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            veilDepth: resolvedDepth,
            opacity: clamped.opacity
        )
    }
}

public struct ZussmaniteTileVeilPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZussmaniteTileVeilStyle
    public let durationSeconds: Double
    public let veilDepth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZussmaniteTileVeilStyle,
        durationSeconds: Double,
        veilDepth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.veilDepth = veilDepth == 0.0 ? 0.0 : veilDepth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ZussmaniteTileVeilPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zussmaniteTileVeilPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZussmaniteTileVeilPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZussmaniteTileVeilSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZussmaniteTileVeilSettings.self, from: data) else {
            return ZussmaniteTileVeilSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZussmaniteTileVeilSettings) -> Result<Void, ZussmaniteTileVeilError> {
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
