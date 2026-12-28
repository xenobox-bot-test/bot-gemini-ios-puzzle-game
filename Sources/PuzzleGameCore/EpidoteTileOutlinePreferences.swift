import Foundation

public enum EpidoteTileOutlineStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case crisp
    case glow
    case pulse
}

public enum EpidoteTileOutlineError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct EpidoteTileOutlineSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.35
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultOutlineWidth: Double = 2.5
    public static let minOutlineWidth: Double = 0.5
    public static let maxOutlineWidth: Double = 10.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinSelectionCount: Int = 1
    public static let minAllowedSelectionCount: Int = 1
    public static let maxAllowedSelectionCount: Int = 12

    public var isEnabled: Bool
    public var style: EpidoteTileOutlineStyle
    public var durationSeconds: Double
    public var outlineWidth: Double
    public var opacity: Double
    public var minSelectionCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: EpidoteTileOutlineStyle = .crisp,
        durationSeconds: Double = Self.defaultDurationSeconds,
        outlineWidth: Double = Self.defaultOutlineWidth,
        opacity: Double = Self.defaultOpacity,
        minSelectionCount: Int = Self.defaultMinSelectionCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.outlineWidth = Self.clampOutlineWidth(outlineWidth)
        self.opacity = Self.clampOpacity(opacity)
        self.minSelectionCount = Self.clampMinSelectionCount(minSelectionCount)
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

    public static func clampOutlineWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxOutlineWidth }
            if value == -.infinity { return minOutlineWidth }
            return defaultOutlineWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minOutlineWidth), maxOutlineWidth)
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

    public static func clampMinSelectionCount(_ value: Int) -> Int {
        min(max(value, minAllowedSelectionCount), maxAllowedSelectionCount)
    }

    public func normalized() -> EpidoteTileOutlineSettings {
        EpidoteTileOutlineSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            outlineWidth: outlineWidth,
            opacity: opacity,
            minSelectionCount: minSelectionCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedOutline(
        selectionCount: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> EpidoteTileOutlinePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, selectionCount >= clamped.minSelectionCount else {
            return EpidoteTileOutlinePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                outlineWidth: 0.0,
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

        let resolvedWidth = Self.clampOutlineWidth(clamped.outlineWidth * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return EpidoteTileOutlinePlan(
                isVisible: true,
                style: .crisp,
                durationSeconds: 0.0,
                outlineWidth: clamped.outlineWidth,
                opacity: clamped.opacity
            )
        }

        return EpidoteTileOutlinePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            outlineWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct EpidoteTileOutlinePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: EpidoteTileOutlineStyle
    public let durationSeconds: Double
    public let outlineWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: EpidoteTileOutlineStyle,
        durationSeconds: Double,
        outlineWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.outlineWidth = outlineWidth == 0.0 ? 0.0 : outlineWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class EpidoteTileOutlinePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.epidoteTileOutlinePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = EpidoteTileOutlinePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> EpidoteTileOutlineSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(EpidoteTileOutlineSettings.self, from: data) else {
            return EpidoteTileOutlineSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: EpidoteTileOutlineSettings) -> Result<Void, EpidoteTileOutlineError> {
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
