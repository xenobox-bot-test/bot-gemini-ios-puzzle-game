import Foundation

public enum SchorlBoardVignetteStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case light
    case soft
    case focus
}

public enum SchorlBoardVignetteError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SchorlBoardVignetteSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.85
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 4.0

    public static let defaultVignetteSpread: Double = 0.35
    public static let minVignetteSpread: Double = 0.05
    public static let maxVignetteSpread: Double = 1.0

    public static let defaultOpacity: Double = 0.52
    public static let minOpacity: Double = 0.05
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIntensityLevel: Int = 2
    public static let minAllowedIntensityLevel: Int = 1
    public static let maxAllowedIntensityLevel: Int = 12

    public var isEnabled: Bool
    public var style: SchorlBoardVignetteStyle
    public var durationSeconds: Double
    public var vignetteSpread: Double
    public var opacity: Double
    public var minIntensityLevel: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SchorlBoardVignetteStyle = .light,
        durationSeconds: Double = Self.defaultDurationSeconds,
        vignetteSpread: Double = Self.defaultVignetteSpread,
        opacity: Double = Self.defaultOpacity,
        minIntensityLevel: Int = Self.defaultMinIntensityLevel,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.vignetteSpread = Self.clampVignetteSpread(vignetteSpread)
        self.opacity = Self.clampOpacity(opacity)
        self.minIntensityLevel = Self.clampMinIntensityLevel(minIntensityLevel)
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

    public static func clampVignetteSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxVignetteSpread }
            if value == -.infinity { return minVignetteSpread }
            return defaultVignetteSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minVignetteSpread), maxVignetteSpread)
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

    public static func clampMinIntensityLevel(_ value: Int) -> Int {
        min(max(value, minAllowedIntensityLevel), maxAllowedIntensityLevel)
    }

    public func normalized() -> SchorlBoardVignetteSettings {
        SchorlBoardVignetteSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            vignetteSpread: vignetteSpread,
            opacity: opacity,
            minIntensityLevel: minIntensityLevel,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedVignette(
        intensityLevel: Int,
        spreadScale: Double,
        isReduceMotionEnabled: Bool
    ) -> SchorlBoardVignettePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, intensityLevel >= clamped.minIntensityLevel else {
            return SchorlBoardVignettePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                vignetteSpread: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if spreadScale.isFinite {
            let normalizedScale = spreadScale == 0.0 ? 0.0 : spreadScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if spreadScale == .infinity {
            safeScale = 2.0
        } else if spreadScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedSpread = Self.clampVignetteSpread(clamped.vignetteSpread * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SchorlBoardVignettePlan(
                isVisible: true,
                style: .light,
                durationSeconds: 0.0,
                vignetteSpread: clamped.vignetteSpread,
                opacity: clamped.opacity
            )
        }

        return SchorlBoardVignettePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            vignetteSpread: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct SchorlBoardVignettePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SchorlBoardVignetteStyle
    public let durationSeconds: Double
    public let vignetteSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SchorlBoardVignetteStyle,
        durationSeconds: Double,
        vignetteSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.vignetteSpread = vignetteSpread == 0.0 ? 0.0 : vignetteSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class SchorlBoardVignettePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.schorlBoardVignettePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SchorlBoardVignettePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SchorlBoardVignetteSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SchorlBoardVignetteSettings.self, from: data) else {
            return SchorlBoardVignetteSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SchorlBoardVignetteSettings) -> Result<Void, SchorlBoardVignetteError> {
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
