import Foundation

public enum SeraphiniteBoardBorderStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case hairline
    case framed
    case glowing
}

public enum SeraphiniteBoardBorderError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SeraphiniteBoardBorderSettings: Codable, Sendable, Equatable {
    public static let defaultThicknessPoints: Double = 2.0
    public static let minThicknessPoints: Double = 0.5
    public static let maxThicknessPoints: Double = 8.0

    public static let defaultCornerRadiusPoints: Double = 14.0
    public static let minCornerRadiusPoints: Double = 0.0
    public static let maxCornerRadiusPoints: Double = 32.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultPulseCycles: Int = 2
    public static let minAllowedPulseCycles: Int = 0
    public static let maxAllowedPulseCycles: Int = 6

    public var isEnabled: Bool
    public var style: SeraphiniteBoardBorderStyle
    public var thicknessPoints: Double
    public var cornerRadiusPoints: Double
    public var opacity: Double
    public var pulseCycles: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SeraphiniteBoardBorderStyle = .hairline,
        thicknessPoints: Double = Self.defaultThicknessPoints,
        cornerRadiusPoints: Double = Self.defaultCornerRadiusPoints,
        opacity: Double = Self.defaultOpacity,
        pulseCycles: Int = Self.defaultPulseCycles,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.thicknessPoints = Self.clampThicknessPoints(thicknessPoints)
        self.cornerRadiusPoints = Self.clampCornerRadiusPoints(cornerRadiusPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.pulseCycles = Self.clampPulseCycles(pulseCycles)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampThicknessPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxThicknessPoints }
            if value == -.infinity { return minThicknessPoints }
            return defaultThicknessPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minThicknessPoints), maxThicknessPoints)
    }

    public static func clampCornerRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxCornerRadiusPoints }
            if value == -.infinity { return minCornerRadiusPoints }
            return defaultCornerRadiusPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minCornerRadiusPoints), maxCornerRadiusPoints)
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

    public static func clampPulseCycles(_ value: Int) -> Int {
        min(max(value, minAllowedPulseCycles), maxAllowedPulseCycles)
    }

    public func normalized() -> SeraphiniteBoardBorderSettings {
        SeraphiniteBoardBorderSettings(
            isEnabled: isEnabled,
            style: style,
            thicknessPoints: thicknessPoints,
            cornerRadiusPoints: cornerRadiusPoints,
            opacity: opacity,
            pulseCycles: pulseCycles,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBorder(
        emphasisScale: Double,
        isReduceMotionEnabled: Bool
    ) -> SeraphiniteBoardBorderPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off else {
            return SeraphiniteBoardBorderPlan(
                isVisible: false,
                style: .off,
                thicknessPoints: 0.0,
                cornerRadiusPoints: 0.0,
                opacity: 0.0,
                pulseCycles: 0
            )
        }

        let safeScale: Double
        if emphasisScale.isFinite {
            let bounded = min(max(emphasisScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if emphasisScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedThickness = Self.clampThicknessPoints(clamped.thicknessPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SeraphiniteBoardBorderPlan(
                isVisible: true,
                style: .hairline,
                thicknessPoints: clamped.thicknessPoints,
                cornerRadiusPoints: clamped.cornerRadiusPoints,
                opacity: clamped.opacity,
                pulseCycles: 0
            )
        }

        return SeraphiniteBoardBorderPlan(
            isVisible: true,
            style: clamped.style,
            thicknessPoints: resolvedThickness,
            cornerRadiusPoints: clamped.cornerRadiusPoints,
            opacity: clamped.opacity,
            pulseCycles: clamped.pulseCycles
        )
    }
}

public struct SeraphiniteBoardBorderPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SeraphiniteBoardBorderStyle
    public let thicknessPoints: Double
    public let cornerRadiusPoints: Double
    public let opacity: Double
    public let pulseCycles: Int

    public init(
        isVisible: Bool,
        style: SeraphiniteBoardBorderStyle,
        thicknessPoints: Double,
        cornerRadiusPoints: Double,
        opacity: Double,
        pulseCycles: Int
    ) {
        self.isVisible = isVisible
        self.style = style
        self.thicknessPoints = thicknessPoints == 0.0 ? 0.0 : thicknessPoints
        self.cornerRadiusPoints = cornerRadiusPoints == 0.0 ? 0.0 : cornerRadiusPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
        self.pulseCycles = max(pulseCycles, 0)
    }
}

public final class SeraphiniteBoardBorderPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.seraphiniteBoardBorderPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SeraphiniteBoardBorderPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SeraphiniteBoardBorderSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SeraphiniteBoardBorderSettings.self, from: data) else {
            return SeraphiniteBoardBorderSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SeraphiniteBoardBorderSettings) -> Result<Void, SeraphiniteBoardBorderError> {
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
