import Foundation

public struct MovePaceSnapshot: Codable, Equatable, Sendable {
    public let totalMoves: Int
    public let totalActiveSeconds: Double
    public let bestMovesPerMinute: Double

    public init(
        totalMoves: Int = 0,
        totalActiveSeconds: Double = 0,
        bestMovesPerMinute: Double = 0
    ) {
        self.totalMoves = max(0, totalMoves)
        self.totalActiveSeconds = max(0, totalActiveSeconds)
        self.bestMovesPerMinute = max(0, bestMovesPerMinute)
    }

    public var averageMovesPerMinute: Double {
        guard totalMoves > 0, totalActiveSeconds > 0 else {
            return 0
        }
        return Double(totalMoves) / (totalActiveSeconds / 60.0)
    }

    public var formattedAveragePace: String {
        String(format: "%.1f mpm", averageMovesPerMinute)
    }

    public var formattedBestPace: String {
        String(format: "%.1f mpm", bestMovesPerMinute)
    }
}

public enum MovePaceError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidSession

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Move pace history could not be loaded."
        case .saveFailed:
            return "Move pace changes could not be saved."
        case .invalidSession:
            return "Session moves and duration must be greater than zero."
        }
    }
}

public protocol MovePaceStore {
    func load() throws -> MovePaceSnapshot
    func save(_ snapshot: MovePaceSnapshot) throws
    func clear()
}

public final class InMemoryMovePaceStore: MovePaceStore {
    private var snapshot: MovePaceSnapshot

    public init(initialSnapshot: MovePaceSnapshot = MovePaceSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MovePaceSnapshot {
        snapshot
    }

    public func save(_ snapshot: MovePaceSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MovePaceSnapshot()
    }
}

public final class UserDefaultsMovePaceStore: MovePaceStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.move_pace.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MovePaceSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MovePaceSnapshot()
        }
        do {
            return try decoder.decode(MovePaceSnapshot.self, from: data)
        } catch {
            throw MovePaceError.corruptedData
        }
    }

    public func save(_ snapshot: MovePaceSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MovePaceError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MovePaceController {
    private let store: MovePaceStore
    public private(set) var snapshot: MovePaceSnapshot
    public private(set) var lastError: MovePaceError?

    public init(store: MovePaceStore = InMemoryMovePaceStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MovePaceError {
            self.snapshot = MovePaceSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MovePaceSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordSession(moves: Int, durationSeconds: Double) -> Bool {
        guard moves > 0, durationSeconds > 0 else {
            lastError = .invalidSession
            return false
        }
        guard lastError != .corruptedData else {
            return false
        }
        let sessionPace = Double(moves) / (durationSeconds / 60.0)
        let updated = MovePaceSnapshot(
            totalMoves: snapshot.totalMoves + moves,
            totalActiveSeconds: snapshot.totalActiveSeconds + durationSeconds,
            bestMovesPerMinute: max(snapshot.bestMovesPerMinute, sessionPace)
        )
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MovePaceError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }

    public func reset() {
        store.clear()
        snapshot = MovePaceSnapshot()
        lastError = nil
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum MovePaceVisualState: String, Equatable, Sendable {
    case idle
    case steady
    case brisk
}

@available(macOS 11.0, iOS 14.0, *)
public struct MovePaceCardView: View {
    public static let briskThresholdMovesPerMinute: Double = 30.0

    public let snapshot: MovePaceSnapshot

    public init(snapshot: MovePaceSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: MovePaceVisualState {
        let average = snapshot.averageMovesPerMinute
        if average <= 0 {
            return .idle
        }
        return average >= Self.briskThresholdMovesPerMinute ? .brisk : .steady
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .idle:
            return "No move pace data recorded yet"
        case .steady:
            return "Steady move pace, average \(snapshot.formattedAveragePace), best \(snapshot.formattedBestPace)"
        case .brisk:
            return "Brisk move pace, average \(snapshot.formattedAveragePace), best \(snapshot.formattedBestPace)"
        }
    }

    public var accessibilityHintText: String {
        switch visualState {
        case .idle:
            return "Finish a move session to track your moves per minute."
        case .steady:
            return "Keep playing to push your average pace above 30 moves per minute."
        case .brisk:
            return "You are maintaining a fast rhythm across your recorded sessions."
        }
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: visualState == .brisk ? "hare.fill" : (visualState == .steady ? "gauge" : "clock"))
                .foregroundColor(visualState == .brisk ? .green : (visualState == .steady ? .blue : .secondary))
            VStack(alignment: .leading, spacing: 2) {
                Text("Move Pace")
                    .font(.caption.weight(.semibold))
                Text(visualState == .idle ? "No pace data yet" : "Avg \(snapshot.formattedAveragePace) · Best \(snapshot.formattedBestPace)")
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
public struct MovePaceErrorBannerView: View {
    public let error: MovePaceError
    public let onReset: (() -> Void)?

    public init(error: MovePaceError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
                .foregroundColor(.primary)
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
        .accessibilityHint(Text("Activate Reset to clear corrupted move pace history."))
    }
}
#endif
