import Foundation

public enum BoardCornerBevelStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case crisp
    case pronounced

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .crisp:
            return "Crisp"
        case .pronounced:
            return "Pronounced"
        }
    }

    public var bevelWidthPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 1.0
        case .crisp:
            return 2.0
        case .pronounced:
            return 3.5
        }
    }
}

public struct BoardCornerBevelPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardCornerBevelStyle
    public let matchBoardTheme: Bool
    public let softenInDarkMode: Bool

    public init(
        style: BoardCornerBevelStyle = .soft,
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

    public func effectiveWidth(isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if softenInDarkMode && isDarkMode {
            return style.bevelWidthPoints * 0.7
        }
        return style.bevelWidthPoints
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if matchBoardTheme {
            suffixes.append("themed")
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

public enum BoardCornerBevelPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board corner bevel preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board corner bevel preset changes. Please try again."
        }
    }
}

public protocol BoardCornerBevelPresetStore {
    func load() throws -> BoardCornerBevelPresetSnapshot
    func save(_ snapshot: BoardCornerBevelPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardCornerBevelPresetStore: BoardCornerBevelPresetStore {
    private var snapshot: BoardCornerBevelPresetSnapshot

    public init(initialSnapshot: BoardCornerBevelPresetSnapshot = BoardCornerBevelPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardCornerBevelPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardCornerBevelPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardCornerBevelPresetSnapshot()
    }
}

public final class UserDefaultsBoardCornerBevelPresetStore: BoardCornerBevelPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_corner_bevel_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardCornerBevelPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardCornerBevelPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardCornerBevelPresetSnapshot.self, from: data)
        } catch {
            throw BoardCornerBevelPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardCornerBevelPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardCornerBevelPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardCornerBevelPresetController {
    private let store: BoardCornerBevelPresetStore
    public private(set) var snapshot: BoardCornerBevelPresetSnapshot
    public private(set) var lastError: BoardCornerBevelPresetError?

    public init(store: BoardCornerBevelPresetStore = InMemoryBoardCornerBevelPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardCornerBevelPresetError {
            self.snapshot = BoardCornerBevelPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardCornerBevelPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardCornerBevelStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardCornerBevelPresetSnapshot(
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
        let next = BoardCornerBevelPresetSnapshot(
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
        let next = BoardCornerBevelPresetSnapshot(
            style: snapshot.style,
            matchBoardTheme: snapshot.matchBoardTheme,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardCornerBevelPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardCornerBevelPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardCornerBevelPresetError {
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

public enum BoardCornerBevelPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardCornerBevelPresetCardView: View {
    public let snapshot: BoardCornerBevelPresetSnapshot
    public let onSelectStyle: ((BoardCornerBevelStyle) -> Void)?
    public let onToggleMatchBoardTheme: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardCornerBevelPresetSnapshot,
        onSelectStyle: ((BoardCornerBevelStyle) -> Void)? = nil,
        onToggleMatchBoardTheme: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleMatchBoardTheme = onToggleMatchBoardTheme
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: BoardCornerBevelPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .soft:
            return .light
        case .crisp, .pronounced:
            return .pronounced
        }
    }

    public var themeMatchButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Theme Match: Disabled"
        }
        return snapshot.matchBoardTheme ? "Theme Match: On" : "Theme Match: Off"
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board corner bevel: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.matchBoardTheme {
            parts.append("Matches current board theme")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Corner Bevel")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardCornerBevelStyle.allCases, id: \.self) { style in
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
                    Text(themeMatchButtonLabel)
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
public struct BoardCornerBevelPresetErrorBannerView: View {
    public let error: BoardCornerBevelPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardCornerBevelPresetError, onReset: (() -> Void)? = nil) {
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
