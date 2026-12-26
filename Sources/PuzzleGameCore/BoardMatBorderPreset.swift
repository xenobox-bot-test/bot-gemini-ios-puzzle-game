import Foundation

public enum BoardMatBorderStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case slim
    case classic
    case framed

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .slim:
            return "Slim"
        case .classic:
            return "Classic"
        case .framed:
            return "Framed"
        }
    }

    public var matWidth: Double {
        switch self {
        case .off:
            return 0.0
        case .slim:
            return 4.0
        case .classic:
            return 8.0
        case .framed:
            return 12.0
        }
    }
}

public struct BoardMatBorderPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardMatBorderStyle
    public let expandOnLargeBoard: Bool
    public let muteInDarkMode: Bool

    public init(
        style: BoardMatBorderStyle = .slim,
        expandOnLargeBoard: Bool = true,
        muteInDarkMode: Bool = true
    ) {
        self.style = style
        self.expandOnLargeBoard = expandOnLargeBoard
        self.muteInDarkMode = muteInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveMatWidth(boardSize: Int = 4, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.matWidth
        if expandOnLargeBoard && boardSize >= 5 {
            value *= 1.15
        }
        if muteInDarkMode && isDarkMode {
            value *= 0.7
        }
        return min(max(value, 0.0), 16.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if expandOnLargeBoard {
            suffixes.append("large-expand")
        }
        if muteInDarkMode {
            suffixes.append("dark-mute")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardMatBorderPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board mat border preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board mat border preset changes. Please try again."
        }
    }
}

public protocol BoardMatBorderPresetStore {
    func load() throws -> BoardMatBorderPresetSnapshot
    func save(_ snapshot: BoardMatBorderPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardMatBorderPresetStore: BoardMatBorderPresetStore {
    private var snapshot: BoardMatBorderPresetSnapshot

    public init(initialSnapshot: BoardMatBorderPresetSnapshot = BoardMatBorderPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardMatBorderPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardMatBorderPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardMatBorderPresetSnapshot()
    }
}

public final class UserDefaultsBoardMatBorderPresetStore: BoardMatBorderPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_mat_border_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardMatBorderPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardMatBorderPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardMatBorderPresetSnapshot.self, from: data)
        } catch {
            throw BoardMatBorderPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardMatBorderPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardMatBorderPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardMatBorderPresetController {
    private let store: BoardMatBorderPresetStore
    public private(set) var snapshot: BoardMatBorderPresetSnapshot
    public private(set) var lastError: BoardMatBorderPresetError?

    public init(store: BoardMatBorderPresetStore = InMemoryBoardMatBorderPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardMatBorderPresetError {
            self.snapshot = BoardMatBorderPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardMatBorderPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardMatBorderStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardMatBorderPresetSnapshot(
            style: style,
            expandOnLargeBoard: snapshot.expandOnLargeBoard,
            muteInDarkMode: snapshot.muteInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setExpandOnLargeBoard(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.expandOnLargeBoard != enabled else {
            return false
        }
        let next = BoardMatBorderPresetSnapshot(
            style: snapshot.style,
            expandOnLargeBoard: enabled,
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
        let next = BoardMatBorderPresetSnapshot(
            style: snapshot.style,
            expandOnLargeBoard: snapshot.expandOnLargeBoard,
            muteInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardMatBorderPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardMatBorderPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardMatBorderPresetError {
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

public enum BoardMatBorderPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardMatBorderPresetCardView: View {
    public let snapshot: BoardMatBorderPresetSnapshot
    public let onSelectStyle: ((BoardMatBorderStyle) -> Void)?
    public let onToggleExpandOnLargeBoard: (() -> Void)?
    public let onToggleMuteInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardMatBorderPresetSnapshot,
        onSelectStyle: ((BoardMatBorderStyle) -> Void)? = nil,
        onToggleExpandOnLargeBoard: (() -> Void)? = nil,
        onToggleMuteInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleExpandOnLargeBoard = onToggleExpandOnLargeBoard
        self.onToggleMuteInDarkMode = onToggleMuteInDarkMode
    }

    public var visualState: BoardMatBorderPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .slim:
            return .light
        case .classic, .framed:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Large Board Expand: Disabled"
        }
        return snapshot.expandOnLargeBoard ? "Large Board Expand: On" : "Large Board Expand: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Mute: Disabled"
        }
        return snapshot.muteInDarkMode ? "Dark Mute: On" : "Dark Mute: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board mat border: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.expandOnLargeBoard {
            parts.append("Expanded on larger boards")
        }
        if snapshot.muteInDarkMode {
            parts.append("Muted in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Mat Border")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardMatBorderStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleExpandOnLargeBoard?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleMuteInDarkMode?() }) {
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
public struct BoardMatBorderPresetErrorBannerView: View {
    public let error: BoardMatBorderPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardMatBorderPresetError, onReset: (() -> Void)? = nil) {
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
