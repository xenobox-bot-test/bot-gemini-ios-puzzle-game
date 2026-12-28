import Foundation

public enum VaesiteComboAuraStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case pulse
    case radiant
}

public enum VaesiteComboAuraError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct VaesiteComboAuraSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.64
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.5

    public static let defaultAuraWidth: Double = 5.0
    public static let minAuraWidth: Double = 0.8
    public static let maxAuraWidth: Double = 20.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 18

    public var isEnabled: Bool
    public var style: VaesiteComboAuraStyle
    public var durationSeconds: Double
    public var auraWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: VaesiteComboAuraStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        auraWidth: Double = Self.defaultAuraWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.auraWidth = Self.clampAuraWidth(auraWidth)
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

    public static func clampAuraWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAuraWidth }
            if value == -.infinity { return minAuraWidth }
            return defaultAuraWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minAuraWidth), maxAuraWidth)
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

    public func normalized() -> VaesiteComboAuraSettings {
        VaesiteComboAuraSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            auraWidth: auraWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedAura(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> VaesiteComboAuraPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return VaesiteComboAuraPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                auraWidth: 0.0,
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

        let resolvedWidth = Self.clampAuraWidth(clamped.auraWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return VaesiteComboAuraPlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                auraWidth: clamped.auraWidth,
                opacity: clamped.opacity
            )
        }

        return VaesiteComboAuraPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            auraWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct VaesiteComboAuraPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: VaesiteComboAuraStyle
    public let durationSeconds: Double
    public let auraWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: VaesiteComboAuraStyle,
        durationSeconds: Double,
        auraWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.auraWidth = auraWidth == 0.0 ? 0.0 : auraWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class VaesiteComboAuraPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.vaesiteComboAuraPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = VaesiteComboAuraPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> VaesiteComboAuraSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(VaesiteComboAuraSettings.self, from: data) else {
            return VaesiteComboAuraSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: VaesiteComboAuraSettings) -> Result<Void, VaesiteComboAuraError> {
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
