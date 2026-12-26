import Foundation

public enum BoardFrameGlowLevel: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case dim
    case moderate
    case vivid

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .dim:
            return "Dim"
        case .moderate:
            return "Moderate"
        case .vivid:
            return "Vivid"
        }
    }

    public var spreadPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .dim:
            return 4.0
        case .moderate:
            return 8.0
        case .vivid:
            return 14.0
        }
    }
}

public struct BoardFrameGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let level: BoardFrameGlowLevel
    public let tintWithTheme: Bool
    public let suppressInFocusMode: Bool

    public init(
        level: BoardFrameGlowLevel = .dim,
        tintWithTheme: Bool = true,
        suppressInFocusMode: Bool = true
    ) {
        self.level = level
        self.tintWithTheme = tintWithTheme
        self.suppressInFocusMode = suppressInFocusMode
    }

    public var isEnabled: Bool {
        level != .off
    }

    public func effectiveSpreadPoints(isFocusMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if suppressInFocusMode && isFocusMode {
            return 0.0
        }
        return level.spreadPoints
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if tintWithTheme {
            suffixes.append("themed")
        }
        if suppressInFocusMode {
            suffixes.append("focus-off")
        }
        if suffixes.isEmpty {
            return level.displayName
        }
        return "\(level.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardFrameGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board frame glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board frame glow preset changes. Please try again."
        }
    }
}

public protocol BoardFrameGlowPresetStore {
    func load() throws -> BoardFrameGlowPresetSnapshot
    func save(_ snapshot: BoardFrameGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardFrameGlowPresetStore: BoardFrameGlowPresetStore {
    private var snapshot: BoardFrameGlowPresetSnapshot

    public init(initialSnapshot: BoardFrameGlowPresetSnapshot = BoardFrameGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardFrameGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardFrameGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardFrameGlowPresetSnapshot()
    }
}

public final class UserDefaultsBoardFrameGlowPresetStore: BoardFrameGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_frame_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardFrameGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardFrameGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardFrameGlowPresetSnapshot.self, from: data)
        } catch {
            throw BoardFrameGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardFrameGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardFrameGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardFrameGlowPresetController {
    private let store: BoardFrameGlowPresetStore
    public private(set) var snapshot: BoardFrameGlowPresetSnapshot
    public private(set) var lastError: BoardFrameGlowPresetError?

    public init(store: BoardFrameGlowPresetStore = InMemoryBoardFrameGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardFrameGlowPresetError {
            self.snapshot = BoardFrameGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardFrameGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectLevel(_ level: BoardFrameGlowLevel) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.level != level else {
            return false
        }
        let next = BoardFrameGlowPresetSnapshot(
            level: level,
            tintWithTheme: snapshot.tintWithTheme,
            suppressInFocusMode: snapshot.suppressInFocusMode
        )
        return persist(next)
    }

    @discardableResult
    public func setTintWithTheme(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.tintWithTheme != enabled else {
            return false
        }
        let next = BoardFrameGlowPresetSnapshot(
            level: snapshot.level,
            tintWithTheme: enabled,
            suppressInFocusMode: snapshot.suppressInFocusMode
        )
        return persist(next)
    }

    @discardableResult
    public func setSuppressInFocusMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.suppressInFocusMode != enabled else {
            return false
        }
        let next = BoardFrameGlowPresetSnapshot(
            level: snapshot.level,
            tintWithTheme: snapshot.tintWithTheme,
            suppressInFocusMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardFrameGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardFrameGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardFrameGlowPresetError {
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

public enum BoardFrameGlowPresetVisualState: Equatable, Sendable {
    case off
    case gentle
    case bold
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardFrameGlowPresetCardView: View {
    public let snapshot: BoardFrameGlowPresetSnapshot
    public let onSelectLevel: ((BoardFrameGlowLevel) -> Void)?
    public let onToggleTintWithTheme: (() -> Void)?
    public let onToggleSuppressInFocusMode: (() -> Void)?

    public init(
        snapshot: BoardFrameGlowPresetSnapshot,
        onSelectLevel: ((BoardFrameGlowLevel) -> Void)? = nil,
        onToggleTintWithTheme: (() -> Void)? = nil,
        onToggleSuppressInFocusMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectLevel = onSelectLevel
        self.onToggleTintWithTheme = onToggleTintWithTheme
        self.onToggleSuppressInFocusMode = onToggleSuppressInFocusMode
    }

    public var visualState: BoardFrameGlowPresetVisualState {
        switch snapshot.level {
        case .off:
            return .off
        case .dim, .moderate:
            return .gentle
        case .vivid:
            return .bold
        }
    }

    public var themeTintButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Theme Tint: Disabled"
        }
        return snapshot.tintWithTheme ? "Theme Tint: On" : "Theme Tint: Off"
    }

    public var focusSuppressButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Focus Suppress: Disabled"
        }
        return snapshot.suppressInFocusMode ? "Focus Suppress: On" : "Focus Suppress: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board frame glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.tintWithTheme {
            parts.append("Tinted with active theme")
        }
        if snapshot.suppressInFocusMode {
            parts.append("Suppressed in focus mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Frame Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardFrameGlowLevel.allCases, id: \.self) { level in
                    Button(action: { onSelectLevel?(level) }) {
                        Text(level.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleTintWithTheme?() }) {
                    Text(themeTintButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSuppressInFocusMode?() }) {
                    Text(focusSuppressButtonLabel)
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
public struct BoardFrameGlowPresetErrorBannerView: View {
    public let error: BoardFrameGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardFrameGlowPresetError, onReset: (() -> Void)? = nil) {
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
