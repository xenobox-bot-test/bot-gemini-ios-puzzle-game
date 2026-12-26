import Foundation

public enum TileHighlightRingStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case thin
    case bright
    case pulse

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .thin:
            return "Thin"
        case .bright:
            return "Bright"
        case .pulse:
            return "Pulse"
        }
    }

    public var ringOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .thin:
            return 0.16
        case .bright:
            return 0.28
        case .pulse:
            return 0.4
        }
    }
}

public struct TileHighlightRingPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileHighlightRingStyle
    public let emphasizeHighTiles: Bool
    public let softenInDarkMode: Bool

    public init(
        style: TileHighlightRingStyle = .thin,
        emphasizeHighTiles: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.emphasizeHighTiles = emphasizeHighTiles
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveRingOpacity(tileValue: Int = 2, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.ringOpacity
        if emphasizeHighTiles && tileValue >= 512 {
            value *= 1.2
        }
        if softenInDarkMode && isDarkMode {
            value *= 0.6
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if emphasizeHighTiles {
            suffixes.append("high-boost")
        }
        if softenInDarkMode {
            suffixes.append("dark-soft")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileHighlightRingPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile highlight ring preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile highlight ring preset changes. Please try again."
        }
    }
}

public protocol TileHighlightRingPresetStore {
    func load() throws -> TileHighlightRingPresetSnapshot
    func save(_ snapshot: TileHighlightRingPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileHighlightRingPresetStore: TileHighlightRingPresetStore {
    private var snapshot: TileHighlightRingPresetSnapshot

    public init(initialSnapshot: TileHighlightRingPresetSnapshot = TileHighlightRingPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileHighlightRingPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileHighlightRingPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileHighlightRingPresetSnapshot()
    }
}

public final class UserDefaultsTileHighlightRingPresetStore: TileHighlightRingPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_highlight_ring_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileHighlightRingPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileHighlightRingPresetSnapshot()
        }
        do {
            return try decoder.decode(TileHighlightRingPresetSnapshot.self, from: data)
        } catch {
            throw TileHighlightRingPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileHighlightRingPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileHighlightRingPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileHighlightRingPresetController {
    private let store: TileHighlightRingPresetStore
    public private(set) var snapshot: TileHighlightRingPresetSnapshot
    public private(set) var lastError: TileHighlightRingPresetError?

    public init(store: TileHighlightRingPresetStore = InMemoryTileHighlightRingPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileHighlightRingPresetError {
            self.snapshot = TileHighlightRingPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileHighlightRingPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileHighlightRingStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileHighlightRingPresetSnapshot(
            style: style,
            emphasizeHighTiles: snapshot.emphasizeHighTiles,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setEmphasizeHighTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.emphasizeHighTiles != enabled else {
            return false
        }
        let next = TileHighlightRingPresetSnapshot(
            style: snapshot.style,
            emphasizeHighTiles: enabled,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softenInDarkMode != enabled else {
            return false
        }
        let next = TileHighlightRingPresetSnapshot(
            style: snapshot.style,
            emphasizeHighTiles: snapshot.emphasizeHighTiles,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileHighlightRingPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileHighlightRingPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileHighlightRingPresetError {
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

public enum TileHighlightRingPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileHighlightRingPresetCardView: View {
    public let snapshot: TileHighlightRingPresetSnapshot
    public let onSelectStyle: ((TileHighlightRingStyle) -> Void)?
    public let onToggleEmphasizeHighTiles: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileHighlightRingPresetSnapshot,
        onSelectStyle: ((TileHighlightRingStyle) -> Void)? = nil,
        onToggleEmphasizeHighTiles: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleEmphasizeHighTiles = onToggleEmphasizeHighTiles
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileHighlightRingPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .thin:
            return .light
        case .bright, .pulse:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tile Boost: Disabled"
        }
        return snapshot.emphasizeHighTiles ? "High Tile Boost: On" : "High Tile Boost: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile highlight ring: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.emphasizeHighTiles {
            parts.append("Emphasized on high-value tiles")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Highlight Ring")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileHighlightRingStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleEmphasizeHighTiles?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(secondToggleButtonLabel)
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
public struct TileHighlightRingPresetErrorBannerView: View {
    public let error: TileHighlightRingPresetError
    public let onReset: (() -> Void)?

    public init(error: TileHighlightRingPresetError, onReset: (() -> Void)? = nil) {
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
