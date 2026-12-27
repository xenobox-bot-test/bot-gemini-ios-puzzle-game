import Foundation

public enum BatterySaverMode: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case off
    case auto
    case alwaysOn

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .auto:
            return "Auto"
        case .alwaysOn:
            return "Always On"
        }
    }
}

public enum BatterySaverBounds {
    public static let minThresholdPercent: Int = 5
    public static let maxThresholdPercent: Int = 50
    public static let stepPercent: Int = 5

    public static func isValidThresholdPercent(_ value: Int) -> Bool {
        value >= minThresholdPercent &&
            value <= maxThresholdPercent &&
            value % stepPercent == 0
    }
}

public struct BatterySaverEffectivePolicy: Equatable, Sendable {
    public let isActive: Bool
    public let targetFrameRate: Int
    public let disableParticles: Bool
    public let disableHaptics: Bool
    public let pauseBackgroundSync: Bool

    public init(
        isActive: Bool,
        targetFrameRate: Int,
        disableParticles: Bool,
        disableHaptics: Bool,
        pauseBackgroundSync: Bool
    ) {
        self.isActive = isActive
        self.targetFrameRate = targetFrameRate
        self.disableParticles = disableParticles
        self.disableHaptics = disableHaptics
        self.pauseBackgroundSync = pauseBackgroundSync
    }
}

public struct BatterySaverPreferencesSnapshot: Codable, Equatable, Sendable {
    public let mode: BatterySaverMode
    public let autoThresholdPercent: Int
    public let capFrameRateTo30: Bool
    public let disableParticles: Bool
    public let disableHaptics: Bool
    public let pauseBackgroundSync: Bool

    public init(
        mode: BatterySaverMode = .auto,
        autoThresholdPercent: Int = 20,
        capFrameRateTo30: Bool = true,
        disableParticles: Bool = true,
        disableHaptics: Bool = false,
        pauseBackgroundSync: Bool = true
    ) {
        self.mode = mode
        self.autoThresholdPercent = autoThresholdPercent
        self.capFrameRateTo30 = capFrameRateTo30
        self.disableParticles = disableParticles
        self.disableHaptics = disableHaptics
        self.pauseBackgroundSync = pauseBackgroundSync
    }

    public var isValid: Bool {
        BatterySaverBounds.isValidThresholdPercent(autoThresholdPercent)
    }

    public func isActive(
        batteryPercent: Int,
        isCharging: Bool,
        systemLowPowerMode: Bool
    ) -> Bool {
        guard isValid else {
            return false
        }
        switch mode {
        case .off:
            return false
        case .alwaysOn:
            return true
        case .auto:
            if systemLowPowerMode {
                return true
            }
            if isCharging {
                return false
            }
            let clamped = min(max(batteryPercent, 0), 100)
            return clamped <= autoThresholdPercent
        }
    }

    public func effectivePolicy(
        batteryPercent: Int,
        isCharging: Bool,
        systemLowPowerMode: Bool
    ) -> BatterySaverEffectivePolicy {
        let active = isActive(
            batteryPercent: batteryPercent,
            isCharging: isCharging,
            systemLowPowerMode: systemLowPowerMode
        )
        guard active else {
            return BatterySaverEffectivePolicy(
                isActive: false,
                targetFrameRate: 60,
                disableParticles: false,
                disableHaptics: false,
                pauseBackgroundSync: false
            )
        }
        return BatterySaverEffectivePolicy(
            isActive: true,
            targetFrameRate: capFrameRateTo30 ? 30 : 60,
            disableParticles: disableParticles,
            disableHaptics: disableHaptics,
            pauseBackgroundSync: pauseBackgroundSync
        )
    }
}

public enum BatterySaverPreferencesError: Error, Equatable, Sendable {
    case invalidThreshold
    case corruptedData
    case persistenceFailure

    public var message: String {
        switch self {
        case .invalidThreshold:
            return "Auto threshold must be between 5% and 50% in 5% increments."
        case .corruptedData:
            return "Saved battery saver preferences are corrupted. Reset to restore editing."
        case .persistenceFailure:
            return "Unable to save battery saver preferences."
        }
    }
}

public protocol BatterySaverPreferencesStore {
    func load() throws -> BatterySaverPreferencesSnapshot?
    func save(_ snapshot: BatterySaverPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryBatterySaverPreferencesStore: BatterySaverPreferencesStore {
    private var stored: BatterySaverPreferencesSnapshot?
    public var shouldFailLoad: Bool = false
    public var shouldFailSave: Bool = false
    public var shouldFailClear: Bool = false
    public private(set) var saveCallCount: Int = 0

    public init(initial: BatterySaverPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() throws -> BatterySaverPreferencesSnapshot? {
        if shouldFailLoad {
            throw BatterySaverPreferencesError.corruptedData
        }
        return stored
    }

    public func save(_ snapshot: BatterySaverPreferencesSnapshot) throws {
        if shouldFailSave {
            throw BatterySaverPreferencesError.persistenceFailure
        }
        guard snapshot.isValid else {
            throw BatterySaverPreferencesError.corruptedData
        }
        stored = snapshot
        saveCallCount += 1
    }

    public func clear() throws {
        if shouldFailClear {
            throw BatterySaverPreferencesError.persistenceFailure
        }
        stored = nil
    }
}

public final class UserDefaultsBatterySaverPreferencesStore: BatterySaverPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle.batterySaverPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BatterySaverPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        guard let decoded = try? decoder.decode(BatterySaverPreferencesSnapshot.self, from: data),
              decoded.isValid else {
            throw BatterySaverPreferencesError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: BatterySaverPreferencesSnapshot) throws {
        guard snapshot.isValid else {
            throw BatterySaverPreferencesError.corruptedData
        }
        guard let data = try? encoder.encode(snapshot) else {
            throw BatterySaverPreferencesError.persistenceFailure
        }
        userDefaults.set(data, forKey: key)
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class BatterySaverPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BatterySaverPreferencesSnapshot
    @Published public private(set) var lastError: BatterySaverPreferencesError?

    private let store: BatterySaverPreferencesStore

    public init(store: BatterySaverPreferencesStore = InMemoryBatterySaverPreferencesStore()) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.lastError = nil
            } else {
                self.snapshot = BatterySaverPreferencesSnapshot()
                self.lastError = nil
            }
        } catch let error as BatterySaverPreferencesError {
            self.snapshot = BatterySaverPreferencesSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BatterySaverPreferencesSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setMode(_ mode: BatterySaverMode) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = BatterySaverPreferencesSnapshot(
            mode: mode,
            autoThresholdPercent: snapshot.autoThresholdPercent,
            capFrameRateTo30: snapshot.capFrameRateTo30,
            disableParticles: snapshot.disableParticles,
            disableHaptics: snapshot.disableHaptics,
            pauseBackgroundSync: snapshot.pauseBackgroundSync
        )
        return persist(candidate)
    }

    @discardableResult
    public func setAutoThresholdPercent(_ percent: Int) -> Bool {
        guard ensureEditable() else { return false }
        guard BatterySaverBounds.isValidThresholdPercent(percent) else {
            lastError = .invalidThreshold
            return false
        }
        let candidate = BatterySaverPreferencesSnapshot(
            mode: snapshot.mode,
            autoThresholdPercent: percent,
            capFrameRateTo30: snapshot.capFrameRateTo30,
            disableParticles: snapshot.disableParticles,
            disableHaptics: snapshot.disableHaptics,
            pauseBackgroundSync: snapshot.pauseBackgroundSync
        )
        return persist(candidate)
    }

    @discardableResult
    public func updateOptions(
        capFrameRateTo30: Bool? = nil,
        disableParticles: Bool? = nil,
        disableHaptics: Bool? = nil,
        pauseBackgroundSync: Bool? = nil
    ) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = BatterySaverPreferencesSnapshot(
            mode: snapshot.mode,
            autoThresholdPercent: snapshot.autoThresholdPercent,
            capFrameRateTo30: capFrameRateTo30 ?? snapshot.capFrameRateTo30,
            disableParticles: disableParticles ?? snapshot.disableParticles,
            disableHaptics: disableHaptics ?? snapshot.disableHaptics,
            pauseBackgroundSync: pauseBackgroundSync ?? snapshot.pauseBackgroundSync
        )
        return persist(candidate)
    }

    public func effectivePolicy(
        batteryPercent: Int,
        isCharging: Bool,
        systemLowPowerMode: Bool
    ) -> BatterySaverEffectivePolicy {
        snapshot.effectivePolicy(
            batteryPercent: batteryPercent,
            isCharging: isCharging,
            systemLowPowerMode: systemLowPowerMode
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = BatterySaverPreferencesSnapshot()
            lastError = nil
            return true
        } catch let error as BatterySaverPreferencesError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }

    private func ensureEditable() -> Bool {
        if lastError == .corruptedData {
            return false
        }
        return true
    }

    private func persist(_ candidate: BatterySaverPreferencesSnapshot) -> Bool {
        guard candidate != snapshot else {
            lastError = nil
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as BatterySaverPreferencesError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct BatterySaverPreferencesErrorBannerView: View {
    public let error: BatterySaverPreferencesError
    public let onReset: () -> Void

    public init(error: BatterySaverPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            if error == .corruptedData {
                Button("Reset", action: onReset)
                    .font(.footnote.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(8)
    }
}

public struct BatterySaverPreferencesCardView: View {
    @ObservedObject public var controller: BatterySaverPreferencesController

    public init(controller: BatterySaverPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Battery Saver")
                .font(.headline)

            if let error = controller.lastError {
                BatterySaverPreferencesErrorBannerView(error: error) {
                    controller.reset()
                }
            }

            Picker(
                "Mode",
                selection: Binding(
                    get: { controller.snapshot.mode },
                    set: { controller.setMode($0) }
                )
            ) {
                ForEach(BatterySaverMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            Stepper(
                "Auto Threshold: \(controller.snapshot.autoThresholdPercent)%",
                value: Binding(
                    get: { controller.snapshot.autoThresholdPercent },
                    set: { controller.setAutoThresholdPercent($0) }
                ),
                in: BatterySaverBounds.minThresholdPercent...BatterySaverBounds.maxThresholdPercent,
                step: BatterySaverBounds.stepPercent
            )
            .disabled(controller.snapshot.mode != .auto)

            Toggle(
                "Cap Frame Rate to 30 FPS",
                isOn: Binding(
                    get: { controller.snapshot.capFrameRateTo30 },
                    set: { controller.updateOptions(capFrameRateTo30: $0) }
                )
            )

            Toggle(
                "Disable Particle Effects",
                isOn: Binding(
                    get: { controller.snapshot.disableParticles },
                    set: { controller.updateOptions(disableParticles: $0) }
                )
            )

            Toggle(
                "Disable Haptics",
                isOn: Binding(
                    get: { controller.snapshot.disableHaptics },
                    set: { controller.updateOptions(disableHaptics: $0) }
                )
            )

            Toggle(
                "Pause Background Sync",
                isOn: Binding(
                    get: { controller.snapshot.pauseBackgroundSync },
                    set: { controller.updateOptions(pauseBackgroundSync: $0) }
                )
            )
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
