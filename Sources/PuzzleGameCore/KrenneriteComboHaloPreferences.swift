import Foundation

public enum KrenneriteComboHaloStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case glow
    case ring
}

public enum KrenneriteComboHaloError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct KrenneriteComboHaloSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.74
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 3.2

    public static let defaultHaloRadius: Double = 3.1
    public static let minHaloRadius: Double = 0.6
    public static let maxHaloRadius: Double = 12.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 28

    public var isEnabled: Bool
    public var style: KrenneriteComboHaloStyle
    public var durationSeconds: Double
    public var haloRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: KrenneriteComboHaloStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        haloRadius: Double = Self.defaultHaloRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.haloRadius = Self.clampHaloRadius(haloRadius)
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

    public static func clampHaloRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxHaloRadius }
            if value == -.infinity { return minHaloRadius }
            return defaultHaloRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minHaloRadius), maxHaloRadius)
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

    public func normalized() -> KrenneriteComboHaloSettings {
        KrenneriteComboHaloSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            haloRadius: haloRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedHalo(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> KrenneriteComboHaloPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return KrenneriteComboHaloPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                haloRadius: 0.0,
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

        let resolvedWidth = Self.clampHaloRadius(clamped.haloRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return KrenneriteComboHaloPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                haloRadius: clamped.haloRadius,
                opacity: clamped.opacity
            )
        }

        return KrenneriteComboHaloPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            haloRadius: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct KrenneriteComboHaloPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: KrenneriteComboHaloStyle
    public let durationSeconds: Double
    public let haloRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: KrenneriteComboHaloStyle,
        durationSeconds: Double,
        haloRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.haloRadius = haloRadius == 0.0 ? 0.0 : haloRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class KrenneriteComboHaloPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.krenneriteComboHaloPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = KrenneriteComboHaloPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> KrenneriteComboHaloSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(KrenneriteComboHaloSettings.self, from: data) else {
            return KrenneriteComboHaloSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: KrenneriteComboHaloSettings) -> Result<Void, KrenneriteComboHaloError> {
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
