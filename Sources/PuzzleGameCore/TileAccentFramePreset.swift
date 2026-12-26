import Foundation

public enum TileAccentFrameStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case fine
    case bold
    case doubleLine

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .fine:
            return "Fine"
        case .bold:
            return "Bold"
        case .doubleLine:
            return "Double Line"
        }
    }

    public var frameOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .fine:
            return 0.12
        case .bold:
            return 0.24
        case .doubleLine:
            return 0.36
        }
    }
}

public struct TileAccentFramePresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileAccentFrameStyle
    public let emphasizeHighTiles: Bool
    public let softenInDarkMode: Bool

    public init(
        style: TileAccentFrameStyle = .fine,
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

    public func effectiveFrameOpacity(tileValue: Int = 2, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.frameOpacity
        if emphasizeHighTiles && tileValue >= 512 {
            value *= 1.15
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

public enum TileAccentFramePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile accent frame preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile accent frame preset changes. Please try again."
        }
    }
}

public protocol TileAccentFramePresetStore {
    func load() throws -> TileAccentFramePresetSnapshot
    func save(_ snapshot: TileAccentFramePresetSnapshot) throws
    func clear()
}

public final class InMemoryTileAccentFramePresetStore: TileAccentFramePresetStore {
    private var snapshot: TileAccentFramePresetSnapshot

    public init(initialSnapshot: TileAccentFramePresetSnapshot = TileAccentFramePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileAccentFramePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileAccentFramePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileAccentFramePresetSnapshot()
    }
}

public final class UserDefaultsTileAccentFramePresetStore: TileAccentFramePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_accent_frame_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileAccentFramePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileAccentFramePresetSnapshot()
        }
        do {
            return try decoder.decode(TileAccentFramePresetSnapshot.self, from: data)
        } catch {
            throw TileAccentFramePresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileAccentFramePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileAccentFramePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileAccentFramePresetController {
    private let store: TileAccentFramePresetStore
    public private(set) var snapshot: TileAccentFramePresetSnapshot
    public private(set) var lastError: TileAccentFramePresetError?

    public init(store: TileAccentFramePresetStore = InMemoryTileAccentFramePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileAccentFramePresetError {
            self.snapshot = TileAccentFramePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileAccentFramePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileAccentFrameStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileAccentFramePresetSnapshot(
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
        let next = TileAccentFramePresetSnapshot(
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
        let next = TileAccentFramePresetSnapshot(
            style: snapshot.style,
            emphasizeHighTiles: snapshot.emphasizeHighTiles,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileAccentFramePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileAccentFramePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileAccentFramePresetError {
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

public enum TileAccentFramePresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileAccentFramePresetCardView: View {
    public let snapshot: TileAccentFramePresetSnapshot
    public let onSelectStyle: ((TileAccentFrameStyle) -> Void)?
    public let onToggleEmphasizeHighTiles: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileAccentFramePresetSnapshot,
        onSelectStyle: ((TileAccentFrameStyle) -> Void)? = nil,
        onToggleEmphasizeHighTiles: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleEmphasizeHighTiles = onToggleEmphasizeHighTiles
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileAccentFramePresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .fine:
            return .light
        case .bold, .doubleLine:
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
        var parts = ["Tile accent frame: \(snapshot.statusLabel)"]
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
                Text("Tile Accent Frame")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileAccentFrameStyle.allCases, id: \.self) { style in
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
public struct TileAccentFramePresetErrorBannerView: View {
    public let error: TileAccentFramePresetError
    public let onReset: (() -> Void)?

    public init(error: TileAccentFramePresetError, onReset: (() -> Void)? = nil) {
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
