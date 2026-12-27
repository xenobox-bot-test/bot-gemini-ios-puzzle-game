import Foundation

public enum BoardDifficultyPreset: String, Codable, CaseIterable, Equatable, Sendable, Identifiable {
    case relaxed
    case standard
    case challenging
    case expert

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .relaxed:
            return "Relaxed"
        case .standard:
            return "Standard"
        case .challenging:
            return "Challenging"
        case .expert:
            return "Expert"
        }
    }

    public var spawnFourChancePercent: Int {
        switch self {
        case .relaxed:
            return 5
        case .standard:
            return 10
        case .challenging:
            return 20
        case .expert:
            return 35
        }
    }

    public var undoAllowance: Int {
        switch self {
        case .relaxed:
            return 10
        case .standard:
            return 5
        case .challenging:
            return 2
        case .expert:
            return 0
        }
    }

    public var targetTile: Int {
        switch self {
        case .relaxed:
            return 1024
        case .standard:
            return 2048
        case .challenging:
            return 4096
        case .expert:
            return 8192
        }
    }

    public var summaryLabel: String {
        "\(displayName) · 4-spawn \(spawnFourChancePercent)% · \(undoAllowance) undos · Goal \(targetTile)"
    }
}

public enum BoardDifficultyProfileBounds {
    public static let spawnFourChanceRange = 0...50
    public static let undoAllowanceRange = 0...20
    public static let minTargetTile = 128
    public static let maxTargetTile = 8192

    public static func isValidTargetTile(_ tile: Int) -> Bool {
        guard tile >= minTargetTile, tile <= maxTargetTile else {
            return false
        }
        return (tile & (tile - 1)) == 0
    }
}

public struct BoardDifficultyProfileSnapshot: Codable, Equatable, Sendable {
    public let preset: BoardDifficultyPreset
    public let spawnFourChancePercent: Int
    public let undoAllowance: Int
    public let targetTile: Int

    public init(
        preset: BoardDifficultyPreset = .standard,
        spawnFourChancePercent: Int? = nil,
        undoAllowance: Int? = nil,
        targetTile: Int? = nil
    ) {
        self.preset = preset
        self.spawnFourChancePercent = spawnFourChancePercent ?? preset.spawnFourChancePercent
        self.undoAllowance = undoAllowance ?? preset.undoAllowance
        self.targetTile = targetTile ?? preset.targetTile
    }

    public var isCustom: Bool {
        spawnFourChancePercent != preset.spawnFourChancePercent ||
            undoAllowance != preset.undoAllowance ||
            targetTile != preset.targetTile
    }

    public var summaryLabel: String {
        let prefix = isCustom ? "Custom (\(preset.displayName))" : preset.displayName
        return "\(prefix) · 4-spawn \(spawnFourChancePercent)% · \(undoAllowance) undos · Goal \(targetTile)"
    }
}

public enum BoardDifficultyProfileError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidSpawnRate
    case invalidUndoAllowance
    case invalidTargetTile

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board difficulty profile could not be loaded."
        case .saveFailed:
            return "Board difficulty profile could not be saved."
        case .invalidSpawnRate:
            return "4-tile spawn rate must be between 0% and 50%."
        case .invalidUndoAllowance:
            return "Undo allowance must be between 0 and 20."
        case .invalidTargetTile:
            return "Target tile must be a power of two between 128 and 8192."
        }
    }
}

public protocol BoardDifficultyProfileStore: AnyObject {
    func load() throws -> BoardDifficultyProfileSnapshot?
    func save(_ snapshot: BoardDifficultyProfileSnapshot) throws
    func clear()
}

public final class InMemoryBoardDifficultyProfileStore: BoardDifficultyProfileStore {
    private var snapshot: BoardDifficultyProfileSnapshot?

    public init(initialSnapshot: BoardDifficultyProfileSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardDifficultyProfileSnapshot? {
        snapshot
    }

    public func save(_ snapshot: BoardDifficultyProfileSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsBoardDifficultyProfileStore: BoardDifficultyProfileStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_difficulty_profile.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardDifficultyProfileSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            let decoded = try decoder.decode(BoardDifficultyProfileSnapshot.self, from: data)
            guard BoardDifficultyProfileBounds.spawnFourChanceRange.contains(decoded.spawnFourChancePercent),
                  BoardDifficultyProfileBounds.undoAllowanceRange.contains(decoded.undoAllowance),
                  BoardDifficultyProfileBounds.isValidTargetTile(decoded.targetTile) else {
                throw BoardDifficultyProfileError.corruptedData
            }
            return decoded
        } catch let error as BoardDifficultyProfileError {
            throw error
        } catch {
            throw BoardDifficultyProfileError.corruptedData
        }
    }

    public func save(_ snapshot: BoardDifficultyProfileSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardDifficultyProfileError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardDifficultyProfileController {
    private let store: BoardDifficultyProfileStore
    public private(set) var snapshot: BoardDifficultyProfileSnapshot
    public private(set) var lastError: BoardDifficultyProfileError?

    public init(
        store: BoardDifficultyProfileStore = InMemoryBoardDifficultyProfileStore(),
        defaultPreset: BoardDifficultyPreset = .standard
    ) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
            } else {
                self.snapshot = BoardDifficultyProfileSnapshot(preset: defaultPreset)
            }
            self.lastError = nil
        } catch let error as BoardDifficultyProfileError {
            self.snapshot = BoardDifficultyProfileSnapshot(preset: defaultPreset)
            self.lastError = error
        } catch {
            self.snapshot = BoardDifficultyProfileSnapshot(preset: defaultPreset)
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectPreset(_ preset: BoardDifficultyPreset) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let updated = BoardDifficultyProfileSnapshot(preset: preset)
        return persist(updated)
    }

    @discardableResult
    public func updateSpawnFourChance(percent: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard BoardDifficultyProfileBounds.spawnFourChanceRange.contains(percent) else {
            lastError = .invalidSpawnRate
            return false
        }
        let updated = BoardDifficultyProfileSnapshot(
            preset: snapshot.preset,
            spawnFourChancePercent: percent,
            undoAllowance: snapshot.undoAllowance,
            targetTile: snapshot.targetTile
        )
        return persist(updated)
    }

    @discardableResult
    public func updateUndoAllowance(_ count: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard BoardDifficultyProfileBounds.undoAllowanceRange.contains(count) else {
            lastError = .invalidUndoAllowance
            return false
        }
        let updated = BoardDifficultyProfileSnapshot(
            preset: snapshot.preset,
            spawnFourChancePercent: snapshot.spawnFourChancePercent,
            undoAllowance: count,
            targetTile: snapshot.targetTile
        )
        return persist(updated)
    }

    @discardableResult
    public func updateTargetTile(_ tile: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard BoardDifficultyProfileBounds.isValidTargetTile(tile) else {
            lastError = .invalidTargetTile
            return false
        }
        let updated = BoardDifficultyProfileSnapshot(
            preset: snapshot.preset,
            spawnFourChancePercent: snapshot.spawnFourChancePercent,
            undoAllowance: snapshot.undoAllowance,
            targetTile: tile
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = BoardDifficultyProfileSnapshot(preset: .standard)
        lastError = nil
    }

    private func persist(_ updated: BoardDifficultyProfileSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard updated != snapshot else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardDifficultyProfileError {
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

public enum BoardDifficultyProfileVisualState: String, Equatable, Sendable {
    case preset
    case custom
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardDifficultyProfileCardView: View {
    public let snapshot: BoardDifficultyProfileSnapshot
    public let onSelectPreset: ((BoardDifficultyPreset) -> Void)?

    public init(
        snapshot: BoardDifficultyProfileSnapshot,
        onSelectPreset: ((BoardDifficultyPreset) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectPreset = onSelectPreset
    }

    public var visualState: BoardDifficultyProfileVisualState {
        snapshot.isCustom ? .custom : .preset
    }

    public var accessibilitySummary: String {
        snapshot.summaryLabel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Board Difficulty Profile")
                .font(.headline)
            Text(snapshot.summaryLabel)
                .font(.caption)
                .foregroundColor(.secondary)
            if let onSelectPreset {
                HStack(spacing: 6) {
                    ForEach(BoardDifficultyPreset.allCases) { preset in
                        Button(preset.displayName) {
                            onSelectPreset(preset)
                        }
                        .accessibilityLabel("Select \(preset.displayName) difficulty")
                    }
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardDifficultyProfileErrorBannerView: View {
    public let error: BoardDifficultyProfileError
    public let onReset: () -> Void

    public init(error: BoardDifficultyProfileError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset board difficulty profile")
        }
        .padding(10)
    }
}
#endif
