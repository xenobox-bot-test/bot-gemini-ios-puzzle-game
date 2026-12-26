import Foundation

public enum BoardSurfaceGrainStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case fine
    case paper
    case stone

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .fine:
            return "Fine"
        case .paper:
            return "Paper"
        case .stone:
            return "Stone"
        }
    }

    public var grainOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .fine:
            return 0.06
        case .paper:
            return 0.14
        case .stone:
            return 0.24
        }
    }
}

public struct BoardSurfaceGrainPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardSurfaceGrainStyle
    public let matchBoardTheme: Bool
    public let softenInDarkMode: Bool

    public init(
        style: BoardSurfaceGrainStyle = .fine,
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

    public func effectiveGrainOpacity(isExpanded: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.grainOpacity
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

public enum BoardSurfaceGrainPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board surface grain preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board surface grain preset changes. Please try again."
        }
    }
}

public protocol BoardSurfaceGrainPresetStore {
    func load() throws -> BoardSurfaceGrainPresetSnapshot
    func save(_ snapshot: BoardSurfaceGrainPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardSurfaceGrainPresetStore: BoardSurfaceGrainPresetStore {
    private var snapshot: BoardSurfaceGrainPresetSnapshot

    public init(initialSnapshot: BoardSurfaceGrainPresetSnapshot = BoardSurfaceGrainPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardSurfaceGrainPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardSurfaceGrainPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardSurfaceGrainPresetSnapshot()
    }
}

public final class UserDefaultsBoardSurfaceGrainPresetStore: BoardSurfaceGrainPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_surface_grain_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardSurfaceGrainPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardSurfaceGrainPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardSurfaceGrainPresetSnapshot.self, from: data)
        } catch {
            throw BoardSurfaceGrainPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardSurfaceGrainPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardSurfaceGrainPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardSurfaceGrainPresetController {
    private let store: BoardSurfaceGrainPresetStore
    public private(set) var snapshot: BoardSurfaceGrainPresetSnapshot
    public private(set) var lastError: BoardSurfaceGrainPresetError?

    public init(store: BoardSurfaceGrainPresetStore = InMemoryBoardSurfaceGrainPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardSurfaceGrainPresetError {
            self.snapshot = BoardSurfaceGrainPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardSurfaceGrainPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardSurfaceGrainStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardSurfaceGrainPresetSnapshot(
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
        let next = BoardSurfaceGrainPresetSnapshot(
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
        let next = BoardSurfaceGrainPresetSnapshot(
            style: snapshot.style,
            matchBoardTheme: snapshot.matchBoardTheme,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardSurfaceGrainPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardSurfaceGrainPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardSurfaceGrainPresetError {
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

public enum BoardSurfaceGrainPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardSurfaceGrainPresetCardView: View {
    public let snapshot: BoardSurfaceGrainPresetSnapshot
    public let onSelectStyle: ((BoardSurfaceGrainStyle) -> Void)?
    public let onToggleMatchBoardTheme: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardSurfaceGrainPresetSnapshot,
        onSelectStyle: ((BoardSurfaceGrainStyle) -> Void)? = nil,
        onToggleMatchBoardTheme: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleMatchBoardTheme = onToggleMatchBoardTheme
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: BoardSurfaceGrainPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .fine:
            return .light
        case .paper, .stone:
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
        var parts = ["Board surface grain: \(snapshot.statusLabel)"]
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
                Text("Board Surface Grain")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardSurfaceGrainStyle.allCases, id: \.self) { style in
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
public struct BoardSurfaceGrainPresetErrorBannerView: View {
    public let error: BoardSurfaceGrainPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardSurfaceGrainPresetError, onReset: (() -> Void)? = nil) {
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
