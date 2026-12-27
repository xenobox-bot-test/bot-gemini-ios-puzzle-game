import Foundation

public enum PietersiteScoreFlashStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case pulse
    case gleam
    case flare
}

public enum PietersiteScoreFlashError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct PietersiteScoreFlashSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.45
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 1.5

    public static let defaultSpreadPoints: Double = 16.0
    public static let minSpreadPoints: Double = 0.0
    public static let maxSpreadPoints: Double = 48.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.2
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreStep: Int = 50
    public static let minAllowedScoreStep: Int = 10
    public static let maxAllowedScoreStep: Int = 2500

    public var isEnabled: Bool
    public var style: PietersiteScoreFlashStyle
    public var durationSeconds: Double
    public var spreadPoints: Double
    public var opacity: Double
    public var minScoreStep: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: PietersiteScoreFlashStyle = .pulse,
        durationSeconds: Double = Self.defaultDurationSeconds,
        spreadPoints: Double = Self.defaultSpreadPoints,
        opacity: Double = Self.defaultOpacity,
        minScoreStep: Int = Self.defaultMinScoreStep,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.spreadPoints = Self.clampSpreadPoints(spreadPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minScoreStep = Self.clampMinScoreStep(minScoreStep)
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

    public static func clampMinScoreStep(_ value: Int) -> Int {
        min(max(value, minAllowedScoreStep), maxAllowedScoreStep)
    }

    public func normalized() -> PietersiteScoreFlashSettings {
        PietersiteScoreFlashSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            spreadPoints: spreadPoints,
            opacity: opacity,
            minScoreStep: minScoreStep,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFlash(
        scoreStep: Int,
        durationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> PietersiteScoreFlashPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreStep >= clamped.minScoreStep else {
            return PietersiteScoreFlashPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                spreadPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if durationScale.isFinite {
            let bounded = min(max(durationScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if durationScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedDuration = Self.clampDurationSeconds(clamped.durationSeconds * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return PietersiteScoreFlashPlan(
                isVisible: true,
                style: .pulse,
                durationSeconds: 0.0,
                spreadPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return PietersiteScoreFlashPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: resolvedDuration,
            spreadPoints: clamped.spreadPoints,
            opacity: clamped.opacity
        )
    }
}

public struct PietersiteScoreFlashPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: PietersiteScoreFlashStyle
    public let durationSeconds: Double
    public let spreadPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: PietersiteScoreFlashStyle,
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

public final class PietersiteScoreFlashPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.pietersiteScoreFlashPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = PietersiteScoreFlashPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> PietersiteScoreFlashSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(PietersiteScoreFlashSettings.self, from: data) else {
            return PietersiteScoreFlashSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: PietersiteScoreFlashSettings) -> Result<Void, PietersiteScoreFlashError> {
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
