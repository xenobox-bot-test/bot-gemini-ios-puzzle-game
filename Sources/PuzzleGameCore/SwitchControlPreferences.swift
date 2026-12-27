import Foundation

public enum SwitchControlBounds {
    public static let minScanIntervalSeconds: Double = 0.5
    public static let maxScanIntervalSeconds: Double = 4.0
    public static let minDwellConfirmSeconds: Double = 0.2
    public static let maxDwellConfirmSeconds: Double = 2.0
    public static let minLoopCount: Int = 1
    public static let maxLoopCount: Int = 5

    public static func isValidScanInterval(_ value: Double) -> Bool {
        value.isFinite && value >= minScanIntervalSeconds && value <= maxScanIntervalSeconds
    }

    public static func isValidDwellConfirm(_ value: Double) -> Bool {
        value.isFinite && value >= minDwellConfirmSeconds && value <= maxDwellConfirmSeconds
    }

    public static func isValidLoopCount(_ value: Int) -> Bool {
        value >= minLoopCount && value <= maxLoopCount
    }
}

public enum SwitchScanMode: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case autoScan
    case manualStep

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .autoScan:
            return "Auto Scan"
        case .manualStep:
            return "Manual Step"
        }
    }
}

public struct SwitchControlPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let scanMode: SwitchScanMode
    public let scanIntervalSeconds: Double
    public let dwellConfirmSeconds: Double
    public let loopCount: Int
    public let pauseAfterMove: Bool

    public init(
        enabled: Bool = false,
        scanMode: SwitchScanMode = .autoScan,
        scanIntervalSeconds: Double = 1.2,
        dwellConfirmSeconds: Double = 0.5,
        loopCount: Int = 3,
        pauseAfterMove: Bool = true
    ) {
        self.enabled = enabled
        self.scanMode = scanMode
        self.scanIntervalSeconds = Self.clamp(
            scanIntervalSeconds,
            min: SwitchControlBounds.minScanIntervalSeconds,
            max: SwitchControlBounds.maxScanIntervalSeconds,
            fallback: 1.2
        )
        self.dwellConfirmSeconds = Self.clamp(
            dwellConfirmSeconds,
            min: SwitchControlBounds.minDwellConfirmSeconds,
            max: SwitchControlBounds.maxDwellConfirmSeconds,
            fallback: 0.5
        )
        self.loopCount = Swift.min(
            SwitchControlBounds.maxLoopCount,
            Swift.max(SwitchControlBounds.minLoopCount, loopCount)
        )
        self.pauseAfterMove = pauseAfterMove
    }

    private static func clamp(_ value: Double, min lower: Double, max upper: Double, fallback: Double) -> Double {
        guard value.isFinite else {
            return fallback
        }
        return Swift.min(upper, Swift.max(lower, value))
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case scanMode
        case scanIntervalSeconds
        case dwellConfirmSeconds
        case loopCount
        case pauseAfterMove
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedInterval = try container.decode(Double.self, forKey: .scanIntervalSeconds)
        guard SwitchControlBounds.isValidScanInterval(decodedInterval) else {
            throw DecodingError.dataCorruptedError(
                forKey: .scanIntervalSeconds,
                in: container,
                debugDescription: "scanIntervalSeconds must be between 0.5 and 4.0"
            )
        }
        let decodedDwell = try container.decode(Double.self, forKey: .dwellConfirmSeconds)
        guard SwitchControlBounds.isValidDwellConfirm(decodedDwell) else {
            throw DecodingError.dataCorruptedError(
                forKey: .dwellConfirmSeconds,
                in: container,
                debugDescription: "dwellConfirmSeconds must be between 0.2 and 2.0"
            )
        }
        let decodedLoops = try container.decode(Int.self, forKey: .loopCount)
        guard SwitchControlBounds.isValidLoopCount(decodedLoops) else {
            throw DecodingError.dataCorruptedError(
                forKey: .loopCount,
                in: container,
                debugDescription: "loopCount must be between 1 and 5"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.scanMode = try container.decode(SwitchScanMode.self, forKey: .scanMode)
        self.scanIntervalSeconds = decodedInterval
        self.dwellConfirmSeconds = decodedDwell
        self.loopCount = decodedLoops
        self.pauseAfterMove = try container.decode(Bool.self, forKey: .pauseAfterMove)
    }

    public static let `default` = SwitchControlPreferencesSnapshot()

    public func shouldConfirmSelection(heldSeconds: Double) -> Bool {
        guard enabled, heldSeconds.isFinite else {
            return false
        }
        return heldSeconds >= dwellConfirmSeconds
    }

    public func shouldStopScanning(completedLoops: Int) -> Bool {
        guard enabled, scanMode == .autoScan else {
            return true
        }
        return completedLoops >= loopCount
    }
}

public enum SwitchControlPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load switch control preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save switch control preferences: \(detail)"
        case .corruptedData(let detail):
            return "Switch control preferences were corrupted: \(detail)"
        }
    }
}

public protocol SwitchControlPreferencesStore: AnyObject {
    func load() throws -> SwitchControlPreferencesSnapshot?
    func save(_ snapshot: SwitchControlPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemorySwitchControlPreferencesStore: SwitchControlPreferencesStore {
    public private(set) var storedSnapshot: SwitchControlPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: SwitchControlPreferencesError?
    public var forcedSaveError: SwitchControlPreferencesError?

    public init(initialSnapshot: SwitchControlPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> SwitchControlPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: SwitchControlPreferencesSnapshot) throws {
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

public final class UserDefaultsSwitchControlPreferencesStore: SwitchControlPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.switchControlPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> SwitchControlPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(SwitchControlPreferencesSnapshot.self, from: data)
        } catch {
            throw SwitchControlPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: SwitchControlPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw SwitchControlPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class SwitchControlPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SwitchControlPreferencesSnapshot
    @Published public private(set) var error: SwitchControlPreferencesError?

    private let store: SwitchControlPreferencesStore

    public init(store: SwitchControlPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as SwitchControlPreferencesError {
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
            SwitchControlPreferencesSnapshot(
                enabled: enabled,
                scanMode: snapshot.scanMode,
                scanIntervalSeconds: snapshot.scanIntervalSeconds,
                dwellConfirmSeconds: snapshot.dwellConfirmSeconds,
                loopCount: snapshot.loopCount,
                pauseAfterMove: snapshot.pauseAfterMove
            )
        )
    }

    @discardableResult
    public func setScanMode(_ mode: SwitchScanMode) -> Bool {
        apply(
            SwitchControlPreferencesSnapshot(
                enabled: snapshot.enabled,
                scanMode: mode,
                scanIntervalSeconds: snapshot.scanIntervalSeconds,
                dwellConfirmSeconds: snapshot.dwellConfirmSeconds,
                loopCount: snapshot.loopCount,
                pauseAfterMove: snapshot.pauseAfterMove
            )
        )
    }

    @discardableResult
    public func setScanIntervalSeconds(_ seconds: Double) -> Bool {
        apply(
            SwitchControlPreferencesSnapshot(
                enabled: snapshot.enabled,
                scanMode: snapshot.scanMode,
                scanIntervalSeconds: seconds,
                dwellConfirmSeconds: snapshot.dwellConfirmSeconds,
                loopCount: snapshot.loopCount,
                pauseAfterMove: snapshot.pauseAfterMove
            )
        )
    }

    @discardableResult
    public func setDwellConfirmSeconds(_ seconds: Double) -> Bool {
        apply(
            SwitchControlPreferencesSnapshot(
                enabled: snapshot.enabled,
                scanMode: snapshot.scanMode,
                scanIntervalSeconds: snapshot.scanIntervalSeconds,
                dwellConfirmSeconds: seconds,
                loopCount: snapshot.loopCount,
                pauseAfterMove: snapshot.pauseAfterMove
            )
        )
    }

    @discardableResult
    public func setLoopCount(_ count: Int) -> Bool {
        apply(
            SwitchControlPreferencesSnapshot(
                enabled: snapshot.enabled,
                scanMode: snapshot.scanMode,
                scanIntervalSeconds: snapshot.scanIntervalSeconds,
                dwellConfirmSeconds: snapshot.dwellConfirmSeconds,
                loopCount: count,
                pauseAfterMove: snapshot.pauseAfterMove
            )
        )
    }

    @discardableResult
    public func setPauseAfterMove(_ pause: Bool) -> Bool {
        apply(
            SwitchControlPreferencesSnapshot(
                enabled: snapshot.enabled,
                scanMode: snapshot.scanMode,
                scanIntervalSeconds: snapshot.scanIntervalSeconds,
                dwellConfirmSeconds: snapshot.dwellConfirmSeconds,
                loopCount: snapshot.loopCount,
                pauseAfterMove: pause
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
        } catch let prefError as SwitchControlPreferencesError {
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

    private func apply(_ candidate: SwitchControlPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as SwitchControlPreferencesError {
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

public struct SwitchControlPreferencesErrorBannerView: View {
    public let error: SwitchControlPreferencesError
    public let onReset: () -> Void

    public init(error: SwitchControlPreferencesError, onReset: @escaping () -> Void) {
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

public struct SwitchControlPreferencesCardView: View {
    @ObservedObject private var controller: SwitchControlPreferencesController

    public init(controller: SwitchControlPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                SwitchControlPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Enable Switch Control Support",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Scan Mode",
                selection: Binding(
                    get: { controller.snapshot.scanMode },
                    set: { _ = controller.setScanMode($0) }
                )
            ) {
                ForEach(SwitchScanMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "Scan Interval: \(String(format: "%.1f", controller.snapshot.scanIntervalSeconds))s",
                value: Binding(
                    get: { controller.snapshot.scanIntervalSeconds },
                    set: { _ = controller.setScanIntervalSeconds($0) }
                ),
                in: SwitchControlBounds.minScanIntervalSeconds...SwitchControlBounds.maxScanIntervalSeconds,
                step: 0.1
            )
            .disabled(!controller.snapshot.enabled || controller.snapshot.scanMode != .autoScan)
            Stepper(
                "Dwell Confirm: \(String(format: "%.1f", controller.snapshot.dwellConfirmSeconds))s",
                value: Binding(
                    get: { controller.snapshot.dwellConfirmSeconds },
                    set: { _ = controller.setDwellConfirmSeconds($0) }
                ),
                in: SwitchControlBounds.minDwellConfirmSeconds...SwitchControlBounds.maxDwellConfirmSeconds,
                step: 0.1
            )
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "Auto-Scan Loops: \(controller.snapshot.loopCount)",
                value: Binding(
                    get: { controller.snapshot.loopCount },
                    set: { _ = controller.setLoopCount($0) }
                ),
                in: SwitchControlBounds.minLoopCount...SwitchControlBounds.maxLoopCount
            )
            .disabled(!controller.snapshot.enabled || controller.snapshot.scanMode != .autoScan)
            Toggle(
                "Pause Scanning After Move",
                isOn: Binding(
                    get: { controller.snapshot.pauseAfterMove },
                    set: { _ = controller.setPauseAfterMove($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
        }
    }
}
#endif
