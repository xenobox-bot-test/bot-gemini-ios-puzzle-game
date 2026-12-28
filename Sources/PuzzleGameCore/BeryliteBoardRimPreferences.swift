import Foundation

public enum BeryliteBoardRimStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case hairline
    case bevel
    case sheen
}

public enum BeryliteBoardRimError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BeryliteBoardRimSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.42
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultWidthPoints: Double = 3.0
    public static let minWidthPoints: Double = 0.5
    public static let maxWidthPoints: Double = 12.0

    public static let defaultOpacity: Double = 0.7
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinBoardSize: Int = 3
    public static let minAllowedBoardSize: Int = 2
    public static let maxAllowedBoardSize: Int = 10

    public var isEnabled: Bool
    public var style: BeryliteBoardRimStyle
    public var durationSeconds: Double
    public var widthPoints: Double
    public var opacity: Double
    public var minBoardSize: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BeryliteBoardRimStyle = .hairline,
        durationSeconds: Double = Self.defaultDurationSeconds,
        widthPoints: Double = Self.defaultWidthPoints,
        opacity: Double = Self.defaultOpacity,
        minBoardSize: Int = Self.defaultMinBoardSize,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.widthPoints = Self.clampWidthPoints(widthPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minBoardSize = Self.clampMinBoardSize(minBoardSize)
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

    public static func clampWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxWidthPoints }
            if value == -.infinity { return minWidthPoints }
            return defaultWidthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minWidthPoints), maxWidthPoints)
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

    public static func clampMinBoardSize(_ value: Int) -> Int {
        min(max(value, minAllowedBoardSize), maxAllowedBoardSize)
    }

    public func normalized() -> BeryliteBoardRimSettings {
        BeryliteBoardRimSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            widthPoints: widthPoints,
            opacity: opacity,
            minBoardSize: minBoardSize,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRim(
        boardSize: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> BeryliteBoardRimPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, boardSize >= clamped.minBoardSize else {
            return BeryliteBoardRimPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                widthPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if widthScale.isFinite {
            let bounded = min(max(widthScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if widthScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedWidth = Self.clampWidthPoints(clamped.widthPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return BeryliteBoardRimPlan(
                isVisible: true,
                style: .hairline,
                durationSeconds: 0.0,
                widthPoints: clamped.widthPoints,
                opacity: clamped.opacity
            )
        }

        return BeryliteBoardRimPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            widthPoints: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct BeryliteBoardRimPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BeryliteBoardRimStyle
    public let durationSeconds: Double
    public let widthPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BeryliteBoardRimStyle,
        durationSeconds: Double,
        widthPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.widthPoints = widthPoints == 0.0 ? 0.0 : widthPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class BeryliteBoardRimPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.beryliteBoardRimPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BeryliteBoardRimPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BeryliteBoardRimSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BeryliteBoardRimSettings.self, from: data) else {
            return BeryliteBoardRimSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BeryliteBoardRimSettings) -> Result<Void, BeryliteBoardRimError> {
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
