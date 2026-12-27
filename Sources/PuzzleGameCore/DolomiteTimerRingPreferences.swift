import Foundation

public enum DolomiteRingThickness: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case thin
    case medium
    case bold

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .thin:
            return "Thin"
        case .medium:
            return "Medium"
        case .bold:
            return "Bold"
        }
    }

    public var strokeScaleFactor: Double {
        switch self {
        case .thin:
            return 0.75
        case .medium:
            return 1.0
        case .bold:
            return 1.35
        }
    }
}

public enum DolomiteTimerRingBounds {
    public static let minDiameterPoints: Double = 28.0
    public static let maxDiameterPoints: Double = 96.0
    public static let defaultDiameterPoints: Double = 48.0

    public static let minWarningFraction: Double = 0.05
    public static let maxWarningFraction: Double = 0.5
    public static let defaultWarningFraction: Double = 0.2

    public static let defaultRingThickness: DolomiteRingThickness = .medium
    public static let defaultShowNumericSecondsEnabled: Bool = true

    public static func isValidDiameterPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minDiameterPoints && value <= maxDiameterPoints
    }

    public static func clampDiameterPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDiameterPoints }
        let clamped = min(max(value, minDiameterPoints), maxDiameterPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidWarningFraction(_ value: Double) -> Bool {
        value.isFinite && value >= minWarningFraction && value <= maxWarningFraction
    }

    public static func clampWarningFraction(_ value: Double) -> Double {
        guard value.isFinite else { return defaultWarningFraction }
        let clamped = min(max(value, minWarningFraction), maxWarningFraction)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct DolomiteTimerRingPreferencesSnapshot: Codable, Equatable, Sendable {
    public var ringThickness: DolomiteRingThickness
    public var diameterPoints: Double
    public var warningFraction: Double
    public var showNumericSecondsEnabled: Bool

    public static let `default` = DolomiteTimerRingPreferencesSnapshot(
        ringThickness: DolomiteTimerRingBounds.defaultRingThickness,
        diameterPoints: DolomiteTimerRingBounds.defaultDiameterPoints,
        warningFraction: DolomiteTimerRingBounds.defaultWarningFraction,
        showNumericSecondsEnabled: DolomiteTimerRingBounds.defaultShowNumericSecondsEnabled
    )

    public init(
        ringThickness: DolomiteRingThickness = DolomiteTimerRingBounds.defaultRingThickness,
        diameterPoints: Double = DolomiteTimerRingBounds.defaultDiameterPoints,
        warningFraction: Double = DolomiteTimerRingBounds.defaultWarningFraction,
        showNumericSecondsEnabled: Bool = DolomiteTimerRingBounds.defaultShowNumericSecondsEnabled
    ) {
        self.ringThickness = ringThickness
        self.diameterPoints = DolomiteTimerRingBounds.clampDiameterPoints(diameterPoints)
        self.warningFraction = DolomiteTimerRingBounds.clampWarningFraction(warningFraction)
        self.showNumericSecondsEnabled = showNumericSecondsEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case ringThickness
        case diameterPoints
        case warningFraction
        case showNumericSecondsEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedThickness = try container.decode(DolomiteRingThickness.self, forKey: .ringThickness)
        let decodedDiameter = try container.decode(Double.self, forKey: .diameterPoints)
        let decodedWarning = try container.decode(Double.self, forKey: .warningFraction)
        let decodedNumeric = try container.decode(Bool.self, forKey: .showNumericSecondsEnabled)

        guard DolomiteTimerRingBounds.isValidDiameterPoints(decodedDiameter) else {
            throw DecodingError.dataCorruptedError(
                forKey: .diameterPoints,
                in: container,
                debugDescription: "diameterPoints must be finite and within [28.0, 96.0]."
            )
        }
        guard DolomiteTimerRingBounds.isValidWarningFraction(decodedWarning) else {
            throw DecodingError.dataCorruptedError(
                forKey: .warningFraction,
                in: container,
                debugDescription: "warningFraction must be finite and within [0.05, 0.5]."
            )
        }

        self.ringThickness = decodedThickness
        self.diameterPoints = decodedDiameter == 0.0 ? 0.0 : decodedDiameter
        self.warningFraction = decodedWarning == 0.0 ? 0.0 : decodedWarning
        self.showNumericSecondsEnabled = decodedNumeric
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(ringThickness, forKey: .ringThickness)
        try container.encode(diameterPoints == 0.0 ? 0.0 : diameterPoints, forKey: .diameterPoints)
        try container.encode(warningFraction == 0.0 ? 0.0 : warningFraction, forKey: .warningFraction)
        try container.encode(showNumericSecondsEnabled, forKey: .showNumericSecondsEnabled)
    }

    public func effectiveStrokeWidthPoints(baseStrokePoints: Double) -> Double {
        guard baseStrokePoints.isFinite, baseStrokePoints > 0.0 else { return 0.0 }
        let safeDiameter = DolomiteTimerRingBounds.clampDiameterPoints(diameterPoints)
        let diameterFactor = safeDiameter / DolomiteTimerRingBounds.defaultDiameterPoints
        let result = baseStrokePoints * ringThickness.strokeScaleFactor * diameterFactor
        guard result.isFinite, result > 0.0 else { return 0.0 }
        return result == 0.0 ? 0.0 : result
    }

    public func isWarningState(remainingFraction: Double) -> Bool {
        let safeWarning = DolomiteTimerRingBounds.clampWarningFraction(warningFraction)
        if remainingFraction == .infinity {
            return false
        }
        if remainingFraction == -.infinity {
            return true
        }
        guard remainingFraction.isFinite else {
            return false
        }
        let clamped = min(max(remainingFraction, 0.0), 1.0)
        return clamped <= safeWarning
    }
}

public enum DolomiteTimerRingPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved timer ring preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save timer ring preferences: \(reason)"
        }
    }
}

public protocol DolomiteTimerRingPreferencesStore: Sendable {
    func load() -> Result<DolomiteTimerRingPreferencesSnapshot, DolomiteTimerRingPreferencesError>
    func save(_ snapshot: DolomiteTimerRingPreferencesSnapshot) -> Result<Void, DolomiteTimerRingPreferencesError>
    func clear() -> Result<Void, DolomiteTimerRingPreferencesError>
}

public final class UserDefaultsDolomiteTimerRingPreferencesStore: DolomiteTimerRingPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.dolomiteTimerRingPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsDolomiteTimerRingPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<DolomiteTimerRingPreferencesSnapshot, DolomiteTimerRingPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(DolomiteTimerRingPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: DolomiteTimerRingPreferencesSnapshot) -> Result<Void, DolomiteTimerRingPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, DolomiteTimerRingPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryDolomiteTimerRingPreferencesStore: DolomiteTimerRingPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: DolomiteTimerRingPreferencesSnapshot?
    private var forcedLoadError: DolomiteTimerRingPreferencesError?
    private var forcedSaveError: DolomiteTimerRingPreferencesError?

    public init(initialSnapshot: DolomiteTimerRingPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: DolomiteTimerRingPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: DolomiteTimerRingPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<DolomiteTimerRingPreferencesSnapshot, DolomiteTimerRingPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: DolomiteTimerRingPreferencesSnapshot) -> Result<Void, DolomiteTimerRingPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, DolomiteTimerRingPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        snapshot = nil
        return .success(())
    }
}

#if canImport(Combine) && canImport(SwiftUI)
import Combine
import SwiftUI

@MainActor
public final class DolomiteTimerRingPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: DolomiteTimerRingPreferencesSnapshot
    @Published public private(set) var error: DolomiteTimerRingPreferencesError?

    private let store: DolomiteTimerRingPreferencesStore

    public init(store: DolomiteTimerRingPreferencesStore = UserDefaultsDolomiteTimerRingPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setRingThickness(_ thickness: DolomiteRingThickness) {
        var next = snapshot
        next.ringThickness = thickness
        persist(next)
    }

    public func setDiameterPoints(_ points: Double) {
        var next = snapshot
        next.diameterPoints = DolomiteTimerRingBounds.clampDiameterPoints(points)
        persist(next)
    }

    public func setWarningFraction(_ fraction: Double) {
        var next = snapshot
        next.warningFraction = DolomiteTimerRingBounds.clampWarningFraction(fraction)
        persist(next)
    }

    public func setShowNumericSecondsEnabled(_ enabled: Bool) {
        var next = snapshot
        next.showNumericSecondsEnabled = enabled
        persist(next)
    }

    public func reset() {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
        case .failure(let clearError):
            error = clearError
        }
    }

    public func dismissError() {
        error = nil
    }

    private func persist(_ next: DolomiteTimerRingPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct DolomiteTimerRingErrorBannerView: View {
    public let error: DolomiteTimerRingPreferencesError
    public let onDismiss: () -> Void

    public init(error: DolomiteTimerRingPreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(8)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

public struct DolomiteTimerRingPreferencesCardView: View {
    @ObservedObject public var controller: DolomiteTimerRingPreferencesController

    public init(controller: DolomiteTimerRingPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Timer Ring")
                .font(.headline)

            if let error = controller.error {
                DolomiteTimerRingErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Thickness",
                selection: Binding(
                    get: { controller.snapshot.ringThickness },
                    set: { controller.setRingThickness($0) }
                )
            ) {
                ForEach(DolomiteRingThickness.allCases) { thickness in
                    Text(thickness.displayName).tag(thickness)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Diameter: \(Int(controller.snapshot.diameterPoints.rounded())) pt")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.diameterPoints },
                        set: { controller.setDiameterPoints($0) }
                    ),
                    in: DolomiteTimerRingBounds.minDiameterPoints...DolomiteTimerRingBounds.maxDiameterPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Warning at: \(Int((controller.snapshot.warningFraction * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.warningFraction },
                        set: { controller.setWarningFraction($0) }
                    ),
                    in: DolomiteTimerRingBounds.minWarningFraction...DolomiteTimerRingBounds.maxWarningFraction
                )
            }

            Toggle(
                "Show numeric seconds",
                isOn: Binding(
                    get: { controller.snapshot.showNumericSecondsEnabled },
                    set: { controller.setShowNumericSecondsEnabled($0) }
                )
            )

            Button("Reset to Default") {
                controller.reset()
            }
            .font(.subheadline)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
