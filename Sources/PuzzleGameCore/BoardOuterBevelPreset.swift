import Foundation

public enum BoardOuterBevelStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case thin
    case medium
    case deep

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .thin:
            return "Thin"
        case .medium:
            return "Medium"
        case .deep:
            return "Deep"
        }
    }

    public var bevelWidth: Double {
        switch self {
        case .off:
            return 0.0
        case .thin:
            return 1.5
        case .medium:
            return 3.0
        case .deep:
            return 4.5
        }
    }
}

public struct BoardOuterBevelPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardOuterBevelStyle
    public let emphasizeInFocusMode: Bool
    public let softenInDarkMode: Bool

    public init(
        style: BoardOuterBevelStyle = .thin,
        emphasizeInFocusMode: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.emphasizeInFocusMode = emphasizeInFocusMode
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveBevelWidth(isFocusMode: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.bevelWidth
        if emphasizeInFocusMode && isFocusMode {
            value *= 1.2
        }
        if softenInDarkMode && isDarkMode {
            value *= 0.65
        }
        return min(max(value, 0.0), 8.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if emphasizeInFocusMode {
            suffixes.append("focus-boost")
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

public enum BoardOuterBevelPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board outer bevel preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board outer bevel preset changes. Please try again."
        }
    }
}

public protocol BoardOuterBevelPresetStore {
    func load() throws -> BoardOuterBevelPresetSnapshot
    func save(_ snapshot: BoardOuterBevelPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardOuterBevelPresetStore: BoardOuterBevelPresetStore {
    private var snapshot: BoardOuterBevelPresetSnapshot

    public init(initialSnapshot: BoardOuterBevelPresetSnapshot = BoardOuterBevelPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardOuterBevelPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardOuterBevelPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardOuterBevelPresetSnapshot()
    }
}

public final class UserDefaultsBoardOuterBevelPresetStore: BoardOuterBevelPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_outer_bevel_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardOuterBevelPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardOuterBevelPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardOuterBevelPresetSnapshot.self, from: data)
        } catch {
            throw BoardOuterBevelPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardOuterBevelPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardOuterBevelPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardOuterBevelPresetController {
    private let store: BoardOuterBevelPresetStore
    public private(set) var snapshot: BoardOuterBevelPresetSnapshot
    public private(set) var lastError: BoardOuterBevelPresetError?

    public init(store: BoardOuterBevelPresetStore = InMemoryBoardOuterBevelPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardOuterBevelPresetError {
            self.snapshot = BoardOuterBevelPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardOuterBevelPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardOuterBevelStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardOuterBevelPresetSnapshot(
            style: style,
            emphasizeInFocusMode: snapshot.emphasizeInFocusMode,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setEmphasizeInFocusMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.emphasizeInFocusMode != enabled else {
            return false
        }
        let next = BoardOuterBevelPresetSnapshot(
            style: snapshot.style,
            emphasizeInFocusMode: enabled,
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
        let next = BoardOuterBevelPresetSnapshot(
            style: snapshot.style,
            emphasizeInFocusMode: snapshot.emphasizeInFocusMode,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardOuterBevelPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardOuterBevelPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardOuterBevelPresetError {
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

public enum BoardOuterBevelPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardOuterBevelPresetCardView: View {
    public let snapshot: BoardOuterBevelPresetSnapshot
    public let onSelectStyle: ((BoardOuterBevelStyle) -> Void)?
    public let onToggleEmphasizeInFocusMode: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardOuterBevelPresetSnapshot,
        onSelectStyle: ((BoardOuterBevelStyle) -> Void)? = nil,
        onToggleEmphasizeInFocusMode: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleEmphasizeInFocusMode = onToggleEmphasizeInFocusMode
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: BoardOuterBevelPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .thin:
            return .light
        case .medium, .deep:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Focus Boost: Disabled"
        }
        return snapshot.emphasizeInFocusMode ? "Focus Boost: On" : "Focus Boost: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board outer bevel: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.emphasizeInFocusMode {
            parts.append("Emphasized in focus mode")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Outer Bevel")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardOuterBevelStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleEmphasizeInFocusMode?() }) {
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
public struct BoardOuterBevelPresetErrorBannerView: View {
    public let error: BoardOuterBevelPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardOuterBevelPresetError, onReset: (() -> Void)? = nil) {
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
