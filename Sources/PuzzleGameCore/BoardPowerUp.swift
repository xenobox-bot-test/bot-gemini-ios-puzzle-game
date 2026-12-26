import Foundation

public enum BoardPowerUpType: String, CaseIterable, Codable, Identifiable, Sendable {
    case shuffle
    case removeLowestTile
    case extraUndo

    public var id: String {
        rawValue
    }

    public var displayTitle: String {
        switch self {
        case .shuffle:
            return "Shuffle"
        case .removeLowestTile:
            return "Clear Low"
        case .extraUndo:
            return "Undo+"
        }
    }

    public var systemImage: String {
        switch self {
        case .shuffle:
            return "shuffle"
        case .removeLowestTile:
            return "scissors"
        case .extraUndo:
            return "arrow.uturn.backward.circle"
        }
    }

    public var accessibilityHint: String {
        switch self {
        case .shuffle:
            return "Rearranges all tiles on the board"
        case .removeLowestTile:
            return "Removes one lowest-value tile from the board"
        case .extraUndo:
            return "Grants an extra undo step"
        }
    }
}

public struct BoardPowerUpInventorySnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var countsByKey: [String: Int]

    public init(
        schemaVersion: Int = BoardPowerUpInventorySnapshot.currentSchemaVersion,
        shuffle: Int = 2,
        removeLowestTile: Int = 2,
        extraUndo: Int = 2
    ) {
        self.schemaVersion = schemaVersion
        self.countsByKey = [
            BoardPowerUpType.shuffle.rawValue: max(0, shuffle),
            BoardPowerUpType.removeLowestTile.rawValue: max(0, removeLowestTile),
            BoardPowerUpType.extraUndo.rawValue: max(0, extraUndo)
        ]
    }

    public func count(for type: BoardPowerUpType) -> Int {
        max(0, countsByKey[type.rawValue] ?? 0)
    }

    public var totalCount: Int {
        BoardPowerUpType.allCases.reduce(0) { $0 + count(for: $1) }
    }

    public func canConsume(_ type: BoardPowerUpType) -> Bool {
        count(for: type) > 0
    }

    public mutating func grant(_ type: BoardPowerUpType, amount: Int = 1) {
        guard amount > 0 else {
            return
        }
        countsByKey[type.rawValue] = count(for: type) + amount
    }

    @discardableResult
    public mutating func consume(_ type: BoardPowerUpType) -> Bool {
        let current = count(for: type)
        guard current > 0 else {
            return false
        }
        countsByKey[type.rawValue] = current - 1
        return true
    }
}

public enum BoardPowerUpStoreError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .unsupportedSchemaVersion(let version):
            return "Saved power-ups use an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved power-ups could not be read."
        }
    }
}

public enum BoardPowerUpUsageError: Error, Equatable, Sendable {
    case outOfStock(BoardPowerUpType)
    case noEligibleTile
    case boardFinished

    public var userFacingMessage: String {
        switch self {
        case .outOfStock(let type):
            return "No \(type.displayTitle) power-ups remaining."
        case .noEligibleTile:
            return "No tile is available to remove."
        case .boardFinished:
            return "Power-ups cannot be used after the game ends."
        }
    }
}

public protocol BoardPowerUpStore {
    func load() throws -> BoardPowerUpInventorySnapshot?
    func save(_ snapshot: BoardPowerUpInventorySnapshot) throws
    func clear()
}

public final class InMemoryBoardPowerUpStore: BoardPowerUpStore {
    private var stored: BoardPowerUpInventorySnapshot?

    public init(initialSnapshot: BoardPowerUpInventorySnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> BoardPowerUpInventorySnapshot? {
        stored
    }

    public func save(_ snapshot: BoardPowerUpInventorySnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsBoardPowerUpStore: BoardPowerUpStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.power_ups.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardPowerUpInventorySnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: BoardPowerUpInventorySnapshot
        do {
            decoded = try decoder.decode(BoardPowerUpInventorySnapshot.self, from: data)
        } catch {
            throw BoardPowerUpStoreError.corruptedData
        }
        guard decoded.schemaVersion == BoardPowerUpInventorySnapshot.currentSchemaVersion else {
            throw BoardPowerUpStoreError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: BoardPowerUpInventorySnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardPowerUpController {
    private let store: BoardPowerUpStore
    public private(set) var snapshot: BoardPowerUpInventorySnapshot
    public private(set) var lastStoreError: BoardPowerUpStoreError?
    public private(set) var lastUsageError: BoardPowerUpUsageError?

    public init(store: BoardPowerUpStore = UserDefaultsBoardPowerUpStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? BoardPowerUpInventorySnapshot()
            self.lastStoreError = nil
        } catch let error as BoardPowerUpStoreError {
            self.snapshot = BoardPowerUpInventorySnapshot()
            self.lastStoreError = error
        } catch {
            self.snapshot = BoardPowerUpInventorySnapshot()
            self.lastStoreError = .corruptedData
        }
    }

    public func grant(_ type: BoardPowerUpType, amount: Int = 1) {
        guard lastStoreError != .corruptedData, amount > 0 else {
            return
        }
        var next = snapshot
        next.grant(type, amount: amount)
        if persist(next) {
            lastUsageError = nil
        }
    }

    @discardableResult
    public func consume(_ type: BoardPowerUpType, isBoardFinished: Bool = false) -> Bool {
        guard lastStoreError != .corruptedData else {
            return false
        }
        if isBoardFinished {
            lastUsageError = .boardFinished
            return false
        }
        var next = snapshot
        guard next.consume(type) else {
            lastUsageError = .outOfStock(type)
            return false
        }
        guard persist(next) else {
            return false
        }
        lastUsageError = nil
        return true
    }

    public func applyRemoveLowestTile(to board: GameBoard) -> GameBoard? {
        guard lastStoreError != .corruptedData else {
            return nil
        }
        if board.status != .playing {
            lastUsageError = .boardFinished
            return nil
        }
        guard snapshot.canConsume(.removeLowestTile) else {
            lastUsageError = .outOfStock(.removeLowestTile)
            return nil
        }
        var lowestValue: Int?
        var lowestPosition: (row: Int, column: Int)?
        for row in 0..<board.size {
            for column in 0..<board.size {
                let value = board.cells[row][column]
                if value > 0, lowestValue == nil || value < lowestValue! {
                    lowestValue = value
                    lowestPosition = (row, column)
                }
            }
        }
        guard let target = lowestPosition else {
            lastUsageError = .noEligibleTile
            return nil
        }
        var updatedCells = board.cells
        updatedCells[target.row][target.column] = 0
        var next = snapshot
        _ = next.consume(.removeLowestTile)
        guard persist(next) else {
            return nil
        }
        lastUsageError = nil
        return GameBoard(
            cells: updatedCells,
            targetValue: board.targetValue,
            score: board.score,
            isEndlessMode: board.isEndlessMode
        )
    }

    public func dismissUsageError() {
        lastUsageError = nil
    }

    public func reset() {
        store.clear()
        snapshot = BoardPowerUpInventorySnapshot()
        lastStoreError = nil
        lastUsageError = nil
    }

    @discardableResult
    private func persist(_ candidate: BoardPowerUpInventorySnapshot) -> Bool {
        do {
            try store.save(candidate)
            snapshot = candidate
            lastStoreError = nil
            return true
        } catch let error as BoardPowerUpStoreError {
            lastStoreError = error
            return false
        } catch {
            lastStoreError = .corruptedData
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct BoardPowerUpBarView: View {
    public enum VisualState: Equatable {
        case available
        case exhausted
        case disabled
    }

    public let snapshot: BoardPowerUpInventorySnapshot
    public let isBoardFinished: Bool
    public let onSelectPowerUp: (BoardPowerUpType) -> Void

    public init(
        snapshot: BoardPowerUpInventorySnapshot,
        isBoardFinished: Bool = false,
        onSelectPowerUp: @escaping (BoardPowerUpType) -> Void
    ) {
        self.snapshot = snapshot
        self.isBoardFinished = isBoardFinished
        self.onSelectPowerUp = onSelectPowerUp
    }

    public var visualState: VisualState {
        if isBoardFinished {
            return .disabled
        }
        return snapshot.totalCount > 0 ? .available : .exhausted
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .disabled:
            return "Power-ups unavailable while game is finished"
        case .exhausted:
            return "Power-ups: none remaining"
        case .available:
            return "Power-ups: \(snapshot.totalCount) remaining"
        }
    }

    public var accessibilityHint: String {
        switch visualState {
        case .disabled:
            return "Start a new game to use power-ups"
        case .exhausted:
            return "Earn or reset power-ups to use them again"
        case .available:
            return "Select a power-up to help with the current board"
        }
    }

    public func isEnabled(_ type: BoardPowerUpType) -> Bool {
        !isBoardFinished && snapshot.canConsume(type)
    }

    public func accessibilityLabel(for type: BoardPowerUpType) -> String {
        "\(type.displayTitle), \(snapshot.count(for: type)) remaining"
    }

    public var body: some View {
        HStack(spacing: 8) {
            ForEach(BoardPowerUpType.allCases) { type in
                let enabled = isEnabled(type)
                let count = snapshot.count(for: type)
                Button(action: { onSelectPowerUp(type) }) {
                    HStack(spacing: 5) {
                        Image(systemName: type.systemImage)
                            .font(.caption.weight(.semibold))
                            .accessibilityHidden(true)
                        Text(type.displayTitle)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text("\(count)")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background((enabled ? Color.accentColor : Color.secondary).opacity(0.18))
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background((enabled ? Color.accentColor : Color.secondary).opacity(enabled ? 0.12 : 0.08))
                    .foregroundColor(enabled ? .accentColor : .secondary)
                    .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(!enabled)
                .accessibilityLabel(accessibilityLabel(for: type))
                .accessibilityHint(type.accessibilityHint)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardPowerUpErrorBannerView: View {
    public let message: String
    public let onReset: (() -> Void)?

    public init(message: String, onReset: (() -> Void)? = nil) {
        self.message = message
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Power-up error: \(message)"
    }

    public var accessibilityHint: String {
        onReset != nil
            ? "Reset to restore saved power-ups"
            : "Dismiss or adjust the board to continue"
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.orange)
                .padding(6)
                .background(Color.orange.opacity(0.16))
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text(message)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
            Spacer(minLength: 4)
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.orange.opacity(0.18))
                    .foregroundColor(.orange)
                    .clipShape(Capsule())
                    .accessibilityLabel("Reset saved power-ups")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
        )
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
