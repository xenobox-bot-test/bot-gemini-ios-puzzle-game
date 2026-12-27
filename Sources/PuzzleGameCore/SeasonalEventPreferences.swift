import Foundation

public enum SeasonalEventBounds {
    public static let minEndingAlertHours: Int = 6
    public static let maxEndingAlertHours: Int = 72

    public static func isValidEndingAlertHours(_ value: Int) -> Bool {
        value >= minEndingAlertHours && value <= maxEndingAlertHours
    }
}

public struct SeasonalEventPreferencesSnapshot: Codable, Equatable, Sendable {
    public let participateInEvents: Bool
    public let autoApplyEventTheme: Bool
    public let showCountdownBanner: Bool
    public let endingSoonAlertHours: Int
    public let keepEventBadgesAfterEnd: Bool

    public init(
        participateInEvents: Bool = true,
        autoApplyEventTheme: Bool = false,
        showCountdownBanner: Bool = true,
        endingSoonAlertHours: Int = 24,
        keepEventBadgesAfterEnd: Bool = true
    ) {
        self.participateInEvents = participateInEvents
        self.autoApplyEventTheme = autoApplyEventTheme
        self.showCountdownBanner = showCountdownBanner
        self.endingSoonAlertHours = Swift.min(
            SeasonalEventBounds.maxEndingAlertHours,
            Swift.max(SeasonalEventBounds.minEndingAlertHours, endingSoonAlertHours)
        )
        self.keepEventBadgesAfterEnd = keepEventBadgesAfterEnd
    }

    private enum CodingKeys: String, CodingKey {
        case participateInEvents
        case autoApplyEventTheme
        case showCountdownBanner
        case endingSoonAlertHours
        case keepEventBadgesAfterEnd
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedHours = try container.decode(Int.self, forKey: .endingSoonAlertHours)
        guard SeasonalEventBounds.isValidEndingAlertHours(decodedHours) else {
            throw DecodingError.dataCorruptedError(
                forKey: .endingSoonAlertHours,
                in: container,
                debugDescription: "endingSoonAlertHours must be between 6 and 72"
            )
        }
        self.participateInEvents = try container.decode(Bool.self, forKey: .participateInEvents)
        self.autoApplyEventTheme = try container.decode(Bool.self, forKey: .autoApplyEventTheme)
        self.showCountdownBanner = try container.decode(Bool.self, forKey: .showCountdownBanner)
        self.endingSoonAlertHours = decodedHours
        self.keepEventBadgesAfterEnd = try container.decode(Bool.self, forKey: .keepEventBadgesAfterEnd)
    }

    public static let `default` = SeasonalEventPreferencesSnapshot()

    public func shouldShowEndingSoonAlert(hoursRemaining: Int) -> Bool {
        guard participateInEvents, hoursRemaining > 0 else {
            return false
        }
        return hoursRemaining <= endingSoonAlertHours
    }

    public func shouldApplyTheme(eventIsActive: Bool) -> Bool {
        participateInEvents && autoApplyEventTheme && eventIsActive
    }
}

public enum SeasonalEventPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load seasonal event preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save seasonal event preferences: \(detail)"
        case .corruptedData(let detail):
            return "Seasonal event preferences were corrupted: \(detail)"
        }
    }
}

public protocol SeasonalEventPreferencesStore: AnyObject {
    func load() throws -> SeasonalEventPreferencesSnapshot?
    func save(_ snapshot: SeasonalEventPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemorySeasonalEventPreferencesStore: SeasonalEventPreferencesStore {
    public private(set) var storedSnapshot: SeasonalEventPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: SeasonalEventPreferencesError?
    public var forcedSaveError: SeasonalEventPreferencesError?

    public init(initialSnapshot: SeasonalEventPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> SeasonalEventPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: SeasonalEventPreferencesSnapshot) throws {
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

public final class UserDefaultsSeasonalEventPreferencesStore: SeasonalEventPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.seasonalEventPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> SeasonalEventPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(SeasonalEventPreferencesSnapshot.self, from: data)
        } catch {
            throw SeasonalEventPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: SeasonalEventPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw SeasonalEventPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class SeasonalEventPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SeasonalEventPreferencesSnapshot
    @Published public private(set) var error: SeasonalEventPreferencesError?

    private let store: SeasonalEventPreferencesStore

    public init(store: SeasonalEventPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as SeasonalEventPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setParticipateInEvents(_ participate: Bool) -> Bool {
        apply(
            SeasonalEventPreferencesSnapshot(
                participateInEvents: participate,
                autoApplyEventTheme: snapshot.autoApplyEventTheme,
                showCountdownBanner: snapshot.showCountdownBanner,
                endingSoonAlertHours: snapshot.endingSoonAlertHours,
                keepEventBadgesAfterEnd: snapshot.keepEventBadgesAfterEnd
            )
        )
    }

    @discardableResult
    public func setAutoApplyEventTheme(_ applyTheme: Bool) -> Bool {
        apply(
            SeasonalEventPreferencesSnapshot(
                participateInEvents: snapshot.participateInEvents,
                autoApplyEventTheme: applyTheme,
                showCountdownBanner: snapshot.showCountdownBanner,
                endingSoonAlertHours: snapshot.endingSoonAlertHours,
                keepEventBadgesAfterEnd: snapshot.keepEventBadgesAfterEnd
            )
        )
    }

    @discardableResult
    public func setShowCountdownBanner(_ show: Bool) -> Bool {
        apply(
            SeasonalEventPreferencesSnapshot(
                participateInEvents: snapshot.participateInEvents,
                autoApplyEventTheme: snapshot.autoApplyEventTheme,
                showCountdownBanner: show,
                endingSoonAlertHours: snapshot.endingSoonAlertHours,
                keepEventBadgesAfterEnd: snapshot.keepEventBadgesAfterEnd
            )
        )
    }

    @discardableResult
    public func setEndingSoonAlertHours(_ hours: Int) -> Bool {
        apply(
            SeasonalEventPreferencesSnapshot(
                participateInEvents: snapshot.participateInEvents,
                autoApplyEventTheme: snapshot.autoApplyEventTheme,
                showCountdownBanner: snapshot.showCountdownBanner,
                endingSoonAlertHours: hours,
                keepEventBadgesAfterEnd: snapshot.keepEventBadgesAfterEnd
            )
        )
    }

    @discardableResult
    public func setKeepEventBadgesAfterEnd(_ keep: Bool) -> Bool {
        apply(
            SeasonalEventPreferencesSnapshot(
                participateInEvents: snapshot.participateInEvents,
                autoApplyEventTheme: snapshot.autoApplyEventTheme,
                showCountdownBanner: snapshot.showCountdownBanner,
                endingSoonAlertHours: snapshot.endingSoonAlertHours,
                keepEventBadgesAfterEnd: keep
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
        } catch let prefError as SeasonalEventPreferencesError {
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

    private func apply(_ candidate: SeasonalEventPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as SeasonalEventPreferencesError {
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

public struct SeasonalEventPreferencesErrorBannerView: View {
    public let error: SeasonalEventPreferencesError
    public let onReset: () -> Void

    public init(error: SeasonalEventPreferencesError, onReset: @escaping () -> Void) {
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

public struct SeasonalEventPreferencesCardView: View {
    @ObservedObject private var controller: SeasonalEventPreferencesController

    public init(controller: SeasonalEventPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                SeasonalEventPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Participate in Seasonal Events",
                isOn: Binding(
                    get: { controller.snapshot.participateInEvents },
                    set: { _ = controller.setParticipateInEvents($0) }
                )
            )
            Toggle(
                "Auto-Apply Event Theme",
                isOn: Binding(
                    get: { controller.snapshot.autoApplyEventTheme },
                    set: { _ = controller.setAutoApplyEventTheme($0) }
                )
            )
            .disabled(!controller.snapshot.participateInEvents)
            Toggle(
                "Show Countdown Banner",
                isOn: Binding(
                    get: { controller.snapshot.showCountdownBanner },
                    set: { _ = controller.setShowCountdownBanner($0) }
                )
            )
            .disabled(!controller.snapshot.participateInEvents)
            Stepper(
                "Ending Alert: \(controller.snapshot.endingSoonAlertHours)h before",
                value: Binding(
                    get: { controller.snapshot.endingSoonAlertHours },
                    set: { _ = controller.setEndingSoonAlertHours($0) }
                ),
                in: SeasonalEventBounds.minEndingAlertHours...SeasonalEventBounds.maxEndingAlertHours,
                step: 6
            )
            .disabled(!controller.snapshot.participateInEvents)
            Toggle(
                "Keep Event Badges After End",
                isOn: Binding(
                    get: { controller.snapshot.keepEventBadgesAfterEnd },
                    set: { _ = controller.setKeepEventBadgesAfterEnd($0) }
                )
            )
        }
    }
}
#endif
