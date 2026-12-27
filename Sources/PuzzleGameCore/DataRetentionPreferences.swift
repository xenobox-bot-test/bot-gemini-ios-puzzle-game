import Foundation

public enum RetentionWindowOption: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case days30
    case days90
    case days180
    case oneYear
    case forever

    public var id: String { rawValue }

    public var dayCount: Int? {
        switch self {
        case .days30:
            return 30
        case .days90:
            return 90
        case .days180:
            return 180
        case .oneYear:
            return 365
        case .forever:
            return nil
        }
    }

    public var displayName: String {
        switch self {
        case .days30:
            return "30 Days"
        case .days90:
            return "90 Days"
        case .days180:
            return "180 Days"
        case .oneYear:
            return "1 Year"
        case .forever:
            return "Forever"
        }
    }
}

public enum DataRetentionBounds {
    public static let minCompletedGamesCap: Int = 50
    public static let maxCompletedGamesCap: Int = 5000
    public static let defaultCompletedGamesCap: Int = 500

    public static func isValidCompletedGamesCap(_ value: Int) -> Bool {
        value >= minCompletedGamesCap && value <= maxCompletedGamesCap
    }
}

public struct DataRetentionPreferencesSnapshot: Codable, Equatable, Sendable {
    public let matchHistoryWindow: RetentionWindowOption
    public let replayDataWindow: RetentionWindowOption
    public let autoPurgeExpiredData: Bool
    public let maxCompletedGamesToKeep: Int

    public init(
        matchHistoryWindow: RetentionWindowOption = .days90,
        replayDataWindow: RetentionWindowOption = .days30,
        autoPurgeExpiredData: Bool = true,
        maxCompletedGamesToKeep: Int = DataRetentionBounds.defaultCompletedGamesCap
    ) {
        self.matchHistoryWindow = matchHistoryWindow
        self.replayDataWindow = replayDataWindow
        self.autoPurgeExpiredData = autoPurgeExpiredData
        self.maxCompletedGamesToKeep = min(
            DataRetentionBounds.maxCompletedGamesCap,
            max(DataRetentionBounds.minCompletedGamesCap, maxCompletedGamesToKeep)
        )
    }

    private enum CodingKeys: String, CodingKey {
        case matchHistoryWindow
        case replayDataWindow
        case autoPurgeExpiredData
        case maxCompletedGamesToKeep
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let cap = try container.decode(Int.self, forKey: .maxCompletedGamesToKeep)
        guard DataRetentionBounds.isValidCompletedGamesCap(cap) else {
            throw DecodingError.dataCorruptedError(
                forKey: .maxCompletedGamesToKeep,
                in: container,
                debugDescription: "maxCompletedGamesToKeep out of bounds"
            )
        }
        self.matchHistoryWindow = try container.decode(RetentionWindowOption.self, forKey: .matchHistoryWindow)
        self.replayDataWindow = try container.decode(RetentionWindowOption.self, forKey: .replayDataWindow)
        self.autoPurgeExpiredData = try container.decode(Bool.self, forKey: .autoPurgeExpiredData)
        self.maxCompletedGamesToKeep = cap
    }

    public static let `default` = DataRetentionPreferencesSnapshot()

    public func isExpired(ageDays: Int, for window: RetentionWindowOption) -> Bool {
        guard ageDays >= 0, let maxDays = window.dayCount else {
            return false
        }
        return ageDays > maxDays
    }

    public func shouldPurgeMatchHistory(ageDays: Int) -> Bool {
        autoPurgeExpiredData && isExpired(ageDays: ageDays, for: matchHistoryWindow)
    }

    public func shouldPurgeReplay(ageDays: Int) -> Bool {
        autoPurgeExpiredData && isExpired(ageDays: ageDays, for: replayDataWindow)
    }

    public func excessCompletedGamesCount(currentCount: Int) -> Int {
        guard autoPurgeExpiredData, currentCount > maxCompletedGamesToKeep else {
            return 0
        }
        return currentCount - maxCompletedGamesToKeep
    }
}

public enum DataRetentionPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case invalidCompletedGamesCap(Int)
    case persistenceFailure(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved data retention preferences could not be read. Reset to defaults to continue."
        case .invalidCompletedGamesCap(let cap):
            return "Completed game cap \(cap) must be between \(DataRetentionBounds.minCompletedGamesCap) and \(DataRetentionBounds.maxCompletedGamesCap)."
        case .persistenceFailure(let detail):
            return "Could not save data retention preferences: \(detail)"
        }
    }
}

public protocol DataRetentionPreferencesStore: AnyObject {
    func load() throws -> DataRetentionPreferencesSnapshot?
    func save(_ snapshot: DataRetentionPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryDataRetentionPreferencesStore: DataRetentionPreferencesStore {
    public var storedSnapshot: DataRetentionPreferencesSnapshot?
    public var loadError: DataRetentionPreferencesError?
    public var saveError: DataRetentionPreferencesError?
    public var clearError: DataRetentionPreferencesError?
    public private(set) var saveCallCount: Int = 0

    public init(initial: DataRetentionPreferencesSnapshot? = nil) {
        self.storedSnapshot = initial
    }

    public func load() throws -> DataRetentionPreferencesSnapshot? {
        if let loadError {
            throw loadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: DataRetentionPreferencesSnapshot) throws {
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

public final class UserDefaultsDataRetentionPreferencesStore: DataRetentionPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.data_retention_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> DataRetentionPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(DataRetentionPreferencesSnapshot.self, from: data)
        } catch {
            throw DataRetentionPreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: DataRetentionPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw DataRetentionPreferencesError.persistenceFailure(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class DataRetentionPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: DataRetentionPreferencesSnapshot
    @Published public private(set) var error: DataRetentionPreferencesError?
    @Published public private(set) var isCorrupted: Bool = false

    private let store: DataRetentionPreferencesStore

    public init(store: DataRetentionPreferencesStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? .default
        } catch let prefError as DataRetentionPreferencesError {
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
    public func setMatchHistoryWindow(_ window: RetentionWindowOption) -> Bool {
        update(
            DataRetentionPreferencesSnapshot(
                matchHistoryWindow: window,
                replayDataWindow: snapshot.replayDataWindow,
                autoPurgeExpiredData: snapshot.autoPurgeExpiredData,
                maxCompletedGamesToKeep: snapshot.maxCompletedGamesToKeep
            )
        )
    }

    @discardableResult
    public func setReplayDataWindow(_ window: RetentionWindowOption) -> Bool {
        update(
            DataRetentionPreferencesSnapshot(
                matchHistoryWindow: snapshot.matchHistoryWindow,
                replayDataWindow: window,
                autoPurgeExpiredData: snapshot.autoPurgeExpiredData,
                maxCompletedGamesToKeep: snapshot.maxCompletedGamesToKeep
            )
        )
    }

    @discardableResult
    public func setAutoPurgeExpiredData(_ enabled: Bool) -> Bool {
        update(
            DataRetentionPreferencesSnapshot(
                matchHistoryWindow: snapshot.matchHistoryWindow,
                replayDataWindow: snapshot.replayDataWindow,
                autoPurgeExpiredData: enabled,
                maxCompletedGamesToKeep: snapshot.maxCompletedGamesToKeep
            )
        )
    }

    @discardableResult
    public func setMaxCompletedGamesToKeep(_ cap: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard DataRetentionBounds.isValidCompletedGamesCap(cap) else {
            error = .invalidCompletedGamesCap(cap)
            return false
        }
        return update(
            DataRetentionPreferencesSnapshot(
                matchHistoryWindow: snapshot.matchHistoryWindow,
                replayDataWindow: snapshot.replayDataWindow,
                autoPurgeExpiredData: snapshot.autoPurgeExpiredData,
                maxCompletedGamesToKeep: cap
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
        } catch let prefError as DataRetentionPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }

    private func update(_ next: DataRetentionPreferencesSnapshot) -> Bool {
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
        } catch let prefError as DataRetentionPreferencesError {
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

public struct DataRetentionPreferencesErrorBannerView: View {
    public let error: DataRetentionPreferencesError
    public let onReset: () -> Void

    public init(error: DataRetentionPreferencesError, onReset: @escaping () -> Void) {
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

public struct DataRetentionPreferencesCardView: View {
    @ObservedObject private var controller: DataRetentionPreferencesController

    public init(controller: DataRetentionPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                DataRetentionPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Match History",
                selection: Binding(
                    get: { controller.snapshot.matchHistoryWindow },
                    set: { _ = controller.setMatchHistoryWindow($0) }
                )
            ) {
                ForEach(RetentionWindowOption.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Picker(
                "Replay Data",
                selection: Binding(
                    get: { controller.snapshot.replayDataWindow },
                    set: { _ = controller.setReplayDataWindow($0) }
                )
            ) {
                ForEach(RetentionWindowOption.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Toggle(
                "Auto-Purge Expired Data",
                isOn: Binding(
                    get: { controller.snapshot.autoPurgeExpiredData },
                    set: { _ = controller.setAutoPurgeExpiredData($0) }
                )
            )
            Stepper(
                "Keep Up To \(controller.snapshot.maxCompletedGamesToKeep) Games",
                value: Binding(
                    get: { controller.snapshot.maxCompletedGamesToKeep },
                    set: { _ = controller.setMaxCompletedGamesToKeep($0) }
                ),
                in: DataRetentionBounds.minCompletedGamesCap...DataRetentionBounds.maxCompletedGamesCap,
                step: 50
            )
        }
    }
}
#endif
