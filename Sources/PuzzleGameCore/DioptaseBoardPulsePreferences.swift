import Foundation

public enum DioptaseBoardPulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case breath
    case ripple
    case bloom
}

public enum DioptaseBoardPulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct DioptaseBoardPulseSettings: Codable, Sendable, Equatable {
    public static let defaultCycleSeconds: Double = 1.8
    public static let minCycleSeconds: Double = 0.5
    public static let maxCycleSeconds: Double = 5.0

    public static let defaultScaleDelta: Double = 0.03
    public static let minScaleDelta: Double = 0.0
    public static let maxScaleDelta: Double = 0.12

    public static let defaultOpacity: Double = 0.65
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinStreakLevel: Int = 2
    public static let minAllowedStreakLevel: Int = 1
    public static let maxAllowedStreakLevel: Int = 10

    public var isEnabled: Bool
    public var style: DioptaseBoardPulseStyle
    public var cycleSeconds: Double
    public var scaleDelta: Double
    public var opacity: Double
    public var minStreakLevel: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: DioptaseBoardPulseStyle = .breath,
        cycleSeconds: Double = Self.defaultCycleSeconds,
        scaleDelta: Double = Self.defaultScaleDelta,
        opacity: Double = Self.defaultOpacity,
        minStreakLevel: Int = Self.defaultMinStreakLevel,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.cycleSeconds = Self.clampCycleSeconds(cycleSeconds)
        self.scaleDelta = Self.clampScaleDelta(scaleDelta)
        self.opacity = Self.clampOpacity(opacity)
        self.minStreakLevel = Self.clampMinStreakLevel(minStreakLevel)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampCycleSeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxCycleSeconds }
            if value == -.infinity { return minCycleSeconds }
            return defaultCycleSeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minCycleSeconds), maxCycleSeconds)
    }

    public static func clampScaleDelta(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxScaleDelta }
            if value == -.infinity { return minScaleDelta }
            return defaultScaleDelta
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minScaleDelta), maxScaleDelta)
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

    public static func clampMinStreakLevel(_ value: Int) -> Int {
        min(max(value, minAllowedStreakLevel), maxAllowedStreakLevel)
    }

    public func normalized() -> DioptaseBoardPulseSettings {
        DioptaseBoardPulseSettings(
            isEnabled: isEnabled,
            style: style,
            cycleSeconds: cycleSeconds,
            scaleDelta: scaleDelta,
            opacity: opacity,
            minStreakLevel: minStreakLevel,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        streakLevel: Int,
        speedScale: Double,
        isReduceMotionEnabled: Bool
    ) -> DioptaseBoardPulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, streakLevel >= clamped.minStreakLevel else {
            return DioptaseBoardPulsePlan(
                isVisible: false,
                style: .off,
                cycleSeconds: 0.0,
                scaleDelta: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if speedScale.isFinite {
            let bounded = min(max(speedScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if speedScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedCycle = Self.clampCycleSeconds(clamped.cycleSeconds * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return DioptaseBoardPulsePlan(
                isVisible: true,
                style: .breath,
                cycleSeconds: 0.0,
                scaleDelta: 0.0,
                opacity: clamped.opacity
            )
        }

        return DioptaseBoardPulsePlan(
            isVisible: true,
            style: clamped.style,
            cycleSeconds: resolvedCycle,
            scaleDelta: clamped.scaleDelta,
            opacity: clamped.opacity
        )
    }
}

public struct DioptaseBoardPulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: DioptaseBoardPulseStyle
    public let cycleSeconds: Double
    public let scaleDelta: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: DioptaseBoardPulseStyle,
        cycleSeconds: Double,
        scaleDelta: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.cycleSeconds = cycleSeconds == 0.0 ? 0.0 : cycleSeconds
        self.scaleDelta = scaleDelta == 0.0 ? 0.0 : scaleDelta
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class DioptaseBoardPulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.dioptaseBoardPulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = DioptaseBoardPulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> DioptaseBoardPulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(DioptaseBoardPulseSettings.self, from: data) else {
            return DioptaseBoardPulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: DioptaseBoardPulseSettings) -> Result<Void, DioptaseBoardPulseError> {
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
