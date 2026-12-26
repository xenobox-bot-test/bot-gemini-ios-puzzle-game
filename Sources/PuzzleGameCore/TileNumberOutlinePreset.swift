import Foundation

public enum TileNumberOutlineWidth: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case thin
    case medium
    case thick

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .thin:
            return "Thin"
        case .medium:
            return "Medium"
        case .thick:
            return "Thick"
        }
    }

    public var strokePoints: Double {
        switch self {
        case .none:
            return 0.0
        case .thin:
            return 0.75
        case .medium:
            return 1.25
        case .thick:
            return 2.0
        }
    }
}

public struct TileNumberOutlinePresetSnapshot: Codable, Equatable, Sendable {
    public let width: TileNumberOutlineWidth
    public let highContrastOnly: Bool
    public let darkModeBoost: Bool

    public init(
        width: TileNumberOutlineWidth = .thin,
        highContrastOnly: Bool = true,
        darkModeBoost: Bool = false
    ) {
        self.width = width
        self.highContrastOnly = highContrastOnly
        self.darkModeBoost = darkModeBoost
    }

    public var isEnabled: Bool {
        width != .none
    }

    public func effectiveStrokePoints(isHighContrast: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if highContrastOnly && !isHighContrast {
            return 0.0
        }
        if darkModeBoost && isDarkMode {
            return width.strokePoints * 1.25
        }
        return width.strokePoints
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "None"
        }
        var suffixes: [String] = []
        if highContrastOnly {
            suffixes.append("high-contrast-only")
        }
        if darkModeBoost {
            suffixes.append("dark-boost")
        }
        if suffixes.isEmpty {
            return width.displayName
        }
        return "\(width.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileNumberOutlinePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile number outline preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile number outline preset changes. Please try again."
        }
    }
}

public protocol TileNumberOutlinePresetStore {
    func load() throws -> TileNumberOutlinePresetSnapshot
    func save(_ snapshot: TileNumberOutlinePresetSnapshot) throws
    func clear()
}

public final class InMemoryTileNumberOutlinePresetStore: TileNumberOutlinePresetStore {
    private var snapshot: TileNumberOutlinePresetSnapshot

    public init(initialSnapshot: TileNumberOutlinePresetSnapshot = TileNumberOutlinePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileNumberOutlinePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileNumberOutlinePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileNumberOutlinePresetSnapshot()
    }
}

public final class UserDefaultsTileNumberOutlinePresetStore: TileNumberOutlinePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_number_outline_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileNumberOutlinePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileNumberOutlinePresetSnapshot()
        }
        do {
            return try decoder.decode(TileNumberOutlinePresetSnapshot.self, from: data)
        } catch {
            throw TileNumberOutlinePresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileNumberOutlinePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileNumberOutlinePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileNumberOutlinePresetController {
    private let store: TileNumberOutlinePresetStore
    public private(set) var snapshot: TileNumberOutlinePresetSnapshot
    public private(set) var lastError: TileNumberOutlinePresetError?

    public init(store: TileNumberOutlinePresetStore = InMemoryTileNumberOutlinePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileNumberOutlinePresetError {
            self.snapshot = TileNumberOutlinePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileNumberOutlinePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectWidth(_ width: TileNumberOutlineWidth) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.width != width else {
            return false
        }
        let next = TileNumberOutlinePresetSnapshot(
            width: width,
            highContrastOnly: snapshot.highContrastOnly,
            darkModeBoost: snapshot.darkModeBoost
        )
        return persist(next)
    }

    @discardableResult
    public func setHighContrastOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.highContrastOnly != enabled else {
            return false
        }
        let next = TileNumberOutlinePresetSnapshot(
            width: snapshot.width,
            highContrastOnly: enabled,
            darkModeBoost: snapshot.darkModeBoost
        )
        return persist(next)
    }

    @discardableResult
    public func setDarkModeBoost(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.darkModeBoost != enabled else {
            return false
        }
        let next = TileNumberOutlinePresetSnapshot(
            width: snapshot.width,
            highContrastOnly: snapshot.highContrastOnly,
            darkModeBoost: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileNumberOutlinePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileNumberOutlinePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileNumberOutlinePresetError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum TileNumberOutlinePresetVisualState: Equatable, Sendable {
    case off
    case light
    case strong
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileNumberOutlinePresetCardView: View {
    public let snapshot: TileNumberOutlinePresetSnapshot
    public let onSelectWidth: ((TileNumberOutlineWidth) -> Void)?
    public let onToggleHighContrastOnly: (() -> Void)?
    public let onToggleDarkModeBoost: (() -> Void)?

    public init(
        snapshot: TileNumberOutlinePresetSnapshot,
        onSelectWidth: ((TileNumberOutlineWidth) -> Void)? = nil,
        onToggleHighContrastOnly: (() -> Void)? = nil,
        onToggleDarkModeBoost: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectWidth = onSelectWidth
        self.onToggleHighContrastOnly = onToggleHighContrastOnly
        self.onToggleDarkModeBoost = onToggleDarkModeBoost
    }

    public var visualState: TileNumberOutlinePresetVisualState {
        switch snapshot.width {
        case .none:
            return .off
        case .thin:
            return .light
        case .medium, .thick:
            return .strong
        }
    }

    public var highContrastButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Contrast Only: Disabled"
        }
        return snapshot.highContrastOnly ? "High Contrast Only: On" : "High Contrast Only: Off"
    }

    public var darkBoostButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Boost: Disabled"
        }
        return snapshot.darkModeBoost ? "Dark Boost: On" : "Dark Boost: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile number outline: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.highContrastOnly {
            parts.append("Enabled in high contrast mode only")
        }
        if snapshot.darkModeBoost {
            parts.append("Boosted in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Number Outline")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileNumberOutlineWidth.allCases, id: \.self) { width in
                    Button(action: { onSelectWidth?(width) }) {
                        Text(width.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleHighContrastOnly?() }) {
                    Text(highContrastButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleDarkModeBoost?() }) {
                    Text(darkBoostButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileNumberOutlinePresetErrorBannerView: View {
    public let error: TileNumberOutlinePresetError
    public let onReset: (() -> Void)?

    public init(error: TileNumberOutlinePresetError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption)
            }
        }
        .padding(8)
    }
}
#endif
