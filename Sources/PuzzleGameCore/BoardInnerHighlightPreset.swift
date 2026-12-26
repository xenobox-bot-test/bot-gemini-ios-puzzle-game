import Foundation

public enum BoardInnerHighlightOption: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case hairline
    case bevel
    case sheen

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .hairline:
            return "Hairline"
        case .bevel:
            return "Bevel"
        case .sheen:
            return "Sheen"
        }
    }

    public var opacityLevel: Double {
        switch self {
        case .none:
            return 0.0
        case .hairline:
            return 0.14
        case .bevel:
            return 0.24
        case .sheen:
            return 0.34
        }
    }
}

public struct BoardInnerHighlightPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardInnerHighlightOption
    public let softenInDarkMode: Bool
    public let topEdgeOnly: Bool

    public init(
        style: BoardInnerHighlightOption = .hairline,
        softenInDarkMode: Bool = true,
        topEdgeOnly: Bool = true
    ) {
        self.style = style
        self.softenInDarkMode = softenInDarkMode
        self.topEdgeOnly = topEdgeOnly
    }

    public var isEnabled: Bool {
        style != .none
    }

    public func effectiveOpacity(isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if softenInDarkMode && isDarkMode {
            return max(0.05, style.opacityLevel * 0.5)
        }
        return style.opacityLevel
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "None"
        }
        var suffixes: [String] = []
        if softenInDarkMode {
            suffixes.append("dark-soft")
        }
        if topEdgeOnly {
            suffixes.append("top-edge")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardInnerHighlightPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board inner highlight preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board inner highlight preset changes. Please try again."
        }
    }
}

public protocol BoardInnerHighlightPresetStore {
    func load() throws -> BoardInnerHighlightPresetSnapshot
    func save(_ snapshot: BoardInnerHighlightPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardInnerHighlightPresetStore: BoardInnerHighlightPresetStore {
    private var snapshot: BoardInnerHighlightPresetSnapshot

    public init(initialSnapshot: BoardInnerHighlightPresetSnapshot = BoardInnerHighlightPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardInnerHighlightPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardInnerHighlightPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardInnerHighlightPresetSnapshot()
    }
}

public final class UserDefaultsBoardInnerHighlightPresetStore: BoardInnerHighlightPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_inner_highlight_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardInnerHighlightPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardInnerHighlightPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardInnerHighlightPresetSnapshot.self, from: data)
        } catch {
            throw BoardInnerHighlightPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardInnerHighlightPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardInnerHighlightPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardInnerHighlightPresetController {
    private let store: BoardInnerHighlightPresetStore
    public private(set) var snapshot: BoardInnerHighlightPresetSnapshot
    public private(set) var lastError: BoardInnerHighlightPresetError?

    public init(store: BoardInnerHighlightPresetStore = InMemoryBoardInnerHighlightPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardInnerHighlightPresetError {
            self.snapshot = BoardInnerHighlightPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardInnerHighlightPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardInnerHighlightOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardInnerHighlightPresetSnapshot(
            style: style,
            softenInDarkMode: snapshot.softenInDarkMode,
            topEdgeOnly: snapshot.topEdgeOnly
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
        let next = BoardInnerHighlightPresetSnapshot(
            style: snapshot.style,
            softenInDarkMode: enabled,
            topEdgeOnly: snapshot.topEdgeOnly
        )
        return persist(next)
    }

    @discardableResult
    public func setTopEdgeOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.topEdgeOnly != enabled else {
            return false
        }
        let next = BoardInnerHighlightPresetSnapshot(
            style: snapshot.style,
            softenInDarkMode: snapshot.softenInDarkMode,
            topEdgeOnly: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardInnerHighlightPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardInnerHighlightPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardInnerHighlightPresetError {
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

public enum BoardInnerHighlightPresetVisualState: Equatable, Sendable {
    case off
    case crisp
    case glossy
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardInnerHighlightPresetCardView: View {
    public let snapshot: BoardInnerHighlightPresetSnapshot
    public let onSelectStyle: ((BoardInnerHighlightOption) -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?
    public let onToggleTopEdgeOnly: (() -> Void)?

    public init(
        snapshot: BoardInnerHighlightPresetSnapshot,
        onSelectStyle: ((BoardInnerHighlightOption) -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTopEdgeOnly: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
        self.onToggleTopEdgeOnly = onToggleTopEdgeOnly
    }

    public var visualState: BoardInnerHighlightPresetVisualState {
        switch snapshot.style {
        case .none:
            return .off
        case .hairline:
            return .crisp
        case .bevel, .sheen:
            return .glossy
        }
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var topEdgeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Top Edge Only: Disabled"
        }
        return snapshot.topEdgeOnly ? "Top Edge Only: On" : "Top Edge Only: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board inner highlight: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        if snapshot.topEdgeOnly {
            parts.append("Top edge only")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Inner Highlight")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardInnerHighlightOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(darkSoftButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleTopEdgeOnly?() }) {
                    Text(topEdgeButtonLabel)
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
public struct BoardInnerHighlightPresetErrorBannerView: View {
    public let error: BoardInnerHighlightPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardInnerHighlightPresetError, onReset: (() -> Void)? = nil) {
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
