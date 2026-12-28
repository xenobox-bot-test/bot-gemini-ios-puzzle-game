import Foundation

public enum BoraxTileFloatStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case hover
    case bob
    case lift
}

public enum BoraxTileFloatError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BoraxTileFloatSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultOffsetPoints: Double = 6.0
    public static let minOffsetPoints: Double = 1.0
    public static let maxOffsetPoints: Double = 24.0

    public static let defaultOpacity: Double = 0.9
    public static let minOpacity: Double = 0.2
    public static let maxOpacity: Double = 1.0

    public static let defaultMinTileValue: Int = 4
    public static let minAllowedTileValue: Int = 2
    public static let maxAllowedTileValue: Int = 2048

    public var isEnabled: Bool
    public var style: BoraxTileFloatStyle
    public var durationSeconds: Double
    public var offsetPoints: Double
    public var opacity: Double
    public var minTileValue: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BoraxTileFloatStyle = .hover,
        durationSeconds: Double = Self.defaultDurationSeconds,
        offsetPoints: Double = Self.defaultOffsetPoints,
        opacity: Double = Self.defaultOpacity,
        minTileValue: Int = Self.defaultMinTileValue,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.offsetPoints = Self.clampOffsetPoints(offsetPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minTileValue = Self.clampMinTileValue(minTileValue)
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

    public static func clampOffsetPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxOffsetPoints }
            if value == -.infinity { return minOffsetPoints }
            return defaultOffsetPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minOffsetPoints), maxOffsetPoints)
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

    public static func clampMinTileValue(_ value: Int) -> Int {
        min(max(value, minAllowedTileValue), maxAllowedTileValue)
    }

    public func normalized() -> BoraxTileFloatSettings {
        BoraxTileFloatSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            offsetPoints: offsetPoints,
            opacity: opacity,
            minTileValue: minTileValue,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFloat(
        tileValue: Int,
        offsetScale: Double,
        isReduceMotionEnabled: Bool
    ) -> BoraxTileFloatPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tileValue >= clamped.minTileValue else {
            return BoraxTileFloatPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                offsetPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if offsetScale.isFinite {
            let bounded = min(max(offsetScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if offsetScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedOffset = Self.clampOffsetPoints(clamped.offsetPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return BoraxTileFloatPlan(
                isVisible: true,
                style: .hover,
                durationSeconds: 0.0,
                offsetPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return BoraxTileFloatPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            offsetPoints: resolvedOffset,
            opacity: clamped.opacity
        )
    }
}

public struct BoraxTileFloatPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BoraxTileFloatStyle
    public let durationSeconds: Double
    public let offsetPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BoraxTileFloatStyle,
        durationSeconds: Double,
        offsetPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.offsetPoints = offsetPoints == 0.0 ? 0.0 : offsetPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class BoraxTileFloatPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.boraxTileFloatPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BoraxTileFloatPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BoraxTileFloatSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BoraxTileFloatSettings.self, from: data) else {
            return BoraxTileFloatSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BoraxTileFloatSettings) -> Result<Void, BoraxTileFloatError> {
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
