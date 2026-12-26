import Foundation

public struct MergeEfficiencySnapshot: Codable, Equatable, Sendable {
    public let totalMoves: Int
    public let totalScoreGained: Int
    public let bestScorePerMove: Double

    public init(
        totalMoves: Int = 0,
        totalScoreGained: Int = 0,
        bestScorePerMove: Double = 0
    ) {
        self.totalMoves = max(0, totalMoves)
        self.totalScoreGained = max(0, totalScoreGained)
        self.bestScorePerMove = max(0, bestScorePerMove)
    }

    public var averageScorePerMove: Double {
        guard totalMoves > 0 else { return 0 }
        return Double(totalScoreGained) / Double(totalMoves)
    }

    public var formattedAverageEfficiency: String {
        String(format: "%.1f pts/move", averageScorePerMove)
    }

    public var formattedBestEfficiency: String {
        String(format: "%.1f pts/move", bestScorePerMove)
    }
}

public enum MergeEfficiencyError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidRun

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Merge efficiency profile could not be loaded."
        case .saveFailed:
            return "Merge efficiency changes could not be saved."
        case .invalidRun:
            return "Recorded moves must be greater than zero."
        }
    }
}

public protocol MergeEfficiencyStore {
    func load() throws -> MergeEfficiencySnapshot
    func save(_ snapshot: MergeEfficiencySnapshot) throws
    func clear()
}

public final class InMemoryMergeEfficiencyStore: MergeEfficiencyStore {
    private var snapshot: MergeEfficiencySnapshot

    public init(initialSnapshot: MergeEfficiencySnapshot = MergeEfficiencySnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MergeEfficiencySnapshot {
        snapshot
    }

    public func save(_ snapshot: MergeEfficiencySnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MergeEfficiencySnapshot()
    }
}

public final class UserDefaultsMergeEfficiencyStore: MergeEfficiencyStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.merge_efficiency.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MergeEfficiencySnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MergeEfficiencySnapshot()
        }
        do {
            return try decoder.decode(MergeEfficiencySnapshot.self, from: data)
        } catch {
            throw MergeEfficiencyError.corruptedData
        }
    }

    public func save(_ snapshot: MergeEfficiencySnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MergeEfficiencyError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MergeEfficiencyController {
    private let store: MergeEfficiencyStore
    public private(set) var snapshot: MergeEfficiencySnapshot
    public private(set) var lastError: MergeEfficiencyError?

    public init(store: MergeEfficiencyStore = InMemoryMergeEfficiencyStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MergeEfficiencyError {
            self.snapshot = MergeEfficiencySnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MergeEfficiencySnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordRun(moves: Int, scoreGained: Int) -> Bool {
        guard moves > 0, scoreGained >= 0 else {
            lastError = .invalidRun
            return false
        }
        guard lastError != .corruptedData else {
            return false
        }
        let runEfficiency = Double(scoreGained) / Double(moves)
        let updated = MergeEfficiencySnapshot(
            totalMoves: snapshot.totalMoves + moves,
            totalScoreGained: snapshot.totalScoreGained + scoreGained,
            bestScorePerMove: max(snapshot.bestScorePerMove, runEfficiency)
        )
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MergeEfficiencyError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }

    public func reset() {
        store.clear()
        snapshot = MergeEfficiencySnapshot()
        lastError = nil
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum MergeEfficiencyVisualState: String, Equatable, Sendable {
    case idle
    case developing
    case efficient
}

@available(macOS 11.0, iOS 14.0, *)
public struct MergeEfficiencyCardView: View {
    public static let efficientThreshold: Double = 10.0

    public let snapshot: MergeEfficiencySnapshot

    public init(snapshot: MergeEfficiencySnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: MergeEfficiencyVisualState {
        guard snapshot.totalMoves > 0 else { return .idle }
        return snapshot.averageScorePerMove >= Self.efficientThreshold ? .efficient : .developing
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .idle:
            return "No merge efficiency data yet"
        case .developing:
            return "Developing merge efficiency, average \(snapshot.formattedAverageEfficiency)"
        case .efficient:
            return "Strong merge efficiency, average \(snapshot.formattedAverageEfficiency), best \(snapshot.formattedBestEfficiency)"
        }
    }

    public var accessibilityHintText: String {
        "Chain larger merges to raise your average points per move."
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: visualState == .efficient ? "chart.line.uptrend.xyaxis" : "gauge")
                .foregroundColor(visualState == .efficient ? .green : (visualState == .developing ? .blue : .secondary))
            VStack(alignment: .leading, spacing: 2) {
                Text("Merge Efficiency")
                    .font(.caption.weight(.semibold))
                Text(visualState == .idle ? "Play a run to measure efficiency" : "Avg \(snapshot.formattedAverageEfficiency) · Best \(snapshot.formattedBestEfficiency)")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            Spacer()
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
public struct MergeEfficiencyErrorBannerView: View {
    public let error: MergeEfficiencyError
    public let onReset: (() -> Void)?

    public init(error: MergeEfficiencyError, onReset: (() -> Void)? = nil) {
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
        .accessibilityHint(Text("Activate Reset to clear corrupted merge efficiency history."))
    }
}
#endif
