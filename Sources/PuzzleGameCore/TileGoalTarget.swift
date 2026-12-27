import Foundation

public enum TileGoalOption: Int, Codable, CaseIterable, Equatable, Sendable {
    case tile512 = 512
    case tile1024 = 1024
    case tile2048 = 2048
    case tile4096 = 4096

    public var label: String {
        "\(rawValue)"
    }
}

public struct TileGoalTargetSnapshot: Codable, Equatable, Sendable {
    public let targetTile: TileGoalOption
    public let bestReachedTile: Int
    public let targetsHitCount: Int

    public init(
        targetTile: TileGoalOption = .tile2048,
        bestReachedTile: Int = 0,
        targetsHitCount: Int = 0
    ) {
        self.targetTile = targetTile
        self.bestReachedTile = max(0, bestReachedTile)
        self.targetsHitCount = max(0, targetsHitCount)
    }

    public var isReached: Bool {
        bestReachedTile >= targetTile.rawValue
    }

    public var progressFraction: Double {
        guard targetTile.rawValue > 0 else { return 0 }
        return min(1.0, max(0.0, Double(bestReachedTile) / Double(targetTile.rawValue)))
    }
}

public enum TileGoalTargetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidTileValue

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile goal target could not be loaded."
        case .saveFailed:
            return "Tile goal target could not be saved."
        case .invalidTileValue:
            return "Reached tile value must be non-negative."
        }
    }
}

public protocol TileGoalTargetStore {
    func load() throws -> TileGoalTargetSnapshot
    func save(_ snapshot: TileGoalTargetSnapshot) throws
    func clear()
}

public final class InMemoryTileGoalTargetStore: TileGoalTargetStore {
    private var snapshot: TileGoalTargetSnapshot

    public init(initialSnapshot: TileGoalTargetSnapshot = TileGoalTargetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileGoalTargetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileGoalTargetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileGoalTargetSnapshot()
    }
}

public final class UserDefaultsTileGoalTargetStore: TileGoalTargetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_goal_target.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileGoalTargetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileGoalTargetSnapshot()
        }
        do {
            return try decoder.decode(TileGoalTargetSnapshot.self, from: data)
        } catch {
            throw TileGoalTargetError.corruptedData
        }
    }

    public func save(_ snapshot: TileGoalTargetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileGoalTargetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileGoalTargetController {
    private let store: TileGoalTargetStore
    public private(set) var snapshot: TileGoalTargetSnapshot
    public private(set) var lastError: TileGoalTargetError?

    public init(store: TileGoalTargetStore = InMemoryTileGoalTargetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileGoalTargetError {
            self.snapshot = TileGoalTargetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileGoalTargetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectTarget(_ target: TileGoalOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.targetTile != target else {
            return false
        }
        let updated = TileGoalTargetSnapshot(
            targetTile: target,
            bestReachedTile: snapshot.bestReachedTile,
            targetsHitCount: snapshot.targetsHitCount
        )
        return persist(updated)
    }

    @discardableResult
    public func recordReachedTile(_ tileValue: Int) -> Bool {
        guard tileValue >= 0 else {
            lastError = .invalidTileValue
            return false
        }
        guard lastError != .corruptedData else {
            return false
        }
        let wasReached = snapshot.isReached
        let nextBest = max(snapshot.bestReachedTile, tileValue)
        let newlyReached = !wasReached && nextBest >= snapshot.targetTile.rawValue
        let updated = TileGoalTargetSnapshot(
            targetTile: snapshot.targetTile,
            bestReachedTile: nextBest,
            targetsHitCount: snapshot.targetsHitCount + (newlyReached ? 1 : 0)
        )
        guard updated != snapshot else {
            return false
        }
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = TileGoalTargetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TileGoalTargetSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileGoalTargetError {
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

public enum TileGoalTargetVisualState: String, Equatable, Sendable {
    case chasing
    case reached
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileGoalTargetCardView: View {
    public let snapshot: TileGoalTargetSnapshot
    public let onSelectTarget: ((TileGoalOption) -> Void)?

    public init(snapshot: TileGoalTargetSnapshot, onSelectTarget: ((TileGoalOption) -> Void)? = nil) {
        self.snapshot = snapshot
        self.onSelectTarget = onSelectTarget
    }

    public var visualState: TileGoalTargetVisualState {
        snapshot.isReached ? .reached : .chasing
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .chasing:
            return "Tile goal \(snapshot.targetTile.label), best reached \(snapshot.bestReachedTile)"
        case .reached:
            return "Tile goal \(snapshot.targetTile.label) reached, total hits \(snapshot.targetsHitCount)"
        }
    }

    public var accessibilityHintText: String {
        visualState == .reached
            ? "Choose a higher target tile to keep climbing."
            : "Merge higher tiles to hit your selected goal."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Tile Goal", systemImage: visualState == .reached ? "star.fill" : "target")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(visualState == .reached ? .yellow : .primary)
                Spacer()
                Text("\(snapshot.bestReachedTile)/\(snapshot.targetTile.label)")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            if let onSelectTarget {
                HStack(spacing: 6) {
                    ForEach(TileGoalOption.allCases, id: \.self) { option in
                        Button(option.label) {
                            onSelectTarget(option)
                        }
                        .font(.caption2.weight(option == snapshot.targetTile ? .bold : .regular))
                    }
                }
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHintText))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileGoalTargetErrorBannerView: View {
    public let error: TileGoalTargetError
    public let onReset: (() -> Void)?

    public init(error: TileGoalTargetError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(error.userFacingMessage))
        .accessibilityHint(Text("Activate Reset to clear corrupted tile goal data."))
    }
}
#endif
