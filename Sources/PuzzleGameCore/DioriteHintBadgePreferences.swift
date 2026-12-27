import Foundation

public enum DioriteBadgePlacement: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case topTrailing
    case bottomTrailing
    case centered

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .topTrailing:
            return "Top Right"
        case .bottomTrailing:
            return "Bottom Right"
        case .centered:
            return "Centered"
        }
    }

    public var offsetRatio: Double {
        switch self {
        case .topTrailing:
            return 0.35
        case .bottomTrailing:
            return 0.30
        case .centered:
            return 0.0
        }
    }
}

public enum DioriteHintBadgeBounds {
    public static let minBadgeScale: Double = 0.6
    public static let maxBadgeScale: Double = 1.6
    public static let defaultBadgeScale: Double = 1.0

    public static let minPulseOpacity: Double = 0.0
    public static let maxPulseOpacity: Double = 1.0
    public static let defaultPulseOpacity: Double = 0.80

    public static let defaultBadgePlacement: DioriteBadgePlacement = .topTrailing
    public static let defaultShowCountEnabled: Bool = true

    public static let maxHintCount: Int = 99

    public static func isValidBadgeScale(_ value: Double) -> Bool {
        value.isFinite && value >= minBadgeScale && value <= maxBadgeScale
    }

    public static func clampBadgeScale(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBadgeScale }
        let clamped = min(max(value, minBadgeScale), maxBadgeScale)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidPulseOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minPulseOpacity && value <= maxPulseOpacity
    }

    public static func clampPulseOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultPulseOpacity }
        let clamped = min(max(value, minPulseOpacity), maxPulseOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct DioriteHintBadgePreferencesSnapshot: Codable, Equatable, Sendable {
    public var badgePlacement: DioriteBadgePlacement
    public var badgeScale: Double
    public var pulseOpacity: Double
    public var showCountEnabled: Bool

    public static let `default` = DioriteHintBadgePreferencesSnapshot(
        badgePlacement: DioriteHintBadgeBounds.defaultBadgePlacement,
        badgeScale: DioriteHintBadgeBounds.defaultBadgeScale,
        pulseOpacity: DioriteHintBadgeBounds.defaultPulseOpacity,
        showCountEnabled: DioriteHintBadgeBounds.defaultShowCountEnabled
    )

    public init(
        badgePlacement: DioriteBadgePlacement = DioriteHintBadgeBounds.defaultBadgePlacement,
        badgeScale: Double = DioriteHintBadgeBounds.defaultBadgeScale,
        pulseOpacity: Double = DioriteHintBadgeBounds.defaultPulseOpacity,
        showCountEnabled: Bool = DioriteHintBadgeBounds.defaultShowCountEnabled
    ) {
        self.badgePlacement = badgePlacement
        self.badgeScale = DioriteHintBadgeBounds.clampBadgeScale(badgeScale)
        self.pulseOpacity = DioriteHintBadgeBounds.clampPulseOpacity(pulseOpacity)
        self.showCountEnabled = showCountEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case badgePlacement
        case badgeScale
        case pulseOpacity
        case showCountEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedPlacement = try container.decode(DioriteBadgePlacement.self, forKey: .badgePlacement)
        let decodedScale = try container.decode(Double.self, forKey: .badgeScale)
        let decodedOpacity = try container.decode(Double.self, forKey: .pulseOpacity)
        let decodedShowCount = try container.decode(Bool.self, forKey: .showCountEnabled)

        guard DioriteHintBadgeBounds.isValidBadgeScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .badgeScale,
                in: container,
                debugDescription: "badgeScale must be finite and within [0.6, 1.6]."
            )
        }
        guard DioriteHintBadgeBounds.isValidPulseOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pulseOpacity,
                in: container,
                debugDescription: "pulseOpacity must be finite and within [0.0, 1.0]."
            )
        }

        self.badgePlacement = decodedPlacement
        self.badgeScale = decodedScale == 0.0 ? 0.0 : decodedScale
        self.pulseOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.showCountEnabled = decodedShowCount
    }

    public func validated() -> DioriteHintBadgePreferencesSnapshot {
        DioriteHintBadgePreferencesSnapshot(
            badgePlacement: badgePlacement,
            badgeScale: badgeScale,
            pulseOpacity: pulseOpacity,
            showCountEnabled: showCountEnabled
        )
    }

    public func effectiveDiameterPoints(baseDiameter: Double) -> Double {
        guard baseDiameter.isFinite, baseDiameter > 0.0 else { return 0.0 }
        let raw = baseDiameter * badgeScale
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        return raw == 0.0 ? 0.0 : raw
    }

    public func formattedBadgeText(remainingHints: Int) -> String? {
        guard remainingHints > 0 else { return nil }
        guard showCountEnabled else { return "" }
        let bounded = min(remainingHints, DioriteHintBadgeBounds.maxHintCount)
        return remainingHints > DioriteHintBadgeBounds.maxHintCount ? "\(bounded)+" : "\(bounded)"
    }
}

public enum DioriteHintBadgePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol DioriteHintBadgePreferencesStore: Sendable {
    func load() -> Result<DioriteHintBadgePreferencesSnapshot, DioriteHintBadgePreferencesError>
    func save(_ snapshot: DioriteHintBadgePreferencesSnapshot) -> Result<Void, DioriteHintBadgePreferencesError>
    func clear() -> Result<Void, DioriteHintBadgePreferencesError>
}

public final class InMemoryDioriteHintBadgePreferencesStore: DioriteHintBadgePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: DioriteHintBadgePreferencesSnapshot
    private var forcedSaveError: DioriteHintBadgePreferencesError?
    private var forcedLoadError: DioriteHintBadgePreferencesError?

    public init(initial: DioriteHintBadgePreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: DioriteHintBadgePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: DioriteHintBadgePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<DioriteHintBadgePreferencesSnapshot, DioriteHintBadgePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: DioriteHintBadgePreferencesSnapshot) -> Result<Void, DioriteHintBadgePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, DioriteHintBadgePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsDioriteHintBadgePreferencesStore: DioriteHintBadgePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.dioriteHintBadgePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsDioriteHintBadgePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<DioriteHintBadgePreferencesSnapshot, DioriteHintBadgePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(DioriteHintBadgePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: DioriteHintBadgePreferencesSnapshot) -> Result<Void, DioriteHintBadgePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, DioriteHintBadgePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class DioriteHintBadgePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: DioriteHintBadgePreferencesSnapshot
    @Published public private(set) var error: DioriteHintBadgePreferencesError?

    private let store: any DioriteHintBadgePreferencesStore

    public init(store: any DioriteHintBadgePreferencesStore = UserDefaultsDioriteHintBadgePreferencesStore()) {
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

    public func setBadgePlacement(_ placement: DioriteBadgePlacement) {
        var next = snapshot
        next.badgePlacement = placement
        apply(next)
    }

    public func setBadgeScale(_ scale: Double) {
        var next = snapshot
        next.badgeScale = DioriteHintBadgeBounds.clampBadgeScale(scale)
        apply(next)
    }

    public func setPulseOpacity(_ opacity: Double) {
        var next = snapshot
        next.pulseOpacity = DioriteHintBadgeBounds.clampPulseOpacity(opacity)
        apply(next)
    }

    public func setShowCountEnabled(_ enabled: Bool) {
        var next = snapshot
        next.showCountEnabled = enabled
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

    private func apply(_ candidate: DioriteHintBadgePreferencesSnapshot) {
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

public struct DioriteHintBadgeErrorBannerView: View {
    public let error: DioriteHintBadgePreferencesError
    public let onDismiss: () -> Void

    public init(error: DioriteHintBadgePreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved diorite hint badge settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save diorite hint badge settings: \(reason)"
        }
    }
}

public struct DioriteHintBadgeCardView: View {
    @ObservedObject public var controller: DioriteHintBadgePreferencesController

    public init(controller: DioriteHintBadgePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Diorite Hint Badge")
                .font(.headline)

            if let error = controller.error {
                DioriteHintBadgeErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Badge Placement",
                selection: Binding(
                    get: { controller.snapshot.badgePlacement },
                    set: { controller.setBadgePlacement($0) }
                )
            ) {
                ForEach(DioriteBadgePlacement.allCases) { placement in
                    Text(placement.displayName).tag(placement)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Scale: \(String(format: "%.2fx", controller.snapshot.badgeScale))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.badgeScale },
                        set: { controller.setBadgeScale($0) }
                    ),
                    in: DioriteHintBadgeBounds.minBadgeScale...DioriteHintBadgeBounds.maxBadgeScale
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Pulse Opacity: \(Int((controller.snapshot.pulseOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.pulseOpacity },
                        set: { controller.setPulseOpacity($0) }
                    ),
                    in: DioriteHintBadgeBounds.minPulseOpacity...DioriteHintBadgeBounds.maxPulseOpacity
                )
            }

            Toggle(
                "Show Hint Count",
                isOn: Binding(
                    get: { controller.snapshot.showCountEnabled },
                    set: { controller.setShowCountEnabled($0) }
                )
            )

            Button("Reset Badge Defaults") {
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
