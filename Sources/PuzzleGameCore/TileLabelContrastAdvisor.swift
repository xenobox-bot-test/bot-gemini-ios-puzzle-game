import Foundation

public enum TileContrastStandard: String, Codable, CaseIterable, Equatable, Sendable {
    case aa
    case aaa

    public var minimumRatio: Double {
        switch self {
        case .aa:
            return 4.5
        case .aaa:
            return 7.0
        }
    }

    public var displayName: String {
        switch self {
        case .aa:
            return "WCAG AA (4.5:1)"
        case .aaa:
            return "WCAG AAA (7.0:1)"
        }
    }
}

public enum TileLabelContrastError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
}

public struct TileLabelContrastPreference: Codable, Equatable, Sendable {
    public var standard: TileContrastStandard
    public var autoBoostLowContrast: Bool

    public init(standard: TileContrastStandard = .aa, autoBoostLowContrast: Bool = true) {
        self.standard = standard
        self.autoBoostLowContrast = autoBoostLowContrast
    }
}

public struct TileContrastAudit: Equatable, Sendable {
    public let minimumRatio: Double?
    public let failingTileValues: [Int]

    public var isBelowThreshold: Bool {
        !failingTileValues.isEmpty
    }

    public init(minimumRatio: Double? = nil, failingTileValues: [Int] = []) {
        self.minimumRatio = minimumRatio
        self.failingTileValues = failingTileValues
    }
}

public enum TileLabelContrastAdvisor {
    public static func relativeLuminance(of color: TileColorRGB) -> Double {
        let r = linearize(channel: color.red)
        let g = linearize(channel: color.green)
        let b = linearize(channel: color.blue)
        return (0.2126 * r) + (0.7152 * g) + (0.0722 * b)
    }

    public static func contrastRatio(foreground: TileColorRGB, background: TileColorRGB) -> Double {
        let l1 = relativeLuminance(of: foreground)
        let l2 = relativeLuminance(of: background)
        let lighter = max(l1, l2)
        let darker = min(l1, l2)
        return (lighter + 0.05) / (darker + 0.05)
    }

    public static func recommendedForeground(for background: TileColorRGB) -> TileColorRGB {
        let black = TileColorRGB(red: 0.04, green: 0.04, blue: 0.05)
        let white = TileColorRGB(red: 0.99, green: 0.99, blue: 1.00)
        let blackRatio = contrastRatio(foreground: black, background: background)
        let whiteRatio = contrastRatio(foreground: white, background: background)
        return blackRatio >= whiteRatio ? black : white
    }

    public static func resolvedForeground(
        for style: TileStyle,
        preference: TileLabelContrastPreference
    ) -> TileColorRGB {
        guard !style.isEmpty else {
            return style.foreground
        }
        let ratio = contrastRatio(foreground: style.foreground, background: style.background)
        if ratio >= preference.standard.minimumRatio || !preference.autoBoostLowContrast {
            return style.foreground
        }
        return recommendedForeground(for: style.background)
    }

    public static func audit(
        values: [Int],
        palette: PuzzleThemePalette,
        accessibilityMode: TilePaletteMode,
        preference: TileLabelContrastPreference?
    ) -> TileContrastAudit {
        var minimum: Double?
        var failing = Set<Int>()
        for value in values where value > 0 {
            let baseStyle = palette.tileStyle(for: value, accessibilityMode: accessibilityMode)
            let foreground: TileColorRGB
            if let preference {
                foreground = resolvedForeground(for: baseStyle, preference: preference)
            } else {
                foreground = baseStyle.foreground
            }
            let ratio = contrastRatio(foreground: foreground, background: baseStyle.background)
            if let current = minimum {
                minimum = min(current, ratio)
            } else {
                minimum = ratio
            }
            if let preference, ratio < preference.standard.minimumRatio {
                failing.insert(value)
            }
        }
        return TileContrastAudit(minimumRatio: minimum, failingTileValues: failing.sorted())
    }

    public static func minimumContrastRatio(
        values: [Int],
        palette: PuzzleThemePalette,
        accessibilityMode: TilePaletteMode,
        preference: TileLabelContrastPreference?
    ) -> Double? {
        audit(
            values: values,
            palette: palette,
            accessibilityMode: accessibilityMode,
            preference: preference
        ).minimumRatio
    }

    private static func linearize(channel: Double) -> Double {
        let clamped = min(1.0, max(0.0, channel))
        if clamped <= 0.03928 {
            return clamped / 12.92
        }
        return pow((clamped + 0.055) / 1.055, 2.4)
    }
}

public protocol TileLabelContrastStore {
    func load() throws -> TileLabelContrastPreference?
    func save(_ preference: TileLabelContrastPreference) throws
    func clear()
}

public final class InMemoryTileLabelContrastStore: TileLabelContrastStore {
    public var storedPreference: TileLabelContrastPreference?
    public var shouldThrowCorrupted: Bool
    public var shouldThrowOnSave: Bool

    public init(
        storedPreference: TileLabelContrastPreference? = nil,
        shouldThrowCorrupted: Bool = false,
        shouldThrowOnSave: Bool = false
    ) {
        self.storedPreference = storedPreference
        self.shouldThrowCorrupted = shouldThrowCorrupted
        self.shouldThrowOnSave = shouldThrowOnSave
    }

    public func load() throws -> TileLabelContrastPreference? {
        if shouldThrowCorrupted {
            throw TileLabelContrastError.corruptedData
        }
        return storedPreference
    }

    public func save(_ preference: TileLabelContrastPreference) throws {
        if shouldThrowOnSave {
            throw TileLabelContrastError.saveFailed
        }
        storedPreference = preference
    }

    public func clear() {
        storedPreference = nil
    }
}

public final class UserDefaultsTileLabelContrastStore: TileLabelContrastStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(userDefaults: UserDefaults = .standard, key: String = "puzzle.tile_label_contrast.v1") {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileLabelContrastPreference? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(TileLabelContrastPreference.self, from: data)
        } catch {
            throw TileLabelContrastError.corruptedData
        }
    }

    public func save(_ preference: TileLabelContrastPreference) throws {
        do {
            let data = try encoder.encode(preference)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileLabelContrastError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileLabelContrastController {
    private let store: TileLabelContrastStore
    public private(set) var preference: TileLabelContrastPreference
    public private(set) var lastError: TileLabelContrastError?

    public init(store: TileLabelContrastStore) {
        self.store = store
        do {
            self.preference = try store.load() ?? TileLabelContrastPreference()
            self.lastError = nil
        } catch let error as TileLabelContrastError {
            self.preference = TileLabelContrastPreference()
            self.lastError = error
        } catch {
            self.preference = TileLabelContrastPreference()
            self.lastError = .corruptedData
        }
    }

    public func selectStandard(_ standard: TileContrastStandard) {
        guard lastError != .corruptedData else {
            return
        }
        var next = preference
        next.standard = standard
        guard next != preference else {
            return
        }
        persist(next)
    }

    public func toggleAutoBoost() {
        guard lastError != .corruptedData else {
            return
        }
        var next = preference
        next.autoBoostLowContrast.toggle()
        persist(next)
    }

    public func reset() {
        store.clear()
        preference = TileLabelContrastPreference()
        lastError = nil
    }

    private func persist(_ next: TileLabelContrastPreference) {
        guard lastError != .corruptedData else {
            return
        }
        do {
            try store.save(next)
            preference = next
            lastError = nil
        } catch let error as TileLabelContrastError {
            lastError = error
        } catch {
            lastError = .saveFailed
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct TileLabelContrastBadgeView: View {
    public enum BadgeVisualState: Equatable, Sendable {
        case normal
        case warning
        case error
    }

    public let preference: TileLabelContrastPreference
    public let error: TileLabelContrastError?
    public let measuredMinRatio: Double?
    public let isBelowThreshold: Bool
    public let failingTileValues: [Int]

    public init(
        preference: TileLabelContrastPreference,
        error: TileLabelContrastError? = nil,
        measuredMinRatio: Double? = nil,
        isBelowThreshold: Bool = false,
        failingTileValues: [Int] = []
    ) {
        self.preference = preference
        self.error = error
        self.measuredMinRatio = measuredMinRatio
        self.isBelowThreshold = isBelowThreshold || !failingTileValues.isEmpty
        self.failingTileValues = failingTileValues
    }

    public var visualState: BadgeVisualState {
        if error != nil {
            return .error
        }
        if isBelowThreshold {
            return .warning
        }
        return .normal
    }

    public var badgeText: String {
        if visualState == .error {
            return "Contrast Error"
        }
        var base = preference.autoBoostLowContrast
            ? "\(preference.standard.displayName) · Boost On"
            : "\(preference.standard.displayName) · Boost Off"
        if let measuredMinRatio {
            base += " · \(String(format: "%.1f", measuredMinRatio)):1"
        }
        if visualState == .warning {
            base += " · Low contrast"
        }
        return base
    }

    public var accessibilityHint: String {
        if visualState == .error {
            return "Tile label contrast preference could not be loaded"
        }
        let modeText = preference.autoBoostLowContrast ? "automatically boosted" : "not automatically boosted"
        var hint = "Low-contrast tile labels are \(modeText) for \(preference.standard.displayName)"
        if visualState == .warning {
            if failingTileValues.isEmpty {
                hint += ". Some tiles are below the target contrast ratio"
            } else {
                let list = failingTileValues.map(String.init).joined(separator: ", ")
                hint += ". Low contrast on tiles \(list)"
            }
        }
        return hint
    }

    public var body: some View {
        let backgroundColor: Color
        switch visualState {
        case .error:
            backgroundColor = Color.red.opacity(0.16)
        case .warning:
            backgroundColor = Color.orange.opacity(0.18)
        case .normal:
            backgroundColor = Color.accentColor.opacity(0.14)
        }
        return Text(badgeText)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(backgroundColor)
            .foregroundColor(visualState == .error ? .red : .primary)
            .clipShape(Capsule())
            .accessibilityLabel(badgeText)
            .accessibilityHint(accessibilityHint)
    }
}
#endif
