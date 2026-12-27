import Foundation

public enum ReplayPlaybackSpeed: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case half
    case normal
    case fast
    case double
    case quadruple

    public var id: String { rawValue }

    public var multiplier: Double {
        switch self {
        case .half:
            return 0.5
        case .normal:
            return 1.0
        case .fast:
            return 1.5
        case .double:
            return 2.0
        case .quadruple:
            return 4.0
        }
    }

    public var displayName: String {
        switch self {
        case .half:
            return "0.5x"
        case .normal:
            return "1.0x"
        case .fast:
            return "1.5x"
        case .double:
            return "2.0x"
        case .quadruple:
            return "4.0x"
        }
    }
}

public enum ReplayLoopMode: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case none
    case repeatSingle
    case autoAdvanceNext

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none:
            return "Stop at End"
        case .repeatSingle:
            return "Loop Replay"
        case .autoAdvanceNext:
            return "Auto-Play Next"
        }
    }
}

public enum ReplaySkipPauseBounds {
    public static let minThresholdSeconds: Int = 1
    public static let maxThresholdSeconds: Int = 30
    public static let defaultThresholdSeconds: Int = 5

    public static func isValid(_ value: Int) -> Bool {
        value >= minThresholdSeconds && value <= maxThresholdSeconds
    }
}

public struct MatchReplayPlaybackPreferencesSnapshot: Codable, Equatable, Sendable {
    public let playbackSpeed: ReplayPlaybackSpeed
    public let loopMode: ReplayLoopMode
    public let skipIdlePauses: Bool
    public let skipIdleThresholdSeconds: Int
    public let showMoveAnnotations: Bool

    public init(
        playbackSpeed: ReplayPlaybackSpeed = .normal,
        loopMode: ReplayLoopMode = .none,
        skipIdlePauses: Bool = true,
        skipIdleThresholdSeconds: Int = ReplaySkipPauseBounds.defaultThresholdSeconds,
        showMoveAnnotations: Bool = true
    ) {
        self.playbackSpeed = playbackSpeed
        self.loopMode = loopMode
        self.skipIdlePauses = skipIdlePauses
        self.skipIdleThresholdSeconds = min(
            ReplaySkipPauseBounds.maxThresholdSeconds,
            max(ReplaySkipPauseBounds.minThresholdSeconds, skipIdleThresholdSeconds)
        )
        self.showMoveAnnotations = showMoveAnnotations
    }

    private enum CodingKeys: String, CodingKey {
        case playbackSpeed
        case loopMode
        case skipIdlePauses
        case skipIdleThresholdSeconds
        case showMoveAnnotations
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let threshold = try container.decode(Int.self, forKey: .skipIdleThresholdSeconds)
        guard ReplaySkipPauseBounds.isValid(threshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .skipIdleThresholdSeconds,
                in: container,
                debugDescription: "skipIdleThresholdSeconds out of bounds"
            )
        }
        self.playbackSpeed = try container.decode(ReplayPlaybackSpeed.self, forKey: .playbackSpeed)
        self.loopMode = try container.decode(ReplayLoopMode.self, forKey: .loopMode)
        self.skipIdlePauses = try container.decode(Bool.self, forKey: .skipIdlePauses)
        self.skipIdleThresholdSeconds = threshold
        self.showMoveAnnotations = try container.decode(Bool.self, forKey: .showMoveAnnotations)
    }

    public static let `default` = MatchReplayPlaybackPreferencesSnapshot()

    public func effectiveStepDuration(rawIntervalSeconds: Double) -> Double {
        guard rawIntervalSeconds.isFinite, rawIntervalSeconds > 0 else {
            return 0
        }
        let cappedInterval: Double
        if skipIdlePauses {
            cappedInterval = min(rawIntervalSeconds, Double(skipIdleThresholdSeconds))
        } else {
            cappedInterval = rawIntervalSeconds
        }
        let scaled = cappedInterval / playbackSpeed.multiplier
        return scaled.isFinite ? scaled : Double.greatestFiniteMagnitude
    }
}

public enum MatchReplayPlaybackPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case invalidSkipThreshold(Int)
    case persistenceFailure(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved replay playback preferences could not be read. Reset to defaults to continue."
        case .invalidSkipThreshold(let value):
            return "Idle skip threshold \(value)s must be between \(ReplaySkipPauseBounds.minThresholdSeconds)s and \(ReplaySkipPauseBounds.maxThresholdSeconds)s."
        case .persistenceFailure(let detail):
            return "Could not save replay playback preferences: \(detail)"
        }
    }
}

public protocol MatchReplayPlaybackPreferencesStore: AnyObject {
    func load() throws -> MatchReplayPlaybackPreferencesSnapshot?
    func save(_ snapshot: MatchReplayPlaybackPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryMatchReplayPlaybackPreferencesStore: MatchReplayPlaybackPreferencesStore {
    public var storedSnapshot: MatchReplayPlaybackPreferencesSnapshot?
    public var loadError: MatchReplayPlaybackPreferencesError?
    public var saveError: MatchReplayPlaybackPreferencesError?
    public var clearError: MatchReplayPlaybackPreferencesError?
    public private(set) var saveCallCount: Int = 0

    public init(initial: MatchReplayPlaybackPreferencesSnapshot? = nil) {
        self.storedSnapshot = initial
    }

    public func load() throws -> MatchReplayPlaybackPreferencesSnapshot? {
        if let loadError {
            throw loadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: MatchReplayPlaybackPreferencesSnapshot) throws {
        if let saveError {
            throw saveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        if let clearError {
            throw clearError
        }
        storedSnapshot = nil
    }
}

public final class UserDefaultsMatchReplayPlaybackPreferencesStore: MatchReplayPlaybackPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.match_replay_playback_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MatchReplayPlaybackPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(MatchReplayPlaybackPreferencesSnapshot.self, from: data)
        } catch {
            throw MatchReplayPlaybackPreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: MatchReplayPlaybackPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MatchReplayPlaybackPreferencesError.persistenceFailure(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class MatchReplayPlaybackPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: MatchReplayPlaybackPreferencesSnapshot
    @Published public private(set) var error: MatchReplayPlaybackPreferencesError?
    @Published public private(set) var isCorrupted: Bool = false

    private let store: MatchReplayPlaybackPreferencesStore

    public init(store: MatchReplayPlaybackPreferencesStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? .default
        } catch let prefError as MatchReplayPlaybackPreferencesError {
            self.snapshot = .default
            self.error = prefError
            if prefError == .corruptedData {
                self.isCorrupted = true
            }
        } catch {
            self.snapshot = .default
            self.error = .persistenceFailure(error.localizedDescription)
        }
    }

    @discardableResult
    public func setPlaybackSpeed(_ speed: ReplayPlaybackSpeed) -> Bool {
        update(
            MatchReplayPlaybackPreferencesSnapshot(
                playbackSpeed: speed,
                loopMode: snapshot.loopMode,
                skipIdlePauses: snapshot.skipIdlePauses,
                skipIdleThresholdSeconds: snapshot.skipIdleThresholdSeconds,
                showMoveAnnotations: snapshot.showMoveAnnotations
            )
        )
    }

    @discardableResult
    public func setLoopMode(_ mode: ReplayLoopMode) -> Bool {
        update(
            MatchReplayPlaybackPreferencesSnapshot(
                playbackSpeed: snapshot.playbackSpeed,
                loopMode: mode,
                skipIdlePauses: snapshot.skipIdlePauses,
                skipIdleThresholdSeconds: snapshot.skipIdleThresholdSeconds,
                showMoveAnnotations: snapshot.showMoveAnnotations
            )
        )
    }

    @discardableResult
    public func setSkipIdlePauses(_ enabled: Bool) -> Bool {
        update(
            MatchReplayPlaybackPreferencesSnapshot(
                playbackSpeed: snapshot.playbackSpeed,
                loopMode: snapshot.loopMode,
                skipIdlePauses: enabled,
                skipIdleThresholdSeconds: snapshot.skipIdleThresholdSeconds,
                showMoveAnnotations: snapshot.showMoveAnnotations
            )
        )
    }

    @discardableResult
    public func setSkipIdleThresholdSeconds(_ seconds: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard ReplaySkipPauseBounds.isValid(seconds) else {
            error = .invalidSkipThreshold(seconds)
            return false
        }
        return update(
            MatchReplayPlaybackPreferencesSnapshot(
                playbackSpeed: snapshot.playbackSpeed,
                loopMode: snapshot.loopMode,
                skipIdlePauses: snapshot.skipIdlePauses,
                skipIdleThresholdSeconds: seconds,
                showMoveAnnotations: snapshot.showMoveAnnotations
            )
        )
    }

    @discardableResult
    public func setShowMoveAnnotations(_ enabled: Bool) -> Bool {
        update(
            MatchReplayPlaybackPreferencesSnapshot(
                playbackSpeed: snapshot.playbackSpeed,
                loopMode: snapshot.loopMode,
                skipIdlePauses: snapshot.skipIdlePauses,
                skipIdleThresholdSeconds: snapshot.skipIdleThresholdSeconds,
                showMoveAnnotations: enabled
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            isCorrupted = false
            return true
        } catch let prefError as MatchReplayPlaybackPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }

    private func update(_ next: MatchReplayPlaybackPreferencesSnapshot) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard next != snapshot else {
            return true
        }
        do {
            try store.save(next)
            snapshot = next
            error = nil
            return true
        } catch let prefError as MatchReplayPlaybackPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct MatchReplayPlaybackPreferencesErrorBannerView: View {
    public let error: MatchReplayPlaybackPreferencesError
    public let onReset: () -> Void

    public init(error: MatchReplayPlaybackPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(error.userMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
    }
}

public struct MatchReplayPlaybackPreferencesCardView: View {
    @ObservedObject private var controller: MatchReplayPlaybackPreferencesController

    public init(controller: MatchReplayPlaybackPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                MatchReplayPlaybackPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Playback Speed",
                selection: Binding(
                    get: { controller.snapshot.playbackSpeed },
                    set: { _ = controller.setPlaybackSpeed($0) }
                )
            ) {
                ForEach(ReplayPlaybackSpeed.allCases) { speed in
                    Text(speed.displayName).tag(speed)
                }
            }
            Picker(
                "Loop Mode",
                selection: Binding(
                    get: { controller.snapshot.loopMode },
                    set: { _ = controller.setLoopMode($0) }
                )
            ) {
                ForEach(ReplayLoopMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            Toggle(
                "Skip Idle Pauses",
                isOn: Binding(
                    get: { controller.snapshot.skipIdlePauses },
                    set: { _ = controller.setSkipIdlePauses($0) }
                )
            )
            Stepper(
                "Idle Pause Cap: \(controller.snapshot.skipIdleThresholdSeconds)s",
                value: Binding(
                    get: { controller.snapshot.skipIdleThresholdSeconds },
                    set: { _ = controller.setSkipIdleThresholdSeconds($0) }
                ),
                in: ReplaySkipPauseBounds.minThresholdSeconds...ReplaySkipPauseBounds.maxThresholdSeconds
            )
            .disabled(!controller.snapshot.skipIdlePauses)
            Toggle(
                "Show Move Annotations",
                isOn: Binding(
                    get: { controller.snapshot.showMoveAnnotations },
                    set: { _ = controller.setShowMoveAnnotations($0) }
                )
            )
        }
    }
}
#endif
