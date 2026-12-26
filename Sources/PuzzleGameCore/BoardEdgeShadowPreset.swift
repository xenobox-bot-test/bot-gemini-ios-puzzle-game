import Foundation

public enum BoardEdgeShadowStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case medium
    case deep

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .medium:
            return "Medium"
        case .deep:
            return "Deep"
        }
    }

    public var edgeShadowRadius: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 6.0
        case .medium:
            return 12.0
        case .deep:
            return 20.0
        }
    }
}

public struct BoardEdgeShadowPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardEdgeShadowStyle
    public let expandOnMove: Bool
    public let softenInDarkMode: Bool

    public init(
        style: BoardEdgeShadowStyle = .soft,
        expandOnMove: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.expandOnMove = expandOnMove
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveEdgeShadowRadius(isMoving: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.edgeShadowRadius
        if expandOnMove && isMoving {
            value *= 1.15
        }
        if softenInDarkMode && isDarkMode {
            value *= 0.6
        }
        return min(max(value, 0.0), 28.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if expandOnMove {
            suffixes.append("move-expand")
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

public enum BoardEdgeShadowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board edge shadow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board edge shadow preset changes. Please try again."
        }
    }
}

public protocol BoardEdgeShadowPresetStore {
    func load() throws -> BoardEdgeShadowPresetSnapshot
    func save(_ snapshot: BoardEdgeShadowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardEdgeShadowPresetStore: BoardEdgeShadowPresetStore {
    private var snapshot: BoardEdgeShadowPresetSnapshot

    public init(initialSnapshot: BoardEdgeShadowPresetSnapshot = BoardEdgeShadowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardEdgeShadowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardEdgeShadowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardEdgeShadowPresetSnapshot()
    }
}

public final class UserDefaultsBoardEdgeShadowPresetStore: BoardEdgeShadowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_edge_shadow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardEdgeShadowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardEdgeShadowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardEdgeShadowPresetSnapshot.self, from: data)
        } catch {
            throw BoardEdgeShadowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardEdgeShadowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardEdgeShadowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardEdgeShadowPresetController {
    private let store: BoardEdgeShadowPresetStore
    public private(set) var snapshot: BoardEdgeShadowPresetSnapshot
    public private(set) var lastError: BoardEdgeShadowPresetError?

    public init(store: BoardEdgeShadowPresetStore = InMemoryBoardEdgeShadowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardEdgeShadowPresetError {
            self.snapshot = BoardEdgeShadowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardEdgeShadowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardEdgeShadowStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardEdgeShadowPresetSnapshot(
            style: style,
            expandOnMove: snapshot.expandOnMove,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setExpandOnMove(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.expandOnMove != enabled else {
            return false
        }
        let next = BoardEdgeShadowPresetSnapshot(
            style: snapshot.style,
            expandOnMove: enabled,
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
        let next = BoardEdgeShadowPresetSnapshot(
            style: snapshot.style,
            expandOnMove: snapshot.expandOnMove,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardEdgeShadowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardEdgeShadowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardEdgeShadowPresetError {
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

public enum BoardEdgeShadowPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardEdgeShadowPresetCardView: View {
    public let snapshot: BoardEdgeShadowPresetSnapshot
    public let onSelectStyle: ((BoardEdgeShadowStyle) -> Void)?
    public let onToggleExpandOnMove: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardEdgeShadowPresetSnapshot,
        onSelectStyle: ((BoardEdgeShadowStyle) -> Void)? = nil,
        onToggleExpandOnMove: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleExpandOnMove = onToggleExpandOnMove
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: BoardEdgeShadowPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .soft:
            return .light
        case .medium, .deep:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Move Expand: Disabled"
        }
        return snapshot.expandOnMove ? "Move Expand: On" : "Move Expand: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board edge shadow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.expandOnMove {
            parts.append("Expanded during active moves")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Edge Shadow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardEdgeShadowStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleExpandOnMove?() }) {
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
public struct BoardEdgeShadowPresetErrorBannerView: View {
    public let error: BoardEdgeShadowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardEdgeShadowPresetError, onReset: (() -> Void)? = nil) {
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
