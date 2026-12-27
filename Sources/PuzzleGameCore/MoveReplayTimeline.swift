import Foundation

public struct MoveReplayStep: Codable, Equatable, Sendable, Identifiable {
    public let id: Int
    public let direction: MoveDirection
    public let scoreAfter: Int
    public let scoreDelta: Int
    public let highestTile: Int
    public let cells: [[Int]]

    public init(
        id: Int,
        direction: MoveDirection,
        scoreAfter: Int,
        scoreDelta: Int,
        highestTile: Int,
        cells: [[Int]]
    ) {
        self.id = max(0, id)
        self.direction = direction
        self.scoreAfter = max(0, scoreAfter)
        self.scoreDelta = max(0, scoreDelta)
        self.highestTile = max(0, highestTile)
        self.cells = cells
    }
}

public enum MoveReplayTimelineError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
}

public struct MoveReplayTimelineSnapshot: Codable, Equatable, Sendable {
    public var steps: [MoveReplayStep]
    public var maxSteps: Int
    public var currentIndex: Int
    public var isPlaying: Bool

    public init(
        steps: [MoveReplayStep] = [],
        maxSteps: Int = 200,
        currentIndex: Int = 0,
        isPlaying: Bool = false
    ) {
        self.maxSteps = max(1, maxSteps)
        self.steps = Array(steps.suffix(self.maxSteps))
        if self.steps.isEmpty {
            self.currentIndex = 0
            self.isPlaying = false
        } else {
            self.currentIndex = min(max(0, currentIndex), self.steps.count - 1)
            self.isPlaying = isPlaying
        }
    }

    public var currentStep: MoveReplayStep? {
        guard !steps.isEmpty, currentIndex >= 0, currentIndex < steps.count else {
            return nil
        }
        return steps[currentIndex]
    }

    public var canStepBackward: Bool {
        !steps.isEmpty && currentIndex > 0
    }

    public var canStepForward: Bool {
        !steps.isEmpty && currentIndex < steps.count - 1
    }
}

public protocol MoveReplayTimelineStore {
    func load() throws -> MoveReplayTimelineSnapshot?
    func save(_ snapshot: MoveReplayTimelineSnapshot) throws
    func clear()
}

public final class InMemoryMoveReplayTimelineStore: MoveReplayTimelineStore {
    public var storedSnapshot: MoveReplayTimelineSnapshot?
    public var shouldThrowCorrupted: Bool
    public var shouldThrowOnSave: Bool

    public init(
        storedSnapshot: MoveReplayTimelineSnapshot? = nil,
        shouldThrowCorrupted: Bool = false,
        shouldThrowOnSave: Bool = false
    ) {
        self.storedSnapshot = storedSnapshot
        self.shouldThrowCorrupted = shouldThrowCorrupted
        self.shouldThrowOnSave = shouldThrowOnSave
    }

    public func load() throws -> MoveReplayTimelineSnapshot? {
        if shouldThrowCorrupted {
            throw MoveReplayTimelineError.corruptedData
        }
        return storedSnapshot
    }

    public func save(_ snapshot: MoveReplayTimelineSnapshot) throws {
        if shouldThrowOnSave {
            throw MoveReplayTimelineError.saveFailed
        }
        storedSnapshot = snapshot
    }

    public func clear() {
        storedSnapshot = nil
    }
}

public final class UserDefaultsMoveReplayTimelineStore: MoveReplayTimelineStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(userDefaults: UserDefaults = .standard, key: String = "puzzle_game.move_replay_timeline.v1") {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MoveReplayTimelineSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(MoveReplayTimelineSnapshot.self, from: data)
        } catch {
            throw MoveReplayTimelineError.corruptedData
        }
    }

    public func save(_ snapshot: MoveReplayTimelineSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MoveReplayTimelineError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MoveReplayTimelineController {
    private let store: MoveReplayTimelineStore
    public private(set) var snapshot: MoveReplayTimelineSnapshot
    public private(set) var lastError: MoveReplayTimelineError?

    public init(store: MoveReplayTimelineStore, maxSteps: Int = 200) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = MoveReplayTimelineSnapshot(
                    steps: loaded.steps,
                    maxSteps: loaded.maxSteps,
                    currentIndex: loaded.currentIndex,
                    isPlaying: false
                )
            } else {
                self.snapshot = MoveReplayTimelineSnapshot(maxSteps: maxSteps)
            }
            self.lastError = nil
        } catch let error as MoveReplayTimelineError {
            self.snapshot = MoveReplayTimelineSnapshot(maxSteps: maxSteps)
            self.lastError = error
        } catch {
            self.snapshot = MoveReplayTimelineSnapshot(maxSteps: maxSteps)
            self.lastError = .corruptedData
        }
    }

    public func append(
        direction: MoveDirection,
        scoreAfter: Int,
        scoreDelta: Int,
        highestTile: Int,
        cells: [[Int]]
    ) {
        let nextID = (snapshot.steps.last?.id ?? 0) + 1
        let step = MoveReplayStep(
            id: nextID,
            direction: direction,
            scoreAfter: scoreAfter,
            scoreDelta: scoreDelta,
            highestTile: highestTile,
            cells: cells
        )
        var updated = snapshot.steps
        updated.append(step)
        let trimmed = Array(updated.suffix(snapshot.maxSteps))
        let next = MoveReplayTimelineSnapshot(
            steps: trimmed,
            maxSteps: snapshot.maxSteps,
            currentIndex: max(0, trimmed.count - 1),
            isPlaying: false
        )
        persist(next)
    }

    public func stepBackward() {
        guard snapshot.canStepBackward else { return }
        var next = snapshot
        next.currentIndex -= 1
        next.isPlaying = false
        persist(next)
    }

    public func stepForward() {
        guard snapshot.canStepForward else { return }
        var next = snapshot
        next.currentIndex += 1
        persist(next)
    }

    public func seek(to index: Int) {
        guard !snapshot.steps.isEmpty else { return }
        let targetIndex = min(max(0, index), snapshot.steps.count - 1)
        guard targetIndex != snapshot.currentIndex else { return }
        var next = snapshot
        next.currentIndex = targetIndex
        persist(next)
    }

    public func togglePlayback() {
        guard !snapshot.steps.isEmpty else { return }
        var next = snapshot
        next.isPlaying.toggle()
        persist(next)
    }

    public func popLast() {
        guard !snapshot.steps.isEmpty else { return }
        var updated = snapshot.steps
        updated.removeLast()
        let next = MoveReplayTimelineSnapshot(
            steps: updated,
            maxSteps: snapshot.maxSteps,
            currentIndex: max(0, updated.count - 1),
            isPlaying: false
        )
        persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = MoveReplayTimelineSnapshot(maxSteps: snapshot.maxSteps)
        lastError = nil
    }

    private func persist(_ next: MoveReplayTimelineSnapshot) {
        guard lastError != .corruptedData else {
            return
        }
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
        } catch let error as MoveReplayTimelineError {
            lastError = error
        } catch {
            lastError = .saveFailed
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct MoveReplayTimelineCardView: View {
    public enum VisualState: Equatable, Sendable {
        case normal
        case warning
        case error
    }

    public let snapshot: MoveReplayTimelineSnapshot
    public let error: MoveReplayTimelineError?
    public let onStepBackward: (() -> Void)?
    public let onTogglePlayback: (() -> Void)?
    public let onStepForward: (() -> Void)?
    public let onReset: (() -> Void)?

    public init(
        snapshot: MoveReplayTimelineSnapshot,
        error: MoveReplayTimelineError? = nil,
        onStepBackward: (() -> Void)? = nil,
        onTogglePlayback: (() -> Void)? = nil,
        onStepForward: (() -> Void)? = nil,
        onReset: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.error = error
        self.onStepBackward = onStepBackward
        self.onTogglePlayback = onTogglePlayback
        self.onStepForward = onStepForward
        self.onReset = onReset
    }

    public var isAtCapacity: Bool {
        snapshot.steps.count >= snapshot.maxSteps
    }

    public var visualState: VisualState {
        if error != nil {
            return .error
        }
        if isAtCapacity {
            return .warning
        }
        return .normal
    }

    public var errorDetailText: String? {
        guard let error else { return nil }
        switch error {
        case .corruptedData:
            return "Replay timeline could not be loaded."
        case .saveFailed:
            return "Replay timeline changes could not be saved."
        }
    }

    public var progressLabel: String {
        if error != nil {
            return "Replay: Error"
        }
        if snapshot.steps.isEmpty {
            return "Replay: 0 steps"
        }
        return "Replay: \(snapshot.currentIndex + 1)/\(snapshot.steps.count)"
    }

    public var playbackStatusText: String {
        if error != nil {
            return "Error"
        }
        if snapshot.steps.isEmpty {
            return "Empty"
        }
        return snapshot.isPlaying ? "Playing" : "Paused"
    }

    public var accessibilitySummary: String {
        if let errorDetailText {
            return "\(progressLabel), \(errorDetailText)"
        }
        guard let step = snapshot.currentStep else {
            return "Replay: 0 steps, Empty"
        }
        var summary = "\(progressLabel), \(playbackStatusText), Score \(step.scoreAfter), Max \(step.highestTile)"
        if isAtCapacity {
            summary += ", history limit reached"
        }
        return summary
    }

    public var accessibilityHint: String {
        if error != nil {
            return "Clear to reset replay timeline"
        }
        if snapshot.steps.isEmpty {
            return "Make a move to record replay history"
        }
        if isAtCapacity {
            return "Oldest replay steps will be replaced or Clear to reset"
        }
        return snapshot.isPlaying
            ? "Use Pause or step controls to inspect moves"
            : "Use Play, Prev, or Next to inspect recorded moves"
    }

    public var body: some View {
        let backgroundColor: Color
        switch visualState {
        case .error:
            backgroundColor = Color.red.opacity(0.12)
        case .warning:
            backgroundColor = Color.orange.opacity(0.14)
        case .normal:
            backgroundColor = Color.secondary.opacity(0.08)
        }
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(progressLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if let onReset, (!snapshot.steps.isEmpty || error != nil) {
                    Button("Clear", action: onReset)
                        .font(.caption2.weight(.semibold))
                        .accessibilityLabel("Clear replay timeline")
                }
            }
            if let errorDetailText {
                Text(errorDetailText)
                    .font(.caption2)
                    .foregroundColor(.red)
            } else if let step = snapshot.currentStep {
                if isAtCapacity {
                    Text("Replay limit reached (\(snapshot.maxSteps) steps)")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.orange)
                }
                Text("Score \(step.scoreAfter) (+\(step.scoreDelta)) · Max \(step.highestTile)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                HStack(spacing: 12) {
                    Button("Prev") { onStepBackward?() }
                        .disabled(!snapshot.canStepBackward)
                        .accessibilityLabel("Previous replay step")
                    Button(snapshot.isPlaying ? "Pause" : "Play") { onTogglePlayback?() }
                        .accessibilityLabel(snapshot.isPlaying ? "Pause replay" : "Play replay")
                    Button("Next") { onStepForward?() }
                        .disabled(!snapshot.canStepForward)
                        .accessibilityLabel("Next replay step")
                }
                .font(.caption2.weight(.semibold))
            } else {
                Text("Make a move to record replay history.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(10)
        .background(backgroundColor)
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
