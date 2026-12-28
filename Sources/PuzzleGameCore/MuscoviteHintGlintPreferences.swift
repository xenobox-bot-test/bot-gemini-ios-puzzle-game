import Foundation

public enum MuscoviteHintGlintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case pearl
    case glint
    case sweep
}

public enum MuscoviteHintGlintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct MuscoviteHintGlintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.72
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 3.2

    public static let defaultGlintWidth: Double = 0.28
    public static let minGlintWidth: Double = 0.05
    public static let maxGlintWidth: Double = 1.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 5
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 60

    public var isEnabled: Bool
    public var style: MuscoviteHintGlintStyle
    public var durationSeconds: Double
    public var glintWidth: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: MuscoviteHintGlintStyle = .pearl,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glintWidth: Double = Self.defaultGlintWidth,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glintWidth = Self.clampGlintWidth(glintWidth)
        self.opacity = Self.clampOpacity(opacity)
        self.minIdleSeconds = Self.clampMinIdleSeconds(minIdleSeconds)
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

    public static func clampGlintWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlintWidth }
            if value == -.infinity { return minGlintWidth }
            return defaultGlintWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlintWidth), maxGlintWidth)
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

    public static func clampMinIdleSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedIdleSeconds), maxAllowedIdleSeconds)
    }

    public func normalized() -> MuscoviteHintGlintSettings {
        MuscoviteHintGlintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glintWidth: glintWidth,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlint(
        idleSeconds: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> MuscoviteHintGlintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return MuscoviteHintGlintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glintWidth: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if widthScale.isFinite {
            let normalizedScale = widthScale == 0.0 ? 0.0 : widthScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if widthScale == .infinity {
            safeScale = 2.0
        } else if widthScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedWidth = Self.clampGlintWidth(clamped.glintWidth * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return MuscoviteHintGlintPlan(
                isVisible: true,
                style: .pearl,
                durationSeconds: 0.0,
                glintWidth: clamped.glintWidth,
                opacity: clamped.opacity
            )
        }

        return MuscoviteHintGlintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glintWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct MuscoviteHintGlintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: MuscoviteHintGlintStyle
    public let durationSeconds: Double
    public let glintWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: MuscoviteHintGlintStyle,
        durationSeconds: Double,
        glintWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glintWidth = glintWidth == 0.0 ? 0.0 : glintWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class MuscoviteHintGlintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.muscoviteHintGlintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = MuscoviteHintGlintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> MuscoviteHintGlintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(MuscoviteHintGlintSettings.self, from: data) else {
            return MuscoviteHintGlintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: MuscoviteHintGlintSettings) -> Result<Void, MuscoviteHintGlintError> {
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
