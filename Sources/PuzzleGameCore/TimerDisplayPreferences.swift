import Foundation

public enum TimerDisplayBounds {
    public static let minPulseWarningSeconds: Int = 5
    public static let maxPulseWarningSeconds: Int = 60
    public static let defaultPulseWarningSeconds: Int = 15

    public static func isValidPulseWarningSeconds(_ value: Int) -> Bool {
        value >= minPulseWarningSeconds && value <= maxPulseWarningSeconds
    }

    public static func clampPulseWarningSeconds(_ value: Int) -> Int {
        Swift.min(maxPulseWarningSeconds, Swift.max(minPulseWarningSeconds, value))
    }
}

public enum TimerDisplayMode: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case hidden
    case elapsed
    case countdown

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .hidden:
            return "Hidden"
        case .elapsed:
            return "Elapsed Time"
        case .countdown:
            return "Countdown"
        }
    }
}

public struct TimerDisplayPreferencesSnapshot: Codable, Equatable, Sendable {
    public let displayMode: TimerDisplayMode
    public let showTenthsOfSecond: Bool
    public let pulseWarningSeconds: Int
    public let dimWhenPaused: Bool

    public init(
        displayMode: TimerDisplayMode = .elapsed,
        showTenthsOfSecond: Bool = false,
        pulseWarningSeconds: Int = TimerDisplayBounds.defaultPulseWarningSeconds,
        dimWhenPaused: Bool = true
    ) {
        self.displayMode = displayMode
        self.showTenthsOfSecond = showTenthsOfSecond
        self.pulseWarningSeconds = TimerDisplayBounds.clampPulseWarningSeconds(pulseWarningSeconds)
        self.dimWhenPaused = dimWhenPaused
    }

    private enum CodingKeys: String, CodingKey {
        case displayMode
        case showTenthsOfSecond
        case pulseWarningSeconds
        case dimWhenPaused
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedWarning = try container.decode(Int.self, forKey: .pulseWarningSeconds)
        guard TimerDisplayBounds.isValidPulseWarningSeconds(decodedWarning) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pulseWarningSeconds,
                in: container,
                debugDescription: "pulseWarningSeconds must be between 5 and 60"
            )
        }
        self.displayMode = try container.decode(TimerDisplayMode.self, forKey: .displayMode)
        self.showTenthsOfSecond = try container.decode(Bool.self, forKey: .showTenthsOfSecond)
        self.pulseWarningSeconds = decodedWarning
        self.dimWhenPaused = try container.decode(Bool.self, forKey: .dimWhenPaused)
    }

    public static let `default` = TimerDisplayPreferencesSnapshot()

    public func shouldPulseWarning(remainingSeconds: Double) -> Bool {
        guard displayMode == .countdown, remainingSeconds.isFinite, remainingSeconds > 0 else {
            return false
        }
        return remainingSeconds <= Double(pulseWarningSeconds)
    }

    public func formattedTime(seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else {
            return showTenthsOfSecond ? "00:00.0" : "00:00"
        }
        let totalTenths = Int((seconds * 10.0).rounded(.down))
        let totalWholeSeconds = totalTenths / 10
        let minutes = totalWholeSeconds / 60
        let secs = totalWholeSeconds % 60
        if showTenthsOfSecond {
            let tenths = totalTenths % 10
            return String(format: "%02d:%02d.%d", minutes, secs, tenths)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }
}

public enum TimerDisplayPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load timer display preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save timer display preferences: \(detail)"
        case .corruptedData(let detail):
            return "Timer display preferences were corrupted: \(detail)"
        }
    }
}

public protocol TimerDisplayPreferencesStore: AnyObject {
    func load() throws -> TimerDisplayPreferencesSnapshot?
    func save(_ snapshot: TimerDisplayPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryTimerDisplayPreferencesStore: TimerDisplayPreferencesStore {
    public private(set) var storedSnapshot: TimerDisplayPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: TimerDisplayPreferencesError?
    public var forcedSaveError: TimerDisplayPreferencesError?

    public init(initialSnapshot: TimerDisplayPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> TimerDisplayPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: TimerDisplayPreferencesSnapshot) throws {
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

public final class UserDefaultsTimerDisplayPreferencesStore: TimerDisplayPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.timerDisplayPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> TimerDisplayPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(TimerDisplayPreferencesSnapshot.self, from: data)
        } catch {
            throw TimerDisplayPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: TimerDisplayPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw TimerDisplayPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class TimerDisplayPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TimerDisplayPreferencesSnapshot
    @Published public private(set) var error: TimerDisplayPreferencesError?

    private let store: TimerDisplayPreferencesStore

    public init(store: TimerDisplayPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as TimerDisplayPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setDisplayMode(_ mode: TimerDisplayMode) -> Bool {
        apply(
            TimerDisplayPreferencesSnapshot(
                displayMode: mode,
                showTenthsOfSecond: snapshot.showTenthsOfSecond,
                pulseWarningSeconds: snapshot.pulseWarningSeconds,
                dimWhenPaused: snapshot.dimWhenPaused
            )
        )
    }

    @discardableResult
    public func setShowTenthsOfSecond(_ show: Bool) -> Bool {
        apply(
            TimerDisplayPreferencesSnapshot(
                displayMode: snapshot.displayMode,
                showTenthsOfSecond: show,
                pulseWarningSeconds: snapshot.pulseWarningSeconds,
                dimWhenPaused: snapshot.dimWhenPaused
            )
        )
    }

    @discardableResult
    public func setPulseWarningSeconds(_ seconds: Int) -> Bool {
        apply(
            TimerDisplayPreferencesSnapshot(
                displayMode: snapshot.displayMode,
                showTenthsOfSecond: snapshot.showTenthsOfSecond,
                pulseWarningSeconds: seconds,
                dimWhenPaused: snapshot.dimWhenPaused
            )
        )
    }

    @discardableResult
    public func setDimWhenPaused(_ dim: Bool) -> Bool {
        apply(
            TimerDisplayPreferencesSnapshot(
                displayMode: snapshot.displayMode,
                showTenthsOfSecond: snapshot.showTenthsOfSecond,
                pulseWarningSeconds: snapshot.pulseWarningSeconds,
                dimWhenPaused: dim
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
        } catch let prefError as TimerDisplayPreferencesError {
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

    private func apply(_ candidate: TimerDisplayPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as TimerDisplayPreferencesError {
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

public struct TimerDisplayPreferencesErrorBannerView: View {
    public let error: TimerDisplayPreferencesError
    public let onReset: () -> Void

    public init(error: TimerDisplayPreferencesError, onReset: @escaping () -> Void) {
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

public struct TimerDisplayPreferencesCardView: View {
    @ObservedObject private var controller: TimerDisplayPreferencesController

    public init(controller: TimerDisplayPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                TimerDisplayPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Timer Display",
                selection: Binding(
                    get: { controller.snapshot.displayMode },
                    set: { _ = controller.setDisplayMode($0) }
                )
            ) {
                ForEach(TimerDisplayMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            Toggle(
                "Show Tenths of a Second",
                isOn: Binding(
                    get: { controller.snapshot.showTenthsOfSecond },
                    set: { _ = controller.setShowTenthsOfSecond($0) }
                )
            )
            .disabled(controller.snapshot.displayMode == .hidden)
            Stepper(
                "Pulse Warning Below: \(controller.snapshot.pulseWarningSeconds)s",
                value: Binding(
                    get: { controller.snapshot.pulseWarningSeconds },
                    set: { _ = controller.setPulseWarningSeconds($0) }
                ),
                in: TimerDisplayBounds.minPulseWarningSeconds...TimerDisplayBounds.maxPulseWarningSeconds,
                step: 5
            )
            .disabled(controller.snapshot.displayMode != .countdown)
            Toggle(
                "Dim Timer When Paused",
                isOn: Binding(
                    get: { controller.snapshot.dimWhenPaused },
                    set: { _ = controller.setDimWhenPaused($0) }
                )
            )
            .disabled(controller.snapshot.displayMode == .hidden)
        }
    }
}
#endif
