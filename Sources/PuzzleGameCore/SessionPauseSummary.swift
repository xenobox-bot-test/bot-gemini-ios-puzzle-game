import Foundation

public struct SessionPauseSummarySnapshot: Codable, Equatable, Sendable {
    public let pauseCount: Int
    public let totalPausedSeconds: Int
    public let longestPauseSeconds: Int
    public let lastPausedScore: Int
    public let lastPausedHighestTile: Int
    public let isCurrentlyPaused: Bool

    public init(
        pauseCount: Int = 0,
        totalPausedSeconds: Int = 0,
        longestPauseSeconds: Int = 0,
        lastPausedScore: Int = 0,
        lastPausedHighestTile: Int = 0,
        isCurrentlyPaused: Bool = false
    ) {
        self.pauseCount = max(0, pauseCount)
        self.totalPausedSeconds = max(0, totalPausedSeconds)
        self.longestPauseSeconds = max(0, longestPauseSeconds)
        self.lastPausedScore = max(0, lastPausedScore)
        self.lastPausedHighestTile = max(0, lastPausedHighestTile)
        self.isCurrentlyPaused = isCurrentlyPaused
    }

    public var averagePauseSeconds: Int {
        guard pauseCount > 0 else { return 0 }
        return totalPausedSeconds / pauseCount
    }

    public var statusLabel: String {
        if isCurrentlyPaused {
            return "Paused (score \(lastPausedScore))"
        }
        if pauseCount == 0 {
            return "No pauses recorded"
        }
        return "Paused \(pauseCount)x · avg \(averagePauseSeconds)s"
    }
}

public enum SessionPauseSummaryError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidDuration
    case invalidBoardState

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Session pause summary could not be loaded."
        case .saveFailed:
            return "Session pause summary could not be saved."
        case .invalidDuration:
            return "Pause duration cannot be negative."
        case .invalidBoardState:
            return "Paused score and highest tile cannot be negative."
        }
    }
}

public protocol SessionPauseSummaryStore: AnyObject {
    func load() throws -> SessionPauseSummarySnapshot
    func save(_ snapshot: SessionPauseSummarySnapshot) throws
    func clear()
}

public final class InMemorySessionPauseSummaryStore: SessionPauseSummaryStore {
    private var snapshot: SessionPauseSummarySnapshot

    public init(initialSnapshot: SessionPauseSummarySnapshot = SessionPauseSummarySnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> SessionPauseSummarySnapshot {
        snapshot
    }

    public func save(_ snapshot: SessionPauseSummarySnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = SessionPauseSummarySnapshot()
    }
}

public final class UserDefaultsSessionPauseSummaryStore: SessionPauseSummaryStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.session_pause_summary.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SessionPauseSummarySnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return SessionPauseSummarySnapshot()
        }
        do {
            let decoded = try decoder.decode(SessionPauseSummarySnapshot.self, from: data)
            guard decoded.longestPauseSeconds <= decoded.totalPausedSeconds else {
                throw SessionPauseSummaryError.corruptedData
            }
            return decoded
        } catch let error as SessionPauseSummaryError {
            throw error
        } catch {
            throw SessionPauseSummaryError.corruptedData
        }
    }

    public func save(_ snapshot: SessionPauseSummarySnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw SessionPauseSummaryError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SessionPauseSummaryController {
    private let store: SessionPauseSummaryStore
    public private(set) var snapshot: SessionPauseSummarySnapshot
    public private(set) var lastError: SessionPauseSummaryError?

    public init(store: SessionPauseSummaryStore = InMemorySessionPauseSummaryStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as SessionPauseSummaryError {
            self.snapshot = SessionPauseSummarySnapshot()
            self.lastError = error
        } catch {
            self.snapshot = SessionPauseSummarySnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func markPaused(score: Int, highestTile: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard score >= 0, highestTile >= 0 else {
            lastError = .invalidBoardState
            return false
        }
        return persist(SessionPauseSummarySnapshot(
            pauseCount: snapshot.isCurrentlyPaused ? snapshot.pauseCount : snapshot.pauseCount + 1,
            totalPausedSeconds: snapshot.totalPausedSeconds,
            longestPauseSeconds: snapshot.longestPauseSeconds,
            lastPausedScore: score,
            lastPausedHighestTile: highestTile,
            isCurrentlyPaused: true
        ))
    }

    @discardableResult
    public func markResumed(elapsedSeconds: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard elapsedSeconds >= 0 else {
            lastError = .invalidDuration
            return false
        }
        guard snapshot.isCurrentlyPaused else {
            return false
        }
        return persist(SessionPauseSummarySnapshot(
            pauseCount: snapshot.pauseCount,
            totalPausedSeconds: snapshot.totalPausedSeconds + elapsedSeconds,
            longestPauseSeconds: max(snapshot.longestPauseSeconds, elapsedSeconds),
            lastPausedScore: snapshot.lastPausedScore,
            lastPausedHighestTile: snapshot.lastPausedHighestTile,
            isCurrentlyPaused: false
        ))
    }

    public func reset() {
        store.clear()
        snapshot = SessionPauseSummarySnapshot()
        lastError = nil
    }

    private func persist(_ updated: SessionPauseSummarySnapshot) -> Bool {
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
        } catch let error as SessionPauseSummaryError {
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

public enum SessionPauseSummaryVisualState: String, Equatable, Sendable {
    case idle
    case paused
    case recorded
}

@available(macOS 11.0, iOS 14.0, *)
public struct SessionPauseSummaryCardView: View {
    public let snapshot: SessionPauseSummarySnapshot
    public let onResume: (() -> Void)?

    public init(snapshot: SessionPauseSummarySnapshot, onResume: (() -> Void)? = nil) {
        self.snapshot = snapshot
        self.onResume = onResume
    }

    public var visualState: SessionPauseSummaryVisualState {
        if snapshot.isCurrentlyPaused {
            return .paused
        }
        return snapshot.pauseCount > 0 ? .recorded : .idle
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .idle:
            return "No session pauses recorded"
        case .paused:
            return "Session paused at score \(snapshot.lastPausedScore), highest tile \(snapshot.lastPausedHighestTile)"
        case .recorded:
            return "Paused \(snapshot.pauseCount) times, average \(snapshot.averagePauseSeconds) seconds, longest \(snapshot.longestPauseSeconds) seconds"
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Session Pause Summary")
                .font(.headline)
            Text(snapshot.statusLabel)
                .font(.subheadline)
            if snapshot.pauseCount > 0 {
                Text("Longest pause: \(snapshot.longestPauseSeconds)s")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            if snapshot.isCurrentlyPaused, let onResume {
                Button("Resume", action: onResume)
                    .accessibilityLabel("Resume paused session")
            }
        }
        .padding(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct SessionPauseSummaryErrorBannerView: View {
    public let error: SessionPauseSummaryError
    public let onReset: () -> Void

    public init(error: SessionPauseSummaryError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset session pause summary")
        }
        .padding(10)
    }
}
#endif
