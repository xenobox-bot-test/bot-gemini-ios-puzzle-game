import Foundation

public enum ScoreMilestoneConfettiBounds {
    public static let minPointInterval: Int = 500
    public static let maxPointInterval: Int = 10000
    public static let defaultPointInterval: Int = 2000

    public static let minDurationMs: Int = 400
    public static let maxDurationMs: Int = 3000
    public static let defaultDurationMs: Int = 1200

    public static func isValidPointInterval(_ value: Int) -> Bool {
        value >= minPointInterval && value <= maxPointInterval
    }

    public static func clampPointInterval(_ value: Int) -> Int {
        Swift.min(maxPointInterval, Swift.max(minPointInterval, value))
    }

    public static func isValidDurationMs(_ value: Int) -> Bool {
        value >= minDurationMs && value <= maxDurationMs
    }

    public static func clampDurationMs(_ value: Int) -> Int {
        Swift.min(maxDurationMs, Swift.max(minDurationMs, value))
    }
}

public enum ScoreMilestoneConfettiStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case classic
    case minimal
    case spark

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .classic:
            return "Classic Confetti"
        case .minimal:
            return "Minimal Ribbons"
        case .spark:
            return "Gold Sparks"
        }
    }

    public var densityFactor: Double {
        switch self {
        case .classic:
            return 1.0
        case .minimal:
            return 0.55
        case .spark:
            return 0.8
        }
    }
}

public struct ScoreMilestoneConfettiPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let style: ScoreMilestoneConfettiStyle
    public let pointInterval: Int
    public let durationMs: Int
    public let reduceInLowPowerMode: Bool

    public init(
        isEnabled: Bool = true,
        style: ScoreMilestoneConfettiStyle = .classic,
        pointInterval: Int = ScoreMilestoneConfettiBounds.defaultPointInterval,
        durationMs: Int = ScoreMilestoneConfettiBounds.defaultDurationMs,
        reduceInLowPowerMode: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.pointInterval = ScoreMilestoneConfettiBounds.clampPointInterval(pointInterval)
        self.durationMs = ScoreMilestoneConfettiBounds.clampDurationMs(durationMs)
        self.reduceInLowPowerMode = reduceInLowPowerMode
    }

    public static let `default` = ScoreMilestoneConfettiPreferencesSnapshot()

    public func didCrossMilestone(previousScore: Int, newScore: Int) -> Bool {
        guard isEnabled, newScore > previousScore, previousScore >= 0, pointInterval > 0 else {
            return false
        }
        return (newScore / pointInterval) > (previousScore / pointInterval)
    }

    public func particleCount(baseCount: Double, isLowPowerMode: Bool) -> Int {
        guard isEnabled, baseCount.isFinite, baseCount > 0 else {
            return 0
        }
        let lowPowerFactor: Double = (reduceInLowPowerMode && isLowPowerMode) ? 0.4 : 1.0
        let raw = baseCount * style.densityFactor * lowPowerFactor
        guard raw.isFinite, raw >= 0, raw <= Double(Int.max / 2) else {
            return 0
        }
        return Int(raw.rounded(.down))
    }

    public func validated() -> ScoreMilestoneConfettiPreferencesSnapshot {
        ScoreMilestoneConfettiPreferencesSnapshot(
            isEnabled: isEnabled,
            style: style,
            pointInterval: pointInterval,
            durationMs: durationMs,
            reduceInLowPowerMode: reduceInLowPowerMode
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case style
        case pointInterval
        case durationMs
        case reduceInLowPowerMode
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let style = try container.decode(ScoreMilestoneConfettiStyle.self, forKey: .style)
        let pointInterval = try container.decode(Int.self, forKey: .pointInterval)
        let durationMs = try container.decode(Int.self, forKey: .durationMs)
        let reduceInLowPowerMode = try container.decode(Bool.self, forKey: .reduceInLowPowerMode)

        guard ScoreMilestoneConfettiBounds.isValidPointInterval(pointInterval) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pointInterval,
                in: container,
                debugDescription: "pointInterval out of range"
            )
        }
        guard ScoreMilestoneConfettiBounds.isValidDurationMs(durationMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .durationMs,
                in: container,
                debugDescription: "durationMs out of range"
            )
        }

        self.isEnabled = isEnabled
        self.style = style
        self.pointInterval = pointInterval
        self.durationMs = durationMs
        self.reduceInLowPowerMode = reduceInLowPowerMode
    }
}

public enum ScoreMilestoneConfettiPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved milestone confetti preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save milestone confetti preferences: \(reason)"
        }
    }
}

public protocol ScoreMilestoneConfettiPreferencesStore: AnyObject {
    func load() -> Result<ScoreMilestoneConfettiPreferencesSnapshot?, ScoreMilestoneConfettiPreferencesError>
    func save(_ snapshot: ScoreMilestoneConfettiPreferencesSnapshot) -> Result<Void, ScoreMilestoneConfettiPreferencesError>
    func clear() -> Result<Void, ScoreMilestoneConfettiPreferencesError>
}

public final class InMemoryScoreMilestoneConfettiPreferencesStore: ScoreMilestoneConfettiPreferencesStore {
    private var stored: ScoreMilestoneConfettiPreferencesSnapshot?
    public var nextLoadError: ScoreMilestoneConfettiPreferencesError?
    public var nextSaveError: ScoreMilestoneConfettiPreferencesError?
    public var nextClearError: ScoreMilestoneConfettiPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: ScoreMilestoneConfettiPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<ScoreMilestoneConfettiPreferencesSnapshot?, ScoreMilestoneConfettiPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: ScoreMilestoneConfettiPreferencesSnapshot) -> Result<Void, ScoreMilestoneConfettiPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, ScoreMilestoneConfettiPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsScoreMilestoneConfettiPreferencesStore: ScoreMilestoneConfettiPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.scoreMilestoneConfettiPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsScoreMilestoneConfettiPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<ScoreMilestoneConfettiPreferencesSnapshot?, ScoreMilestoneConfettiPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(ScoreMilestoneConfettiPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: ScoreMilestoneConfettiPreferencesSnapshot) -> Result<Void, ScoreMilestoneConfettiPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, ScoreMilestoneConfettiPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class ScoreMilestoneConfettiPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ScoreMilestoneConfettiPreferencesSnapshot
    @Published public private(set) var error: ScoreMilestoneConfettiPreferencesError?

    private let store: ScoreMilestoneConfettiPreferencesStore

    public init(store: ScoreMilestoneConfettiPreferencesStore = UserDefaultsScoreMilestoneConfettiPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setEnabled(_ value: Bool) -> Bool {
        apply(ScoreMilestoneConfettiPreferencesSnapshot(
            isEnabled: value,
            style: snapshot.style,
            pointInterval: snapshot.pointInterval,
            durationMs: snapshot.durationMs,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode
        ))
    }

    @discardableResult
    public func setStyle(_ value: ScoreMilestoneConfettiStyle) -> Bool {
        apply(ScoreMilestoneConfettiPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: value,
            pointInterval: snapshot.pointInterval,
            durationMs: snapshot.durationMs,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode
        ))
    }

    @discardableResult
    public func setPointInterval(_ value: Int) -> Bool {
        apply(ScoreMilestoneConfettiPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            pointInterval: value,
            durationMs: snapshot.durationMs,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode
        ))
    }

    @discardableResult
    public func setDurationMs(_ value: Int) -> Bool {
        apply(ScoreMilestoneConfettiPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            pointInterval: snapshot.pointInterval,
            durationMs: value,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode
        ))
    }

    @discardableResult
    public func setReduceInLowPowerMode(_ value: Bool) -> Bool {
        apply(ScoreMilestoneConfettiPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            pointInterval: snapshot.pointInterval,
            durationMs: snapshot.durationMs,
            reduceInLowPowerMode: value
        ))
    }

    @discardableResult
    public func reset() -> Bool {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
            return true
        case .failure(let clearError):
            error = clearError
            return false
        }
    }

    public func dismissError() {
        error = nil
    }

    private func apply(_ candidate: ScoreMilestoneConfettiPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        switch store.save(candidate) {
        case .success:
            snapshot = candidate
            error = nil
            return true
        case .failure(let saveError):
            error = saveError
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct ScoreMilestoneConfettiPreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote.weight(.semibold))
        }
        .padding(12)
        .background(Color.red.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct ScoreMilestoneConfettiPreferencesCardView: View {
    @ObservedObject private var controller: ScoreMilestoneConfettiPreferencesController

    public init(controller: ScoreMilestoneConfettiPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Milestone Confetti")
                .font(.headline)

            if let error = controller.error {
                ScoreMilestoneConfettiPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Celebrate Score Milestones",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Confetti Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { controller.setStyle($0) }
                )
            ) {
                ForEach(ScoreMilestoneConfettiStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.pointInterval },
                    set: { controller.setPointInterval($0) }
                ),
                in: ScoreMilestoneConfettiBounds.minPointInterval...ScoreMilestoneConfettiBounds.maxPointInterval,
                step: 500
            ) {
                Text("Milestone Step: \(controller.snapshot.pointInterval) pts")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.durationMs },
                    set: { controller.setDurationMs($0) }
                ),
                in: ScoreMilestoneConfettiBounds.minDurationMs...ScoreMilestoneConfettiBounds.maxDurationMs,
                step: 100
            ) {
                Text("Duration: \(controller.snapshot.durationMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Reduce in Low Power Mode",
                isOn: Binding(
                    get: { controller.snapshot.reduceInLowPowerMode },
                    set: { controller.setReduceInLowPowerMode($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)

            HStack {
                Spacer()
                Button("Reset Defaults") {
                    controller.reset()
                }
                .font(.subheadline)
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(14)
    }
}
#endif
