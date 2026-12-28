import Foundation

public enum BorniteComboBurstStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case flare
    case burst
}

public enum BorniteComboBurstError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BorniteComboBurstSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.46
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultBurstRadius: Double = 20.0
    public static let minBurstRadius: Double = 4.0
    public static let maxBurstRadius: Double = 60.0

    public static let defaultOpacity: Double = 0.86
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboLength: Int = 3
    public static let minAllowedComboLength: Int = 1
    public static let maxAllowedComboLength: Int = 25

    public var isEnabled: Bool
    public var style: BorniteComboBurstStyle
    public var durationSeconds: Double
    public var burstRadius: Double
    public var opacity: Double
    public var minComboLength: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BorniteComboBurstStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        burstRadius: Double = Self.defaultBurstRadius,
        opacity: Double = Self.defaultOpacity,
        minComboLength: Int = Self.defaultMinComboLength,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.burstRadius = Self.clampBurstRadius(burstRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minComboLength = Self.clampMinComboLength(minComboLength)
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

    public static func clampBurstRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBurstRadius }
            if value == -.infinity { return minBurstRadius }
            return defaultBurstRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBurstRadius), maxBurstRadius)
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

    public static func clampMinComboLength(_ value: Int) -> Int {
        min(max(value, minAllowedComboLength), maxAllowedComboLength)
    }

    public func normalized() -> BorniteComboBurstSettings {
        BorniteComboBurstSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            burstRadius: burstRadius,
            opacity: opacity,
            minComboLength: minComboLength,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBurst(
        comboLength: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> BorniteComboBurstPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboLength >= clamped.minComboLength else {
            return BorniteComboBurstPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                burstRadius: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if radiusScale.isFinite {
            let normalizedScale = radiusScale == 0.0 ? 0.0 : radiusScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if radiusScale == .infinity {
            safeScale = 2.0
        } else if radiusScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampBurstRadius(clamped.burstRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return BorniteComboBurstPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                burstRadius: clamped.burstRadius,
                opacity: clamped.opacity
            )
        }

        return BorniteComboBurstPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            burstRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct BorniteComboBurstPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BorniteComboBurstStyle
    public let durationSeconds: Double
    public let burstRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BorniteComboBurstStyle,
        durationSeconds: Double,
        burstRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.burstRadius = burstRadius == 0.0 ? 0.0 : burstRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class BorniteComboBurstPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.borniteComboBurstPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BorniteComboBurstPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BorniteComboBurstSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BorniteComboBurstSettings.self, from: data) else {
            return BorniteComboBurstSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BorniteComboBurstSettings) -> Result<Void, BorniteComboBurstError> {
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
