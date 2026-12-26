import Foundation

public enum BoardEdgeTrimStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case hairline
    case framed
    case accented

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .hairline:
            return "Hairline"
        case .framed:
            return "Framed"
        case .accented:
            return "Accented"
        }
    }

    public var trimWeight: Double {
        switch self {
        case .off:
            return 0.0
        case .hairline:
            return 0.1
        case .framed:
            return 0.2
        case .accented:
            return 0.32
        }
    }
}

public struct BoardEdgeTrimPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardEdgeTrimStyle
    public let matchBoardTheme: Bool
    public let dimInLowPowerMode: Bool

    public init(
        style: BoardEdgeTrimStyle = .hairline,
        matchBoardTheme: Bool = true,
        dimInLowPowerMode: Bool = true
    ) {
        self.style = style
        self.matchBoardTheme = matchBoardTheme
        self.dimInLowPowerMode = dimInLowPowerMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveTrimWeight(isExpanded: Bool = false, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.trimWeight
        if matchBoardTheme && isExpanded {
            value *= 1.1
        }
        if dimInLowPowerMode && isLowPowerMode {
            value *= 0.5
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
        if dimInLowPowerMode {
            suffixes.append("eco")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardEdgeTrimPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board edge trim preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board edge trim preset changes. Please try again."
        }
    }
}

public protocol BoardEdgeTrimPresetStore {
    func load() throws -> BoardEdgeTrimPresetSnapshot
    func save(_ snapshot: BoardEdgeTrimPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardEdgeTrimPresetStore: BoardEdgeTrimPresetStore {
    private var snapshot: BoardEdgeTrimPresetSnapshot

    public init(initialSnapshot: BoardEdgeTrimPresetSnapshot = BoardEdgeTrimPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardEdgeTrimPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardEdgeTrimPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardEdgeTrimPresetSnapshot()
    }
}

public final class UserDefaultsBoardEdgeTrimPresetStore: BoardEdgeTrimPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_edge_trim_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardEdgeTrimPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardEdgeTrimPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardEdgeTrimPresetSnapshot.self, from: data)
        } catch {
            throw BoardEdgeTrimPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardEdgeTrimPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardEdgeTrimPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardEdgeTrimPresetController {
    private let store: BoardEdgeTrimPresetStore
    public private(set) var snapshot: BoardEdgeTrimPresetSnapshot
    public private(set) var lastError: BoardEdgeTrimPresetError?

    public init(store: BoardEdgeTrimPresetStore = InMemoryBoardEdgeTrimPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardEdgeTrimPresetError {
            self.snapshot = BoardEdgeTrimPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardEdgeTrimPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardEdgeTrimStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardEdgeTrimPresetSnapshot(
            style: style,
            matchBoardTheme: snapshot.matchBoardTheme,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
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
        let next = BoardEdgeTrimPresetSnapshot(
            style: snapshot.style,
            matchBoardTheme: enabled,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setDimInLowPowerMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.dimInLowPowerMode != enabled else {
            return false
        }
        let next = BoardEdgeTrimPresetSnapshot(
            style: snapshot.style,
            matchBoardTheme: snapshot.matchBoardTheme,
            dimInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardEdgeTrimPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardEdgeTrimPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardEdgeTrimPresetError {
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

public enum BoardEdgeTrimPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardEdgeTrimPresetCardView: View {
    public let snapshot: BoardEdgeTrimPresetSnapshot
    public let onSelectStyle: ((BoardEdgeTrimStyle) -> Void)?
    public let onToggleMatchBoardTheme: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardEdgeTrimPresetSnapshot,
        onSelectStyle: ((BoardEdgeTrimStyle) -> Void)? = nil,
        onToggleMatchBoardTheme: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleMatchBoardTheme = onToggleMatchBoardTheme
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: BoardEdgeTrimPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .hairline:
            return .light
        case .framed, .accented:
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
            return "Low Power Dim: Disabled"
        }
        return snapshot.dimInLowPowerMode ? "Low Power Dim: On" : "Low Power Dim: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board edge trim: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.matchBoardTheme {
            parts.append("Matched to board theme")
        }
        if snapshot.dimInLowPowerMode {
            parts.append("Dimmed in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Edge Trim")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardEdgeTrimStyle.allCases, id: \.self) { style in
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
                Button(action: { onToggleDimInLowPowerMode?() }) {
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
public struct BoardEdgeTrimPresetErrorBannerView: View {
    public let error: BoardEdgeTrimPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardEdgeTrimPresetError, onReset: (() -> Void)? = nil) {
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
