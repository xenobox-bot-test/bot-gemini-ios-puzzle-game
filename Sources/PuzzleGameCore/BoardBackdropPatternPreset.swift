import Foundation

public enum BoardBackdropPatternStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case dots
    case diagonalLines
    case softGrid

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .dots:
            return "Dots"
        case .diagonalLines:
            return "Diagonal Lines"
        case .softGrid:
            return "Soft Grid"
        }
    }

    public var baseOpacity: Double {
        switch self {
        case .none:
            return 0.0
        case .dots:
            return 0.12
        case .diagonalLines:
            return 0.08
        case .softGrid:
            return 0.15
        }
    }
}

public struct BoardBackdropPatternPresetSnapshot: Codable, Equatable, Sendable {
    public let pattern: BoardBackdropPatternStyle
    public let hideInLowPowerMode: Bool
    public let dimBehindTiles: Bool

    public init(
        pattern: BoardBackdropPatternStyle = .dots,
        hideInLowPowerMode: Bool = true,
        dimBehindTiles: Bool = true
    ) {
        self.pattern = pattern
        self.hideInLowPowerMode = hideInLowPowerMode
        self.dimBehindTiles = dimBehindTiles
    }

    public var isVisible: Bool {
        pattern != .none
    }

    public func effectiveOpacity(isLowPowerMode: Bool = false, isBehindTile: Bool = false) -> Double {
        guard isVisible else {
            return 0.0
        }
        if hideInLowPowerMode && isLowPowerMode {
            return 0.0
        }
        if dimBehindTiles && isBehindTile {
            return pattern.baseOpacity * 0.5
        }
        return pattern.baseOpacity
    }

    public var statusLabel: String {
        guard isVisible else {
            return "None"
        }
        var suffixes: [String] = []
        if hideInLowPowerMode {
            suffixes.append("low-power-hide")
        }
        if dimBehindTiles {
            suffixes.append("tile-dim")
        }
        if suffixes.isEmpty {
            return pattern.displayName
        }
        return "\(pattern.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardBackdropPatternPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board backdrop pattern preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board backdrop pattern preset changes. Please try again."
        }
    }
}

public protocol BoardBackdropPatternPresetStore {
    func load() throws -> BoardBackdropPatternPresetSnapshot
    func save(_ snapshot: BoardBackdropPatternPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardBackdropPatternPresetStore: BoardBackdropPatternPresetStore {
    private var snapshot: BoardBackdropPatternPresetSnapshot

    public init(initialSnapshot: BoardBackdropPatternPresetSnapshot = BoardBackdropPatternPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardBackdropPatternPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardBackdropPatternPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardBackdropPatternPresetSnapshot()
    }
}

public final class UserDefaultsBoardBackdropPatternPresetStore: BoardBackdropPatternPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_backdrop_pattern_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardBackdropPatternPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardBackdropPatternPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardBackdropPatternPresetSnapshot.self, from: data)
        } catch {
            throw BoardBackdropPatternPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardBackdropPatternPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardBackdropPatternPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardBackdropPatternPresetController {
    private let store: BoardBackdropPatternPresetStore
    public private(set) var snapshot: BoardBackdropPatternPresetSnapshot
    public private(set) var lastError: BoardBackdropPatternPresetError?

    public init(store: BoardBackdropPatternPresetStore = InMemoryBoardBackdropPatternPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardBackdropPatternPresetError {
            self.snapshot = BoardBackdropPatternPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardBackdropPatternPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectPattern(_ pattern: BoardBackdropPatternStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.pattern != pattern else {
            return false
        }
        let next = BoardBackdropPatternPresetSnapshot(
            pattern: pattern,
            hideInLowPowerMode: snapshot.hideInLowPowerMode,
            dimBehindTiles: snapshot.dimBehindTiles
        )
        return persist(next)
    }

    @discardableResult
    public func setHideInLowPowerMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.hideInLowPowerMode != enabled else {
            return false
        }
        let next = BoardBackdropPatternPresetSnapshot(
            pattern: snapshot.pattern,
            hideInLowPowerMode: enabled,
            dimBehindTiles: snapshot.dimBehindTiles
        )
        return persist(next)
    }

    @discardableResult
    public func setDimBehindTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.dimBehindTiles != enabled else {
            return false
        }
        let next = BoardBackdropPatternPresetSnapshot(
            pattern: snapshot.pattern,
            hideInLowPowerMode: snapshot.hideInLowPowerMode,
            dimBehindTiles: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardBackdropPatternPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardBackdropPatternPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardBackdropPatternPresetError {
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

public enum BoardBackdropPatternPresetVisualState: Equatable, Sendable {
    case plain
    case textured
    case structured
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardBackdropPatternPresetCardView: View {
    public let snapshot: BoardBackdropPatternPresetSnapshot
    public let onSelectPattern: ((BoardBackdropPatternStyle) -> Void)?
    public let onToggleHideInLowPowerMode: (() -> Void)?
    public let onToggleDimBehindTiles: (() -> Void)?

    public init(
        snapshot: BoardBackdropPatternPresetSnapshot,
        onSelectPattern: ((BoardBackdropPatternStyle) -> Void)? = nil,
        onToggleHideInLowPowerMode: (() -> Void)? = nil,
        onToggleDimBehindTiles: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectPattern = onSelectPattern
        self.onToggleHideInLowPowerMode = onToggleHideInLowPowerMode
        self.onToggleDimBehindTiles = onToggleDimBehindTiles
    }

    public var visualState: BoardBackdropPatternPresetVisualState {
        switch snapshot.pattern {
        case .none:
            return .plain
        case .dots, .diagonalLines:
            return .textured
        case .softGrid:
            return .structured
        }
    }

    public var lowPowerButtonLabel: String {
        guard snapshot.isVisible else {
            return "Low-Power Hide: Disabled"
        }
        return snapshot.hideInLowPowerMode ? "Low-Power Hide: On" : "Low-Power Hide: Off"
    }

    public var tileDimButtonLabel: String {
        guard snapshot.isVisible else {
            return "Dim Behind Tiles: Disabled"
        }
        return snapshot.dimBehindTiles ? "Dim Behind Tiles: On" : "Dim Behind Tiles: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board backdrop pattern: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.hideInLowPowerMode {
            parts.append("Hidden in low power mode")
        }
        if snapshot.dimBehindTiles {
            parts.append("Dimmed behind tiles")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Backdrop Pattern")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardBackdropPatternStyle.allCases, id: \.self) { pattern in
                    Button(action: { onSelectPattern?(pattern) }) {
                        Text(pattern.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleHideInLowPowerMode?() }) {
                    Text(lowPowerButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
                Button(action: { onToggleDimBehindTiles?() }) {
                    Text(tileDimButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardBackdropPatternPresetErrorBannerView: View {
    public let error: BoardBackdropPatternPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardBackdropPatternPresetError, onReset: (() -> Void)? = nil) {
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
