import Foundation

public enum UvaroviteBoardGlazeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case moss
    case crystal
    case gloss
}

public enum UvaroviteBoardGlazeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct UvaroviteBoardGlazeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.54
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultSheenStrength: Double = 0.45
    public static let minSheenStrength: Double = 0.0
    public static let maxSheenStrength: Double = 1.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinBoardLevel: Int = 1
    public static let minAllowedBoardLevel: Int = 1
    public static let maxAllowedBoardLevel: Int = 50

    public var isEnabled: Bool
    public var style: UvaroviteBoardGlazeStyle
    public var durationSeconds: Double
    public var sheenStrength: Double
    public var opacity: Double
    public var minBoardLevel: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: UvaroviteBoardGlazeStyle = .moss,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sheenStrength: Double = Self.defaultSheenStrength,
        opacity: Double = Self.defaultOpacity,
        minBoardLevel: Int = Self.defaultMinBoardLevel,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sheenStrength = Self.clampSheenStrength(sheenStrength)
        self.opacity = Self.clampOpacity(opacity)
        self.minBoardLevel = Self.clampMinBoardLevel(minBoardLevel)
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

    public static func clampSheenStrength(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSheenStrength }
            if value == -.infinity { return minSheenStrength }
            return defaultSheenStrength
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSheenStrength), maxSheenStrength)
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

    public static func clampMinBoardLevel(_ value: Int) -> Int {
        min(max(value, minAllowedBoardLevel), maxAllowedBoardLevel)
    }

    public func normalized() -> UvaroviteBoardGlazeSettings {
        UvaroviteBoardGlazeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sheenStrength: sheenStrength,
            opacity: opacity,
            minBoardLevel: minBoardLevel,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlaze(
        boardLevel: Int,
        sheenScale: Double,
        isReduceMotionEnabled: Bool
    ) -> UvaroviteBoardGlazePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, boardLevel >= clamped.minBoardLevel else {
            return UvaroviteBoardGlazePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sheenStrength: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if sheenScale.isFinite {
            let bounded = min(max(sheenScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if sheenScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedSheen = Self.clampSheenStrength(clamped.sheenStrength * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return UvaroviteBoardGlazePlan(
                isVisible: true,
                style: .moss,
                durationSeconds: 0.0,
                sheenStrength: 0.0,
                opacity: clamped.opacity
            )
        }

        return UvaroviteBoardGlazePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sheenStrength: resolvedSheen,
            opacity: clamped.opacity
        )
    }
}

public struct UvaroviteBoardGlazePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: UvaroviteBoardGlazeStyle
    public let durationSeconds: Double
    public let sheenStrength: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: UvaroviteBoardGlazeStyle,
        durationSeconds: Double,
        sheenStrength: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sheenStrength = sheenStrength == 0.0 ? 0.0 : sheenStrength
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class UvaroviteBoardGlazePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.uvaroviteBoardGlazePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UvaroviteBoardGlazePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> UvaroviteBoardGlazeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(UvaroviteBoardGlazeSettings.self, from: data) else {
            return UvaroviteBoardGlazeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: UvaroviteBoardGlazeSettings) -> Result<Void, UvaroviteBoardGlazeError> {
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
