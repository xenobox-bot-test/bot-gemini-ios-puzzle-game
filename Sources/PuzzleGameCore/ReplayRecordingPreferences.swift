import Foundation

public enum ReplayRecordingBounds {
    public static let minSavedReplays: Int = 1
    public static let maxSavedReplays: Int = 30

    public static func isValidMaxSavedReplays(_ value: Int) -> Bool {
        value >= minSavedReplays && value <= maxSavedReplays
    }
}

public enum ReplayCompressionQuality: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case compact
    case balanced
    case high

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .compact:
            return "Compact"
        case .balanced:
            return "Balanced"
        case .high:
            return "High Detail"
        }
    }

    public var estimatedKilobytesPerMove: Double {
        switch self {
        case .compact:
            return 0.12
        case .balanced:
            return 0.25
        case .high:
            return 0.6
        }
    }
}

public struct ReplayRecordingPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let recordNewBestOnly: Bool
    public let maxSavedReplays: Int
    public let includeMoveTimestamps: Bool
    public let compressionQuality: ReplayCompressionQuality

    public init(
        enabled: Bool = true,
        recordNewBestOnly: Bool = true,
        maxSavedReplays: Int = 10,
        includeMoveTimestamps: Bool = true,
        compressionQuality: ReplayCompressionQuality = .balanced
    ) {
        self.enabled = enabled
        self.recordNewBestOnly = recordNewBestOnly
        self.maxSavedReplays = Swift.min(
            ReplayRecordingBounds.maxSavedReplays,
            Swift.max(ReplayRecordingBounds.minSavedReplays, maxSavedReplays)
        )
        self.includeMoveTimestamps = includeMoveTimestamps
        self.compressionQuality = compressionQuality
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case recordNewBestOnly
        case maxSavedReplays
        case includeMoveTimestamps
        case compressionQuality
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedMax = try container.decode(Int.self, forKey: .maxSavedReplays)
        guard ReplayRecordingBounds.isValidMaxSavedReplays(decodedMax) else {
            throw DecodingError.dataCorruptedError(
                forKey: .maxSavedReplays,
                in: container,
                debugDescription: "maxSavedReplays must be between 1 and 30"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.recordNewBestOnly = try container.decode(Bool.self, forKey: .recordNewBestOnly)
        self.maxSavedReplays = decodedMax
        self.includeMoveTimestamps = try container.decode(Bool.self, forKey: .includeMoveTimestamps)
        self.compressionQuality = try container.decode(ReplayCompressionQuality.self, forKey: .compressionQuality)
    }

    public static let `default` = ReplayRecordingPreferencesSnapshot()

    public func shouldRecordMatch(score: Int, previousBest: Int) -> Bool {
        guard enabled else {
            return false
        }
        if recordNewBestOnly {
            return score > previousBest
        }
        return score > 0
    }

    public func estimatedReplayKilobytes(moveCount: Int) -> Double {
        guard enabled, moveCount > 0 else {
            return 0.0
        }
        let timestampOverhead = includeMoveTimestamps ? 0.04 : 0.0
        return Double(moveCount) * (compressionQuality.estimatedKilobytesPerMove + timestampOverhead)
    }
}

public enum ReplayRecordingPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load replay recording preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save replay recording preferences: \(detail)"
        case .corruptedData(let detail):
            return "Replay recording preferences were corrupted: \(detail)"
        }
    }
}

public protocol ReplayRecordingPreferencesStore: AnyObject {
    func load() throws -> ReplayRecordingPreferencesSnapshot?
    func save(_ snapshot: ReplayRecordingPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryReplayRecordingPreferencesStore: ReplayRecordingPreferencesStore {
    public private(set) var storedSnapshot: ReplayRecordingPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: ReplayRecordingPreferencesError?
    public var forcedSaveError: ReplayRecordingPreferencesError?

    public init(initialSnapshot: ReplayRecordingPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> ReplayRecordingPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: ReplayRecordingPreferencesSnapshot) throws {
        if let forcedSaveError {
            throw forcedSaveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        clearCallCount += 1
        storedSnapshot = nil
    }
}

public final class UserDefaultsReplayRecordingPreferencesStore: ReplayRecordingPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.replayRecordingPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> ReplayRecordingPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(ReplayRecordingPreferencesSnapshot.self, from: data)
        } catch {
            throw ReplayRecordingPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: ReplayRecordingPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw ReplayRecordingPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class ReplayRecordingPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ReplayRecordingPreferencesSnapshot
    @Published public private(set) var error: ReplayRecordingPreferencesError?

    private let store: ReplayRecordingPreferencesStore

    public init(store: ReplayRecordingPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as ReplayRecordingPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        apply(
            ReplayRecordingPreferencesSnapshot(
                enabled: enabled,
                recordNewBestOnly: snapshot.recordNewBestOnly,
                maxSavedReplays: snapshot.maxSavedReplays,
                includeMoveTimestamps: snapshot.includeMoveTimestamps,
                compressionQuality: snapshot.compressionQuality
            )
        )
    }

    @discardableResult
    public func setRecordNewBestOnly(_ newBestOnly: Bool) -> Bool {
        apply(
            ReplayRecordingPreferencesSnapshot(
                enabled: snapshot.enabled,
                recordNewBestOnly: newBestOnly,
                maxSavedReplays: snapshot.maxSavedReplays,
                includeMoveTimestamps: snapshot.includeMoveTimestamps,
                compressionQuality: snapshot.compressionQuality
            )
        )
    }

    @discardableResult
    public func setMaxSavedReplays(_ count: Int) -> Bool {
        apply(
            ReplayRecordingPreferencesSnapshot(
                enabled: snapshot.enabled,
                recordNewBestOnly: snapshot.recordNewBestOnly,
                maxSavedReplays: count,
                includeMoveTimestamps: snapshot.includeMoveTimestamps,
                compressionQuality: snapshot.compressionQuality
            )
        )
    }

    @discardableResult
    public func setIncludeMoveTimestamps(_ include: Bool) -> Bool {
        apply(
            ReplayRecordingPreferencesSnapshot(
                enabled: snapshot.enabled,
                recordNewBestOnly: snapshot.recordNewBestOnly,
                maxSavedReplays: snapshot.maxSavedReplays,
                includeMoveTimestamps: include,
                compressionQuality: snapshot.compressionQuality
            )
        )
    }

    @discardableResult
    public func setCompressionQuality(_ quality: ReplayCompressionQuality) -> Bool {
        apply(
            ReplayRecordingPreferencesSnapshot(
                enabled: snapshot.enabled,
                recordNewBestOnly: snapshot.recordNewBestOnly,
                maxSavedReplays: snapshot.maxSavedReplays,
                includeMoveTimestamps: snapshot.includeMoveTimestamps,
                compressionQuality: quality
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            return true
        } catch let prefError as ReplayRecordingPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }

    public func clearError() {
        error = nil
    }

    private func apply(_ candidate: ReplayRecordingPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as ReplayRecordingPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct ReplayRecordingPreferencesErrorBannerView: View {
    public let error: ReplayRecordingPreferencesError
    public let onReset: () -> Void

    public init(error: ReplayRecordingPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.08))
        .cornerRadius(8)
    }
}

public struct ReplayRecordingPreferencesCardView: View {
    @ObservedObject private var controller: ReplayRecordingPreferencesController

    public init(controller: ReplayRecordingPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                ReplayRecordingPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Record Match Replays",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Toggle(
                "Save New Personal Bests Only",
                isOn: Binding(
                    get: { controller.snapshot.recordNewBestOnly },
                    set: { _ = controller.setRecordNewBestOnly($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "Max Saved Replays: \(controller.snapshot.maxSavedReplays)",
                value: Binding(
                    get: { controller.snapshot.maxSavedReplays },
                    set: { _ = controller.setMaxSavedReplays($0) }
                ),
                in: ReplayRecordingBounds.minSavedReplays...ReplayRecordingBounds.maxSavedReplays
            )
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Include Move Timestamps",
                isOn: Binding(
                    get: { controller.snapshot.includeMoveTimestamps },
                    set: { _ = controller.setIncludeMoveTimestamps($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
            Picker(
                "Compression Quality",
                selection: Binding(
                    get: { controller.snapshot.compressionQuality },
                    set: { _ = controller.setCompressionQuality($0) }
                )
            ) {
                ForEach(ReplayCompressionQuality.allCases) { quality in
                    Text(quality.displayName).tag(quality)
                }
            }
            .disabled(!controller.snapshot.enabled)
        }
    }
}
#endif
