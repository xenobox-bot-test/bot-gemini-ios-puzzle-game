import Foundation

public enum OLEDProtectionBounds {
    public static let minShiftPoints: Int = 1
    public static let maxShiftPoints: Int = 6
    public static let minShiftIntervalSeconds: Int = 30
    public static let maxShiftIntervalSeconds: Int = 300
    public static let minIdleDimDelaySeconds: Int = 30
    public static let maxIdleDimDelaySeconds: Int = 300
    public static let minDimBrightnessMultiplier: Double = 0.2
    public static let maxDimBrightnessMultiplier: Double = 0.8

    public static func isValidShiftPoints(_ value: Int) -> Bool {
        value >= minShiftPoints && value <= maxShiftPoints
    }

    public static func isValidShiftInterval(_ value: Int) -> Bool {
        value >= minShiftIntervalSeconds && value <= maxShiftIntervalSeconds
    }

    public static func isValidIdleDimDelay(_ value: Int) -> Bool {
        value >= minIdleDimDelaySeconds && value <= maxIdleDimDelaySeconds
    }

    public static func isValidDimBrightness(_ value: Double) -> Bool {
        value.isFinite && value >= minDimBrightnessMultiplier && value <= maxDimBrightnessMultiplier
    }
}

public struct OLEDProtectionOffset: Equatable, Sendable {
    public let dx: Int
    public let dy: Int

    public init(dx: Int, dy: Int) {
        self.dx = dx
        self.dy = dy
    }

    public static let zero = OLEDProtectionOffset(dx: 0, dy: 0)
}

public struct OLEDProtectionPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let pixelShiftMaxPoints: Int
    public let pixelShiftIntervalSeconds: Int
    public let idleDimEnabled: Bool
    public let idleDimDelaySeconds: Int
    public let dimBrightnessMultiplier: Double

    public init(
        enabled: Bool = true,
        pixelShiftMaxPoints: Int = 2,
        pixelShiftIntervalSeconds: Int = 90,
        idleDimEnabled: Bool = true,
        idleDimDelaySeconds: Int = 120,
        dimBrightnessMultiplier: Double = 0.45
    ) {
        self.enabled = enabled
        self.pixelShiftMaxPoints = min(
            OLEDProtectionBounds.maxShiftPoints,
            max(OLEDProtectionBounds.minShiftPoints, pixelShiftMaxPoints)
        )
        self.pixelShiftIntervalSeconds = min(
            OLEDProtectionBounds.maxShiftIntervalSeconds,
            max(OLEDProtectionBounds.minShiftIntervalSeconds, pixelShiftIntervalSeconds)
        )
        self.idleDimEnabled = idleDimEnabled
        self.idleDimDelaySeconds = min(
            OLEDProtectionBounds.maxIdleDimDelaySeconds,
            max(OLEDProtectionBounds.minIdleDimDelaySeconds, idleDimDelaySeconds)
        )
        if dimBrightnessMultiplier.isFinite {
            self.dimBrightnessMultiplier = min(
                OLEDProtectionBounds.maxDimBrightnessMultiplier,
                max(OLEDProtectionBounds.minDimBrightnessMultiplier, dimBrightnessMultiplier)
            )
        } else {
            self.dimBrightnessMultiplier = 0.45
        }
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case pixelShiftMaxPoints
        case pixelShiftIntervalSeconds
        case idleDimEnabled
        case idleDimDelaySeconds
        case dimBrightnessMultiplier
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedShiftPoints = try container.decode(Int.self, forKey: .pixelShiftMaxPoints)
        guard OLEDProtectionBounds.isValidShiftPoints(decodedShiftPoints) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pixelShiftMaxPoints,
                in: container,
                debugDescription: "pixelShiftMaxPoints must be between 1 and 6"
            )
        }
        let decodedInterval = try container.decode(Int.self, forKey: .pixelShiftIntervalSeconds)
        guard OLEDProtectionBounds.isValidShiftInterval(decodedInterval) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pixelShiftIntervalSeconds,
                in: container,
                debugDescription: "pixelShiftIntervalSeconds must be between 30 and 300"
            )
        }
        let decodedDelay = try container.decode(Int.self, forKey: .idleDimDelaySeconds)
        guard OLEDProtectionBounds.isValidIdleDimDelay(decodedDelay) else {
            throw DecodingError.dataCorruptedError(
                forKey: .idleDimDelaySeconds,
                in: container,
                debugDescription: "idleDimDelaySeconds must be between 30 and 300"
            )
        }
        let decodedBrightness = try container.decode(Double.self, forKey: .dimBrightnessMultiplier)
        guard OLEDProtectionBounds.isValidDimBrightness(decodedBrightness) else {
            throw DecodingError.dataCorruptedError(
                forKey: .dimBrightnessMultiplier,
                in: container,
                debugDescription: "dimBrightnessMultiplier must be between 0.2 and 0.8"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.pixelShiftMaxPoints = decodedShiftPoints
        self.pixelShiftIntervalSeconds = decodedInterval
        self.idleDimEnabled = try container.decode(Bool.self, forKey: .idleDimEnabled)
        self.idleDimDelaySeconds = decodedDelay
        self.dimBrightnessMultiplier = decodedBrightness
    }

    public static let `default` = OLEDProtectionPreferencesSnapshot()

    public func pixelShiftOffset(elapsedSeconds: Double) -> OLEDProtectionOffset {
        guard enabled, elapsedSeconds.isFinite, elapsedSeconds >= 0, pixelShiftIntervalSeconds > 0 else {
            return .zero
        }
        let step = Int(elapsedSeconds / Double(pixelShiftIntervalSeconds)) % 4
        let magnitude = pixelShiftMaxPoints
        switch step {
        case 0:
            return .zero
        case 1:
            return OLEDProtectionOffset(dx: magnitude, dy: 0)
        case 2:
            return OLEDProtectionOffset(dx: 0, dy: magnitude)
        default:
            return OLEDProtectionOffset(dx: -magnitude, dy: 0)
        }
    }

    public func effectiveBrightnessMultiplier(idleSeconds: Double) -> Double {
        guard enabled, idleDimEnabled, idleSeconds.isFinite, idleSeconds >= Double(idleDimDelaySeconds) else {
            return 1.0
        }
        return dimBrightnessMultiplier
    }
}

public enum OLEDProtectionPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load OLED protection preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save OLED protection preferences: \(detail)"
        case .corruptedData(let detail):
            return "OLED protection preferences were corrupted: \(detail)"
        }
    }
}

public protocol OLEDProtectionPreferencesStore: AnyObject {
    func load() throws -> OLEDProtectionPreferencesSnapshot?
    func save(_ snapshot: OLEDProtectionPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryOLEDProtectionPreferencesStore: OLEDProtectionPreferencesStore {
    public private(set) var storedSnapshot: OLEDProtectionPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: OLEDProtectionPreferencesError?
    public var forcedSaveError: OLEDProtectionPreferencesError?

    public init(initialSnapshot: OLEDProtectionPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> OLEDProtectionPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: OLEDProtectionPreferencesSnapshot) throws {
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

public final class UserDefaultsOLEDProtectionPreferencesStore: OLEDProtectionPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.oledProtectionPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> OLEDProtectionPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(OLEDProtectionPreferencesSnapshot.self, from: data)
        } catch {
            throw OLEDProtectionPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: OLEDProtectionPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw OLEDProtectionPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class OLEDProtectionPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: OLEDProtectionPreferencesSnapshot
    @Published public private(set) var error: OLEDProtectionPreferencesError?

    private let store: OLEDProtectionPreferencesStore

    public init(store: OLEDProtectionPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as OLEDProtectionPreferencesError {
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
            OLEDProtectionPreferencesSnapshot(
                enabled: enabled,
                pixelShiftMaxPoints: snapshot.pixelShiftMaxPoints,
                pixelShiftIntervalSeconds: snapshot.pixelShiftIntervalSeconds,
                idleDimEnabled: snapshot.idleDimEnabled,
                idleDimDelaySeconds: snapshot.idleDimDelaySeconds,
                dimBrightnessMultiplier: snapshot.dimBrightnessMultiplier
            )
        )
    }

    @discardableResult
    public func setPixelShiftMaxPoints(_ points: Int) -> Bool {
        apply(
            OLEDProtectionPreferencesSnapshot(
                enabled: snapshot.enabled,
                pixelShiftMaxPoints: points,
                pixelShiftIntervalSeconds: snapshot.pixelShiftIntervalSeconds,
                idleDimEnabled: snapshot.idleDimEnabled,
                idleDimDelaySeconds: snapshot.idleDimDelaySeconds,
                dimBrightnessMultiplier: snapshot.dimBrightnessMultiplier
            )
        )
    }

    @discardableResult
    public func setPixelShiftIntervalSeconds(_ seconds: Int) -> Bool {
        apply(
            OLEDProtectionPreferencesSnapshot(
                enabled: snapshot.enabled,
                pixelShiftMaxPoints: snapshot.pixelShiftMaxPoints,
                pixelShiftIntervalSeconds: seconds,
                idleDimEnabled: snapshot.idleDimEnabled,
                idleDimDelaySeconds: snapshot.idleDimDelaySeconds,
                dimBrightnessMultiplier: snapshot.dimBrightnessMultiplier
            )
        )
    }

    @discardableResult
    public func setIdleDimEnabled(_ enabled: Bool) -> Bool {
        apply(
            OLEDProtectionPreferencesSnapshot(
                enabled: snapshot.enabled,
                pixelShiftMaxPoints: snapshot.pixelShiftMaxPoints,
                pixelShiftIntervalSeconds: snapshot.pixelShiftIntervalSeconds,
                idleDimEnabled: enabled,
                idleDimDelaySeconds: snapshot.idleDimDelaySeconds,
                dimBrightnessMultiplier: snapshot.dimBrightnessMultiplier
            )
        )
    }

    @discardableResult
    public func setIdleDimDelaySeconds(_ seconds: Int) -> Bool {
        apply(
            OLEDProtectionPreferencesSnapshot(
                enabled: snapshot.enabled,
                pixelShiftMaxPoints: snapshot.pixelShiftMaxPoints,
                pixelShiftIntervalSeconds: snapshot.pixelShiftIntervalSeconds,
                idleDimEnabled: snapshot.idleDimEnabled,
                idleDimDelaySeconds: seconds,
                dimBrightnessMultiplier: snapshot.dimBrightnessMultiplier
            )
        )
    }

    @discardableResult
    public func setDimBrightnessMultiplier(_ multiplier: Double) -> Bool {
        apply(
            OLEDProtectionPreferencesSnapshot(
                enabled: snapshot.enabled,
                pixelShiftMaxPoints: snapshot.pixelShiftMaxPoints,
                pixelShiftIntervalSeconds: snapshot.pixelShiftIntervalSeconds,
                idleDimEnabled: snapshot.idleDimEnabled,
                idleDimDelaySeconds: snapshot.idleDimDelaySeconds,
                dimBrightnessMultiplier: multiplier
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
        } catch let prefError as OLEDProtectionPreferencesError {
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

    private func apply(_ candidate: OLEDProtectionPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as OLEDProtectionPreferencesError {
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

public struct OLEDProtectionPreferencesErrorBannerView: View {
    public let error: OLEDProtectionPreferencesError
    public let onReset: () -> Void

    public init(error: OLEDProtectionPreferencesError, onReset: @escaping () -> Void) {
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

public struct OLEDProtectionPreferencesCardView: View {
    @ObservedObject private var controller: OLEDProtectionPreferencesController

    public init(controller: OLEDProtectionPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                OLEDProtectionPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Enable OLED Burn-In Protection",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Stepper(
                "Pixel Shift: \(controller.snapshot.pixelShiftMaxPoints) pt",
                value: Binding(
                    get: { controller.snapshot.pixelShiftMaxPoints },
                    set: { _ = controller.setPixelShiftMaxPoints($0) }
                ),
                in: OLEDProtectionBounds.minShiftPoints...OLEDProtectionBounds.maxShiftPoints
            )
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "Shift Interval: \(controller.snapshot.pixelShiftIntervalSeconds)s",
                value: Binding(
                    get: { controller.snapshot.pixelShiftIntervalSeconds },
                    set: { _ = controller.setPixelShiftIntervalSeconds($0) }
                ),
                in: OLEDProtectionBounds.minShiftIntervalSeconds...OLEDProtectionBounds.maxShiftIntervalSeconds,
                step: 15
            )
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Dim Screen When Idle",
                isOn: Binding(
                    get: { controller.snapshot.idleDimEnabled },
                    set: { _ = controller.setIdleDimEnabled($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "Idle Dim Delay: \(controller.snapshot.idleDimDelaySeconds)s",
                value: Binding(
                    get: { controller.snapshot.idleDimDelaySeconds },
                    set: { _ = controller.setIdleDimDelaySeconds($0) }
                ),
                in: OLEDProtectionBounds.minIdleDimDelaySeconds...OLEDProtectionBounds.maxIdleDimDelaySeconds,
                step: 15
            )
            .disabled(!controller.snapshot.enabled || !controller.snapshot.idleDimEnabled)
            VStack(alignment: .leading, spacing: 4) {
                Text("Dimmed Brightness: \(Int((controller.snapshot.dimBrightnessMultiplier * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.dimBrightnessMultiplier },
                        set: { _ = controller.setDimBrightnessMultiplier($0) }
                    ),
                    in: OLEDProtectionBounds.minDimBrightnessMultiplier...OLEDProtectionBounds.maxDimBrightnessMultiplier,
                    step: 0.05
                )
            }
            .disabled(!controller.snapshot.enabled || !controller.snapshot.idleDimEnabled)
        }
    }
}
#endif
