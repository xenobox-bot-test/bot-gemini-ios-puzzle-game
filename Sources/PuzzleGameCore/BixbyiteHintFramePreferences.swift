import Foundation

public enum BixbyiteHintFrameStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case bold
    case glow
}

public enum BixbyiteHintFrameError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BixbyiteHintFrameSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.78
    public static let minDurationSeconds: Double = 0.16
    public static let maxDurationSeconds: Double = 3.5

    public static let defaultFrameThickness: Double = 3.0
    public static let minFrameThickness: Double = 0.5
    public static let maxFrameThickness: Double = 12.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 6
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 60

    public var isEnabled: Bool
    public var style: BixbyiteHintFrameStyle
    public var durationSeconds: Double
    public var frameThickness: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BixbyiteHintFrameStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        frameThickness: Double = Self.defaultFrameThickness,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.frameThickness = Self.clampFrameThickness(frameThickness)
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

    public static func clampFrameThickness(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFrameThickness }
            if value == -.infinity { return minFrameThickness }
            return defaultFrameThickness
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFrameThickness), maxFrameThickness)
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

    public func normalized() -> BixbyiteHintFrameSettings {
        BixbyiteHintFrameSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            frameThickness: frameThickness,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFrame(
        idleSeconds: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> BixbyiteHintFramePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return BixbyiteHintFramePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                frameThickness: 0.0,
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

        let resolvedThickness = Self.clampFrameThickness(clamped.frameThickness * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return BixbyiteHintFramePlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                frameThickness: clamped.frameThickness,
                opacity: clamped.opacity
            )
        }

        return BixbyiteHintFramePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            frameThickness: resolvedThickness,
            opacity: clamped.opacity
        )
    }
}

public struct BixbyiteHintFramePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BixbyiteHintFrameStyle
    public let durationSeconds: Double
    public let frameThickness: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BixbyiteHintFrameStyle,
        durationSeconds: Double,
        frameThickness: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.frameThickness = frameThickness == 0.0 ? 0.0 : frameThickness
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class BixbyiteHintFramePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.bixbyiteHintFramePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BixbyiteHintFramePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BixbyiteHintFrameSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BixbyiteHintFrameSettings.self, from: data) else {
            return BixbyiteHintFrameSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BixbyiteHintFrameSettings) -> Result<Void, BixbyiteHintFrameError> {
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
