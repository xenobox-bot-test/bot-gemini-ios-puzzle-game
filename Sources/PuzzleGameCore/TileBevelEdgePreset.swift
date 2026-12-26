import Foundation

public enum TileBevelEdgeStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case crisp
    case rounded
    case sculpted

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .crisp:
            return "Crisp"
        case .rounded:
            return "Rounded"
        case .sculpted:
            return "Sculpted"
        }
    }

    public var bevelStrength: Double {
        switch self {
        case .off:
            return 0.0
        case .crisp:
            return 0.1
        case .rounded:
            return 0.2
        case .sculpted:
            return 0.3
        }
    }
}

public struct TileBevelEdgePresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileBevelEdgeStyle
    public let highlightTopEdge: Bool
    public let softenInDarkMode: Bool

    public init(
        style: TileBevelEdgeStyle = .crisp,
        highlightTopEdge: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.highlightTopEdge = highlightTopEdge
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveBevelStrength(isExpanded: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.bevelStrength
        if highlightTopEdge && isExpanded {
            value *= 1.1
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
        if highlightTopEdge {
            suffixes.append("top-lit")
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

public enum TileBevelEdgePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile bevel edge preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile bevel edge preset changes. Please try again."
        }
    }
}

public protocol TileBevelEdgePresetStore {
    func load() throws -> TileBevelEdgePresetSnapshot
    func save(_ snapshot: TileBevelEdgePresetSnapshot) throws
    func clear()
}

public final class InMemoryTileBevelEdgePresetStore: TileBevelEdgePresetStore {
    private var snapshot: TileBevelEdgePresetSnapshot

    public init(initialSnapshot: TileBevelEdgePresetSnapshot = TileBevelEdgePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileBevelEdgePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileBevelEdgePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileBevelEdgePresetSnapshot()
    }
}

public final class UserDefaultsTileBevelEdgePresetStore: TileBevelEdgePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_bevel_edge_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileBevelEdgePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileBevelEdgePresetSnapshot()
        }
        do {
            return try decoder.decode(TileBevelEdgePresetSnapshot.self, from: data)
        } catch {
            throw TileBevelEdgePresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileBevelEdgePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileBevelEdgePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileBevelEdgePresetController {
    private let store: TileBevelEdgePresetStore
    public private(set) var snapshot: TileBevelEdgePresetSnapshot
    public private(set) var lastError: TileBevelEdgePresetError?

    public init(store: TileBevelEdgePresetStore = InMemoryTileBevelEdgePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileBevelEdgePresetError {
            self.snapshot = TileBevelEdgePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileBevelEdgePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileBevelEdgeStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileBevelEdgePresetSnapshot(
            style: style,
            highlightTopEdge: snapshot.highlightTopEdge,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setHighlightTopEdge(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.highlightTopEdge != enabled else {
            return false
        }
        let next = TileBevelEdgePresetSnapshot(
            style: snapshot.style,
            highlightTopEdge: enabled,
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
        let next = TileBevelEdgePresetSnapshot(
            style: snapshot.style,
            highlightTopEdge: snapshot.highlightTopEdge,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileBevelEdgePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileBevelEdgePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileBevelEdgePresetError {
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

public enum TileBevelEdgePresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileBevelEdgePresetCardView: View {
    public let snapshot: TileBevelEdgePresetSnapshot
    public let onSelectStyle: ((TileBevelEdgeStyle) -> Void)?
    public let onToggleHighlightTopEdge: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileBevelEdgePresetSnapshot,
        onSelectStyle: ((TileBevelEdgeStyle) -> Void)? = nil,
        onToggleHighlightTopEdge: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleHighlightTopEdge = onToggleHighlightTopEdge
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileBevelEdgePresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .crisp:
            return .light
        case .rounded, .sculpted:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Top Highlight: Disabled"
        }
        return snapshot.highlightTopEdge ? "Top Highlight: On" : "Top Highlight: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile bevel edge: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.highlightTopEdge {
            parts.append("Top edge highlighted")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Bevel Edge")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileBevelEdgeStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleHighlightTopEdge?() }) {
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
public struct TileBevelEdgePresetErrorBannerView: View {
    public let error: TileBevelEdgePresetError
    public let onReset: (() -> Void)?

    public init(error: TileBevelEdgePresetError, onReset: (() -> Void)? = nil) {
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
