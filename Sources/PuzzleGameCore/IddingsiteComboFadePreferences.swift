import Foundation

public enum IddingsiteComboFadeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case rust
    case taper
    case drift
}

public enum IddingsiteComboFadeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct IddingsiteComboFadeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultDecayRate: Double = 0.45
    public static let minDecayRate: Double = 0.0
    public static let maxDecayRate: Double = 1.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboLength: Int = 2
    public static let minAllowedComboLength: Int = 1
    public static let maxAllowedComboLength: Int = 20

    public var isEnabled: Bool
    public var style: IddingsiteComboFadeStyle
    public var durationSeconds: Double
    public var decayRate: Double
    public var opacity: Double
    public var minComboLength: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: IddingsiteComboFadeStyle = .rust,
        durationSeconds: Double = Self.defaultDurationSeconds,
        decayRate: Double = Self.defaultDecayRate,
        opacity: Double = Self.defaultOpacity,
        minComboLength: Int = Self.defaultMinComboLength,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.decayRate = Self.clampDecayRate(decayRate)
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

    public static func clampDecayRate(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDecayRate }
            if value == -.infinity { return minDecayRate }
            return defaultDecayRate
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDecayRate), maxDecayRate)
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

    public func normalized() -> IddingsiteComboFadeSettings {
        IddingsiteComboFadeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            decayRate: decayRate,
            opacity: opacity,
            minComboLength: minComboLength,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFade(
        comboLength: Int,
        decayScale: Double,
        isReduceMotionEnabled: Bool
    ) -> IddingsiteComboFadePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboLength >= clamped.minComboLength else {
            return IddingsiteComboFadePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                decayRate: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if decayScale.isFinite {
            let bounded = min(max(decayScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if decayScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedDecay = Self.clampDecayRate(clamped.decayRate * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return IddingsiteComboFadePlan(
                isVisible: true,
                style: .rust,
                durationSeconds: 0.0,
                decayRate: 0.0,
                opacity: clamped.opacity
            )
        }

        return IddingsiteComboFadePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            decayRate: resolvedDecay,
            opacity: clamped.opacity
        )
    }
}

public struct IddingsiteComboFadePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: IddingsiteComboFadeStyle
    public let durationSeconds: Double
    public let decayRate: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: IddingsiteComboFadeStyle,
        durationSeconds: Double,
        decayRate: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.decayRate = decayRate == 0.0 ? 0.0 : decayRate
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class IddingsiteComboFadePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.iddingsiteComboFadePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = IddingsiteComboFadePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> IddingsiteComboFadeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(IddingsiteComboFadeSettings.self, from: data) else {
            return IddingsiteComboFadeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: IddingsiteComboFadeSettings) -> Result<Void, IddingsiteComboFadeError> {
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
