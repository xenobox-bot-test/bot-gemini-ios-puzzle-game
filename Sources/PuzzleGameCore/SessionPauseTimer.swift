import Foundation

public enum SessionPauseState: String, Codable, CaseIterable, Equatable, Sendable {
    case running
    case paused
    case completed

    public var displayName: String {
        switch self {
        case .running:
            return "Running"
        case .paused:
            return "Paused"
        case .completed:
            return "Completed"
        }
    }
}

public enum SessionPauseTimerBounds {
    public static let minAutoPauseSeconds: Int = 15
    public static let maxAutoPauseSeconds: Int = 1800
    public static let defaultAutoPauseSeconds: Int = 120

    public static func isValidAutoPauseSeconds(_ value: Int) -> Bool {
        value >= minAutoPauseSeconds && value <= maxAutoPauseSeconds
    }
}

public struct SessionPauseTimerSnapshot: Codable, Equatable, Sendable {
    public let state: SessionPauseState
    public let activeElapsedSeconds: Int
    public let totalPausedSeconds: Int
    public let pauseCount: Int
    public let autoPauseIdleSeconds: Int
    public let autoPauseEnabled: Bool

    public init(
        state: SessionPauseState = .running,
        activeElapsedSeconds: Int = 0,
        totalPausedSeconds: Int = 0,
        pauseCount: Int = 0,
        autoPauseIdleSeconds: Int = SessionPauseTimerBounds.defaultAutoPauseSeconds,
        autoPauseEnabled: Bool = true
    ) {
        self.state = state
        self.activeElapsedSeconds = activeElapsedSeconds
        self.totalPausedSeconds = totalPausedSeconds
        self.pauseCount = pauseCount
        self.autoPauseIdleSeconds = autoPauseIdleSeconds
        self.autoPauseEnabled = autoPauseEnabled
    }

    public var totalWallClockSeconds: Int {
        let result = activeElapsedSeconds.addingReportingOverflow(totalPausedSeconds)
        return result.overflow ? Int.max : result.partialValue
    }

    public var isValid: Bool {
        activeElapsedSeconds >= 0 &&
        totalPausedSeconds >= 0 &&
        pauseCount >= 0 &&
        SessionPauseTimerBounds.isValidAutoPauseSeconds(autoPauseIdleSeconds)
    }

    public var summaryLabel: String {
        "\(state.displayName) · \(activeElapsedSeconds)s active · \(pauseCount) pauses"
    }
}

public enum SessionPauseTimerError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidDuration
    case invalidStateTransition
    case counterOverflow

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Session pause timer data could not be loaded."
        case .saveFailed:
            return "Session pause timer data could not be saved."
        case .invalidDuration:
            return "Duration must be within allowed bounds."
        case .invalidStateTransition:
            return "This timer action is not allowed in the current state."
        case .counterOverflow:
            return "Timer counter reached its maximum value."
        }
    }
}

public protocol SessionPauseTimerStore: AnyObject {
    func load() throws -> SessionPauseTimerSnapshot?
    func save(_ snapshot: SessionPauseTimerSnapshot) throws
    func clear()
}

public final class InMemorySessionPauseTimerStore: SessionPauseTimerStore {
    private var snapshot: SessionPauseTimerSnapshot?

    public init(initialSnapshot: SessionPauseTimerSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> SessionPauseTimerSnapshot? {
        snapshot
    }

    public func save(_ snapshot: SessionPauseTimerSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsSessionPauseTimerStore: SessionPauseTimerStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.session_pause_timer.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SessionPauseTimerSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: SessionPauseTimerSnapshot
        do {
            decoded = try decoder.decode(SessionPauseTimerSnapshot.self, from: data)
        } catch {
            throw SessionPauseTimerError.corruptedData
        }
        guard decoded.isValid else {
            throw SessionPauseTimerError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: SessionPauseTimerSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw SessionPauseTimerError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SessionPauseTimerController: ObservableObject {
    @Published public private(set) var snapshot: SessionPauseTimerSnapshot
    @Published public private(set) var lastError: SessionPauseTimerError?

    private let store: SessionPauseTimerStore

    public init(store: SessionPauseTimerStore = InMemorySessionPauseTimerStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? SessionPauseTimerSnapshot()
            self.lastError = nil
        } catch let error as SessionPauseTimerError {
            self.snapshot = SessionPauseTimerSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = SessionPauseTimerSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func pause() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.state != .completed else {
            lastError = .invalidStateTransition
            return false
        }
        if snapshot.state == .paused {
            return lastError == nil
        }
        let countResult = snapshot.pauseCount.addingReportingOverflow(1)
        guard !countResult.overflow else {
            lastError = .counterOverflow
            return false
        }
        return persist(SessionPauseTimerSnapshot(
            state: .paused,
            activeElapsedSeconds: snapshot.activeElapsedSeconds,
            totalPausedSeconds: snapshot.totalPausedSeconds,
            pauseCount: countResult.partialValue,
            autoPauseIdleSeconds: snapshot.autoPauseIdleSeconds,
            autoPauseEnabled: snapshot.autoPauseEnabled
        ))
    }

    @discardableResult
    public func resume() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.state != .completed else {
            lastError = .invalidStateTransition
            return false
        }
        if snapshot.state == .running {
            return lastError == nil
        }
        return persist(SessionPauseTimerSnapshot(
            state: .running,
            activeElapsedSeconds: snapshot.activeElapsedSeconds,
            totalPausedSeconds: snapshot.totalPausedSeconds,
            pauseCount: snapshot.pauseCount,
            autoPauseIdleSeconds: snapshot.autoPauseIdleSeconds,
            autoPauseEnabled: snapshot.autoPauseEnabled
        ))
    }

    @discardableResult
    public func complete() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.state == .completed {
            return lastError == nil
        }
        return persist(SessionPauseTimerSnapshot(
            state: .completed,
            activeElapsedSeconds: snapshot.activeElapsedSeconds,
            totalPausedSeconds: snapshot.totalPausedSeconds,
            pauseCount: snapshot.pauseCount,
            autoPauseIdleSeconds: snapshot.autoPauseIdleSeconds,
            autoPauseEnabled: snapshot.autoPauseEnabled
        ))
    }

    @discardableResult
    public func recordElapsed(seconds: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard seconds >= 0 else {
            lastError = .invalidDuration
            return false
        }
        if seconds == 0 {
            return lastError == nil
        }
        switch snapshot.state {
        case .running:
            let added = snapshot.activeElapsedSeconds.addingReportingOverflow(seconds)
            guard !added.overflow else {
                lastError = .counterOverflow
                return false
            }
            return persist(SessionPauseTimerSnapshot(
                state: snapshot.state,
                activeElapsedSeconds: added.partialValue,
                totalPausedSeconds: snapshot.totalPausedSeconds,
                pauseCount: snapshot.pauseCount,
                autoPauseIdleSeconds: snapshot.autoPauseIdleSeconds,
                autoPauseEnabled: snapshot.autoPauseEnabled
            ))
        case .paused:
            let added = snapshot.totalPausedSeconds.addingReportingOverflow(seconds)
            guard !added.overflow else {
                lastError = .counterOverflow
                return false
            }
            return persist(SessionPauseTimerSnapshot(
                state: snapshot.state,
                activeElapsedSeconds: snapshot.activeElapsedSeconds,
                totalPausedSeconds: added.partialValue,
                pauseCount: snapshot.pauseCount,
                autoPauseIdleSeconds: snapshot.autoPauseIdleSeconds,
                autoPauseEnabled: snapshot.autoPauseEnabled
            ))
        case .completed:
            lastError = .invalidStateTransition
            return false
        }
    }

    @discardableResult
    public func setAutoPause(enabled: Bool, idleSeconds: Int? = nil) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let nextIdle = idleSeconds ?? snapshot.autoPauseIdleSeconds
        guard SessionPauseTimerBounds.isValidAutoPauseSeconds(nextIdle) else {
            lastError = .invalidDuration
            return false
        }
        if snapshot.autoPauseEnabled == enabled && snapshot.autoPauseIdleSeconds == nextIdle {
            return lastError == nil
        }
        return persist(SessionPauseTimerSnapshot(
            state: snapshot.state,
            activeElapsedSeconds: snapshot.activeElapsedSeconds,
            totalPausedSeconds: snapshot.totalPausedSeconds,
            pauseCount: snapshot.pauseCount,
            autoPauseIdleSeconds: nextIdle,
            autoPauseEnabled: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = SessionPauseTimerSnapshot()
        lastError = nil
    }

    public func clearError() {
        lastError = nil
    }

    private func persist(_ updated: SessionPauseTimerSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as SessionPauseTimerError {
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

@available(macOS 11.0, iOS 14.0, *)
public struct SessionPauseTimerErrorBannerView: View {
    public let error: SessionPauseTimerError
    public let onDismiss: () -> Void

    public init(error: SessionPauseTimerError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 8) {
            Text(error.userFacingMessage)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(10)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct SessionPauseTimerCardView: View {
    @ObservedObject public var controller: SessionPauseTimerController

    public init(controller: SessionPauseTimerController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Session Timer")
                    .font(.headline)
                Spacer()
                Text(controller.snapshot.state.displayName)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Text(controller.snapshot.summaryLabel)
                .font(.subheadline)
                .foregroundColor(.secondary)

            if let error = controller.lastError {
                SessionPauseTimerErrorBannerView(error: error) {
                    controller.clearError()
                }
            }
        }
        .padding(14)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
