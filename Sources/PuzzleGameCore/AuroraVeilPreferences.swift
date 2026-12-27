import Foundation

public enum AuroraVeilBounds {
    public static let minOpacityPercent: Int = 5
    public static let maxOpacityPercent: Int = 45
    public static let defaultOpacityPercent: Int = 20

    public static let minWavePeriodSeconds: Int = 8
    public static let maxWavePeriodSeconds: Int = 60
    public static let defaultWavePeriodSeconds: Int = 24

    public static func isValidOpacityPercent(_ value: Int) -> Bool {
        value >= minOpacityPercent && value <= maxOpacityPercent
    }

    public static func clampOpacityPercent(_ value: Int) -> Int {
        Swift.min(maxOpacityPercent, Swift.max(minOpacityPercent, value))
    }

    public static func isValidWavePeriodSeconds(_ value: Int) -> Bool {
        value >= minWavePeriodSeconds && value <= maxWavePeriodSeconds
    }

    public static func clampWavePeriodSeconds(_ value: Int) -> Int {
        Swift.min(maxWavePeriodSeconds, Swift.max(minWavePeriodSeconds, value))
    }
}

public enum AuroraVeilTheme: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case boreal
    case solstice
    case mist

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .boreal:
            return "Boreal Green"
        case .solstice:
            return "Solstice Indigo"
        case .mist:
            return "Silver Mist"
        }
    }
}

public struct AuroraVeilPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let theme: AuroraVeilTheme
    public let opacityPercent: Int
    public let wavePeriodSeconds: Int
    public let pauseWhenIdle: Bool

    public init(
        isEnabled: Bool = false,
        theme: AuroraVeilTheme = .boreal,
        opacityPercent: Int = AuroraVeilBounds.defaultOpacityPercent,
        wavePeriodSeconds: Int = AuroraVeilBounds.defaultWavePeriodSeconds,
        pauseWhenIdle: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.theme = theme
        self.opacityPercent = AuroraVeilBounds.clampOpacityPercent(opacityPercent)
        self.wavePeriodSeconds = AuroraVeilBounds.clampWavePeriodSeconds(wavePeriodSeconds)
        self.pauseWhenIdle = pauseWhenIdle
    }

    public static let `default` = AuroraVeilPreferencesSnapshot()

    public func layerOpacity(elapsedSeconds: Double, isIdle: Bool) -> Double {
        guard isEnabled, !(pauseWhenIdle && isIdle) else {
            return 0
        }
        guard elapsedSeconds.isFinite, elapsedSeconds >= 0 else {
            return 0
        }
        let period = Double(wavePeriodSeconds)
        guard period.isFinite, period > 0 else {
            return 0
        }
        let phase = (elapsedSeconds.truncatingRemainder(dividingBy: period)) / period
        guard phase.isFinite else {
            return 0
        }
        let wave = 0.5 + 0.5 * sin(phase * 2.0 * .pi)
        let base = Double(opacityPercent) / 100.0
        let value = wave * base
        guard value.isFinite else {
            return 0
        }
        return abs(value) < 1e-12 ? 0 : Swift.min(base, Swift.max(0, value))
    }

    public func validated() -> AuroraVeilPreferencesSnapshot {
        AuroraVeilPreferencesSnapshot(
            isEnabled: isEnabled,
            theme: theme,
            opacityPercent: opacityPercent,
            wavePeriodSeconds: wavePeriodSeconds,
            pauseWhenIdle: pauseWhenIdle
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case theme
        case opacityPercent
        case wavePeriodSeconds
        case pauseWhenIdle
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let theme = try container.decode(AuroraVeilTheme.self, forKey: .theme)
        let opacityPercent = try container.decode(Int.self, forKey: .opacityPercent)
        let wavePeriodSeconds = try container.decode(Int.self, forKey: .wavePeriodSeconds)
        let pauseWhenIdle = try container.decode(Bool.self, forKey: .pauseWhenIdle)

        guard AuroraVeilBounds.isValidOpacityPercent(opacityPercent) else {
            throw DecodingError.dataCorruptedError(forKey: .opacityPercent, in: container, debugDescription: "opacityPercent out of range")
        }
        guard AuroraVeilBounds.isValidWavePeriodSeconds(wavePeriodSeconds) else {
            throw DecodingError.dataCorruptedError(forKey: .wavePeriodSeconds, in: container, debugDescription: "wavePeriodSeconds out of range")
        }

        self.isEnabled = isEnabled
        self.theme = theme
        self.opacityPercent = opacityPercent
        self.wavePeriodSeconds = wavePeriodSeconds
        self.pauseWhenIdle = pauseWhenIdle
    }
}

public enum AuroraVeilPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved aurora veil preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save aurora veil preferences: \(reason)"
        }
    }
}

public protocol AuroraVeilPreferencesStore: AnyObject {
    func load() -> Result<AuroraVeilPreferencesSnapshot?, AuroraVeilPreferencesError>
    func save(_ snapshot: AuroraVeilPreferencesSnapshot) -> Result<Void, AuroraVeilPreferencesError>
    func clear() -> Result<Void, AuroraVeilPreferencesError>
}

public final class InMemoryAuroraVeilPreferencesStore: AuroraVeilPreferencesStore {
    private var stored: AuroraVeilPreferencesSnapshot?
    public var nextLoadError: AuroraVeilPreferencesError?
    public var nextSaveError: AuroraVeilPreferencesError?
    public var nextClearError: AuroraVeilPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: AuroraVeilPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<AuroraVeilPreferencesSnapshot?, AuroraVeilPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: AuroraVeilPreferencesSnapshot) -> Result<Void, AuroraVeilPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, AuroraVeilPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsAuroraVeilPreferencesStore: AuroraVeilPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.auroraVeilPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsAuroraVeilPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<AuroraVeilPreferencesSnapshot?, AuroraVeilPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(AuroraVeilPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: AuroraVeilPreferencesSnapshot) -> Result<Void, AuroraVeilPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, AuroraVeilPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class AuroraVeilPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: AuroraVeilPreferencesSnapshot
    @Published public private(set) var error: AuroraVeilPreferencesError?

    private let store: AuroraVeilPreferencesStore

    public init(store: AuroraVeilPreferencesStore = UserDefaultsAuroraVeilPreferencesStore()) {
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
        apply(AuroraVeilPreferencesSnapshot(
            isEnabled: value,
            theme: snapshot.theme,
            opacityPercent: snapshot.opacityPercent,
            wavePeriodSeconds: snapshot.wavePeriodSeconds,
            pauseWhenIdle: snapshot.pauseWhenIdle
        ))
    }

    @discardableResult
    public func setTheme(_ value: AuroraVeilTheme) -> Bool {
        apply(AuroraVeilPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            theme: value,
            opacityPercent: snapshot.opacityPercent,
            wavePeriodSeconds: snapshot.wavePeriodSeconds,
            pauseWhenIdle: snapshot.pauseWhenIdle
        ))
    }

    @discardableResult
    public func setOpacityPercent(_ value: Int) -> Bool {
        apply(AuroraVeilPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            theme: snapshot.theme,
            opacityPercent: value,
            wavePeriodSeconds: snapshot.wavePeriodSeconds,
            pauseWhenIdle: snapshot.pauseWhenIdle
        ))
    }

    @discardableResult
    public func setWavePeriodSeconds(_ value: Int) -> Bool {
        apply(AuroraVeilPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            theme: snapshot.theme,
            opacityPercent: snapshot.opacityPercent,
            wavePeriodSeconds: value,
            pauseWhenIdle: snapshot.pauseWhenIdle
        ))
    }

    @discardableResult
    public func setPauseWhenIdle(_ value: Bool) -> Bool {
        apply(AuroraVeilPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            theme: snapshot.theme,
            opacityPercent: snapshot.opacityPercent,
            wavePeriodSeconds: snapshot.wavePeriodSeconds,
            pauseWhenIdle: value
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

    private func apply(_ candidate: AuroraVeilPreferencesSnapshot) -> Bool {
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

public struct AuroraVeilPreferencesErrorBannerView: View {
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

public struct AuroraVeilPreferencesCardView: View {
    @ObservedObject private var controller: AuroraVeilPreferencesController

    public init(controller: AuroraVeilPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Aurora Veil")
                .font(.headline)

            if let error = controller.error {
                AuroraVeilPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Aurora Backdrop",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Color Theme",
                selection: Binding(
                    get: { controller.snapshot.theme },
                    set: { controller.setTheme($0) }
                )
            ) {
                ForEach(AuroraVeilTheme.allCases) { theme in
                    Text(theme.displayName).tag(theme)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.opacityPercent },
                    set: { controller.setOpacityPercent($0) }
                ),
                in: AuroraVeilBounds.minOpacityPercent...AuroraVeilBounds.maxOpacityPercent,
                step: 5
            ) {
                Text("Peak Opacity: \(controller.snapshot.opacityPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.wavePeriodSeconds },
                    set: { controller.setWavePeriodSeconds($0) }
                ),
                in: AuroraVeilBounds.minWavePeriodSeconds...AuroraVeilBounds.maxWavePeriodSeconds,
                step: 4
            ) {
                Text("Wave Period: \(controller.snapshot.wavePeriodSeconds) s")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Pause While Idle",
                isOn: Binding(
                    get: { controller.snapshot.pauseWhenIdle },
                    set: { controller.setPauseWhenIdle($0) }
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
