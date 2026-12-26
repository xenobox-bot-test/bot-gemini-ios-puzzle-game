import Foundation

public enum TileCornerBorderStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case hairline
    case subtle
    case defined

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .hairline:
            return "Hairline"
        case .subtle:
            return "Subtle"
        case .defined:
            return "Defined"
        }
    }

    public var strokeWidthPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .hairline:
            return 0.5
        case .subtle:
            return 1.0
        case .defined:
            return 1.75
        }
    }
}

public struct TileCornerBorderPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileCornerBorderStyle
    public let highTilesOnly: Bool
    public let muteInDarkMode: Bool

    public init(
        style: TileCornerBorderStyle = .hairline,
        highTilesOnly: Bool = false,
        muteInDarkMode: Bool = true
    ) {
        self.style = style
        self.highTilesOnly = highTilesOnly
        self.muteInDarkMode = muteInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveStrokeWidth(isDarkMode: Bool = false, tileValue: Int = 2) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if highTilesOnly && tileValue < 128 {
            return 0.0
        }
        if muteInDarkMode && isDarkMode {
            return style.strokeWidthPoints * 0.7
        }
        return style.strokeWidthPoints
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if highTilesOnly {
            suffixes.append("high-tiles-only")
        }
        if muteInDarkMode {
            suffixes.append("dark-muted")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileCornerBorderPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile corner border preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile corner border preset changes. Please try again."
        }
    }
}

public protocol TileCornerBorderPresetStore {
    func load() throws -> TileCornerBorderPresetSnapshot
    func save(_ snapshot: TileCornerBorderPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileCornerBorderPresetStore: TileCornerBorderPresetStore {
    private var snapshot: TileCornerBorderPresetSnapshot

    public init(initialSnapshot: TileCornerBorderPresetSnapshot = TileCornerBorderPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileCornerBorderPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileCornerBorderPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileCornerBorderPresetSnapshot()
    }
}

public final class UserDefaultsTileCornerBorderPresetStore: TileCornerBorderPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_corner_border_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileCornerBorderPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileCornerBorderPresetSnapshot()
        }
        do {
            return try decoder.decode(TileCornerBorderPresetSnapshot.self, from: data)
        } catch {
            throw TileCornerBorderPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileCornerBorderPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileCornerBorderPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileCornerBorderPresetController {
    private let store: TileCornerBorderPresetStore
    public private(set) var snapshot: TileCornerBorderPresetSnapshot
    public private(set) var lastError: TileCornerBorderPresetError?

    public init(store: TileCornerBorderPresetStore = InMemoryTileCornerBorderPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileCornerBorderPresetError {
            self.snapshot = TileCornerBorderPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileCornerBorderPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileCornerBorderStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileCornerBorderPresetSnapshot(
            style: style,
            highTilesOnly: snapshot.highTilesOnly,
            muteInDarkMode: snapshot.muteInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setHighTilesOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.highTilesOnly != enabled else {
            return false
        }
        let next = TileCornerBorderPresetSnapshot(
            style: snapshot.style,
            highTilesOnly: enabled,
            muteInDarkMode: snapshot.muteInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setMuteInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.muteInDarkMode != enabled else {
            return false
        }
        let next = TileCornerBorderPresetSnapshot(
            style: snapshot.style,
            highTilesOnly: snapshot.highTilesOnly,
            muteInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileCornerBorderPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileCornerBorderPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileCornerBorderPresetError {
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

public enum TileCornerBorderPresetVisualState: Equatable, Sendable {
    case off
    case light
    case strong
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileCornerBorderPresetCardView: View {
    public let snapshot: TileCornerBorderPresetSnapshot
    public let onSelectStyle: ((TileCornerBorderStyle) -> Void)?
    public let onToggleHighTilesOnly: (() -> Void)?
    public let onToggleMuteInDarkMode: (() -> Void)?

    public init(
        snapshot: TileCornerBorderPresetSnapshot,
        onSelectStyle: ((TileCornerBorderStyle) -> Void)? = nil,
        onToggleHighTilesOnly: (() -> Void)? = nil,
        onToggleMuteInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleHighTilesOnly = onToggleHighTilesOnly
        self.onToggleMuteInDarkMode = onToggleMuteInDarkMode
    }

    public var visualState: TileCornerBorderPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .hairline:
            return .light
        case .subtle, .defined:
            return .strong
        }
    }

    public var highTilesButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tiles: Disabled"
        }
        return snapshot.highTilesOnly ? "High Tiles: On" : "High Tiles: Off"
    }

    public var darkMuteButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Mute: Disabled"
        }
        return snapshot.muteInDarkMode ? "Dark Mute: On" : "Dark Mute: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile corner border: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.highTilesOnly {
            parts.append("Applied to high tiles only")
        }
        if snapshot.muteInDarkMode {
            parts.append("Muted in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Corner Border")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileCornerBorderStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleHighTilesOnly?() }) {
                    Text(highTilesButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleMuteInDarkMode?() }) {
                    Text(darkMuteButtonLabel)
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
public struct TileCornerBorderPresetErrorBannerView: View {
    public let error: TileCornerBorderPresetError
    public let onReset: (() -> Void)?

    public init(error: TileCornerBorderPresetError, onReset: (() -> Void)? = nil) {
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
