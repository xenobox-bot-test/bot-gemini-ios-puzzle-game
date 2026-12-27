import Foundation

public enum SiltstoneBarPlacement: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case bottom
    case top
    case floating

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .bottom:
            return "Bottom"
        case .top:
            return "Top"
        case .floating:
            return "Floating"
        }
    }

    public var verticalAnchorFraction: Double {
        switch self {
        case .bottom:
            return 0.92
        case .top:
            return 0.08
        case .floating:
            return 0.78
        }
    }
}

public enum SiltstoneUndoBarBounds {
    public static let minFadeDelaySeconds: Double = 1.0
    public static let maxFadeDelaySeconds: Double = 6.0
    public static let defaultFadeDelaySeconds: Double = 3.0
    public static let maxEffectiveFadeDelaySeconds: Double = 6.5

    public static let minButtonOpacity: Double = 0.3
    public static let maxButtonOpacity: Double = 1.0
    public static let defaultButtonOpacity: Double = 0.9

    public static let defaultBarPlacement: SiltstoneBarPlacement = .bottom
    public static let defaultConfirmBulkUndoEnabled: Bool = true

    public static let maxHistoryDepth: Double = 25.0

    public static func isValidFadeDelaySeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minFadeDelaySeconds && value <= maxFadeDelaySeconds
    }

    public static func clampFadeDelaySeconds(_ value: Double) -> Double {
        guard value.isFinite else { return defaultFadeDelaySeconds }
        let clamped = min(max(value, minFadeDelaySeconds), maxFadeDelaySeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidButtonOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minButtonOpacity && value <= maxButtonOpacity
    }

    public static func clampButtonOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultButtonOpacity }
        let clamped = min(max(value, minButtonOpacity), maxButtonOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct SiltstoneUndoBarPreferencesSnapshot: Codable, Equatable, Sendable {
    public var barPlacement: SiltstoneBarPlacement
    public var fadeDelaySeconds: Double
    public var buttonOpacity: Double
    public var confirmBulkUndoEnabled: Bool

    public static let `default` = SiltstoneUndoBarPreferencesSnapshot(
        barPlacement: SiltstoneUndoBarBounds.defaultBarPlacement,
        fadeDelaySeconds: SiltstoneUndoBarBounds.defaultFadeDelaySeconds,
        buttonOpacity: SiltstoneUndoBarBounds.defaultButtonOpacity,
        confirmBulkUndoEnabled: SiltstoneUndoBarBounds.defaultConfirmBulkUndoEnabled
    )

    public init(
        barPlacement: SiltstoneBarPlacement = SiltstoneUndoBarBounds.defaultBarPlacement,
        fadeDelaySeconds: Double = SiltstoneUndoBarBounds.defaultFadeDelaySeconds,
        buttonOpacity: Double = SiltstoneUndoBarBounds.defaultButtonOpacity,
        confirmBulkUndoEnabled: Bool = SiltstoneUndoBarBounds.defaultConfirmBulkUndoEnabled
    ) {
        self.barPlacement = barPlacement
        self.fadeDelaySeconds = SiltstoneUndoBarBounds.clampFadeDelaySeconds(fadeDelaySeconds)
        self.buttonOpacity = SiltstoneUndoBarBounds.clampButtonOpacity(buttonOpacity)
        self.confirmBulkUndoEnabled = confirmBulkUndoEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case barPlacement
        case fadeDelaySeconds
        case buttonOpacity
        case confirmBulkUndoEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedPlacement = try container.decode(SiltstoneBarPlacement.self, forKey: .barPlacement)
        let decodedDelay = try container.decode(Double.self, forKey: .fadeDelaySeconds)
        let decodedOpacity = try container.decode(Double.self, forKey: .buttonOpacity)
        let decodedConfirm = try container.decode(Bool.self, forKey: .confirmBulkUndoEnabled)

        guard SiltstoneUndoBarBounds.isValidFadeDelaySeconds(decodedDelay) else {
            throw DecodingError.dataCorruptedError(
                forKey: .fadeDelaySeconds,
                in: container,
                debugDescription: "fadeDelaySeconds must be finite and within [1.0, 6.0]."
            )
        }
        guard SiltstoneUndoBarBounds.isValidButtonOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .buttonOpacity,
                in: container,
                debugDescription: "buttonOpacity must be finite and within [0.3, 1.0]."
            )
        }

        self.barPlacement = decodedPlacement
        self.fadeDelaySeconds = decodedDelay == 0.0 ? 0.0 : decodedDelay
        self.buttonOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.confirmBulkUndoEnabled = decodedConfirm
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(barPlacement, forKey: .barPlacement)
        try container.encode(fadeDelaySeconds == 0.0 ? 0.0 : fadeDelaySeconds, forKey: .fadeDelaySeconds)
        try container.encode(buttonOpacity == 0.0 ? 0.0 : buttonOpacity, forKey: .buttonOpacity)
        try container.encode(confirmBulkUndoEnabled, forKey: .confirmBulkUndoEnabled)
    }

    public func effectiveFadeDelaySeconds(historyDepth: Double) -> Double {
        let baseDelay = SiltstoneUndoBarBounds.clampFadeDelaySeconds(fadeDelaySeconds)
        let safeDepth: Double
        if historyDepth == .infinity {
            safeDepth = SiltstoneUndoBarBounds.maxHistoryDepth
        } else if historyDepth == -.infinity {
            safeDepth = 0.0
        } else if historyDepth.isFinite {
            safeDepth = min(max(historyDepth, 0.0), SiltstoneUndoBarBounds.maxHistoryDepth)
        } else {
            return baseDelay
        }
        let extensionSeconds = (safeDepth / SiltstoneUndoBarBounds.maxHistoryDepth) * 0.5
        let total = min(max(baseDelay + extensionSeconds, SiltstoneUndoBarBounds.minFadeDelaySeconds), SiltstoneUndoBarBounds.maxEffectiveFadeDelaySeconds)
        return total == 0.0 ? 0.0 : total
    }

    public func effectiveButtonOpacity(isUndoAvailable: Bool) -> Double {
        let safeOpacity = SiltstoneUndoBarBounds.clampButtonOpacity(buttonOpacity)
        let result = isUndoAvailable ? safeOpacity : safeOpacity * 0.35
        guard result.isFinite else { return SiltstoneUndoBarBounds.defaultButtonOpacity }
        return result == 0.0 ? 0.0 : result
    }
}

public enum SiltstoneUndoBarPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved undo bar preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save undo bar preferences: \(reason)"
        }
    }
}

public protocol SiltstoneUndoBarPreferencesStore: Sendable {
    func load() -> Result<SiltstoneUndoBarPreferencesSnapshot, SiltstoneUndoBarPreferencesError>
    func save(_ snapshot: SiltstoneUndoBarPreferencesSnapshot) -> Result<Void, SiltstoneUndoBarPreferencesError>
    func clear() -> Result<Void, SiltstoneUndoBarPreferencesError>
}

public final class UserDefaultsSiltstoneUndoBarPreferencesStore: SiltstoneUndoBarPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.siltstoneUndoBarPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSiltstoneUndoBarPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SiltstoneUndoBarPreferencesSnapshot, SiltstoneUndoBarPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(SiltstoneUndoBarPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SiltstoneUndoBarPreferencesSnapshot) -> Result<Void, SiltstoneUndoBarPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SiltstoneUndoBarPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemorySiltstoneUndoBarPreferencesStore: SiltstoneUndoBarPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: SiltstoneUndoBarPreferencesSnapshot?
    private var forcedLoadError: SiltstoneUndoBarPreferencesError?
    private var forcedSaveError: SiltstoneUndoBarPreferencesError?

    public init(initialSnapshot: SiltstoneUndoBarPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: SiltstoneUndoBarPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: SiltstoneUndoBarPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<SiltstoneUndoBarPreferencesSnapshot, SiltstoneUndoBarPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: SiltstoneUndoBarPreferencesSnapshot) -> Result<Void, SiltstoneUndoBarPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, SiltstoneUndoBarPreferencesError> {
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
public final class SiltstoneUndoBarPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SiltstoneUndoBarPreferencesSnapshot
    @Published public private(set) var error: SiltstoneUndoBarPreferencesError?

    private let store: SiltstoneUndoBarPreferencesStore

    public init(store: SiltstoneUndoBarPreferencesStore = UserDefaultsSiltstoneUndoBarPreferencesStore()) {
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

    public func setBarPlacement(_ placement: SiltstoneBarPlacement) {
        var next = snapshot
        next.barPlacement = placement
        persist(next)
    }

    public func setFadeDelaySeconds(_ seconds: Double) {
        var next = snapshot
        next.fadeDelaySeconds = SiltstoneUndoBarBounds.clampFadeDelaySeconds(seconds)
        persist(next)
    }

    public func setButtonOpacity(_ opacity: Double) {
        var next = snapshot
        next.buttonOpacity = SiltstoneUndoBarBounds.clampButtonOpacity(opacity)
        persist(next)
    }

    public func setConfirmBulkUndoEnabled(_ enabled: Bool) {
        var next = snapshot
        next.confirmBulkUndoEnabled = enabled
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

    private func persist(_ next: SiltstoneUndoBarPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct SiltstoneUndoBarErrorBannerView: View {
    public let error: SiltstoneUndoBarPreferencesError
    public let onDismiss: () -> Void

    public init(error: SiltstoneUndoBarPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct SiltstoneUndoBarPreferencesCardView: View {
    @ObservedObject public var controller: SiltstoneUndoBarPreferencesController

    public init(controller: SiltstoneUndoBarPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Undo Bar")
                .font(.headline)

            if let error = controller.error {
                SiltstoneUndoBarErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Placement",
                selection: Binding(
                    get: { controller.snapshot.barPlacement },
                    set: { controller.setBarPlacement($0) }
                )
            ) {
                ForEach(SiltstoneBarPlacement.allCases) { placement in
                    Text(placement.displayName).tag(placement)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Fade delay: %.1fs", controller.snapshot.fadeDelaySeconds))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.fadeDelaySeconds },
                        set: { controller.setFadeDelaySeconds($0) }
                    ),
                    in: SiltstoneUndoBarBounds.minFadeDelaySeconds...SiltstoneUndoBarBounds.maxFadeDelaySeconds
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Button opacity: \(Int((controller.snapshot.buttonOpacity * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.buttonOpacity },
                        set: { controller.setButtonOpacity($0) }
                    ),
                    in: SiltstoneUndoBarBounds.minButtonOpacity...SiltstoneUndoBarBounds.maxButtonOpacity
                )
            }

            Toggle(
                "Confirm bulk undo",
                isOn: Binding(
                    get: { controller.snapshot.confirmBulkUndoEnabled },
                    set: { controller.setConfirmBulkUndoEnabled($0) }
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
