import Foundation

public enum AxiniteTileVeilStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case light
    case veil
    case deep
}

public enum AxiniteTileVeilError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AxiniteTileVeilSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultVeilSpan: Double = 4.5
    public static let minVeilSpan: Double = 0.8
    public static let maxVeilSpan: Double = 18.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: AxiniteTileVeilStyle
    public var durationSeconds: Double
    public var veilSpan: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AxiniteTileVeilStyle = .light,
        durationSeconds: Double = Self.defaultDurationSeconds,
        veilSpan: Double = Self.defaultVeilSpan,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.veilSpan = Self.clampVeilSpan(veilSpan)
        self.opacity = Self.clampOpacity(opacity)
        self.minComboCount = Self.clampMinComboCount(minComboCount)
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

    public static func clampVeilSpan(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxVeilSpan }
            if value == -.infinity { return minVeilSpan }
            return defaultVeilSpan
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minVeilSpan), maxVeilSpan)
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

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> AxiniteTileVeilSettings {
        AxiniteTileVeilSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            veilSpan: veilSpan,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedVeil(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AxiniteTileVeilPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AxiniteTileVeilPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                veilSpan: 0.0,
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

        let resolvedSpan = Self.clampVeilSpan(clamped.veilSpan * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AxiniteTileVeilPlan(
                isVisible: true,
                style: .light,
                durationSeconds: 0.0,
                veilSpan: clamped.veilSpan,
                opacity: clamped.opacity
            )
        }

        return AxiniteTileVeilPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            veilSpan: resolvedSpan,
            opacity: clamped.opacity
        )
    }
}

public struct AxiniteTileVeilPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AxiniteTileVeilStyle
    public let durationSeconds: Double
    public let veilSpan: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AxiniteTileVeilStyle,
        durationSeconds: Double,
        veilSpan: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.veilSpan = veilSpan == 0.0 ? 0.0 : veilSpan
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AxiniteTileVeilPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.axiniteTileVeilPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AxiniteTileVeilPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AxiniteTileVeilSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AxiniteTileVeilSettings.self, from: data) else {
            return AxiniteTileVeilSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AxiniteTileVeilSettings) -> Result<Void, AxiniteTileVeilError> {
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
