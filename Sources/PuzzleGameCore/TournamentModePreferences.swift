import Foundation

public enum TournamentModeBounds {
    public static let minMatchTimeLimitSeconds: Int = 60
    public static let maxMatchTimeLimitSeconds: Int = 600
    public static let defaultMatchTimeLimitSeconds: Int = 180

    public static func isValidMatchTimeLimitSeconds(_ value: Int) -> Bool {
        value >= minMatchTimeLimitSeconds && value <= maxMatchTimeLimitSeconds
    }

    public static func clampMatchTimeLimitSeconds(_ value: Int) -> Int {
        Swift.min(maxMatchTimeLimitSeconds, Swift.max(minMatchTimeLimitSeconds, value))
    }
}

public enum TournamentBracketSize: Int, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case four = 4
    case eight = 8
    case sixteen = 16
    case thirtyTwo = 32

    public var id: Int { rawValue }

    public var displayName: String {
        "\(rawValue) Players"
    }

    public var roundCount: Int {
        switch self {
        case .four:
            return 2
        case .eight:
            return 3
        case .sixteen:
            return 4
        case .thirtyTwo:
            return 5
        }
    }
}

public struct TournamentModePreferencesSnapshot: Codable, Equatable, Sendable {
    public let entryRemindersEnabled: Bool
    public let preferredBracketSize: TournamentBracketSize
    public let matchTimeLimitSeconds: Int
    public let autoReadyNextRound: Bool
    public let hideOpponentScoreUntilEnd: Bool

    public init(
        entryRemindersEnabled: Bool = true,
        preferredBracketSize: TournamentBracketSize = .eight,
        matchTimeLimitSeconds: Int = TournamentModeBounds.defaultMatchTimeLimitSeconds,
        autoReadyNextRound: Bool = false,
        hideOpponentScoreUntilEnd: Bool = true
    ) {
        self.entryRemindersEnabled = entryRemindersEnabled
        self.preferredBracketSize = preferredBracketSize
        self.matchTimeLimitSeconds = TournamentModeBounds.clampMatchTimeLimitSeconds(matchTimeLimitSeconds)
        self.autoReadyNextRound = autoReadyNextRound
        self.hideOpponentScoreUntilEnd = hideOpponentScoreUntilEnd
    }

    private enum CodingKeys: String, CodingKey {
        case entryRemindersEnabled
        case preferredBracketSize
        case matchTimeLimitSeconds
        case autoReadyNextRound
        case hideOpponentScoreUntilEnd
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedLimit = try container.decode(Int.self, forKey: .matchTimeLimitSeconds)
        guard TournamentModeBounds.isValidMatchTimeLimitSeconds(decodedLimit) else {
            throw DecodingError.dataCorruptedError(
                forKey: .matchTimeLimitSeconds,
                in: container,
                debugDescription: "matchTimeLimitSeconds must be between 60 and 600"
            )
        }
        self.entryRemindersEnabled = try container.decode(Bool.self, forKey: .entryRemindersEnabled)
        self.preferredBracketSize = try container.decode(TournamentBracketSize.self, forKey: .preferredBracketSize)
        self.matchTimeLimitSeconds = decodedLimit
        self.autoReadyNextRound = try container.decode(Bool.self, forKey: .autoReadyNextRound)
        self.hideOpponentScoreUntilEnd = try container.decode(Bool.self, forKey: .hideOpponentScoreUntilEnd)
    }

    public static let `default` = TournamentModePreferencesSnapshot()

    public var estimatedTotalDurationSeconds: Int {
        preferredBracketSize.roundCount * matchTimeLimitSeconds
    }

    public var estimatedTotalDurationMinutes: Int {
        Int((Double(estimatedTotalDurationSeconds) / 60.0).rounded(.up))
    }
}

public enum TournamentModePreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load tournament mode preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save tournament mode preferences: \(detail)"
        case .corruptedData(let detail):
            return "Tournament mode preferences were corrupted: \(detail)"
        }
    }
}

public protocol TournamentModePreferencesStore: AnyObject {
    func load() throws -> TournamentModePreferencesSnapshot?
    func save(_ snapshot: TournamentModePreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryTournamentModePreferencesStore: TournamentModePreferencesStore {
    public private(set) var storedSnapshot: TournamentModePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: TournamentModePreferencesError?
    public var forcedSaveError: TournamentModePreferencesError?

    public init(initialSnapshot: TournamentModePreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> TournamentModePreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: TournamentModePreferencesSnapshot) throws {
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

public final class UserDefaultsTournamentModePreferencesStore: TournamentModePreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.tournamentModePreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> TournamentModePreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(TournamentModePreferencesSnapshot.self, from: data)
        } catch {
            throw TournamentModePreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: TournamentModePreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw TournamentModePreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class TournamentModePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TournamentModePreferencesSnapshot
    @Published public private(set) var error: TournamentModePreferencesError?

    private let store: TournamentModePreferencesStore

    public init(store: TournamentModePreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as TournamentModePreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEntryRemindersEnabled(_ enabled: Bool) -> Bool {
        apply(
            TournamentModePreferencesSnapshot(
                entryRemindersEnabled: enabled,
                preferredBracketSize: snapshot.preferredBracketSize,
                matchTimeLimitSeconds: snapshot.matchTimeLimitSeconds,
                autoReadyNextRound: snapshot.autoReadyNextRound,
                hideOpponentScoreUntilEnd: snapshot.hideOpponentScoreUntilEnd
            )
        )
    }

    @discardableResult
    public func setPreferredBracketSize(_ size: TournamentBracketSize) -> Bool {
        apply(
            TournamentModePreferencesSnapshot(
                entryRemindersEnabled: snapshot.entryRemindersEnabled,
                preferredBracketSize: size,
                matchTimeLimitSeconds: snapshot.matchTimeLimitSeconds,
                autoReadyNextRound: snapshot.autoReadyNextRound,
                hideOpponentScoreUntilEnd: snapshot.hideOpponentScoreUntilEnd
            )
        )
    }

    @discardableResult
    public func setMatchTimeLimitSeconds(_ seconds: Int) -> Bool {
        apply(
            TournamentModePreferencesSnapshot(
                entryRemindersEnabled: snapshot.entryRemindersEnabled,
                preferredBracketSize: snapshot.preferredBracketSize,
                matchTimeLimitSeconds: seconds,
                autoReadyNextRound: snapshot.autoReadyNextRound,
                hideOpponentScoreUntilEnd: snapshot.hideOpponentScoreUntilEnd
            )
        )
    }

    @discardableResult
    public func setAutoReadyNextRound(_ autoReady: Bool) -> Bool {
        apply(
            TournamentModePreferencesSnapshot(
                entryRemindersEnabled: snapshot.entryRemindersEnabled,
                preferredBracketSize: snapshot.preferredBracketSize,
                matchTimeLimitSeconds: snapshot.matchTimeLimitSeconds,
                autoReadyNextRound: autoReady,
                hideOpponentScoreUntilEnd: snapshot.hideOpponentScoreUntilEnd
            )
        )
    }

    @discardableResult
    public func setHideOpponentScoreUntilEnd(_ hide: Bool) -> Bool {
        apply(
            TournamentModePreferencesSnapshot(
                entryRemindersEnabled: snapshot.entryRemindersEnabled,
                preferredBracketSize: snapshot.preferredBracketSize,
                matchTimeLimitSeconds: snapshot.matchTimeLimitSeconds,
                autoReadyNextRound: snapshot.autoReadyNextRound,
                hideOpponentScoreUntilEnd: hide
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
        } catch let prefError as TournamentModePreferencesError {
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

    private func apply(_ candidate: TournamentModePreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as TournamentModePreferencesError {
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

public struct TournamentModePreferencesErrorBannerView: View {
    public let error: TournamentModePreferencesError
    public let onReset: () -> Void

    public init(error: TournamentModePreferencesError, onReset: @escaping () -> Void) {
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

public struct TournamentModePreferencesCardView: View {
    @ObservedObject private var controller: TournamentModePreferencesController

    public init(controller: TournamentModePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                TournamentModePreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Tournament Entry Reminders",
                isOn: Binding(
                    get: { controller.snapshot.entryRemindersEnabled },
                    set: { _ = controller.setEntryRemindersEnabled($0) }
                )
            )
            Picker(
                "Preferred Bracket Size",
                selection: Binding(
                    get: { controller.snapshot.preferredBracketSize },
                    set: { _ = controller.setPreferredBracketSize($0) }
                )
            ) {
                ForEach(TournamentBracketSize.allCases) { size in
                    Text(size.displayName).tag(size)
                }
            }
            Stepper(
                "Match Time Limit: \(controller.snapshot.matchTimeLimitSeconds)s",
                value: Binding(
                    get: { controller.snapshot.matchTimeLimitSeconds },
                    set: { _ = controller.setMatchTimeLimitSeconds($0) }
                ),
                in: TournamentModeBounds.minMatchTimeLimitSeconds...TournamentModeBounds.maxMatchTimeLimitSeconds,
                step: 30
            )
            Text("Estimated Duration: \(controller.snapshot.estimatedTotalDurationMinutes) min")
                .font(.caption)
                .foregroundColor(.secondary)
            Toggle(
                "Auto-Ready Next Round",
                isOn: Binding(
                    get: { controller.snapshot.autoReadyNextRound },
                    set: { _ = controller.setAutoReadyNextRound($0) }
                )
            )
            Toggle(
                "Hide Opponent Score Until End",
                isOn: Binding(
                    get: { controller.snapshot.hideOpponentScoreUntilEnd },
                    set: { _ = controller.setHideOpponentScoreUntilEnd($0) }
                )
            )
        }
    }
}
#endif
