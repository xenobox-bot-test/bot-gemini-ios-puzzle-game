import Foundation

public enum StauroliteChainCrossStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case cross
    case flare
}

public enum StauroliteChainCrossError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct StauroliteChainCrossSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.55
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.5

    public static let defaultArmLength: Double = 28.0
    public static let minArmLength: Double = 6.0
    public static let maxArmLength: Double = 80.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinChainDepth: Int = 2
    public static let minAllowedChainDepth: Int = 1
    public static let maxAllowedChainDepth: Int = 16

    public var isEnabled: Bool
    public var style: StauroliteChainCrossStyle
    public var durationSeconds: Double
    public var armLength: Double
    public var opacity: Double
    public var minChainDepth: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: StauroliteChainCrossStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        armLength: Double = Self.defaultArmLength,
        opacity: Double = Self.defaultOpacity,
        minChainDepth: Int = Self.defaultMinChainDepth,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.armLength = Self.clampArmLength(armLength)
        self.opacity = Self.clampOpacity(opacity)
        self.minChainDepth = Self.clampMinChainDepth(minChainDepth)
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

    public static func clampArmLength(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxArmLength }
            if value == -.infinity { return minArmLength }
            return defaultArmLength
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minArmLength), maxArmLength)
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

    public static func clampMinChainDepth(_ value: Int) -> Int {
        min(max(value, minAllowedChainDepth), maxAllowedChainDepth)
    }

    public func normalized() -> StauroliteChainCrossSettings {
        StauroliteChainCrossSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            armLength: armLength,
            opacity: opacity,
            minChainDepth: minChainDepth,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedCross(
        chainDepth: Int,
        lengthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> StauroliteChainCrossPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, chainDepth >= clamped.minChainDepth else {
            return StauroliteChainCrossPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                armLength: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if lengthScale.isFinite {
            let normalizedScale = lengthScale == 0.0 ? 0.0 : lengthScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if lengthScale == .infinity {
            safeScale = 2.0
        } else if lengthScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedLength = Self.clampArmLength(clamped.armLength * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return StauroliteChainCrossPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                armLength: clamped.armLength,
                opacity: clamped.opacity
            )
        }

        return StauroliteChainCrossPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            armLength: resolvedLength,
            opacity: clamped.opacity
        )
    }
}

public struct StauroliteChainCrossPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: StauroliteChainCrossStyle
    public let durationSeconds: Double
    public let armLength: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: StauroliteChainCrossStyle,
        durationSeconds: Double,
        armLength: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.armLength = armLength == 0.0 ? 0.0 : armLength
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class StauroliteChainCrossPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.stauroliteChainCrossPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = StauroliteChainCrossPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> StauroliteChainCrossSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(StauroliteChainCrossSettings.self, from: data) else {
            return StauroliteChainCrossSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: StauroliteChainCrossSettings) -> Result<Void, StauroliteChainCrossError> {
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
