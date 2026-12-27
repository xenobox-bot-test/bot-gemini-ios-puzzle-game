import Foundation

public enum ScoreCounterBounds {
    public static let minRollUpDurationMilliseconds: Int = 100
    public static let maxRollUpDurationMilliseconds: Int = 800
    public static let defaultRollUpDurationMilliseconds: Int = 300

    public static func isValidRollUpDurationMilliseconds(_ value: Int) -> Bool {
        value >= minRollUpDurationMilliseconds && value <= maxRollUpDurationMilliseconds
    }

    public static func clampRollUpDurationMilliseconds(_ value: Int) -> Int {
        Swift.min(maxRollUpDurationMilliseconds, Swift.max(minRollUpDurationMilliseconds, value))
    }
}

public struct ScoreCounterPreferencesSnapshot: Codable, Equatable, Sendable {
    public let animateRollUp: Bool
    public let rollUpDurationMilliseconds: Int
    public let showDeltaPopup: Bool
    public let useCompactFormat: Bool

    public init(
        animateRollUp: Bool = true,
        rollUpDurationMilliseconds: Int = ScoreCounterBounds.defaultRollUpDurationMilliseconds,
        showDeltaPopup: Bool = true,
        useCompactFormat: Bool = false
    ) {
        self.animateRollUp = animateRollUp
        self.rollUpDurationMilliseconds = ScoreCounterBounds.clampRollUpDurationMilliseconds(rollUpDurationMilliseconds)
        self.showDeltaPopup = showDeltaPopup
        self.useCompactFormat = useCompactFormat
    }

    private enum CodingKeys: String, CodingKey {
        case animateRollUp
        case rollUpDurationMilliseconds
        case showDeltaPopup
        case useCompactFormat
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedDuration = try container.decode(Int.self, forKey: .rollUpDurationMilliseconds)
        guard ScoreCounterBounds.isValidRollUpDurationMilliseconds(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .rollUpDurationMilliseconds,
                in: container,
                debugDescription: "rollUpDurationMilliseconds must be between 100 and 800"
            )
        }
        self.animateRollUp = try container.decode(Bool.self, forKey: .animateRollUp)
        self.rollUpDurationMilliseconds = decodedDuration
        self.showDeltaPopup = try container.decode(Bool.self, forKey: .showDeltaPopup)
        self.useCompactFormat = try container.decode(Bool.self, forKey: .useCompactFormat)
    }

    public static let `default` = ScoreCounterPreferencesSnapshot()

    public func effectiveRollUpDurationMilliseconds(delta: Int) -> Int {
        guard animateRollUp, delta > 0 else {
            return 0
        }
        return rollUpDurationMilliseconds
    }

    public func formattedScore(_ score: Int) -> String {
        let safeScore = Swift.max(0, score)
        guard useCompactFormat else {
            return String(safeScore)
        }
        if safeScore >= 1_000_000 {
            let millions = Double(safeScore) / 1_000_000.0
            return String(format: "%.1fM", millions)
        }
        if safeScore >= 1_000 {
            let thousands = Double(safeScore) / 1_000.0
            return String(format: "%.1fK", thousands)
        }
        return String(safeScore)
    }
}

public enum ScoreCounterPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load score counter preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save score counter preferences: \(detail)"
        case .corruptedData(let detail):
            return "Score counter preferences were corrupted: \(detail)"
        }
    }
}

public protocol ScoreCounterPreferencesStore: AnyObject {
    func load() throws -> ScoreCounterPreferencesSnapshot?
    func save(_ snapshot: ScoreCounterPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryScoreCounterPreferencesStore: ScoreCounterPreferencesStore {
    public private(set) var storedSnapshot: ScoreCounterPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: ScoreCounterPreferencesError?
    public var forcedSaveError: ScoreCounterPreferencesError?

    public init(initialSnapshot: ScoreCounterPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> ScoreCounterPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: ScoreCounterPreferencesSnapshot) throws {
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

public final class UserDefaultsScoreCounterPreferencesStore: ScoreCounterPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.scoreCounterPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> ScoreCounterPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(ScoreCounterPreferencesSnapshot.self, from: data)
        } catch {
            throw ScoreCounterPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: ScoreCounterPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw ScoreCounterPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class ScoreCounterPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ScoreCounterPreferencesSnapshot
    @Published public private(set) var error: ScoreCounterPreferencesError?

    private let store: ScoreCounterPreferencesStore

    public init(store: ScoreCounterPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as ScoreCounterPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setAnimateRollUp(_ animate: Bool) -> Bool {
        apply(
            ScoreCounterPreferencesSnapshot(
                animateRollUp: animate,
                rollUpDurationMilliseconds: snapshot.rollUpDurationMilliseconds,
                showDeltaPopup: snapshot.showDeltaPopup,
                useCompactFormat: snapshot.useCompactFormat
            )
        )
    }

    @discardableResult
    public func setRollUpDurationMilliseconds(_ milliseconds: Int) -> Bool {
        apply(
            ScoreCounterPreferencesSnapshot(
                animateRollUp: snapshot.animateRollUp,
                rollUpDurationMilliseconds: milliseconds,
                showDeltaPopup: snapshot.showDeltaPopup,
                useCompactFormat: snapshot.useCompactFormat
            )
        )
    }

    @discardableResult
    public func setShowDeltaPopup(_ show: Bool) -> Bool {
        apply(
            ScoreCounterPreferencesSnapshot(
                animateRollUp: snapshot.animateRollUp,
                rollUpDurationMilliseconds: snapshot.rollUpDurationMilliseconds,
                showDeltaPopup: show,
                useCompactFormat: snapshot.useCompactFormat
            )
        )
    }

    @discardableResult
    public func setUseCompactFormat(_ compact: Bool) -> Bool {
        apply(
            ScoreCounterPreferencesSnapshot(
                animateRollUp: snapshot.animateRollUp,
                rollUpDurationMilliseconds: snapshot.rollUpDurationMilliseconds,
                showDeltaPopup: snapshot.showDeltaPopup,
                useCompactFormat: compact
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
        } catch let prefError as ScoreCounterPreferencesError {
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

    private func apply(_ candidate: ScoreCounterPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as ScoreCounterPreferencesError {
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

public struct ScoreCounterPreferencesErrorBannerView: View {
    public let error: ScoreCounterPreferencesError
    public let onReset: () -> Void

    public init(error: ScoreCounterPreferencesError, onReset: @escaping () -> Void) {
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

public struct ScoreCounterPreferencesCardView: View {
    @ObservedObject private var controller: ScoreCounterPreferencesController

    public init(controller: ScoreCounterPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                ScoreCounterPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Animate Score Roll-Up",
                isOn: Binding(
                    get: { controller.snapshot.animateRollUp },
                    set: { _ = controller.setAnimateRollUp($0) }
                )
            )
            Stepper(
                "Roll-Up Duration: \(controller.snapshot.rollUpDurationMilliseconds) ms",
                value: Binding(
                    get: { controller.snapshot.rollUpDurationMilliseconds },
                    set: { _ = controller.setRollUpDurationMilliseconds($0) }
                ),
                in: ScoreCounterBounds.minRollUpDurationMilliseconds...ScoreCounterBounds.maxRollUpDurationMilliseconds,
                step: 50
            )
            .disabled(!controller.snapshot.animateRollUp)
            Toggle(
                "Show Score Delta Popups",
                isOn: Binding(
                    get: { controller.snapshot.showDeltaPopup },
                    set: { _ = controller.setShowDeltaPopup($0) }
                )
            )
            Toggle(
                "Use Compact Format (K/M)",
                isOn: Binding(
                    get: { controller.snapshot.useCompactFormat },
                    set: { _ = controller.setUseCompactFormat($0) }
                )
            )
        }
    }
}
#endif
