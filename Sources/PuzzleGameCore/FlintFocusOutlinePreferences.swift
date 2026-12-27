import Foundation

public enum FlintOutlineStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case crisp
    case doubleRing
    case dashed

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .crisp:
            return "Crisp"
        case .doubleRing:
            return "Double Ring"
        case .dashed:
            return "Dashed"
        }
    }

    public var strokeMultiplier: Double {
        switch self {
        case .crisp:
            return 1.0
        case .doubleRing:
            return 1.4
        case .dashed:
            return 1.15
        }
    }
}

public enum FlintFocusOutlineBounds {
    public static let minStrokeWidthPoints: Double = 1.0
    public static let maxStrokeWidthPoints: Double = 8.0
    public static let defaultStrokeWidthPoints: Double = 2.5

    public static let minContrastOpacity: Double = 0.2
    public static let maxContrastOpacity: Double = 1.0
    public static let defaultContrastOpacity: Double = 0.90

    public static let defaultOutlineStyle: FlintOutlineStyle = .crisp
    public static let defaultHighContrastBoostEnabled: Bool = true

    public static let minZoomFactor: Double = 0.5
    public static let maxZoomFactor: Double = 3.0

    public static func isValidStrokeWidthPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minStrokeWidthPoints && value <= maxStrokeWidthPoints
    }

    public static func clampStrokeWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultStrokeWidthPoints }
        let clamped = min(max(value, minStrokeWidthPoints), maxStrokeWidthPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidContrastOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minContrastOpacity && value <= maxContrastOpacity
    }

    public static func clampContrastOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultContrastOpacity }
        let clamped = min(max(value, minContrastOpacity), maxContrastOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct FlintFocusOutlinePreferencesSnapshot: Codable, Equatable, Sendable {
    public var outlineStyle: FlintOutlineStyle
    public var strokeWidthPoints: Double
    public var contrastOpacity: Double
    public var highContrastBoostEnabled: Bool

    public static let `default` = FlintFocusOutlinePreferencesSnapshot(
        outlineStyle: FlintFocusOutlineBounds.defaultOutlineStyle,
        strokeWidthPoints: FlintFocusOutlineBounds.defaultStrokeWidthPoints,
        contrastOpacity: FlintFocusOutlineBounds.defaultContrastOpacity,
        highContrastBoostEnabled: FlintFocusOutlineBounds.defaultHighContrastBoostEnabled
    )

    public init(
        outlineStyle: FlintOutlineStyle = FlintFocusOutlineBounds.defaultOutlineStyle,
        strokeWidthPoints: Double = FlintFocusOutlineBounds.defaultStrokeWidthPoints,
        contrastOpacity: Double = FlintFocusOutlineBounds.defaultContrastOpacity,
        highContrastBoostEnabled: Bool = FlintFocusOutlineBounds.defaultHighContrastBoostEnabled
    ) {
        self.outlineStyle = outlineStyle
        self.strokeWidthPoints = FlintFocusOutlineBounds.clampStrokeWidthPoints(strokeWidthPoints)
        self.contrastOpacity = FlintFocusOutlineBounds.clampContrastOpacity(contrastOpacity)
        self.highContrastBoostEnabled = highContrastBoostEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case outlineStyle
        case strokeWidthPoints
        case contrastOpacity
        case highContrastBoostEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(FlintOutlineStyle.self, forKey: .outlineStyle)
        let decodedWidth = try container.decode(Double.self, forKey: .strokeWidthPoints)
        let decodedOpacity = try container.decode(Double.self, forKey: .contrastOpacity)
        let decodedBoost = try container.decode(Bool.self, forKey: .highContrastBoostEnabled)

        guard FlintFocusOutlineBounds.isValidStrokeWidthPoints(decodedWidth) else {
            throw DecodingError.dataCorruptedError(
                forKey: .strokeWidthPoints,
                in: container,
                debugDescription: "strokeWidthPoints must be finite and within [1.0, 8.0]."
            )
        }
        guard FlintFocusOutlineBounds.isValidContrastOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .contrastOpacity,
                in: container,
                debugDescription: "contrastOpacity must be finite and within [0.2, 1.0]."
            )
        }

        self.outlineStyle = decodedStyle
        self.strokeWidthPoints = decodedWidth == 0.0 ? 0.0 : decodedWidth
        self.contrastOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.highContrastBoostEnabled = decodedBoost
    }

    public func validated() -> FlintFocusOutlinePreferencesSnapshot {
        FlintFocusOutlinePreferencesSnapshot(
            outlineStyle: outlineStyle,
            strokeWidthPoints: strokeWidthPoints,
            contrastOpacity: contrastOpacity,
            highContrastBoostEnabled: highContrastBoostEnabled
        )
    }

    public func effectiveStrokeWidthPoints(zoomFactor: Double, isIncreaseContrastActive: Bool) -> Double {
        let safeZoom: Double
        if zoomFactor == .infinity {
            safeZoom = FlintFocusOutlineBounds.maxZoomFactor
        } else if zoomFactor == -.infinity {
            safeZoom = FlintFocusOutlineBounds.minZoomFactor
        } else if zoomFactor.isFinite {
            safeZoom = min(max(zoomFactor, FlintFocusOutlineBounds.minZoomFactor), FlintFocusOutlineBounds.maxZoomFactor)
        } else {
            safeZoom = 1.0
        }
        let boostFactor = (highContrastBoostEnabled && isIncreaseContrastActive) ? 1.25 : 1.0
        let raw = strokeWidthPoints * outlineStyle.strokeMultiplier * (0.75 + safeZoom * 0.25) * boostFactor
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        return raw == 0.0 ? 0.0 : raw
    }

    public func effectiveContrastOpacity(isIncreaseContrastActive: Bool) -> Double {
        guard contrastOpacity.isFinite, contrastOpacity > 0.0 else { return 0.0 }
        let raw = (highContrastBoostEnabled && isIncreaseContrastActive)
            ? max(contrastOpacity, 0.95)
            : contrastOpacity
        guard raw.isFinite else { return 0.0 }
        let clamped = min(max(raw, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum FlintFocusOutlinePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol FlintFocusOutlinePreferencesStore: Sendable {
    func load() -> Result<FlintFocusOutlinePreferencesSnapshot, FlintFocusOutlinePreferencesError>
    func save(_ snapshot: FlintFocusOutlinePreferencesSnapshot) -> Result<Void, FlintFocusOutlinePreferencesError>
    func clear() -> Result<Void, FlintFocusOutlinePreferencesError>
}

public final class InMemoryFlintFocusOutlinePreferencesStore: FlintFocusOutlinePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: FlintFocusOutlinePreferencesSnapshot
    private var forcedSaveError: FlintFocusOutlinePreferencesError?
    private var forcedLoadError: FlintFocusOutlinePreferencesError?

    public init(initial: FlintFocusOutlinePreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: FlintFocusOutlinePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: FlintFocusOutlinePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<FlintFocusOutlinePreferencesSnapshot, FlintFocusOutlinePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: FlintFocusOutlinePreferencesSnapshot) -> Result<Void, FlintFocusOutlinePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, FlintFocusOutlinePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsFlintFocusOutlinePreferencesStore: FlintFocusOutlinePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.flintFocusOutlinePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsFlintFocusOutlinePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<FlintFocusOutlinePreferencesSnapshot, FlintFocusOutlinePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(FlintFocusOutlinePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: FlintFocusOutlinePreferencesSnapshot) -> Result<Void, FlintFocusOutlinePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, FlintFocusOutlinePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class FlintFocusOutlinePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: FlintFocusOutlinePreferencesSnapshot
    @Published public private(set) var error: FlintFocusOutlinePreferencesError?

    private let store: any FlintFocusOutlinePreferencesStore

    public init(store: any FlintFocusOutlinePreferencesStore = UserDefaultsFlintFocusOutlinePreferencesStore()) {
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

    public func setOutlineStyle(_ style: FlintOutlineStyle) {
        var next = snapshot
        next.outlineStyle = style
        apply(next)
    }

    public func setStrokeWidthPoints(_ width: Double) {
        var next = snapshot
        next.strokeWidthPoints = FlintFocusOutlineBounds.clampStrokeWidthPoints(width)
        apply(next)
    }

    public func setContrastOpacity(_ opacity: Double) {
        var next = snapshot
        next.contrastOpacity = FlintFocusOutlineBounds.clampContrastOpacity(opacity)
        apply(next)
    }

    public func setHighContrastBoostEnabled(_ enabled: Bool) {
        var next = snapshot
        next.highContrastBoostEnabled = enabled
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

    private func apply(_ candidate: FlintFocusOutlinePreferencesSnapshot) {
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

public struct FlintFocusOutlineErrorBannerView: View {
    public let error: FlintFocusOutlinePreferencesError
    public let onDismiss: () -> Void

    public init(error: FlintFocusOutlinePreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved flint focus outline settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save flint focus outline settings: \(reason)"
        }
    }
}

public struct FlintFocusOutlineCardView: View {
    @ObservedObject public var controller: FlintFocusOutlinePreferencesController

    public init(controller: FlintFocusOutlinePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Flint Focus Outline")
                .font(.headline)

            if let error = controller.error {
                FlintFocusOutlineErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Outline Style",
                selection: Binding(
                    get: { controller.snapshot.outlineStyle },
                    set: { controller.setOutlineStyle($0) }
                )
            ) {
                ForEach(FlintOutlineStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Stroke Width: \(String(format: "%.1fpt", controller.snapshot.strokeWidthPoints))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.strokeWidthPoints },
                        set: { controller.setStrokeWidthPoints($0) }
                    ),
                    in: FlintFocusOutlineBounds.minStrokeWidthPoints...FlintFocusOutlineBounds.maxStrokeWidthPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Contrast Opacity: \(Int((controller.snapshot.contrastOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.contrastOpacity },
                        set: { controller.setContrastOpacity($0) }
                    ),
                    in: FlintFocusOutlineBounds.minContrastOpacity...FlintFocusOutlineBounds.maxContrastOpacity
                )
            }

            Toggle(
                "High Contrast Boost",
                isOn: Binding(
                    get: { controller.snapshot.highContrastBoostEnabled },
                    set: { controller.setHighContrastBoostEnabled($0) }
                )
            )

            Button("Reset Outline Defaults") {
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
