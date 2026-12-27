import Foundation

public enum BreathPacerBounds {
    public static let minInhaleSeconds: Int = 2
    public static let maxInhaleSeconds: Int = 8
    public static let defaultInhaleSeconds: Int = 4

    public static let minHoldSeconds: Int = 0
    public static let maxHoldSeconds: Int = 6
    public static let defaultHoldSeconds: Int = 0

    public static let minExhaleSeconds: Int = 2
    public static let maxExhaleSeconds: Int = 10
    public static let defaultExhaleSeconds: Int = 4

    public static func isValidInhaleSeconds(_ value: Int) -> Bool {
        value >= minInhaleSeconds && value <= maxInhaleSeconds
    }

    public static func clampInhaleSeconds(_ value: Int) -> Int {
        Swift.min(maxInhaleSeconds, Swift.max(minInhaleSeconds, value))
    }

    public static func isValidHoldSeconds(_ value: Int) -> Bool {
        value >= minHoldSeconds && value <= maxHoldSeconds
    }

    public static func clampHoldSeconds(_ value: Int) -> Int {
        Swift.min(maxHoldSeconds, Swift.max(minHoldSeconds, value))
    }

    public static func isValidExhaleSeconds(_ value: Int) -> Bool {
        value >= minExhaleSeconds && value <= maxExhaleSeconds
    }

    public static func clampExhaleSeconds(_ value: Int) -> Int {
        Swift.min(maxExhaleSeconds, Swift.max(minExhaleSeconds, value))
    }
}

public enum BreathPacerPattern: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case relaxed
    case box
    case calm

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .relaxed:
            return "Relaxed (4-0-4)"
        case .box:
            return "Box (4-4-4)"
        case .calm:
            return "Calm (4-2-6)"
        }
    }

    public var recommendedInhaleSeconds: Int { 4 }

    public var recommendedHoldSeconds: Int {
        switch self {
        case .relaxed:
            return 0
        case .box:
            return 4
        case .calm:
            return 2
        }
    }

    public var recommendedExhaleSeconds: Int {
        switch self {
        case .relaxed:
            return 4
        case .box:
            return 4
        case .calm:
            return 6
        }
    }
}

public enum BreathPacerPhase: String, Equatable, Sendable {
    case inhale
    case hold
    case exhale
}

public struct BreathPacerPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let pattern: BreathPacerPattern
    public let inhaleSeconds: Int
    public let holdSeconds: Int
    public let exhaleSeconds: Int
    public let showGuideRing: Bool

    public init(
        isEnabled: Bool = false,
        pattern: BreathPacerPattern = .relaxed,
        inhaleSeconds: Int = BreathPacerBounds.defaultInhaleSeconds,
        holdSeconds: Int = BreathPacerBounds.defaultHoldSeconds,
        exhaleSeconds: Int = BreathPacerBounds.defaultExhaleSeconds,
        showGuideRing: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.pattern = pattern
        self.inhaleSeconds = BreathPacerBounds.clampInhaleSeconds(inhaleSeconds)
        self.holdSeconds = BreathPacerBounds.clampHoldSeconds(holdSeconds)
        self.exhaleSeconds = BreathPacerBounds.clampExhaleSeconds(exhaleSeconds)
        self.showGuideRing = showGuideRing
    }

    public static let `default` = BreathPacerPreferencesSnapshot()

    public func totalCycleSeconds() -> Int {
        inhaleSeconds + holdSeconds + exhaleSeconds
    }

    public func currentPhase(elapsedSeconds: Double) -> BreathPacerPhase? {
        guard isEnabled, elapsedSeconds.isFinite, elapsedSeconds >= 0 else {
            return nil
        }
        let cycle = Double(totalCycleSeconds())
        guard cycle.isFinite, cycle > 0 else {
            return nil
        }
        let position = elapsedSeconds.truncatingRemainder(dividingBy: cycle)
        guard position.isFinite else {
            return nil
        }
        let inhaleEnd = Double(inhaleSeconds)
        if position < inhaleEnd {
            return .inhale
        }
        let holdEnd = inhaleEnd + Double(holdSeconds)
        if position < holdEnd {
            return .hold
        }
        return .exhale
    }

    public func phaseExpansion(elapsedSeconds: Double) -> Double {
        guard isEnabled, elapsedSeconds.isFinite, elapsedSeconds >= 0 else {
            return 0
        }
        let cycle = Double(totalCycleSeconds())
        guard cycle.isFinite, cycle > 0 else {
            return 0
        }
        let position = elapsedSeconds.truncatingRemainder(dividingBy: cycle)
        guard position.isFinite else {
            return 0
        }
        let inhale = Double(inhaleSeconds)
        if position < inhale {
            let value = position / inhale
            return value.isFinite ? Swift.min(1, Swift.max(0, value)) : 0
        }
        let hold = Double(holdSeconds)
        if position < inhale + hold {
            return 1
        }
        let exhale = Double(exhaleSeconds)
        guard exhale.isFinite, exhale > 0 else {
            return 0
        }
        let remaining = 1.0 - (position - inhale - hold) / exhale
        guard remaining.isFinite else {
            return 0
        }
        let clamped = Swift.min(1, Swift.max(0, remaining))
        return abs(clamped) < 1e-12 ? 0 : clamped
    }

    public func validated() -> BreathPacerPreferencesSnapshot {
        BreathPacerPreferencesSnapshot(
            isEnabled: isEnabled,
            pattern: pattern,
            inhaleSeconds: inhaleSeconds,
            holdSeconds: holdSeconds,
            exhaleSeconds: exhaleSeconds,
            showGuideRing: showGuideRing
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case pattern
        case inhaleSeconds
        case holdSeconds
        case exhaleSeconds
        case showGuideRing
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let pattern = try container.decode(BreathPacerPattern.self, forKey: .pattern)
        let inhaleSeconds = try container.decode(Int.self, forKey: .inhaleSeconds)
        let holdSeconds = try container.decode(Int.self, forKey: .holdSeconds)
        let exhaleSeconds = try container.decode(Int.self, forKey: .exhaleSeconds)
        let showGuideRing = try container.decode(Bool.self, forKey: .showGuideRing)

        guard BreathPacerBounds.isValidInhaleSeconds(inhaleSeconds) else {
            throw DecodingError.dataCorruptedError(forKey: .inhaleSeconds, in: container, debugDescription: "inhaleSeconds out of range")
        }
        guard BreathPacerBounds.isValidHoldSeconds(holdSeconds) else {
            throw DecodingError.dataCorruptedError(forKey: .holdSeconds, in: container, debugDescription: "holdSeconds out of range")
        }
        guard BreathPacerBounds.isValidExhaleSeconds(exhaleSeconds) else {
            throw DecodingError.dataCorruptedError(forKey: .exhaleSeconds, in: container, debugDescription: "exhaleSeconds out of range")
        }

        self.isEnabled = isEnabled
        self.pattern = pattern
        self.inhaleSeconds = inhaleSeconds
        self.holdSeconds = holdSeconds
        self.exhaleSeconds = exhaleSeconds
        self.showGuideRing = showGuideRing
    }
}

public enum BreathPacerPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved breath pacer preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save breath pacer preferences: \(reason)"
        }
    }
}

public protocol BreathPacerPreferencesStore: AnyObject {
    func load() -> Result<BreathPacerPreferencesSnapshot?, BreathPacerPreferencesError>
    func save(_ snapshot: BreathPacerPreferencesSnapshot) -> Result<Void, BreathPacerPreferencesError>
    func clear() -> Result<Void, BreathPacerPreferencesError>
}

public final class InMemoryBreathPacerPreferencesStore: BreathPacerPreferencesStore {
    private var stored: BreathPacerPreferencesSnapshot?
    public var nextLoadError: BreathPacerPreferencesError?
    public var nextSaveError: BreathPacerPreferencesError?
    public var nextClearError: BreathPacerPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: BreathPacerPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<BreathPacerPreferencesSnapshot?, BreathPacerPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: BreathPacerPreferencesSnapshot) -> Result<Void, BreathPacerPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, BreathPacerPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsBreathPacerPreferencesStore: BreathPacerPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.breathPacerPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsBreathPacerPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<BreathPacerPreferencesSnapshot?, BreathPacerPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(BreathPacerPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: BreathPacerPreferencesSnapshot) -> Result<Void, BreathPacerPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, BreathPacerPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class BreathPacerPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BreathPacerPreferencesSnapshot
    @Published public private(set) var error: BreathPacerPreferencesError?

    private let store: BreathPacerPreferencesStore

    public init(store: BreathPacerPreferencesStore = UserDefaultsBreathPacerPreferencesStore()) {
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
        apply(BreathPacerPreferencesSnapshot(
            isEnabled: value,
            pattern: snapshot.pattern,
            inhaleSeconds: snapshot.inhaleSeconds,
            holdSeconds: snapshot.holdSeconds,
            exhaleSeconds: snapshot.exhaleSeconds,
            showGuideRing: snapshot.showGuideRing
        ))
    }

    @discardableResult
    public func setPattern(_ value: BreathPacerPattern) -> Bool {
        apply(BreathPacerPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            pattern: value,
            inhaleSeconds: value.recommendedInhaleSeconds,
            holdSeconds: value.recommendedHoldSeconds,
            exhaleSeconds: value.recommendedExhaleSeconds,
            showGuideRing: snapshot.showGuideRing
        ))
    }

    @discardableResult
    public func setInhaleSeconds(_ value: Int) -> Bool {
        apply(BreathPacerPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            pattern: snapshot.pattern,
            inhaleSeconds: value,
            holdSeconds: snapshot.holdSeconds,
            exhaleSeconds: snapshot.exhaleSeconds,
            showGuideRing: snapshot.showGuideRing
        ))
    }

    @discardableResult
    public func setHoldSeconds(_ value: Int) -> Bool {
        apply(BreathPacerPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            pattern: snapshot.pattern,
            inhaleSeconds: snapshot.inhaleSeconds,
            holdSeconds: value,
            exhaleSeconds: snapshot.exhaleSeconds,
            showGuideRing: snapshot.showGuideRing
        ))
    }

    @discardableResult
    public func setExhaleSeconds(_ value: Int) -> Bool {
        apply(BreathPacerPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            pattern: snapshot.pattern,
            inhaleSeconds: snapshot.inhaleSeconds,
            holdSeconds: snapshot.holdSeconds,
            exhaleSeconds: value,
            showGuideRing: snapshot.showGuideRing
        ))
    }

    @discardableResult
    public func setShowGuideRing(_ value: Bool) -> Bool {
        apply(BreathPacerPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            pattern: snapshot.pattern,
            inhaleSeconds: snapshot.inhaleSeconds,
            holdSeconds: snapshot.holdSeconds,
            exhaleSeconds: snapshot.exhaleSeconds,
            showGuideRing: value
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

    private func apply(_ candidate: BreathPacerPreferencesSnapshot) -> Bool {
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

public struct BreathPacerPreferencesErrorBannerView: View {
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

public struct BreathPacerPreferencesCardView: View {
    @ObservedObject private var controller: BreathPacerPreferencesController

    public init(controller: BreathPacerPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Breath Pacer")
                .font(.headline)

            if let error = controller.error {
                BreathPacerPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Breath Pacer",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Breathing Pattern",
                selection: Binding(
                    get: { controller.snapshot.pattern },
                    set: { controller.setPattern($0) }
                )
            ) {
                ForEach(BreathPacerPattern.allCases) { pattern in
                    Text(pattern.displayName).tag(pattern)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.inhaleSeconds },
                    set: { controller.setInhaleSeconds($0) }
                ),
                in: BreathPacerBounds.minInhaleSeconds...BreathPacerBounds.maxInhaleSeconds
            ) {
                Text("Inhale: \(controller.snapshot.inhaleSeconds) s")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.holdSeconds },
                    set: { controller.setHoldSeconds($0) }
                ),
                in: BreathPacerBounds.minHoldSeconds...BreathPacerBounds.maxHoldSeconds
            ) {
                Text("Hold: \(controller.snapshot.holdSeconds) s")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.exhaleSeconds },
                    set: { controller.setExhaleSeconds($0) }
                ),
                in: BreathPacerBounds.minExhaleSeconds...BreathPacerBounds.maxExhaleSeconds
            ) {
                Text("Exhale: \(controller.snapshot.exhaleSeconds) s")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Show Guide Ring",
                isOn: Binding(
                    get: { controller.snapshot.showGuideRing },
                    set: { controller.setShowGuideRing($0) }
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
