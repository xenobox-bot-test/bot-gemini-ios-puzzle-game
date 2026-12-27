import Foundation

public enum CompassGuideBounds {
    public static let minMarkerSizePoints: Int = 8
    public static let maxMarkerSizePoints: Int = 28
    public static let defaultMarkerSizePoints: Int = 14

    public static let minFadeDelayMs: Int = 200
    public static let maxFadeDelayMs: Int = 3000
    public static let defaultFadeDelayMs: Int = 900

    public static func isValidMarkerSizePoints(_ value: Int) -> Bool {
        value >= minMarkerSizePoints && value <= maxMarkerSizePoints
    }

    public static func clampMarkerSizePoints(_ value: Int) -> Int {
        Swift.min(maxMarkerSizePoints, Swift.max(minMarkerSizePoints, value))
    }

    public static func isValidFadeDelayMs(_ value: Int) -> Bool {
        value >= minFadeDelayMs && value <= maxFadeDelayMs
    }

    public static func clampFadeDelayMs(_ value: Int) -> Int {
        Swift.min(maxFadeDelayMs, Swift.max(minFadeDelayMs, value))
    }
}

public enum CompassGuideStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case cardinalDots
    case edgeTicks
    case minimalArcs

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cardinalDots:
            return "Cardinal Dots"
        case .edgeTicks:
            return "Edge Ticks"
        case .minimalArcs:
            return "Minimal Arcs"
        }
    }
}

public struct CompassGuidePreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let style: CompassGuideStyle
    public let markerSizePoints: Int
    public let fadeDelayMs: Int
    public let highlightAvailableOnly: Bool

    public init(
        isEnabled: Bool = true,
        style: CompassGuideStyle = .edgeTicks,
        markerSizePoints: Int = CompassGuideBounds.defaultMarkerSizePoints,
        fadeDelayMs: Int = CompassGuideBounds.defaultFadeDelayMs,
        highlightAvailableOnly: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.markerSizePoints = CompassGuideBounds.clampMarkerSizePoints(markerSizePoints)
        self.fadeDelayMs = CompassGuideBounds.clampFadeDelayMs(fadeDelayMs)
        self.highlightAvailableOnly = highlightAvailableOnly
    }

    public static let `default` = CompassGuidePreferencesSnapshot()

    public func markerOpacity(idleMs: Double, directionAvailable: Bool) -> Double {
        guard isEnabled, idleMs.isFinite, idleMs >= 0 else {
            return 0
        }
        if highlightAvailableOnly && !directionAvailable {
            return 0
        }
        let delay = Double(fadeDelayMs)
        guard delay.isFinite, delay > 0 else {
            return 0
        }
        if idleMs <= delay {
            return 1.0
        }
        let fadeWindow = 400.0
        let excess = idleMs - delay
        if excess >= fadeWindow {
            return 0
        }
        let opacity = 1.0 - (excess / fadeWindow)
        guard opacity.isFinite else {
            return 0
        }
        return abs(opacity) < 1e-12 ? 0 : Swift.min(1, Swift.max(0, opacity))
    }

    public func validated() -> CompassGuidePreferencesSnapshot {
        CompassGuidePreferencesSnapshot(
            isEnabled: isEnabled,
            style: style,
            markerSizePoints: markerSizePoints,
            fadeDelayMs: fadeDelayMs,
            highlightAvailableOnly: highlightAvailableOnly
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case style
        case markerSizePoints
        case fadeDelayMs
        case highlightAvailableOnly
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let style = try container.decode(CompassGuideStyle.self, forKey: .style)
        let markerSizePoints = try container.decode(Int.self, forKey: .markerSizePoints)
        let fadeDelayMs = try container.decode(Int.self, forKey: .fadeDelayMs)
        let highlightAvailableOnly = try container.decode(Bool.self, forKey: .highlightAvailableOnly)

        guard CompassGuideBounds.isValidMarkerSizePoints(markerSizePoints) else {
            throw DecodingError.dataCorruptedError(forKey: .markerSizePoints, in: container, debugDescription: "markerSizePoints out of range")
        }
        guard CompassGuideBounds.isValidFadeDelayMs(fadeDelayMs) else {
            throw DecodingError.dataCorruptedError(forKey: .fadeDelayMs, in: container, debugDescription: "fadeDelayMs out of range")
        }

        self.isEnabled = isEnabled
        self.style = style
        self.markerSizePoints = markerSizePoints
        self.fadeDelayMs = fadeDelayMs
        self.highlightAvailableOnly = highlightAvailableOnly
    }
}

public enum CompassGuidePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved compass guide preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save compass guide preferences: \(reason)"
        }
    }
}

public protocol CompassGuidePreferencesStore: AnyObject {
    func load() -> Result<CompassGuidePreferencesSnapshot?, CompassGuidePreferencesError>
    func save(_ snapshot: CompassGuidePreferencesSnapshot) -> Result<Void, CompassGuidePreferencesError>
    func clear() -> Result<Void, CompassGuidePreferencesError>
}

public final class InMemoryCompassGuidePreferencesStore: CompassGuidePreferencesStore {
    private var stored: CompassGuidePreferencesSnapshot?
    public var nextLoadError: CompassGuidePreferencesError?
    public var nextSaveError: CompassGuidePreferencesError?
    public var nextClearError: CompassGuidePreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: CompassGuidePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<CompassGuidePreferencesSnapshot?, CompassGuidePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: CompassGuidePreferencesSnapshot) -> Result<Void, CompassGuidePreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, CompassGuidePreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsCompassGuidePreferencesStore: CompassGuidePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.compassGuidePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsCompassGuidePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<CompassGuidePreferencesSnapshot?, CompassGuidePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(CompassGuidePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: CompassGuidePreferencesSnapshot) -> Result<Void, CompassGuidePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, CompassGuidePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class CompassGuidePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: CompassGuidePreferencesSnapshot
    @Published public private(set) var error: CompassGuidePreferencesError?

    private let store: CompassGuidePreferencesStore

    public init(store: CompassGuidePreferencesStore = UserDefaultsCompassGuidePreferencesStore()) {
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
        apply(CompassGuidePreferencesSnapshot(
            isEnabled: value,
            style: snapshot.style,
            markerSizePoints: snapshot.markerSizePoints,
            fadeDelayMs: snapshot.fadeDelayMs,
            highlightAvailableOnly: snapshot.highlightAvailableOnly
        ))
    }

    @discardableResult
    public func setStyle(_ value: CompassGuideStyle) -> Bool {
        apply(CompassGuidePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: value,
            markerSizePoints: snapshot.markerSizePoints,
            fadeDelayMs: snapshot.fadeDelayMs,
            highlightAvailableOnly: snapshot.highlightAvailableOnly
        ))
    }

    @discardableResult
    public func setMarkerSizePoints(_ value: Int) -> Bool {
        apply(CompassGuidePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            markerSizePoints: value,
            fadeDelayMs: snapshot.fadeDelayMs,
            highlightAvailableOnly: snapshot.highlightAvailableOnly
        ))
    }

    @discardableResult
    public func setFadeDelayMs(_ value: Int) -> Bool {
        apply(CompassGuidePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            markerSizePoints: snapshot.markerSizePoints,
            fadeDelayMs: value,
            highlightAvailableOnly: snapshot.highlightAvailableOnly
        ))
    }

    @discardableResult
    public func setHighlightAvailableOnly(_ value: Bool) -> Bool {
        apply(CompassGuidePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            markerSizePoints: snapshot.markerSizePoints,
            fadeDelayMs: snapshot.fadeDelayMs,
            highlightAvailableOnly: value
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

    private func apply(_ candidate: CompassGuidePreferencesSnapshot) -> Bool {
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

public struct CompassGuidePreferencesErrorBannerView: View {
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

public struct CompassGuidePreferencesCardView: View {
    @ObservedObject private var controller: CompassGuidePreferencesController

    public init(controller: CompassGuidePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Compass Guide")
                .font(.headline)

            if let error = controller.error {
                CompassGuidePreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Show Compass Guide",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Marker Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { controller.setStyle($0) }
                )
            ) {
                ForEach(CompassGuideStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.markerSizePoints },
                    set: { controller.setMarkerSizePoints($0) }
                ),
                in: CompassGuideBounds.minMarkerSizePoints...CompassGuideBounds.maxMarkerSizePoints,
                step: 2
            ) {
                Text("Marker Size: \(controller.snapshot.markerSizePoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.fadeDelayMs },
                    set: { controller.setFadeDelayMs($0) }
                ),
                in: CompassGuideBounds.minFadeDelayMs...CompassGuideBounds.maxFadeDelayMs,
                step: 100
            ) {
                Text("Fade Delay: \(controller.snapshot.fadeDelayMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Available Directions Only",
                isOn: Binding(
                    get: { controller.snapshot.highlightAvailableOnly },
                    set: { controller.setHighlightAvailableOnly($0) }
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
