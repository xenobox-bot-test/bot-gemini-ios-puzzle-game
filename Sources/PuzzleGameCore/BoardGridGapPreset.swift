import Foundation

public enum BoardGridGapOption: String, Codable, Equatable, Sendable, CaseIterable {
    case tight
    case balanced
    case airy
    case wide

    public var displayName: String {
        switch self {
        case .tight:
            return "Tight"
        case .balanced:
            return "Balanced"
        case .airy:
            return "Airy"
        case .wide:
            return "Wide"
        }
    }

    public var gapPoints: Double {
        switch self {
        case .tight:
            return 4.0
        case .balanced:
            return 8.0
        case .airy:
            return 12.0
        case .wide:
            return 16.0
        }
    }
}

public struct BoardGridGapPresetSnapshot: Codable, Equatable, Sendable {
    public let gap: BoardGridGapOption
    public let scaleForLargeBoards: Bool
    public let matchOuterPadding: Bool

    public init(
        gap: BoardGridGapOption = .balanced,
        scaleForLargeBoards: Bool = true,
        matchOuterPadding: Bool = false
    ) {
        self.gap = gap
        self.scaleForLargeBoards = scaleForLargeBoards
        self.matchOuterPadding = matchOuterPadding
    }

    public func effectiveGapPoints(boardSize: Int = 4) -> Double {
        if scaleForLargeBoards && boardSize >= 5 {
            return max(2.0, gap.gapPoints - 2.0)
        }
        return gap.gapPoints
    }

    public var statusLabel: String {
        var suffixes: [String] = []
        if scaleForLargeBoards {
            suffixes.append("scaled")
        }
        if matchOuterPadding {
            suffixes.append("matched")
        }
        if suffixes.isEmpty {
            return gap.displayName
        }
        return "\(gap.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardGridGapPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board grid gap preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board grid gap preset changes. Please try again."
        }
    }
}

public protocol BoardGridGapPresetStore {
    func load() throws -> BoardGridGapPresetSnapshot
    func save(_ snapshot: BoardGridGapPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardGridGapPresetStore: BoardGridGapPresetStore {
    private var snapshot: BoardGridGapPresetSnapshot

    public init(initialSnapshot: BoardGridGapPresetSnapshot = BoardGridGapPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardGridGapPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardGridGapPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardGridGapPresetSnapshot()
    }
}

public final class UserDefaultsBoardGridGapPresetStore: BoardGridGapPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_grid_gap_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardGridGapPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardGridGapPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardGridGapPresetSnapshot.self, from: data)
        } catch {
            throw BoardGridGapPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardGridGapPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardGridGapPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardGridGapPresetController {
    private let store: BoardGridGapPresetStore
    public private(set) var snapshot: BoardGridGapPresetSnapshot
    public private(set) var lastError: BoardGridGapPresetError?

    public init(store: BoardGridGapPresetStore = InMemoryBoardGridGapPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardGridGapPresetError {
            self.snapshot = BoardGridGapPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardGridGapPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectGap(_ gap: BoardGridGapOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.gap != gap else {
            return false
        }
        let next = BoardGridGapPresetSnapshot(
            gap: gap,
            scaleForLargeBoards: snapshot.scaleForLargeBoards,
            matchOuterPadding: snapshot.matchOuterPadding
        )
        return persist(next)
    }

    @discardableResult
    public func setScaleForLargeBoards(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.scaleForLargeBoards != enabled else {
            return false
        }
        let next = BoardGridGapPresetSnapshot(
            gap: snapshot.gap,
            scaleForLargeBoards: enabled,
            matchOuterPadding: snapshot.matchOuterPadding
        )
        return persist(next)
    }

    @discardableResult
    public func setMatchOuterPadding(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.matchOuterPadding != enabled else {
            return false
        }
        let next = BoardGridGapPresetSnapshot(
            gap: snapshot.gap,
            scaleForLargeBoards: snapshot.scaleForLargeBoards,
            matchOuterPadding: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardGridGapPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardGridGapPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardGridGapPresetError {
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

public enum BoardGridGapPresetVisualState: Equatable, Sendable {
    case compact
    case standard
    case spacious
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardGridGapPresetCardView: View {
    public let snapshot: BoardGridGapPresetSnapshot
    public let onSelectGap: ((BoardGridGapOption) -> Void)?
    public let onToggleScaleForLargeBoards: (() -> Void)?
    public let onToggleMatchOuterPadding: (() -> Void)?

    public init(
        snapshot: BoardGridGapPresetSnapshot,
        onSelectGap: ((BoardGridGapOption) -> Void)? = nil,
        onToggleScaleForLargeBoards: (() -> Void)? = nil,
        onToggleMatchOuterPadding: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectGap = onSelectGap
        self.onToggleScaleForLargeBoards = onToggleScaleForLargeBoards
        self.onToggleMatchOuterPadding = onToggleMatchOuterPadding
    }

    public var visualState: BoardGridGapPresetVisualState {
        switch snapshot.gap {
        case .tight:
            return .compact
        case .balanced:
            return .standard
        case .airy, .wide:
            return .spacious
        }
    }

    public var accessibilitySummary: String {
        var parts = ["Board grid gap: \(snapshot.statusLabel)"]
        if snapshot.scaleForLargeBoards {
            parts.append("Scaled for large boards")
        }
        if snapshot.matchOuterPadding {
            parts.append("Matched to outer padding")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Grid Gap")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardGridGapOption.allCases, id: \.self) { gap in
                    Button(action: { onSelectGap?(gap) }) {
                        Text(gap.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleScaleForLargeBoards?() }) {
                    Text(snapshot.scaleForLargeBoards ? "Large Board Scale: On" : "Large Board Scale: Off")
                        .font(.caption)
                }
                Button(action: { onToggleMatchOuterPadding?() }) {
                    Text(snapshot.matchOuterPadding ? "Match Outer Padding: On" : "Match Outer Padding: Off")
                        .font(.caption)
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardGridGapPresetErrorBannerView: View {
    public let error: BoardGridGapPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardGridGapPresetError, onReset: (() -> Void)? = nil) {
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
