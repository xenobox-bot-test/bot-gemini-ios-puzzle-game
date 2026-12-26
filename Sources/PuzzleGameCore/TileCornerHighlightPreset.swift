import Foundation

public enum TileCornerHighlightStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case delicate
    case crisp
    case gleaming

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .delicate:
            return "Delicate"
        case .crisp:
            return "Crisp"
        case .gleaming:
            return "Gleaming"
        }
    }

    public var opacityLevel: Double {
        switch self {
        case .off:
            return 0.0
        case .delicate:
            return 0.14
        case .crisp:
            return 0.28
        case .gleaming:
            return 0.42
        }
    }
}

public struct TileCornerHighlightPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileCornerHighlightStyle
    public let topLeadingOnly: Bool
    public let softenInDarkMode: Bool

    public init(
        style: TileCornerHighlightStyle = .delicate,
        topLeadingOnly: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.topLeadingOnly = topLeadingOnly
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveOpacity(isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if softenInDarkMode && isDarkMode {
            return style.opacityLevel * 0.6
        }
        return style.opacityLevel
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if topLeadingOnly {
            suffixes.append("top-leading")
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

public enum TileCornerHighlightPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile corner highlight preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile corner highlight preset changes. Please try again."
        }
    }
}

public protocol TileCornerHighlightPresetStore {
    func load() throws -> TileCornerHighlightPresetSnapshot
    func save(_ snapshot: TileCornerHighlightPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileCornerHighlightPresetStore: TileCornerHighlightPresetStore {
    private var snapshot: TileCornerHighlightPresetSnapshot

    public init(initialSnapshot: TileCornerHighlightPresetSnapshot = TileCornerHighlightPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileCornerHighlightPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileCornerHighlightPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileCornerHighlightPresetSnapshot()
    }
}

public final class UserDefaultsTileCornerHighlightPresetStore: TileCornerHighlightPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_corner_highlight_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileCornerHighlightPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileCornerHighlightPresetSnapshot()
        }
        do {
            return try decoder.decode(TileCornerHighlightPresetSnapshot.self, from: data)
        } catch {
            throw TileCornerHighlightPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileCornerHighlightPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileCornerHighlightPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileCornerHighlightPresetController {
    private let store: TileCornerHighlightPresetStore
    public private(set) var snapshot: TileCornerHighlightPresetSnapshot
    public private(set) var lastError: TileCornerHighlightPresetError?

    public init(store: TileCornerHighlightPresetStore = InMemoryTileCornerHighlightPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileCornerHighlightPresetError {
            self.snapshot = TileCornerHighlightPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileCornerHighlightPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileCornerHighlightStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileCornerHighlightPresetSnapshot(
            style: style,
            topLeadingOnly: snapshot.topLeadingOnly,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setTopLeadingOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.topLeadingOnly != enabled else {
            return false
        }
        let next = TileCornerHighlightPresetSnapshot(
            style: snapshot.style,
            topLeadingOnly: enabled,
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
        let next = TileCornerHighlightPresetSnapshot(
            style: snapshot.style,
            topLeadingOnly: snapshot.topLeadingOnly,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileCornerHighlightPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileCornerHighlightPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileCornerHighlightPresetError {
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

public enum TileCornerHighlightPresetVisualState: Equatable, Sendable {
    case off
    case soft
    case bright
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileCornerHighlightPresetCardView: View {
    public let snapshot: TileCornerHighlightPresetSnapshot
    public let onSelectStyle: ((TileCornerHighlightStyle) -> Void)?
    public let onToggleTopLeadingOnly: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileCornerHighlightPresetSnapshot,
        onSelectStyle: ((TileCornerHighlightStyle) -> Void)? = nil,
        onToggleTopLeadingOnly: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleTopLeadingOnly = onToggleTopLeadingOnly
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileCornerHighlightPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .delicate:
            return .soft
        case .crisp, .gleaming:
            return .bright
        }
    }

    public var topLeadingButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Top Leading: Disabled"
        }
        return snapshot.topLeadingOnly ? "Top Leading: On" : "Top Leading: Off"
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile corner highlight: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.topLeadingOnly {
            parts.append("Applied to top leading corner only")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Corner Highlight")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileCornerHighlightStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleTopLeadingOnly?() }) {
                    Text(topLeadingButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(darkSoftButtonLabel)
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
public struct TileCornerHighlightPresetErrorBannerView: View {
    public let error: TileCornerHighlightPresetError
    public let onReset: (() -> Void)?

    public init(error: TileCornerHighlightPresetError, onReset: (() -> Void)? = nil) {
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
