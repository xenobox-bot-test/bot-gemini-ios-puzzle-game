import Foundation

public enum TileCornerTintStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case whisper
    case balanced
    case vivid

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .whisper:
            return "Whisper"
        case .balanced:
            return "Balanced"
        case .vivid:
            return "Vivid"
        }
    }

    public var tintOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .whisper:
            return 0.08
        case .balanced:
            return 0.16
        case .vivid:
            return 0.28
        }
    }
}

public struct TileCornerTintPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileCornerTintStyle
    public let accentHighTiles: Bool
    public let softenInDarkMode: Bool

    public init(
        style: TileCornerTintStyle = .whisper,
        accentHighTiles: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.accentHighTiles = accentHighTiles
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveTintOpacity(tileValue: Int = 2, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.tintOpacity
        if accentHighTiles && tileValue >= 512 {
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
        if accentHighTiles {
            suffixes.append("high-accent")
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

public enum TileCornerTintPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile corner tint preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile corner tint preset changes. Please try again."
        }
    }
}

public protocol TileCornerTintPresetStore {
    func load() throws -> TileCornerTintPresetSnapshot
    func save(_ snapshot: TileCornerTintPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileCornerTintPresetStore: TileCornerTintPresetStore {
    private var snapshot: TileCornerTintPresetSnapshot

    public init(initialSnapshot: TileCornerTintPresetSnapshot = TileCornerTintPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileCornerTintPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileCornerTintPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileCornerTintPresetSnapshot()
    }
}

public final class UserDefaultsTileCornerTintPresetStore: TileCornerTintPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_corner_tint_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileCornerTintPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileCornerTintPresetSnapshot()
        }
        do {
            return try decoder.decode(TileCornerTintPresetSnapshot.self, from: data)
        } catch {
            throw TileCornerTintPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileCornerTintPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileCornerTintPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileCornerTintPresetController {
    private let store: TileCornerTintPresetStore
    public private(set) var snapshot: TileCornerTintPresetSnapshot
    public private(set) var lastError: TileCornerTintPresetError?

    public init(store: TileCornerTintPresetStore = InMemoryTileCornerTintPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileCornerTintPresetError {
            self.snapshot = TileCornerTintPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileCornerTintPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileCornerTintStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileCornerTintPresetSnapshot(
            style: style,
            accentHighTiles: snapshot.accentHighTiles,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setAccentHighTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.accentHighTiles != enabled else {
            return false
        }
        let next = TileCornerTintPresetSnapshot(
            style: snapshot.style,
            accentHighTiles: enabled,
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
        let next = TileCornerTintPresetSnapshot(
            style: snapshot.style,
            accentHighTiles: snapshot.accentHighTiles,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileCornerTintPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileCornerTintPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileCornerTintPresetError {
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

public enum TileCornerTintPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileCornerTintPresetCardView: View {
    public let snapshot: TileCornerTintPresetSnapshot
    public let onSelectStyle: ((TileCornerTintStyle) -> Void)?
    public let onToggleAccentHighTiles: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileCornerTintPresetSnapshot,
        onSelectStyle: ((TileCornerTintStyle) -> Void)? = nil,
        onToggleAccentHighTiles: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleAccentHighTiles = onToggleAccentHighTiles
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileCornerTintPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .whisper:
            return .light
        case .balanced, .vivid:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tile Accent: Disabled"
        }
        return snapshot.accentHighTiles ? "High Tile Accent: On" : "High Tile Accent: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile corner tint: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.accentHighTiles {
            parts.append("Accented on high-value tiles")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Corner Tint")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileCornerTintStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleAccentHighTiles?() }) {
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
public struct TileCornerTintPresetErrorBannerView: View {
    public let error: TileCornerTintPresetError
    public let onReset: (() -> Void)?

    public init(error: TileCornerTintPresetError, onReset: (() -> Void)? = nil) {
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
