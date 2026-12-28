import Foundation

public enum QandiliteTileGlazeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case satin
    case ceramic
    case mirror
}

public enum QandiliteTileGlazeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct QandiliteTileGlazeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.54
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultGlazeSheen: Double = 0.45
    public static let minGlazeSheen: Double = 0.05
    public static let maxGlazeSheen: Double = 1.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.08
    public static let maxOpacity: Double = 1.0

    public static let defaultMinLevelNumber: Int = 2
    public static let minAllowedLevelNumber: Int = 1
    public static let maxAllowedLevelNumber: Int = 200

    public var isEnabled: Bool
    public var style: QandiliteTileGlazeStyle
    public var durationSeconds: Double
    public var glazeSheen: Double
    public var opacity: Double
    public var minLevelNumber: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: QandiliteTileGlazeStyle = .satin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glazeSheen: Double = Self.defaultGlazeSheen,
        opacity: Double = Self.defaultOpacity,
        minLevelNumber: Int = Self.defaultMinLevelNumber,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glazeSheen = Self.clampGlazeSheen(glazeSheen)
        self.opacity = Self.clampOpacity(opacity)
        self.minLevelNumber = Self.clampMinLevelNumber(minLevelNumber)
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

    public static func clampGlazeSheen(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlazeSheen }
            if value == -.infinity { return minGlazeSheen }
            return defaultGlazeSheen
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlazeSheen), maxGlazeSheen)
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

    public static func clampMinLevelNumber(_ value: Int) -> Int {
        min(max(value, minAllowedLevelNumber), maxAllowedLevelNumber)
    }

    public func normalized() -> QandiliteTileGlazeSettings {
        QandiliteTileGlazeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glazeSheen: glazeSheen,
            opacity: opacity,
            minLevelNumber: minLevelNumber,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlaze(
        levelNumber: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> QandiliteTileGlazePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, levelNumber >= clamped.minLevelNumber else {
            return QandiliteTileGlazePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glazeSheen: 0.0,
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

        let resolvedSheen = Self.clampGlazeSheen(clamped.glazeSheen * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return QandiliteTileGlazePlan(
                isVisible: true,
                style: .satin,
                durationSeconds: 0.0,
                glazeSheen: clamped.glazeSheen,
                opacity: clamped.opacity
            )
        }

        return QandiliteTileGlazePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glazeSheen: resolvedSheen,
            opacity: clamped.opacity
        )
    }
}

public struct QandiliteTileGlazePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: QandiliteTileGlazeStyle
    public let durationSeconds: Double
    public let glazeSheen: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: QandiliteTileGlazeStyle,
        durationSeconds: Double,
        glazeSheen: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glazeSheen = glazeSheen == 0.0 ? 0.0 : glazeSheen
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class QandiliteTileGlazePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.qandiliteTileGlazePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = QandiliteTileGlazePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> QandiliteTileGlazeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(QandiliteTileGlazeSettings.self, from: data) else {
            return QandiliteTileGlazeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: QandiliteTileGlazeSettings) -> Result<Void, QandiliteTileGlazeError> {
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
