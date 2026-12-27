import Foundation

public enum DisplayRefreshIdleRateBounds {
    public static let minFPS: Int = 10
    public static let maxFPS: Int = 30

    public static func isValid(_ fps: Int) -> Bool {
        fps >= minFPS && fps <= maxFPS
    }
}

public enum DisplayRefreshRateMode: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case adaptive
    case locked120
    case locked60
    case powerSaving30

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .adaptive:
            return "Adaptive (ProMotion)"
        case .locked120:
            return "120 Hz"
        case .locked60:
            return "60 Hz"
        case .powerSaving30:
            return "30 Hz"
        }
    }

    public var targetFramesPerSecond: Int {
        switch self {
        case .adaptive, .locked120:
            return 120
        case .locked60:
            return 60
        case .powerSaving30:
            return 30
        }
    }
}

public enum DisplayRefreshThermalState: String, CaseIterable, Codable, Equatable, Sendable {
    case nominal
    case fair
    case serious
    case critical
}

public struct DisplayRefreshPreferencesSnapshot: Codable, Equatable, Sendable {
    public let mode: DisplayRefreshRateMode
    public let throttleInLowPowerMode: Bool
    public let throttleOnThermalPressure: Bool
    public let dropToIdleRateWhenPaused: Bool
    public let idleFramesPerSecond: Int

    public init(
        mode: DisplayRefreshRateMode = .adaptive,
        throttleInLowPowerMode: Bool = true,
        throttleOnThermalPressure: Bool = true,
        dropToIdleRateWhenPaused: Bool = true,
        idleFramesPerSecond: Int = 15
    ) {
        self.mode = mode
        self.throttleInLowPowerMode = throttleInLowPowerMode
        self.throttleOnThermalPressure = throttleOnThermalPressure
        self.dropToIdleRateWhenPaused = dropToIdleRateWhenPaused
        self.idleFramesPerSecond = min(
            DisplayRefreshIdleRateBounds.maxFPS,
            max(DisplayRefreshIdleRateBounds.minFPS, idleFramesPerSecond)
        )
    }

    private enum CodingKeys: String, CodingKey {
        case mode
        case throttleInLowPowerMode
        case throttleOnThermalPressure
        case dropToIdleRateWhenPaused
        case idleFramesPerSecond
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedIdle = try container.decode(Int.self, forKey: .idleFramesPerSecond)
        guard DisplayRefreshIdleRateBounds.isValid(decodedIdle) else {
            throw DecodingError.dataCorruptedError(
                forKey: .idleFramesPerSecond,
                in: container,
                debugDescription: "idleFramesPerSecond must be between 10 and 30"
            )
        }
        self.mode = try container.decode(DisplayRefreshRateMode.self, forKey: .mode)
        self.throttleInLowPowerMode = try container.decode(Bool.self, forKey: .throttleInLowPowerMode)
        self.throttleOnThermalPressure = try container.decode(Bool.self, forKey: .throttleOnThermalPressure)
        self.dropToIdleRateWhenPaused = try container.decode(Bool.self, forKey: .dropToIdleRateWhenPaused)
        self.idleFramesPerSecond = decodedIdle
    }

    public static let `default` = DisplayRefreshPreferencesSnapshot()

    public func effectiveTargetFramesPerSecond(
        deviceMaxFramesPerSecond: Int = 120,
        isLowPowerMode: Bool = false,
        thermalState: DisplayRefreshThermalState = .nominal,
        isPaused: Bool = false
    ) -> Int {
        let hardwareCap = max(30, deviceMaxFramesPerSecond)
        if isPaused && dropToIdleRateWhenPaused {
            return min(idleFramesPerSecond, hardwareCap)
        }
        let moderateThrottleCap = hardwareCap <= 60 ? 30 : 60
        var target = min(mode.targetFramesPerSecond, hardwareCap)
        if throttleInLowPowerMode && isLowPowerMode {
            target = min(target, moderateThrottleCap)
        }
        if throttleOnThermalPressure {
            switch thermalState {
            case .nominal, .fair:
                break
            case .serious:
                target = min(target, moderateThrottleCap)
            case .critical:
                target = min(target, 30)
            }
        }
        return target
    }
}

public enum DisplayRefreshPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load display refresh preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save display refresh preferences: \(detail)"
        case .corruptedData(let detail):
            return "Display refresh preferences were corrupted: \(detail)"
        }
    }
}

public protocol DisplayRefreshPreferencesStore: AnyObject {
    func load() throws -> DisplayRefreshPreferencesSnapshot?
    func save(_ snapshot: DisplayRefreshPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryDisplayRefreshPreferencesStore: DisplayRefreshPreferencesStore {
    public private(set) var storedSnapshot: DisplayRefreshPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: DisplayRefreshPreferencesError?
    public var forcedSaveError: DisplayRefreshPreferencesError?

    public init(initialSnapshot: DisplayRefreshPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> DisplayRefreshPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: DisplayRefreshPreferencesSnapshot) throws {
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

public final class UserDefaultsDisplayRefreshPreferencesStore: DisplayRefreshPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.displayRefreshPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> DisplayRefreshPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(DisplayRefreshPreferencesSnapshot.self, from: data)
        } catch {
            throw DisplayRefreshPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: DisplayRefreshPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw DisplayRefreshPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class DisplayRefreshPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: DisplayRefreshPreferencesSnapshot
    @Published public private(set) var error: DisplayRefreshPreferencesError?

    private let store: DisplayRefreshPreferencesStore

    public init(store: DisplayRefreshPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as DisplayRefreshPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setMode(_ mode: DisplayRefreshRateMode) -> Bool {
        apply(
            DisplayRefreshPreferencesSnapshot(
                mode: mode,
                throttleInLowPowerMode: snapshot.throttleInLowPowerMode,
                throttleOnThermalPressure: snapshot.throttleOnThermalPressure,
                dropToIdleRateWhenPaused: snapshot.dropToIdleRateWhenPaused,
                idleFramesPerSecond: snapshot.idleFramesPerSecond
            )
        )
    }

    @discardableResult
    public func setThrottleInLowPowerMode(_ enabled: Bool) -> Bool {
        apply(
            DisplayRefreshPreferencesSnapshot(
                mode: snapshot.mode,
                throttleInLowPowerMode: enabled,
                throttleOnThermalPressure: snapshot.throttleOnThermalPressure,
                dropToIdleRateWhenPaused: snapshot.dropToIdleRateWhenPaused,
                idleFramesPerSecond: snapshot.idleFramesPerSecond
            )
        )
    }

    @discardableResult
    public func setThrottleOnThermalPressure(_ enabled: Bool) -> Bool {
        apply(
            DisplayRefreshPreferencesSnapshot(
                mode: snapshot.mode,
                throttleInLowPowerMode: snapshot.throttleInLowPowerMode,
                throttleOnThermalPressure: enabled,
                dropToIdleRateWhenPaused: snapshot.dropToIdleRateWhenPaused,
                idleFramesPerSecond: snapshot.idleFramesPerSecond
            )
        )
    }

    @discardableResult
    public func setDropToIdleRateWhenPaused(_ enabled: Bool) -> Bool {
        apply(
            DisplayRefreshPreferencesSnapshot(
                mode: snapshot.mode,
                throttleInLowPowerMode: snapshot.throttleInLowPowerMode,
                throttleOnThermalPressure: snapshot.throttleOnThermalPressure,
                dropToIdleRateWhenPaused: enabled,
                idleFramesPerSecond: snapshot.idleFramesPerSecond
            )
        )
    }

    @discardableResult
    public func setIdleFramesPerSecond(_ fps: Int) -> Bool {
        apply(
            DisplayRefreshPreferencesSnapshot(
                mode: snapshot.mode,
                throttleInLowPowerMode: snapshot.throttleInLowPowerMode,
                throttleOnThermalPressure: snapshot.throttleOnThermalPressure,
                dropToIdleRateWhenPaused: snapshot.dropToIdleRateWhenPaused,
                idleFramesPerSecond: fps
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
        } catch let prefError as DisplayRefreshPreferencesError {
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

    private func apply(_ candidate: DisplayRefreshPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as DisplayRefreshPreferencesError {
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

public struct DisplayRefreshPreferencesErrorBannerView: View {
    public let error: DisplayRefreshPreferencesError
    public let onReset: () -> Void

    public init(error: DisplayRefreshPreferencesError, onReset: @escaping () -> Void) {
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

public struct DisplayRefreshPreferencesCardView: View {
    @ObservedObject private var controller: DisplayRefreshPreferencesController

    public init(controller: DisplayRefreshPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                DisplayRefreshPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Refresh Rate Mode",
                selection: Binding(
                    get: { controller.snapshot.mode },
                    set: { _ = controller.setMode($0) }
                )
            ) {
                ForEach(DisplayRefreshRateMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            Toggle(
                "Throttle in Low Power Mode",
                isOn: Binding(
                    get: { controller.snapshot.throttleInLowPowerMode },
                    set: { _ = controller.setThrottleInLowPowerMode($0) }
                )
            )
            Toggle(
                "Throttle on Thermal Pressure",
                isOn: Binding(
                    get: { controller.snapshot.throttleOnThermalPressure },
                    set: { _ = controller.setThrottleOnThermalPressure($0) }
                )
            )
            Toggle(
                "Drop to Idle Rate When Paused",
                isOn: Binding(
                    get: { controller.snapshot.dropToIdleRateWhenPaused },
                    set: { _ = controller.setDropToIdleRateWhenPaused($0) }
                )
            )
            Stepper(
                "Idle Rate: \(controller.snapshot.idleFramesPerSecond) FPS",
                value: Binding(
                    get: { controller.snapshot.idleFramesPerSecond },
                    set: { _ = controller.setIdleFramesPerSecond($0) }
                ),
                in: DisplayRefreshIdleRateBounds.minFPS...DisplayRefreshIdleRateBounds.maxFPS
            )
            .disabled(!controller.snapshot.dropToIdleRateWhenPaused)
        }
    }
}
#endif
