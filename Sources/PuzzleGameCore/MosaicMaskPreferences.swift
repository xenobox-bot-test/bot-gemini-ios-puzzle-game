import Foundation

public enum MosaicMaskBounds {
    public static let minRevealRadiusPoints: Int = 24
    public static let maxRevealRadiusPoints: Int = 180
    public static let defaultRevealRadiusPoints: Int = 88

    public static let minBlurStrengthPercent: Int = 10
    public static let maxBlurStrengthPercent: Int = 90
    public static let defaultBlurStrengthPercent: Int = 45

    public static func isValidRevealRadiusPoints(_ value: Int) -> Bool {
        value >= minRevealRadiusPoints && value <= maxRevealRadiusPoints
    }

    public static func clampRevealRadiusPoints(_ value: Int) -> Int {
        Swift.min(maxRevealRadiusPoints, Swift.max(minRevealRadiusPoints, value))
    }

    public static func isValidBlurStrengthPercent(_ value: Int) -> Bool {
        value >= minBlurStrengthPercent && value <= maxBlurStrengthPercent
    }

    public static func clampBlurStrengthPercent(_ value: Int) -> Int {
        Swift.min(maxBlurStrengthPercent, Swift.max(minBlurStrengthPercent, value))
    }
}

public enum MosaicMaskPattern: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case radialFade
    case softGrid
    case spotlight

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .radialFade:
            return "Radial Fade"
        case .softGrid:
            return "Soft Grid"
        case .spotlight:
            return "Spotlight"
        }
    }
}

public struct MosaicMaskPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let pattern: MosaicMaskPattern
    public let revealRadiusPoints: Int
    public let blurStrengthPercent: Int
    public let pauseWhenPaused: Bool

    public init(
        isEnabled: Bool = false,
        pattern: MosaicMaskPattern = .radialFade,
        revealRadiusPoints: Int = MosaicMaskBounds.defaultRevealRadiusPoints,
        blurStrengthPercent: Int = MosaicMaskBounds.defaultBlurStrengthPercent,
        pauseWhenPaused: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.pattern = pattern
        self.revealRadiusPoints = MosaicMaskBounds.clampRevealRadiusPoints(revealRadiusPoints)
        self.blurStrengthPercent = MosaicMaskBounds.clampBlurStrengthPercent(blurStrengthPercent)
        self.pauseWhenPaused = pauseWhenPaused
    }

    public static let `default` = MosaicMaskPreferencesSnapshot()

    public func blurFactor(distancePoints: Double, isGamePaused: Bool) -> Double {
        guard isEnabled, !(pauseWhenPaused && isGamePaused) else {
            return 0
        }
        guard distancePoints.isFinite, distancePoints >= 0 else {
            return 0
        }
        let radius = Double(revealRadiusPoints)
        guard radius.isFinite, radius > 0 else {
            return 0
        }
        if distancePoints <= radius {
            return 0
        }
        let transition = 40.0
        let blend = Swift.min(1.0, Swift.max(0.0, (distancePoints - radius) / transition))
        let strength = Double(blurStrengthPercent) / 100.0
        let value = blend * strength
        guard value.isFinite else {
            return 0
        }
        return abs(value) < 1e-12 ? 0 : Swift.min(strength, Swift.max(0, value))
    }

    public func validated() -> MosaicMaskPreferencesSnapshot {
        MosaicMaskPreferencesSnapshot(
            isEnabled: isEnabled,
            pattern: pattern,
            revealRadiusPoints: revealRadiusPoints,
            blurStrengthPercent: blurStrengthPercent,
            pauseWhenPaused: pauseWhenPaused
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case pattern
        case revealRadiusPoints
        case blurStrengthPercent
        case pauseWhenPaused
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let pattern = try container.decode(MosaicMaskPattern.self, forKey: .pattern)
        let revealRadiusPoints = try container.decode(Int.self, forKey: .revealRadiusPoints)
        let blurStrengthPercent = try container.decode(Int.self, forKey: .blurStrengthPercent)
        let pauseWhenPaused = try container.decode(Bool.self, forKey: .pauseWhenPaused)

        guard MosaicMaskBounds.isValidRevealRadiusPoints(revealRadiusPoints) else {
            throw DecodingError.dataCorruptedError(forKey: .revealRadiusPoints, in: container, debugDescription: "revealRadiusPoints out of range")
        }
        guard MosaicMaskBounds.isValidBlurStrengthPercent(blurStrengthPercent) else {
            throw DecodingError.dataCorruptedError(forKey: .blurStrengthPercent, in: container, debugDescription: "blurStrengthPercent out of range")
        }

        self.isEnabled = isEnabled
        self.pattern = pattern
        self.revealRadiusPoints = revealRadiusPoints
        self.blurStrengthPercent = blurStrengthPercent
        self.pauseWhenPaused = pauseWhenPaused
    }
}

public enum MosaicMaskPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved mosaic mask preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save mosaic mask preferences: \(reason)"
        }
    }
}

public protocol MosaicMaskPreferencesStore: AnyObject {
    func load() -> Result<MosaicMaskPreferencesSnapshot?, MosaicMaskPreferencesError>
    func save(_ snapshot: MosaicMaskPreferencesSnapshot) -> Result<Void, MosaicMaskPreferencesError>
    func clear() -> Result<Void, MosaicMaskPreferencesError>
}

public final class InMemoryMosaicMaskPreferencesStore: MosaicMaskPreferencesStore {
    private var stored: MosaicMaskPreferencesSnapshot?
    public var nextLoadError: MosaicMaskPreferencesError?
    public var nextSaveError: MosaicMaskPreferencesError?
    public var nextClearError: MosaicMaskPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: MosaicMaskPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<MosaicMaskPreferencesSnapshot?, MosaicMaskPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: MosaicMaskPreferencesSnapshot) -> Result<Void, MosaicMaskPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, MosaicMaskPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsMosaicMaskPreferencesStore: MosaicMaskPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.mosaicMaskPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsMosaicMaskPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<MosaicMaskPreferencesSnapshot?, MosaicMaskPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(MosaicMaskPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: MosaicMaskPreferencesSnapshot) -> Result<Void, MosaicMaskPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, MosaicMaskPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class MosaicMaskPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: MosaicMaskPreferencesSnapshot
    @Published public private(set) var error: MosaicMaskPreferencesError?

    private let store: MosaicMaskPreferencesStore

    public init(store: MosaicMaskPreferencesStore = UserDefaultsMosaicMaskPreferencesStore()) {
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
        apply(MosaicMaskPreferencesSnapshot(
            isEnabled: value,
            pattern: snapshot.pattern,
            revealRadiusPoints: snapshot.revealRadiusPoints,
            blurStrengthPercent: snapshot.blurStrengthPercent,
            pauseWhenPaused: snapshot.pauseWhenPaused
        ))
    }

    @discardableResult
    public func setPattern(_ value: MosaicMaskPattern) -> Bool {
        apply(MosaicMaskPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            pattern: value,
            revealRadiusPoints: snapshot.revealRadiusPoints,
            blurStrengthPercent: snapshot.blurStrengthPercent,
            pauseWhenPaused: snapshot.pauseWhenPaused
        ))
    }

    @discardableResult
    public func setRevealRadiusPoints(_ value: Int) -> Bool {
        apply(MosaicMaskPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            pattern: snapshot.pattern,
            revealRadiusPoints: value,
            blurStrengthPercent: snapshot.blurStrengthPercent,
            pauseWhenPaused: snapshot.pauseWhenPaused
        ))
    }

    @discardableResult
    public func setBlurStrengthPercent(_ value: Int) -> Bool {
        apply(MosaicMaskPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            pattern: snapshot.pattern,
            revealRadiusPoints: snapshot.revealRadiusPoints,
            blurStrengthPercent: value,
            pauseWhenPaused: snapshot.pauseWhenPaused
        ))
    }

    @discardableResult
    public func setPauseWhenPaused(_ value: Bool) -> Bool {
        apply(MosaicMaskPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            pattern: snapshot.pattern,
            revealRadiusPoints: snapshot.revealRadiusPoints,
            blurStrengthPercent: snapshot.blurStrengthPercent,
            pauseWhenPaused: value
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

    private func apply(_ candidate: MosaicMaskPreferencesSnapshot) -> Bool {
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

public struct MosaicMaskPreferencesErrorBannerView: View {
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

public struct MosaicMaskPreferencesCardView: View {
    @ObservedObject private var controller: MosaicMaskPreferencesController

    public init(controller: MosaicMaskPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Mosaic Focus Mask")
                .font(.headline)

            if let error = controller.error {
                MosaicMaskPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Focus Mask",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Mask Pattern",
                selection: Binding(
                    get: { controller.snapshot.pattern },
                    set: { controller.setPattern($0) }
                )
            ) {
                ForEach(MosaicMaskPattern.allCases) { pattern in
                    Text(pattern.displayName).tag(pattern)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.revealRadiusPoints },
                    set: { controller.setRevealRadiusPoints($0) }
                ),
                in: MosaicMaskBounds.minRevealRadiusPoints...MosaicMaskBounds.maxRevealRadiusPoints,
                step: 8
            ) {
                Text("Clear Radius: \(controller.snapshot.revealRadiusPoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.blurStrengthPercent },
                    set: { controller.setBlurStrengthPercent($0) }
                ),
                in: MosaicMaskBounds.minBlurStrengthPercent...MosaicMaskBounds.maxBlurStrengthPercent,
                step: 5
            ) {
                Text("Blur Strength: \(controller.snapshot.blurStrengthPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Clear Mask While Paused",
                isOn: Binding(
                    get: { controller.snapshot.pauseWhenPaused },
                    set: { controller.setPauseWhenPaused($0) }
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
