import Foundation

public enum TileSubtleRimStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case hairline
    case crisp
    case bold

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .hairline:
            return "Hairline"
        case .crisp:
            return "Crisp"
        case .bold:
            return "Bold"
        }
    }

    public var rimWidth: Double {
        switch self {
        case .off:
            return 0.0
        case .hairline:
            return 0.75
        case .crisp:
            return 1.5
        case .bold:
            return 2.5
        }
    }
}

public struct TileSubtleRimPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileSubtleRimStyle
    public let brightenHighTiles: Bool
    public let muteWhenPaused: Bool

    public init(
        style: TileSubtleRimStyle = .hairline,
        brightenHighTiles: Bool = true,
        muteWhenPaused: Bool = true
    ) {
        self.style = style
        self.brightenHighTiles = brightenHighTiles
        self.muteWhenPaused = muteWhenPaused
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveRimWidth(tileValue: Int = 2, isPaused: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.rimWidth
        if brightenHighTiles && tileValue >= 512 {
            value *= 1.2
        }
        if muteWhenPaused && isPaused {
            value *= 0.6
        }
        return min(max(value, 0.0), 5.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if brightenHighTiles {
            suffixes.append("high-rim")
        }
        if muteWhenPaused {
            suffixes.append("pause-mute")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileSubtleRimPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile subtle rim preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile subtle rim preset changes. Please try again."
        }
    }
}

public protocol TileSubtleRimPresetStore {
    func load() throws -> TileSubtleRimPresetSnapshot
    func save(_ snapshot: TileSubtleRimPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileSubtleRimPresetStore: TileSubtleRimPresetStore {
    private var snapshot: TileSubtleRimPresetSnapshot

    public init(initialSnapshot: TileSubtleRimPresetSnapshot = TileSubtleRimPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileSubtleRimPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileSubtleRimPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileSubtleRimPresetSnapshot()
    }
}

public final class UserDefaultsTileSubtleRimPresetStore: TileSubtleRimPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_subtle_rim_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileSubtleRimPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileSubtleRimPresetSnapshot()
        }
        do {
            return try decoder.decode(TileSubtleRimPresetSnapshot.self, from: data)
        } catch {
            throw TileSubtleRimPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileSubtleRimPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileSubtleRimPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileSubtleRimPresetController {
    private let store: TileSubtleRimPresetStore
    public private(set) var snapshot: TileSubtleRimPresetSnapshot
    public private(set) var lastError: TileSubtleRimPresetError?

    public init(store: TileSubtleRimPresetStore = InMemoryTileSubtleRimPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileSubtleRimPresetError {
            self.snapshot = TileSubtleRimPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileSubtleRimPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileSubtleRimStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileSubtleRimPresetSnapshot(
            style: style,
            brightenHighTiles: snapshot.brightenHighTiles,
            muteWhenPaused: snapshot.muteWhenPaused
        )
        return persist(next)
    }

    @discardableResult
    public func setBrightenHighTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.brightenHighTiles != enabled else {
            return false
        }
        let next = TileSubtleRimPresetSnapshot(
            style: snapshot.style,
            brightenHighTiles: enabled,
            muteWhenPaused: snapshot.muteWhenPaused
        )
        return persist(next)
    }

    @discardableResult
    public func setMuteWhenPaused(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.muteWhenPaused != enabled else {
            return false
        }
        let next = TileSubtleRimPresetSnapshot(
            style: snapshot.style,
            brightenHighTiles: snapshot.brightenHighTiles,
            muteWhenPaused: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileSubtleRimPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileSubtleRimPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileSubtleRimPresetError {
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

public enum TileSubtleRimPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileSubtleRimPresetCardView: View {
    public let snapshot: TileSubtleRimPresetSnapshot
    public let onSelectStyle: ((TileSubtleRimStyle) -> Void)?
    public let onToggleBrightenHighTiles: (() -> Void)?
    public let onToggleMuteWhenPaused: (() -> Void)?

    public init(
        snapshot: TileSubtleRimPresetSnapshot,
        onSelectStyle: ((TileSubtleRimStyle) -> Void)? = nil,
        onToggleBrightenHighTiles: (() -> Void)? = nil,
        onToggleMuteWhenPaused: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleBrightenHighTiles = onToggleBrightenHighTiles
        self.onToggleMuteWhenPaused = onToggleMuteWhenPaused
    }

    public var visualState: TileSubtleRimPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .hairline:
            return .light
        case .crisp, .bold:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tile Rim: Disabled"
        }
        return snapshot.brightenHighTiles ? "High Tile Rim: On" : "High Tile Rim: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Pause Mute: Disabled"
        }
        return snapshot.muteWhenPaused ? "Pause Mute: On" : "Pause Mute: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile subtle rim: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.brightenHighTiles {
            parts.append("Brightened on high-value tiles")
        }
        if snapshot.muteWhenPaused {
            parts.append("Muted while paused")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Subtle Rim")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileSubtleRimStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBrightenHighTiles?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleMuteWhenPaused?() }) {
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
public struct TileSubtleRimPresetErrorBannerView: View {
    public let error: TileSubtleRimPresetError
    public let onReset: (() -> Void)?

    public init(error: TileSubtleRimPresetError, onReset: (() -> Void)? = nil) {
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
