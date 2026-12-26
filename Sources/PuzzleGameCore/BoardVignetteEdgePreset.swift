import Foundation

public enum BoardVignetteEdgeStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case medium
    case dramatic

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .medium:
            return "Medium"
        case .dramatic:
            return "Dramatic"
        }
    }

    public var vignetteStrength: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 0.1
        case .medium:
            return 0.22
        case .dramatic:
            return 0.36
        }
    }
}

public struct BoardVignetteEdgePresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardVignetteEdgeStyle
    public let matchBoardTheme: Bool
    public let softenInDarkMode: Bool

    public init(
        style: BoardVignetteEdgeStyle = .soft,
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

    public func effectiveVignetteStrength(isExpanded: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.vignetteStrength
        if matchBoardTheme && isExpanded {
            value *= 1.15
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

public enum BoardVignetteEdgePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board vignette edge preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board vignette edge preset changes. Please try again."
        }
    }
}

public protocol BoardVignetteEdgePresetStore {
    func load() throws -> BoardVignetteEdgePresetSnapshot
    func save(_ snapshot: BoardVignetteEdgePresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardVignetteEdgePresetStore: BoardVignetteEdgePresetStore {
    private var snapshot: BoardVignetteEdgePresetSnapshot

    public init(initialSnapshot: BoardVignetteEdgePresetSnapshot = BoardVignetteEdgePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardVignetteEdgePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardVignetteEdgePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardVignetteEdgePresetSnapshot()
    }
}

public final class UserDefaultsBoardVignetteEdgePresetStore: BoardVignetteEdgePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_vignette_edge_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardVignetteEdgePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardVignetteEdgePresetSnapshot()
        }
        do {
            return try decoder.decode(BoardVignetteEdgePresetSnapshot.self, from: data)
        } catch {
            throw BoardVignetteEdgePresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardVignetteEdgePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardVignetteEdgePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardVignetteEdgePresetController {
    private let store: BoardVignetteEdgePresetStore
    public private(set) var snapshot: BoardVignetteEdgePresetSnapshot
    public private(set) var lastError: BoardVignetteEdgePresetError?

    public init(store: BoardVignetteEdgePresetStore = InMemoryBoardVignetteEdgePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardVignetteEdgePresetError {
            self.snapshot = BoardVignetteEdgePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardVignetteEdgePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardVignetteEdgeStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardVignetteEdgePresetSnapshot(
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
        let next = BoardVignetteEdgePresetSnapshot(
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
        let next = BoardVignetteEdgePresetSnapshot(
            style: snapshot.style,
            matchBoardTheme: snapshot.matchBoardTheme,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardVignetteEdgePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardVignetteEdgePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardVignetteEdgePresetError {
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

public enum BoardVignetteEdgePresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardVignetteEdgePresetCardView: View {
    public let snapshot: BoardVignetteEdgePresetSnapshot
    public let onSelectStyle: ((BoardVignetteEdgeStyle) -> Void)?
    public let onToggleMatchBoardTheme: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardVignetteEdgePresetSnapshot,
        onSelectStyle: ((BoardVignetteEdgeStyle) -> Void)? = nil,
        onToggleMatchBoardTheme: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleMatchBoardTheme = onToggleMatchBoardTheme
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: BoardVignetteEdgePresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .soft:
            return .light
        case .medium, .dramatic:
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
        var parts = ["Board vignette edge: \(snapshot.statusLabel)"]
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
                Text("Board Vignette Edge")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardVignetteEdgeStyle.allCases, id: \.self) { style in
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
public struct BoardVignetteEdgePresetErrorBannerView: View {
    public let error: BoardVignetteEdgePresetError
    public let onReset: (() -> Void)?

    public init(error: BoardVignetteEdgePresetError, onReset: (() -> Void)? = nil) {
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
