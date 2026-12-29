import Foundation

public enum CacoxeniteTileVeilStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case veil
    case amber
}

public enum CacoxeniteTileVeilError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CacoxeniteTileVeilSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.54
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultVeilDepth: Double = 4.4
    public static let minVeilDepth: Double = 0.5
    public static let maxVeilDepth: Double = 18.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: CacoxeniteTileVeilStyle
    public var durationSeconds: Double
    public var veilDepth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CacoxeniteTileVeilStyle = .subtle,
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

    public func normalized() -> CacoxeniteTileVeilSettings {
        CacoxeniteTileVeilSettings(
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
    ) -> CacoxeniteTileVeilPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CacoxeniteTileVeilPlan(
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

        let resolvedDimension = Self.clampVeilDepth(clamped.veilDepth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CacoxeniteTileVeilPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                veilDepth: clamped.veilDepth,
                opacity: clamped.opacity
            )
        }

        return CacoxeniteTileVeilPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            veilDepth: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct CacoxeniteTileVeilPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CacoxeniteTileVeilStyle
    public let durationSeconds: Double
    public let veilDepth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CacoxeniteTileVeilStyle,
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

public final class CacoxeniteTileVeilPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.cacoxeniteTileVeilPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CacoxeniteTileVeilPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CacoxeniteTileVeilSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CacoxeniteTileVeilSettings.self, from: data) else {
            return CacoxeniteTileVeilSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CacoxeniteTileVeilSettings) -> Result<Void, CacoxeniteTileVeilError> {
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
