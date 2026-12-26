import Foundation

public enum BoardPanelTintStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case warm
    case cool

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .warm:
            return "Warm"
        case .cool:
            return "Cool"
        }
    }

    public var tintOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .subtle:
            return 0.08
        case .warm:
            return 0.16
        case .cool:
            return 0.24
        }
    }
}

public struct BoardPanelTintPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardPanelTintStyle
    public let matchBoardTheme: Bool
    public let softenInDarkMode: Bool

    public init(
        style: BoardPanelTintStyle = .subtle,
        matchBoardTheme: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.matchBoardTheme = matchBoardTheme
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveTintOpacity(isExpanded: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.tintOpacity
        if matchBoardTheme && isExpanded {
            value *= 1.1
        }
        if softenInDarkMode && isDarkMode {
            value *= 0.65
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if matchBoardTheme {
            suffixes.append("theme")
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

public enum BoardPanelTintPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board panel tint preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board panel tint preset changes. Please try again."
        }
    }
}

public protocol BoardPanelTintPresetStore {
    func load() throws -> BoardPanelTintPresetSnapshot
    func save(_ snapshot: BoardPanelTintPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardPanelTintPresetStore: BoardPanelTintPresetStore {
    private var snapshot: BoardPanelTintPresetSnapshot

    public init(initialSnapshot: BoardPanelTintPresetSnapshot = BoardPanelTintPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardPanelTintPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardPanelTintPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardPanelTintPresetSnapshot()
    }
}

public final class UserDefaultsBoardPanelTintPresetStore: BoardPanelTintPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_panel_tint_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardPanelTintPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardPanelTintPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardPanelTintPresetSnapshot.self, from: data)
        } catch {
            throw BoardPanelTintPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardPanelTintPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardPanelTintPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardPanelTintPresetController {
    private let store: BoardPanelTintPresetStore
    public private(set) var snapshot: BoardPanelTintPresetSnapshot
    public private(set) var lastError: BoardPanelTintPresetError?

    public init(store: BoardPanelTintPresetStore = InMemoryBoardPanelTintPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardPanelTintPresetError {
            self.snapshot = BoardPanelTintPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardPanelTintPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardPanelTintStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardPanelTintPresetSnapshot(
            style: style,
            matchBoardTheme: snapshot.matchBoardTheme,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setMatchBoardTheme(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.matchBoardTheme != enabled else {
            return false
        }
        let next = BoardPanelTintPresetSnapshot(
            style: snapshot.style,
            matchBoardTheme: enabled,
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
        let next = BoardPanelTintPresetSnapshot(
            style: snapshot.style,
            matchBoardTheme: snapshot.matchBoardTheme,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardPanelTintPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardPanelTintPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardPanelTintPresetError {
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

public enum BoardPanelTintPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardPanelTintPresetCardView: View {
    public let snapshot: BoardPanelTintPresetSnapshot
    public let onSelectStyle: ((BoardPanelTintStyle) -> Void)?
    public let onToggleMatchBoardTheme: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardPanelTintPresetSnapshot,
        onSelectStyle: ((BoardPanelTintStyle) -> Void)? = nil,
        onToggleMatchBoardTheme: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleMatchBoardTheme = onToggleMatchBoardTheme
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: BoardPanelTintPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .subtle:
            return .light
        case .warm, .cool:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Theme Match: Disabled"
        }
        return snapshot.matchBoardTheme ? "Theme Match: On" : "Theme Match: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board panel tint: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.matchBoardTheme {
            parts.append("Matched to board theme")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Panel Tint")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardPanelTintStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleMatchBoardTheme?() }) {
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
public struct BoardPanelTintPresetErrorBannerView: View {
    public let error: BoardPanelTintPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardPanelTintPresetError, onReset: (() -> Void)? = nil) {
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
