import Foundation

public enum DailyPlayLimitBounds {
    public static let minLimitMinutes: Int = 10
    public static let maxLimitMinutes: Int = 240
    public static let minWarningLeadMinutes: Int = 5
    public static let maxWarningLeadMinutes: Int = 30

    public static func isValidLimitMinutes(_ value: Int) -> Bool {
        value >= minLimitMinutes && value <= maxLimitMinutes
    }

    public static func isValidWarningLeadMinutes(_ value: Int) -> Bool {
        value >= minWarningLeadMinutes && value <= maxWarningLeadMinutes
    }
}

public struct DailyPlayLimitPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let dailyLimitMinutes: Int
    public let warningLeadMinutes: Int
    public let allowFinishCurrentGame: Bool
    public let requirePasscodeToExtend: Bool

    public init(
        enabled: Bool = false,
        dailyLimitMinutes: Int = 60,
        warningLeadMinutes: Int = 10,
        allowFinishCurrentGame: Bool = true,
        requirePasscodeToExtend: Bool = false
    ) {
        self.enabled = enabled
        let clampedLimit = Swift.min(
            DailyPlayLimitBounds.maxLimitMinutes,
            Swift.max(DailyPlayLimitBounds.minLimitMinutes, dailyLimitMinutes)
        )
        self.dailyLimitMinutes = clampedLimit
        self.warningLeadMinutes = Swift.min(
            Swift.min(DailyPlayLimitBounds.maxWarningLeadMinutes, clampedLimit),
            Swift.max(DailyPlayLimitBounds.minWarningLeadMinutes, warningLeadMinutes)
        )
        self.allowFinishCurrentGame = allowFinishCurrentGame
        self.requirePasscodeToExtend = requirePasscodeToExtend
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case dailyLimitMinutes
        case warningLeadMinutes
        case allowFinishCurrentGame
        case requirePasscodeToExtend
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedLimit = try container.decode(Int.self, forKey: .dailyLimitMinutes)
        guard DailyPlayLimitBounds.isValidLimitMinutes(decodedLimit) else {
            throw DecodingError.dataCorruptedError(
                forKey: .dailyLimitMinutes,
                in: container,
                debugDescription: "dailyLimitMinutes must be between 10 and 240"
            )
        }
        let decodedLead = try container.decode(Int.self, forKey: .warningLeadMinutes)
        guard DailyPlayLimitBounds.isValidWarningLeadMinutes(decodedLead), decodedLead <= decodedLimit else {
            throw DecodingError.dataCorruptedError(
                forKey: .warningLeadMinutes,
                in: container,
                debugDescription: "warningLeadMinutes must be between 5 and 30 and not exceed dailyLimitMinutes"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.dailyLimitMinutes = decodedLimit
        self.warningLeadMinutes = decodedLead
        self.allowFinishCurrentGame = try container.decode(Bool.self, forKey: .allowFinishCurrentGame)
        self.requirePasscodeToExtend = try container.decode(Bool.self, forKey: .requirePasscodeToExtend)
    }

    public static let `default` = DailyPlayLimitPreferencesSnapshot()

    public func remainingMinutes(playedMinutes: Int) -> Int {
        guard enabled else {
            return Int.max
        }
        return Swift.max(0, dailyLimitMinutes - Swift.max(0, playedMinutes))
    }

    public func shouldWarn(playedMinutes: Int) -> Bool {
        guard enabled else {
            return false
        }
        let remaining = remainingMinutes(playedMinutes: playedMinutes)
        return remaining > 0 && remaining <= warningLeadMinutes
    }

    public func shouldBlockNewGame(playedMinutes: Int) -> Bool {
        guard enabled else {
            return false
        }
        return remainingMinutes(playedMinutes: playedMinutes) == 0
    }
}

public enum DailyPlayLimitPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load daily play limit preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save daily play limit preferences: \(detail)"
        case .corruptedData(let detail):
            return "Daily play limit preferences were corrupted: \(detail)"
        }
    }
}

public protocol DailyPlayLimitPreferencesStore: AnyObject {
    func load() throws -> DailyPlayLimitPreferencesSnapshot?
    func save(_ snapshot: DailyPlayLimitPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryDailyPlayLimitPreferencesStore: DailyPlayLimitPreferencesStore {
    public private(set) var storedSnapshot: DailyPlayLimitPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: DailyPlayLimitPreferencesError?
    public var forcedSaveError: DailyPlayLimitPreferencesError?

    public init(initialSnapshot: DailyPlayLimitPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> DailyPlayLimitPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: DailyPlayLimitPreferencesSnapshot) throws {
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

public final class UserDefaultsDailyPlayLimitPreferencesStore: DailyPlayLimitPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.dailyPlayLimitPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> DailyPlayLimitPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(DailyPlayLimitPreferencesSnapshot.self, from: data)
        } catch {
            throw DailyPlayLimitPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: DailyPlayLimitPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw DailyPlayLimitPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class DailyPlayLimitPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: DailyPlayLimitPreferencesSnapshot
    @Published public private(set) var error: DailyPlayLimitPreferencesError?

    private let store: DailyPlayLimitPreferencesStore

    public init(store: DailyPlayLimitPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as DailyPlayLimitPreferencesError {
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
            DailyPlayLimitPreferencesSnapshot(
                enabled: enabled,
                dailyLimitMinutes: snapshot.dailyLimitMinutes,
                warningLeadMinutes: snapshot.warningLeadMinutes,
                allowFinishCurrentGame: snapshot.allowFinishCurrentGame,
                requirePasscodeToExtend: snapshot.requirePasscodeToExtend
            )
        )
    }

    @discardableResult
    public func setDailyLimitMinutes(_ minutes: Int) -> Bool {
        apply(
            DailyPlayLimitPreferencesSnapshot(
                enabled: snapshot.enabled,
                dailyLimitMinutes: minutes,
                warningLeadMinutes: snapshot.warningLeadMinutes,
                allowFinishCurrentGame: snapshot.allowFinishCurrentGame,
                requirePasscodeToExtend: snapshot.requirePasscodeToExtend
            )
        )
    }

    @discardableResult
    public func setWarningLeadMinutes(_ minutes: Int) -> Bool {
        apply(
            DailyPlayLimitPreferencesSnapshot(
                enabled: snapshot.enabled,
                dailyLimitMinutes: snapshot.dailyLimitMinutes,
                warningLeadMinutes: minutes,
                allowFinishCurrentGame: snapshot.allowFinishCurrentGame,
                requirePasscodeToExtend: snapshot.requirePasscodeToExtend
            )
        )
    }

    @discardableResult
    public func setAllowFinishCurrentGame(_ allow: Bool) -> Bool {
        apply(
            DailyPlayLimitPreferencesSnapshot(
                enabled: snapshot.enabled,
                dailyLimitMinutes: snapshot.dailyLimitMinutes,
                warningLeadMinutes: snapshot.warningLeadMinutes,
                allowFinishCurrentGame: allow,
                requirePasscodeToExtend: snapshot.requirePasscodeToExtend
            )
        )
    }

    @discardableResult
    public func setRequirePasscodeToExtend(_ require: Bool) -> Bool {
        apply(
            DailyPlayLimitPreferencesSnapshot(
                enabled: snapshot.enabled,
                dailyLimitMinutes: snapshot.dailyLimitMinutes,
                warningLeadMinutes: snapshot.warningLeadMinutes,
                allowFinishCurrentGame: snapshot.allowFinishCurrentGame,
                requirePasscodeToExtend: require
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
        } catch let prefError as DailyPlayLimitPreferencesError {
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

    private func apply(_ candidate: DailyPlayLimitPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as DailyPlayLimitPreferencesError {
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

public struct DailyPlayLimitPreferencesErrorBannerView: View {
    public let error: DailyPlayLimitPreferencesError
    public let onReset: () -> Void

    public init(error: DailyPlayLimitPreferencesError, onReset: @escaping () -> Void) {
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

public struct DailyPlayLimitPreferencesCardView: View {
    @ObservedObject private var controller: DailyPlayLimitPreferencesController

    public init(controller: DailyPlayLimitPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                DailyPlayLimitPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Daily Play Limit",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Stepper(
                "Daily Limit: \(controller.snapshot.dailyLimitMinutes) min",
                value: Binding(
                    get: { controller.snapshot.dailyLimitMinutes },
                    set: { _ = controller.setDailyLimitMinutes($0) }
                ),
                in: DailyPlayLimitBounds.minLimitMinutes...DailyPlayLimitBounds.maxLimitMinutes,
                step: 5
            )
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "Warning Lead: \(controller.snapshot.warningLeadMinutes) min",
                value: Binding(
                    get: { controller.snapshot.warningLeadMinutes },
                    set: { _ = controller.setWarningLeadMinutes($0) }
                ),
                in: DailyPlayLimitBounds.minWarningLeadMinutes...Swift.min(DailyPlayLimitBounds.maxWarningLeadMinutes, controller.snapshot.dailyLimitMinutes),
                step: 5
            )
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Allow Finishing Current Game",
                isOn: Binding(
                    get: { controller.snapshot.allowFinishCurrentGame },
                    set: { _ = controller.setAllowFinishCurrentGame($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Require Passcode to Extend",
                isOn: Binding(
                    get: { controller.snapshot.requirePasscodeToExtend },
                    set: { _ = controller.setRequirePasscodeToExtend($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
        }
    }
}
#endif
