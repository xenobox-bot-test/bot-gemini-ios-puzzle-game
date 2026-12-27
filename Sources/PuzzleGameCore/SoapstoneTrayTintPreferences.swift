import Foundation

public enum SoapstoneTintTone: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case sage
    case slate
    case sand

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .sage:
            return "Sage"
        case .slate:
            return "Slate"
        case .sand:
            return "Sand"
        }
    }

    public var saturationMultiplier: Double {
        switch self {
        case .sage:
            return 0.90
        case .slate:
            return 0.75
        case .sand:
            return 1.05
        }
    }
}

public enum SoapstoneTrayTintBounds {
    public static let minTintOpacity: Double = 0.0
    public static let maxTintOpacity: Double = 1.0
    public static let defaultTintOpacity: Double = 0.45

    public static let minMatteGrainLevel: Double = 0.0
    public static let maxMatteGrainLevel: Double = 1.0
    public static let defaultMatteGrainLevel: Double = 0.35

    public static let defaultTintTone: SoapstoneTintTone = .sage
    public static let defaultMatchSystemAppearanceEnabled: Bool = true

    public static let minZoomScale: Double = 0.5
    public static let maxZoomScale: Double = 2.5

    public static func isValidTintOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minTintOpacity && value <= maxTintOpacity
    }

    public static func clampTintOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultTintOpacity }
        let clamped = min(max(value, minTintOpacity), maxTintOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidMatteGrainLevel(_ value: Double) -> Bool {
        value.isFinite && value >= minMatteGrainLevel && value <= maxMatteGrainLevel
    }

    public static func clampMatteGrainLevel(_ value: Double) -> Double {
        guard value.isFinite else { return defaultMatteGrainLevel }
        let clamped = min(max(value, minMatteGrainLevel), maxMatteGrainLevel)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct SoapstoneTrayTintPreferencesSnapshot: Codable, Equatable, Sendable {
    public var tintTone: SoapstoneTintTone
    public var tintOpacity: Double
    public var matteGrainLevel: Double
    public var matchSystemAppearanceEnabled: Bool

    public static let `default` = SoapstoneTrayTintPreferencesSnapshot(
        tintTone: SoapstoneTrayTintBounds.defaultTintTone,
        tintOpacity: SoapstoneTrayTintBounds.defaultTintOpacity,
        matteGrainLevel: SoapstoneTrayTintBounds.defaultMatteGrainLevel,
        matchSystemAppearanceEnabled: SoapstoneTrayTintBounds.defaultMatchSystemAppearanceEnabled
    )

    public init(
        tintTone: SoapstoneTintTone = SoapstoneTrayTintBounds.defaultTintTone,
        tintOpacity: Double = SoapstoneTrayTintBounds.defaultTintOpacity,
        matteGrainLevel: Double = SoapstoneTrayTintBounds.defaultMatteGrainLevel,
        matchSystemAppearanceEnabled: Bool = SoapstoneTrayTintBounds.defaultMatchSystemAppearanceEnabled
    ) {
        self.tintTone = tintTone
        self.tintOpacity = SoapstoneTrayTintBounds.clampTintOpacity(tintOpacity)
        self.matteGrainLevel = SoapstoneTrayTintBounds.clampMatteGrainLevel(matteGrainLevel)
        self.matchSystemAppearanceEnabled = matchSystemAppearanceEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case tintTone
        case tintOpacity
        case matteGrainLevel
        case matchSystemAppearanceEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedTone = try container.decode(SoapstoneTintTone.self, forKey: .tintTone)
        let decodedOpacity = try container.decode(Double.self, forKey: .tintOpacity)
        let decodedGrain = try container.decode(Double.self, forKey: .matteGrainLevel)
        let decodedMatch = try container.decode(Bool.self, forKey: .matchSystemAppearanceEnabled)

        guard SoapstoneTrayTintBounds.isValidTintOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .tintOpacity,
                in: container,
                debugDescription: "tintOpacity must be finite and within [0.0, 1.0]."
            )
        }
        guard SoapstoneTrayTintBounds.isValidMatteGrainLevel(decodedGrain) else {
            throw DecodingError.dataCorruptedError(
                forKey: .matteGrainLevel,
                in: container,
                debugDescription: "matteGrainLevel must be finite and within [0.0, 1.0]."
            )
        }

        self.tintTone = decodedTone
        self.tintOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.matteGrainLevel = decodedGrain == 0.0 ? 0.0 : decodedGrain
        self.matchSystemAppearanceEnabled = decodedMatch
    }

    public func validated() -> SoapstoneTrayTintPreferencesSnapshot {
        SoapstoneTrayTintPreferencesSnapshot(
            tintTone: tintTone,
            tintOpacity: tintOpacity,
            matteGrainLevel: matteGrainLevel,
            matchSystemAppearanceEnabled: matchSystemAppearanceEnabled
        )
    }

    public func effectiveTintOpacity(isDarkMode: Bool) -> Double {
        guard tintOpacity.isFinite, tintOpacity > 0.0 else { return 0.0 }
        let modeFactor = (matchSystemAppearanceEnabled && isDarkMode) ? 0.85 : 1.0
        let raw = tintOpacity * modeFactor * tintTone.saturationMultiplier
        guard raw.isFinite else { return 0.0 }
        let clamped = min(max(raw, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveGrainLevel(zoomScale: Double) -> Double {
        guard matteGrainLevel.isFinite, matteGrainLevel > 0.0 else { return 0.0 }
        let safeZoom: Double
        if zoomScale == .infinity {
            safeZoom = SoapstoneTrayTintBounds.maxZoomScale
        } else if zoomScale == -.infinity {
            safeZoom = SoapstoneTrayTintBounds.minZoomScale
        } else if zoomScale.isFinite {
            safeZoom = min(max(zoomScale, SoapstoneTrayTintBounds.minZoomScale), SoapstoneTrayTintBounds.maxZoomScale)
        } else {
            safeZoom = 1.0
        }
        let raw = matteGrainLevel * (0.7 + safeZoom * 0.2)
        guard raw.isFinite else { return 0.0 }
        let clamped = min(max(raw, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum SoapstoneTrayTintPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol SoapstoneTrayTintPreferencesStore: Sendable {
    func load() -> Result<SoapstoneTrayTintPreferencesSnapshot, SoapstoneTrayTintPreferencesError>
    func save(_ snapshot: SoapstoneTrayTintPreferencesSnapshot) -> Result<Void, SoapstoneTrayTintPreferencesError>
    func clear() -> Result<Void, SoapstoneTrayTintPreferencesError>
}

public final class InMemorySoapstoneTrayTintPreferencesStore: SoapstoneTrayTintPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: SoapstoneTrayTintPreferencesSnapshot
    private var forcedSaveError: SoapstoneTrayTintPreferencesError?
    private var forcedLoadError: SoapstoneTrayTintPreferencesError?

    public init(initial: SoapstoneTrayTintPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: SoapstoneTrayTintPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: SoapstoneTrayTintPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<SoapstoneTrayTintPreferencesSnapshot, SoapstoneTrayTintPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: SoapstoneTrayTintPreferencesSnapshot) -> Result<Void, SoapstoneTrayTintPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, SoapstoneTrayTintPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsSoapstoneTrayTintPreferencesStore: SoapstoneTrayTintPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.soapstoneTrayTintPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSoapstoneTrayTintPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SoapstoneTrayTintPreferencesSnapshot, SoapstoneTrayTintPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(SoapstoneTrayTintPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SoapstoneTrayTintPreferencesSnapshot) -> Result<Void, SoapstoneTrayTintPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SoapstoneTrayTintPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class SoapstoneTrayTintPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SoapstoneTrayTintPreferencesSnapshot
    @Published public private(set) var error: SoapstoneTrayTintPreferencesError?

    private let store: any SoapstoneTrayTintPreferencesStore

    public init(store: any SoapstoneTrayTintPreferencesStore = UserDefaultsSoapstoneTrayTintPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded.validated()
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setTintTone(_ tone: SoapstoneTintTone) {
        var next = snapshot
        next.tintTone = tone
        apply(next)
    }

    public func setTintOpacity(_ opacity: Double) {
        var next = snapshot
        next.tintOpacity = SoapstoneTrayTintBounds.clampTintOpacity(opacity)
        apply(next)
    }

    public func setMatteGrainLevel(_ level: Double) {
        var next = snapshot
        next.matteGrainLevel = SoapstoneTrayTintBounds.clampMatteGrainLevel(level)
        apply(next)
    }

    public func setMatchSystemAppearanceEnabled(_ enabled: Bool) {
        var next = snapshot
        next.matchSystemAppearanceEnabled = enabled
        apply(next)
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

    private func apply(_ candidate: SoapstoneTrayTintPreferencesSnapshot) {
        let validated = candidate.validated()
        guard validated != snapshot else {
            return
        }
        switch store.save(validated) {
        case .success:
            snapshot = validated
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct SoapstoneTrayTintErrorBannerView: View {
    public let error: SoapstoneTrayTintPreferencesError
    public let onDismiss: () -> Void

    public init(error: SoapstoneTrayTintPreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(message)
                .font(.footnote)
                .foregroundStyle(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var message: String {
        switch error {
        case .corruptedData:
            return "Saved soapstone tray tint settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save soapstone tray tint settings: \(reason)"
        }
    }
}

public struct SoapstoneTrayTintCardView: View {
    @ObservedObject public var controller: SoapstoneTrayTintPreferencesController

    public init(controller: SoapstoneTrayTintPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Soapstone Tray Tint")
                .font(.headline)

            if let error = controller.error {
                SoapstoneTrayTintErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Tint Tone",
                selection: Binding(
                    get: { controller.snapshot.tintTone },
                    set: { controller.setTintTone($0) }
                )
            ) {
                ForEach(SoapstoneTintTone.allCases) { tone in
                    Text(tone.displayName).tag(tone)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Tint Opacity: \(Int((controller.snapshot.tintOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.tintOpacity },
                        set: { controller.setTintOpacity($0) }
                    ),
                    in: SoapstoneTrayTintBounds.minTintOpacity...SoapstoneTrayTintBounds.maxTintOpacity
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Matte Grain: \(Int((controller.snapshot.matteGrainLevel * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.matteGrainLevel },
                        set: { controller.setMatteGrainLevel($0) }
                    ),
                    in: SoapstoneTrayTintBounds.minMatteGrainLevel...SoapstoneTrayTintBounds.maxMatteGrainLevel
                )
            }

            Toggle(
                "Match System Appearance",
                isOn: Binding(
                    get: { controller.snapshot.matchSystemAppearanceEnabled },
                    set: { controller.setMatchSystemAppearanceEnabled($0) }
                )
            )

            Button("Reset Tray Tint Defaults") {
                controller.reset()
            }
            .buttonStyle(.borderless)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
#endif
