import Foundation

public enum CoralTileShatterStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case crisp
    case glass
    case confetti
}

public enum CoralTileShatterError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CoralTileShatterSettings: Codable, Sendable, Equatable {
    public static let defaultFragmentCount: Int = 8
    public static let minFragmentCount: Int = 3
    public static let maxFragmentCount: Int = 18

    public static let defaultSpreadRadiusPoints: Double = 42.0
    public static let minSpreadRadiusPoints: Double = 10.0
    public static let maxSpreadRadiusPoints: Double = 110.0

    public static let defaultFadeDurationMs: Double = 280.0
    public static let minFadeDurationMs: Double = 90.0
    public static let maxFadeDurationMs: Double = 700.0

    public static let defaultSpinDegreesPerSecond: Double = 240.0
    public static let minSpinDegreesPerSecond: Double = 0.0
    public static let maxSpinDegreesPerSecond: Double = 720.0

    public var isEnabled: Bool
    public var style: CoralTileShatterStyle
    public var fragmentCount: Int
    public var spreadRadiusPoints: Double
    public var fadeDurationMs: Double
    public var spinDegreesPerSecond: Double
    public var respectsReduceMotion: Bool
    public var scaleWithCombo: Bool

    public init(
        isEnabled: Bool = true,
        style: CoralTileShatterStyle = .crisp,
        fragmentCount: Int = Self.defaultFragmentCount,
        spreadRadiusPoints: Double = Self.defaultSpreadRadiusPoints,
        fadeDurationMs: Double = Self.defaultFadeDurationMs,
        spinDegreesPerSecond: Double = Self.defaultSpinDegreesPerSecond,
        respectsReduceMotion: Bool = true,
        scaleWithCombo: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.fragmentCount = Self.clampFragmentCount(fragmentCount)
        self.spreadRadiusPoints = Self.clampSpreadRadiusPoints(spreadRadiusPoints)
        self.fadeDurationMs = Self.clampFadeDurationMs(fadeDurationMs)
        self.spinDegreesPerSecond = Self.clampSpinDegreesPerSecond(spinDegreesPerSecond)
        self.respectsReduceMotion = respectsReduceMotion
        self.scaleWithCombo = scaleWithCombo
    }

    public static func clampFragmentCount(_ value: Int) -> Int {
        min(max(value, minFragmentCount), maxFragmentCount)
    }

    public static func clampSpreadRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSpreadRadiusPoints }
            if value == -.infinity { return minSpreadRadiusPoints }
            return defaultSpreadRadiusPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSpreadRadiusPoints), maxSpreadRadiusPoints)
    }

    public static func clampFadeDurationMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFadeDurationMs }
            if value == -.infinity { return minFadeDurationMs }
            return defaultFadeDurationMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFadeDurationMs), maxFadeDurationMs)
    }

    public static func clampSpinDegreesPerSecond(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSpinDegreesPerSecond }
            if value == -.infinity { return minSpinDegreesPerSecond }
            return defaultSpinDegreesPerSecond
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSpinDegreesPerSecond), maxSpinDegreesPerSecond)
    }

    public func normalized() -> CoralTileShatterSettings {
        CoralTileShatterSettings(
            isEnabled: isEnabled,
            style: style,
            fragmentCount: fragmentCount,
            spreadRadiusPoints: spreadRadiusPoints,
            fadeDurationMs: fadeDurationMs,
            spinDegreesPerSecond: spinDegreesPerSecond,
            respectsReduceMotion: respectsReduceMotion,
            scaleWithCombo: scaleWithCombo
        )
    }

    public func resolvedBurst(
        comboMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> CoralTileShatterPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off else {
            return CoralTileShatterPlan(
                isVisible: false,
                style: .off,
                fragmentCount: 0,
                spreadRadiusPoints: 0.0,
                fadeDurationMs: 0.0,
                spinDegreesPerSecond: 0.0
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CoralTileShatterPlan(
                isVisible: true,
                style: .crisp,
                fragmentCount: Self.minFragmentCount,
                spreadRadiusPoints: Self.minSpreadRadiusPoints,
                fadeDurationMs: min(clamped.fadeDurationMs, 140.0),
                spinDegreesPerSecond: 0.0
            )
        }

        let effectiveCombo: Double
        if !clamped.scaleWithCombo {
            effectiveCombo = 1.0
        } else if comboMultiplier.isFinite {
            let safe = min(max(comboMultiplier, 1.0), 4.0)
            effectiveCombo = safe == 0.0 ? 1.0 : safe
        } else if comboMultiplier == .infinity {
            effectiveCombo = 4.0
        } else {
            effectiveCombo = 1.0
        }

        let bonus = Int(((effectiveCombo - 1.0) * 2.0).rounded())
        let resolvedFragments = Self.clampFragmentCount(clamped.fragmentCount + bonus)
        let resolvedRadius = Self.clampSpreadRadiusPoints(
            clamped.spreadRadiusPoints * (1.0 + (effectiveCombo - 1.0) * 0.18)
        )
        let resolvedSpin = Self.clampSpinDegreesPerSecond(
            clamped.spinDegreesPerSecond * (1.0 + (effectiveCombo - 1.0) * 0.15)
        )

        return CoralTileShatterPlan(
            isVisible: true,
            style: clamped.style,
            fragmentCount: resolvedFragments,
            spreadRadiusPoints: resolvedRadius,
            fadeDurationMs: clamped.fadeDurationMs,
            spinDegreesPerSecond: resolvedSpin
        )
    }
}

public struct CoralTileShatterPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CoralTileShatterStyle
    public let fragmentCount: Int
    public let spreadRadiusPoints: Double
    public let fadeDurationMs: Double
    public let spinDegreesPerSecond: Double

    public init(
        isVisible: Bool,
        style: CoralTileShatterStyle,
        fragmentCount: Int,
        spreadRadiusPoints: Double,
        fadeDurationMs: Double,
        spinDegreesPerSecond: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.fragmentCount = fragmentCount
        self.spreadRadiusPoints = spreadRadiusPoints == 0.0 ? 0.0 : spreadRadiusPoints
        self.fadeDurationMs = fadeDurationMs == 0.0 ? 0.0 : fadeDurationMs
        self.spinDegreesPerSecond = spinDegreesPerSecond == 0.0 ? 0.0 : spinDegreesPerSecond
    }
}

public final class CoralTileShatterPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.coralTileShatterPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CoralTileShatterPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CoralTileShatterSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CoralTileShatterSettings.self, from: data) else {
            return CoralTileShatterSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CoralTileShatterSettings) -> Result<Void, CoralTileShatterError> {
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
