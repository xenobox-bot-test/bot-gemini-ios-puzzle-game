import Foundation

public enum BoardSoftBorderStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case hairline
    case soft
    case plush

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .hairline:
            return "Hairline"
        case .soft:
            return "Soft"
        case .plush:
            return "Plush"
        }
    }

    public var borderWidth: Double {
        switch self {
        case .off:
            return 0.0
        case .hairline:
            return 1.0
        case .soft:
            return 2.0
        case .plush:
            return 3.0
        }
    }
}

public struct BoardSoftBorderPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardSoftBorderStyle
    public let highlightActiveBoard: Bool
    public let dimWhenPaused: Bool

    public init(
        style: BoardSoftBorderStyle = .hairline,
        highlightActiveBoard: Bool = true,
        dimWhenPaused: Bool = true
    ) {
        self.style = style
        self.highlightActiveBoard = highlightActiveBoard
        self.dimWhenPaused = dimWhenPaused
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveBorderWidth(isActivePlay: Bool = false, isPaused: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.borderWidth
        if highlightActiveBoard && isActivePlay {
            value *= 1.15
        }
        if dimWhenPaused && isPaused {
            value *= 0.65
        }
        return min(max(value, 0.0), 6.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if highlightActiveBoard {
            suffixes.append("active-highlight")
        }
        if dimWhenPaused {
            suffixes.append("pause-dim")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardSoftBorderPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board soft border preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board soft border preset changes. Please try again."
        }
    }
}

public protocol BoardSoftBorderPresetStore {
    func load() throws -> BoardSoftBorderPresetSnapshot
    func save(_ snapshot: BoardSoftBorderPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardSoftBorderPresetStore: BoardSoftBorderPresetStore {
    private var snapshot: BoardSoftBorderPresetSnapshot

    public init(initialSnapshot: BoardSoftBorderPresetSnapshot = BoardSoftBorderPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardSoftBorderPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardSoftBorderPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardSoftBorderPresetSnapshot()
    }
}

public final class UserDefaultsBoardSoftBorderPresetStore: BoardSoftBorderPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_soft_border_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardSoftBorderPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardSoftBorderPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardSoftBorderPresetSnapshot.self, from: data)
        } catch {
            throw BoardSoftBorderPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardSoftBorderPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardSoftBorderPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardSoftBorderPresetController {
    private let store: BoardSoftBorderPresetStore
    public private(set) var snapshot: BoardSoftBorderPresetSnapshot
    public private(set) var lastError: BoardSoftBorderPresetError?

    public init(store: BoardSoftBorderPresetStore = InMemoryBoardSoftBorderPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardSoftBorderPresetError {
            self.snapshot = BoardSoftBorderPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardSoftBorderPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardSoftBorderStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardSoftBorderPresetSnapshot(
            style: style,
            highlightActiveBoard: snapshot.highlightActiveBoard,
            dimWhenPaused: snapshot.dimWhenPaused
        )
        return persist(next)
    }

    @discardableResult
    public func setHighlightActiveBoard(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.highlightActiveBoard != enabled else {
            return false
        }
        let next = BoardSoftBorderPresetSnapshot(
            style: snapshot.style,
            highlightActiveBoard: enabled,
            dimWhenPaused: snapshot.dimWhenPaused
        )
        return persist(next)
    }

    @discardableResult
    public func setDimWhenPaused(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.dimWhenPaused != enabled else {
            return false
        }
        let next = BoardSoftBorderPresetSnapshot(
            style: snapshot.style,
            highlightActiveBoard: snapshot.highlightActiveBoard,
            dimWhenPaused: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardSoftBorderPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardSoftBorderPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardSoftBorderPresetError {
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

public enum BoardSoftBorderPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardSoftBorderPresetCardView: View {
    public let snapshot: BoardSoftBorderPresetSnapshot
    public let onSelectStyle: ((BoardSoftBorderStyle) -> Void)?
    public let onToggleHighlightActiveBoard: (() -> Void)?
    public let onToggleDimWhenPaused: (() -> Void)?

    public init(
        snapshot: BoardSoftBorderPresetSnapshot,
        onSelectStyle: ((BoardSoftBorderStyle) -> Void)? = nil,
        onToggleHighlightActiveBoard: (() -> Void)? = nil,
        onToggleDimWhenPaused: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleHighlightActiveBoard = onToggleHighlightActiveBoard
        self.onToggleDimWhenPaused = onToggleDimWhenPaused
    }

    public var visualState: BoardSoftBorderPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .hairline:
            return .light
        case .soft, .plush:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Active Highlight: Disabled"
        }
        return snapshot.highlightActiveBoard ? "Active Highlight: On" : "Active Highlight: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Pause Dim: Disabled"
        }
        return snapshot.dimWhenPaused ? "Pause Dim: On" : "Pause Dim: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board soft border: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.highlightActiveBoard {
            parts.append("Highlighted on active play")
        }
        if snapshot.dimWhenPaused {
            parts.append("Dimmed while paused")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Soft Border")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardSoftBorderStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleHighlightActiveBoard?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleDimWhenPaused?() }) {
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
public struct BoardSoftBorderPresetErrorBannerView: View {
    public let error: BoardSoftBorderPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardSoftBorderPresetError, onReset: (() -> Void)? = nil) {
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
