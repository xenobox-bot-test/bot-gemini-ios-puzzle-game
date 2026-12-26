import Foundation

public enum BoardInnerFrameStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case hairline
    case crisp
    case bold

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .hairline:
            return "Hairline"
        case .crisp:
            return "Crisp"
        case .bold:
            return "Bold"
        }
    }

    public var frameWidth: Double {
        switch self {
        case .off:
            return 0.0
        case .hairline:
            return 1.0
        case .crisp:
            return 2.0
        case .bold:
            return 3.5
        }
    }
}

public struct BoardInnerFramePresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardInnerFrameStyle
    public let emphasizeOnHighScore: Bool
    public let dimWhenPaused: Bool

    public init(
        style: BoardInnerFrameStyle = .hairline,
        emphasizeOnHighScore: Bool = true,
        dimWhenPaused: Bool = true
    ) {
        self.style = style
        self.emphasizeOnHighScore = emphasizeOnHighScore
        self.dimWhenPaused = dimWhenPaused
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveFrameWidth(isNewHighScore: Bool = false, isPaused: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.frameWidth
        if emphasizeOnHighScore && isNewHighScore {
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
        if emphasizeOnHighScore {
            suffixes.append("score-accent")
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

public enum BoardInnerFramePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board inner frame preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board inner frame preset changes. Please try again."
        }
    }
}

public protocol BoardInnerFramePresetStore {
    func load() throws -> BoardInnerFramePresetSnapshot
    func save(_ snapshot: BoardInnerFramePresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardInnerFramePresetStore: BoardInnerFramePresetStore {
    private var snapshot: BoardInnerFramePresetSnapshot

    public init(initialSnapshot: BoardInnerFramePresetSnapshot = BoardInnerFramePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardInnerFramePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardInnerFramePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardInnerFramePresetSnapshot()
    }
}

public final class UserDefaultsBoardInnerFramePresetStore: BoardInnerFramePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_inner_frame_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardInnerFramePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardInnerFramePresetSnapshot()
        }
        do {
            return try decoder.decode(BoardInnerFramePresetSnapshot.self, from: data)
        } catch {
            throw BoardInnerFramePresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardInnerFramePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardInnerFramePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardInnerFramePresetController {
    private let store: BoardInnerFramePresetStore
    public private(set) var snapshot: BoardInnerFramePresetSnapshot
    public private(set) var lastError: BoardInnerFramePresetError?

    public init(store: BoardInnerFramePresetStore = InMemoryBoardInnerFramePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardInnerFramePresetError {
            self.snapshot = BoardInnerFramePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardInnerFramePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardInnerFrameStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardInnerFramePresetSnapshot(
            style: style,
            emphasizeOnHighScore: snapshot.emphasizeOnHighScore,
            dimWhenPaused: snapshot.dimWhenPaused
        )
        return persist(next)
    }

    @discardableResult
    public func setEmphasizeOnHighScore(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.emphasizeOnHighScore != enabled else {
            return false
        }
        let next = BoardInnerFramePresetSnapshot(
            style: snapshot.style,
            emphasizeOnHighScore: enabled,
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
        let next = BoardInnerFramePresetSnapshot(
            style: snapshot.style,
            emphasizeOnHighScore: snapshot.emphasizeOnHighScore,
            dimWhenPaused: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardInnerFramePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardInnerFramePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardInnerFramePresetError {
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

public enum BoardInnerFramePresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardInnerFramePresetCardView: View {
    public let snapshot: BoardInnerFramePresetSnapshot
    public let onSelectStyle: ((BoardInnerFrameStyle) -> Void)?
    public let onToggleEmphasizeOnHighScore: (() -> Void)?
    public let onToggleDimWhenPaused: (() -> Void)?

    public init(
        snapshot: BoardInnerFramePresetSnapshot,
        onSelectStyle: ((BoardInnerFrameStyle) -> Void)? = nil,
        onToggleEmphasizeOnHighScore: (() -> Void)? = nil,
        onToggleDimWhenPaused: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleEmphasizeOnHighScore = onToggleEmphasizeOnHighScore
        self.onToggleDimWhenPaused = onToggleDimWhenPaused
    }

    public var visualState: BoardInnerFramePresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .hairline:
            return .light
        case .crisp, .bold:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Score Accent: Disabled"
        }
        return snapshot.emphasizeOnHighScore ? "Score Accent: On" : "Score Accent: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Pause Dim: Disabled"
        }
        return snapshot.dimWhenPaused ? "Pause Dim: On" : "Pause Dim: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board inner frame: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.emphasizeOnHighScore {
            parts.append("Accented on a new high score")
        }
        if snapshot.dimWhenPaused {
            parts.append("Dimmed while paused")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Inner Frame")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardInnerFrameStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleEmphasizeOnHighScore?() }) {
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
public struct BoardInnerFramePresetErrorBannerView: View {
    public let error: BoardInnerFramePresetError
    public let onReset: (() -> Void)?

    public init(error: BoardInnerFramePresetError, onReset: (() -> Void)? = nil) {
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
