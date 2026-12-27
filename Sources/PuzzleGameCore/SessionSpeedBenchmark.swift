import Foundation

public enum SessionSpeedBenchmarkBounds {
    public static let minTargetTile = 128
    public static let maxTargetTile = 8192

    public static func isValidTargetTile(_ tile: Int) -> Bool {
        guard tile >= minTargetTile, tile <= maxTargetTile else {
            return false
        }
        return (tile & (tile - 1)) == 0
    }
}

public struct SessionSpeedBenchmarkRecord: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let targetTile: Int
    public let elapsedSeconds: Double
    public let moveCount: Int
    public let recordedAt: Date

    public init(
        id: String = UUID().uuidString,
        targetTile: Int,
        elapsedSeconds: Double,
        moveCount: Int,
        recordedAt: Date = Date()
    ) {
        self.id = id
        self.targetTile = targetTile
        self.elapsedSeconds = elapsedSeconds
        self.moveCount = moveCount
        self.recordedAt = recordedAt
    }

    public var movesPerMinute: Double {
        guard elapsedSeconds > 0, elapsedSeconds.isFinite else {
            return 0
        }
        return Double(moveCount) / (elapsedSeconds / 60.0)
    }

    public var formattedDuration: String {
        guard elapsedSeconds > 0, elapsedSeconds.isFinite else {
            return "0:00"
        }
        let clamped = min(elapsedSeconds, Double(Int.max / 2))
        let totalSeconds = Int(clamped.rounded(.towardZero))
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    public var summaryLabel: String {
        "Tile \(targetTile) · \(formattedDuration) · \(moveCount) moves"
    }
}

public struct SessionSpeedBenchmarkSnapshot: Codable, Equatable, Sendable {
    public let bestByTargetTile: [Int: SessionSpeedBenchmarkRecord]

    public init(bestByTargetTile: [Int: SessionSpeedBenchmarkRecord] = [:]) {
        self.bestByTargetTile = bestByTargetTile
    }

    public var isEmpty: Bool {
        bestByTargetTile.isEmpty
    }

    public var sortedTargets: [Int] {
        bestByTargetTile.keys.sorted()
    }

    public func bestRecord(for targetTile: Int) -> SessionSpeedBenchmarkRecord? {
        bestByTargetTile[targetTile]
    }
}

public enum SessionSpeedBenchmarkError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidTargetTile
    case invalidDuration
    case invalidMoveCount
    case duplicateID

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Session speed benchmarks could not be loaded."
        case .saveFailed:
            return "Session speed benchmarks could not be saved."
        case .invalidTargetTile:
            return "Target tile must be a power of two between 128 and 8192."
        case .invalidDuration:
            return "Elapsed duration must be a finite value greater than 0."
        case .invalidMoveCount:
            return "Move count must be at least 1."
        case .duplicateID:
            return "A benchmark record with this ID already exists."
        }
    }
}

public protocol SessionSpeedBenchmarkStore: AnyObject {
    func load() throws -> SessionSpeedBenchmarkSnapshot?
    func save(_ snapshot: SessionSpeedBenchmarkSnapshot) throws
    func clear()
}

public final class InMemorySessionSpeedBenchmarkStore: SessionSpeedBenchmarkStore {
    private var snapshot: SessionSpeedBenchmarkSnapshot?

    public init(initialSnapshot: SessionSpeedBenchmarkSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> SessionSpeedBenchmarkSnapshot? {
        snapshot
    }

    public func save(_ snapshot: SessionSpeedBenchmarkSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsSessionSpeedBenchmarkStore: SessionSpeedBenchmarkStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.session_speed_benchmark.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SessionSpeedBenchmarkSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            let decoded = try decoder.decode(SessionSpeedBenchmarkSnapshot.self, from: data)
            let records = Array(decoded.bestByTargetTile.values)
            let uniqueIDs = Set(records.map(\.id))
            guard uniqueIDs.count == records.count,
                  decoded.bestByTargetTile.allSatisfy({ targetTile, record in
                      targetTile == record.targetTile &&
                          SessionSpeedBenchmarkBounds.isValidTargetTile(targetTile) &&
                          record.elapsedSeconds > 0 &&
                          record.elapsedSeconds.isFinite &&
                          record.moveCount >= 1
                  }) else {
                throw SessionSpeedBenchmarkError.corruptedData
            }
            return decoded
        } catch let error as SessionSpeedBenchmarkError {
            throw error
        } catch {
            throw SessionSpeedBenchmarkError.corruptedData
        }
    }

    public func save(_ snapshot: SessionSpeedBenchmarkSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw SessionSpeedBenchmarkError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SessionSpeedBenchmarkController {
    private let store: SessionSpeedBenchmarkStore
    public private(set) var snapshot: SessionSpeedBenchmarkSnapshot
    public private(set) var lastError: SessionSpeedBenchmarkError?

    public init(store: SessionSpeedBenchmarkStore = InMemorySessionSpeedBenchmarkStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? SessionSpeedBenchmarkSnapshot()
            self.lastError = nil
        } catch let error as SessionSpeedBenchmarkError {
            self.snapshot = SessionSpeedBenchmarkSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = SessionSpeedBenchmarkSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordSession(
        id: String = UUID().uuidString,
        targetTile: Int,
        elapsedSeconds: Double,
        moveCount: Int,
        recordedAt: Date = Date()
    ) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard SessionSpeedBenchmarkBounds.isValidTargetTile(targetTile) else {
            lastError = .invalidTargetTile
            return false
        }
        guard elapsedSeconds > 0, elapsedSeconds.isFinite else {
            lastError = .invalidDuration
            return false
        }
        guard moveCount >= 1 else {
            lastError = .invalidMoveCount
            return false
        }
        guard !snapshot.bestByTargetTile.values.contains(where: { $0.id == id }) else {
            lastError = .duplicateID
            return false
        }
        if let existing = snapshot.bestByTargetTile[targetTile] {
            let isFaster = elapsedSeconds < existing.elapsedSeconds
            let isTieWithFewerMoves = elapsedSeconds == existing.elapsedSeconds && moveCount < existing.moveCount
            guard isFaster || isTieWithFewerMoves else {
                return false
            }
        }
        var updated = snapshot.bestByTargetTile
        updated[targetTile] = SessionSpeedBenchmarkRecord(
            id: id,
            targetTile: targetTile,
            elapsedSeconds: elapsedSeconds,
            moveCount: moveCount,
            recordedAt: recordedAt
        )
        return persist(SessionSpeedBenchmarkSnapshot(bestByTargetTile: updated))
    }

    @discardableResult
    public func clearTarget(_ targetTile: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard SessionSpeedBenchmarkBounds.isValidTargetTile(targetTile) else {
            lastError = .invalidTargetTile
            return false
        }
        guard snapshot.bestByTargetTile[targetTile] != nil else {
            return false
        }
        var updated = snapshot.bestByTargetTile
        updated.removeValue(forKey: targetTile)
        return persist(SessionSpeedBenchmarkSnapshot(bestByTargetTile: updated))
    }

    public func reset() {
        store.clear()
        snapshot = SessionSpeedBenchmarkSnapshot()
        lastError = nil
    }

    private func persist(_ updated: SessionSpeedBenchmarkSnapshot) -> Bool {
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
        } catch let error as SessionSpeedBenchmarkError {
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

public enum SessionSpeedBenchmarkVisualState: String, Equatable, Sendable {
    case empty
    case populated
}

@available(macOS 11.0, iOS 14.0, *)
public struct SessionSpeedBenchmarkCardView: View {
    public let snapshot: SessionSpeedBenchmarkSnapshot

    public init(snapshot: SessionSpeedBenchmarkSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: SessionSpeedBenchmarkVisualState {
        snapshot.isEmpty ? .empty : .populated
    }

    public var accessibilitySummary: String {
        snapshot.isEmpty
            ? "No session speed benchmarks recorded"
            : "\(snapshot.sortedTargets.count) target tile benchmarks recorded"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Session Speed Benchmarks")
                .font(.headline)
            if snapshot.isEmpty {
                Text("Reach a target tile to set your first speed benchmark.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                ForEach(snapshot.sortedTargets, id: \.self) { target in
                    if let record = snapshot.bestRecord(for: target) {
                        Text(record.summaryLabel)
                            .font(.caption)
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
public struct SessionSpeedBenchmarkErrorBannerView: View {
    public let error: SessionSpeedBenchmarkError
    public let onReset: () -> Void

    public init(error: SessionSpeedBenchmarkError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset session speed benchmarks")
        }
        .padding(10)
    }
}
#endif
