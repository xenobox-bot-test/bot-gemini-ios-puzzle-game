import Foundation

public enum TileCornerGlossStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case satin
    case sheen
    case crystal

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .satin:
            return "Satin"
        case .sheen:
            return "Sheen"
        case .crystal:
            return "Crystal"
        }
    }

    public var peakOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .satin:
            return 0.14
        case .sheen:
            return 0.24
        case .crystal:
            return 0.36
        }
    }
}

public struct TileCornerGlossPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileCornerGlossStyle
    public let reduceInDarkMode: Bool
    public let highlightTopCornerOnly: Bool

    public init(
        style: TileCornerGlossStyle = .satin,
        reduceInDarkMode: Bool = true,
        highlightTopCornerOnly: Bool = true
    ) {
        self.style = style
        self.reduceInDarkMode = reduceInDarkMode
        self.highlightTopCornerOnly = highlightTopCornerOnly
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectivePeakOpacity(isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if reduceInDarkMode && isDarkMode {
            return style.peakOpacity * 0.5
        }
        return style.peakOpacity
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if reduceInDarkMode {
            suffixes.append("dark-soft")
        }
        if highlightTopCornerOnly {
            suffixes.append("top-corner")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileCornerGlossPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile corner gloss preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile corner gloss preset changes. Please try again."
        }
    }
}

public protocol TileCornerGlossPresetStore {
    func load() throws -> TileCornerGlossPresetSnapshot
    func save(_ snapshot: TileCornerGlossPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileCornerGlossPresetStore: TileCornerGlossPresetStore {
    private var snapshot: TileCornerGlossPresetSnapshot

    public init(initialSnapshot: TileCornerGlossPresetSnapshot = TileCornerGlossPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileCornerGlossPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileCornerGlossPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileCornerGlossPresetSnapshot()
    }
}

public final class UserDefaultsTileCornerGlossPresetStore: TileCornerGlossPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_corner_gloss_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileCornerGlossPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileCornerGlossPresetSnapshot()
        }
        do {
            return try decoder.decode(TileCornerGlossPresetSnapshot.self, from: data)
        } catch {
            throw TileCornerGlossPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileCornerGlossPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileCornerGlossPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileCornerGlossPresetController {
    private let store: TileCornerGlossPresetStore
    public private(set) var snapshot: TileCornerGlossPresetSnapshot
    public private(set) var lastError: TileCornerGlossPresetError?

    public init(store: TileCornerGlossPresetStore = InMemoryTileCornerGlossPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileCornerGlossPresetError {
            self.snapshot = TileCornerGlossPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileCornerGlossPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileCornerGlossStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileCornerGlossPresetSnapshot(
            style: style,
            reduceInDarkMode: snapshot.reduceInDarkMode,
            highlightTopCornerOnly: snapshot.highlightTopCornerOnly
        )
        return persist(next)
    }

    @discardableResult
    public func setReduceInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.reduceInDarkMode != enabled else {
            return false
        }
        let next = TileCornerGlossPresetSnapshot(
            style: snapshot.style,
            reduceInDarkMode: enabled,
            highlightTopCornerOnly: snapshot.highlightTopCornerOnly
        )
        return persist(next)
    }

    @discardableResult
    public func setHighlightTopCornerOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.highlightTopCornerOnly != enabled else {
            return false
        }
        let next = TileCornerGlossPresetSnapshot(
            style: snapshot.style,
            reduceInDarkMode: snapshot.reduceInDarkMode,
            highlightTopCornerOnly: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileCornerGlossPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileCornerGlossPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileCornerGlossPresetError {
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

public enum TileCornerGlossPresetVisualState: Equatable, Sendable {
    case matte
    case subtle
    case glossy
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileCornerGlossPresetCardView: View {
    public let snapshot: TileCornerGlossPresetSnapshot
    public let onSelectStyle: ((TileCornerGlossStyle) -> Void)?
    public let onToggleReduceInDarkMode: (() -> Void)?
    public let onToggleHighlightTopCornerOnly: (() -> Void)?

    public init(
        snapshot: TileCornerGlossPresetSnapshot,
        onSelectStyle: ((TileCornerGlossStyle) -> Void)? = nil,
        onToggleReduceInDarkMode: (() -> Void)? = nil,
        onToggleHighlightTopCornerOnly: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleReduceInDarkMode = onToggleReduceInDarkMode
        self.onToggleHighlightTopCornerOnly = onToggleHighlightTopCornerOnly
    }

    public var visualState: TileCornerGlossPresetVisualState {
        switch snapshot.style {
        case .off:
            return .matte
        case .satin:
            return .subtle
        case .sheen, .crystal:
            return .glossy
        }
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.reduceInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var topCornerButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Top Corner Only: Disabled"
        }
        return snapshot.highlightTopCornerOnly ? "Top Corner Only: On" : "Top Corner Only: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile corner gloss: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.reduceInDarkMode {
            parts.append("Reduced in dark mode")
        }
        if snapshot.highlightTopCornerOnly {
            parts.append("Applied to top corner only")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Corner Gloss")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileCornerGlossStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleReduceInDarkMode?() }) {
                    Text(darkSoftButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleHighlightTopCornerOnly?() }) {
                    Text(topCornerButtonLabel)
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
public struct TileCornerGlossPresetErrorBannerView: View {
    public let error: TileCornerGlossPresetError
    public let onReset: (() -> Void)?

    public init(error: TileCornerGlossPresetError, onReset: (() -> Void)? = nil) {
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
