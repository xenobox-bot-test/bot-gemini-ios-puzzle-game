import Foundation

public enum TileEdgeHighlightStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case hairline
    case crisp
    case rimLit

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .hairline:
            return "Hairline"
        case .crisp:
            return "Crisp"
        case .rimLit:
            return "Rim Lit"
        }
    }

    public var opacityLevel: Double {
        switch self {
        case .off:
            return 0.0
        case .hairline:
            return 0.2
        case .crisp:
            return 0.4
        case .rimLit:
            return 0.65
        }
    }
}

public struct TileEdgeHighlightPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileEdgeHighlightStyle
    public let dimInDarkMode: Bool
    public let topAndLeadingOnly: Bool

    public init(
        style: TileEdgeHighlightStyle = .hairline,
        dimInDarkMode: Bool = true,
        topAndLeadingOnly: Bool = true
    ) {
        self.style = style
        self.dimInDarkMode = dimInDarkMode
        self.topAndLeadingOnly = topAndLeadingOnly
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveOpacity(isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if dimInDarkMode && isDarkMode {
            return style.opacityLevel * 0.6
        }
        return style.opacityLevel
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if dimInDarkMode {
            suffixes.append("dark-dim")
        }
        if topAndLeadingOnly {
            suffixes.append("top-leading")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileEdgeHighlightPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile edge highlight preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile edge highlight preset changes. Please try again."
        }
    }
}

public protocol TileEdgeHighlightPresetStore {
    func load() throws -> TileEdgeHighlightPresetSnapshot
    func save(_ snapshot: TileEdgeHighlightPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileEdgeHighlightPresetStore: TileEdgeHighlightPresetStore {
    private var snapshot: TileEdgeHighlightPresetSnapshot

    public init(initialSnapshot: TileEdgeHighlightPresetSnapshot = TileEdgeHighlightPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileEdgeHighlightPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileEdgeHighlightPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileEdgeHighlightPresetSnapshot()
    }
}

public final class UserDefaultsTileEdgeHighlightPresetStore: TileEdgeHighlightPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_edge_highlight_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileEdgeHighlightPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileEdgeHighlightPresetSnapshot()
        }
        do {
            return try decoder.decode(TileEdgeHighlightPresetSnapshot.self, from: data)
        } catch {
            throw TileEdgeHighlightPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileEdgeHighlightPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileEdgeHighlightPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileEdgeHighlightPresetController {
    private let store: TileEdgeHighlightPresetStore
    public private(set) var snapshot: TileEdgeHighlightPresetSnapshot
    public private(set) var lastError: TileEdgeHighlightPresetError?

    public init(store: TileEdgeHighlightPresetStore = InMemoryTileEdgeHighlightPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileEdgeHighlightPresetError {
            self.snapshot = TileEdgeHighlightPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileEdgeHighlightPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileEdgeHighlightStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileEdgeHighlightPresetSnapshot(
            style: style,
            dimInDarkMode: snapshot.dimInDarkMode,
            topAndLeadingOnly: snapshot.topAndLeadingOnly
        )
        return persist(next)
    }

    @discardableResult
    public func setDimInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.dimInDarkMode != enabled else {
            return false
        }
        let next = TileEdgeHighlightPresetSnapshot(
            style: snapshot.style,
            dimInDarkMode: enabled,
            topAndLeadingOnly: snapshot.topAndLeadingOnly
        )
        return persist(next)
    }

    @discardableResult
    public func setTopAndLeadingOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.topAndLeadingOnly != enabled else {
            return false
        }
        let next = TileEdgeHighlightPresetSnapshot(
            style: snapshot.style,
            dimInDarkMode: snapshot.dimInDarkMode,
            topAndLeadingOnly: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileEdgeHighlightPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileEdgeHighlightPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileEdgeHighlightPresetError {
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

public enum TileEdgeHighlightPresetVisualState: Equatable, Sendable {
    case off
    case soft
    case sharp
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileEdgeHighlightPresetCardView: View {
    public let snapshot: TileEdgeHighlightPresetSnapshot
    public let onSelectStyle: ((TileEdgeHighlightStyle) -> Void)?
    public let onToggleDimInDarkMode: (() -> Void)?
    public let onToggleTopAndLeadingOnly: (() -> Void)?

    public init(
        snapshot: TileEdgeHighlightPresetSnapshot,
        onSelectStyle: ((TileEdgeHighlightStyle) -> Void)? = nil,
        onToggleDimInDarkMode: (() -> Void)? = nil,
        onToggleTopAndLeadingOnly: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleDimInDarkMode = onToggleDimInDarkMode
        self.onToggleTopAndLeadingOnly = onToggleTopAndLeadingOnly
    }

    public var visualState: TileEdgeHighlightPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .hairline:
            return .soft
        case .crisp, .rimLit:
            return .sharp
        }
    }

    public var darkDimButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Dim: Disabled"
        }
        return snapshot.dimInDarkMode ? "Dark Dim: On" : "Dark Dim: Off"
    }

    public var topLeadingButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Top/Leading Only: Disabled"
        }
        return snapshot.topAndLeadingOnly ? "Top/Leading Only: On" : "Top/Leading Only: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile edge highlight: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.dimInDarkMode {
            parts.append("Dimmed in dark mode")
        }
        if snapshot.topAndLeadingOnly {
            parts.append("Applied to top and leading edges only")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Edge Highlight")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileEdgeHighlightStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleDimInDarkMode?() }) {
                    Text(darkDimButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleTopAndLeadingOnly?() }) {
                    Text(topLeadingButtonLabel)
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
public struct TileEdgeHighlightPresetErrorBannerView: View {
    public let error: TileEdgeHighlightPresetError
    public let onReset: (() -> Void)?

    public init(error: TileEdgeHighlightPresetError, onReset: (() -> Void)? = nil) {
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
