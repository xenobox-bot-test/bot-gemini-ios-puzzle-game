import Foundation

public enum ComboCalloutBounds {
    public static let minComboToShow: Int = 2
    public static let maxComboToShow: Int = 10
    public static let defaultComboToShow: Int = 3
    public static let minDurationMs: Int = 400
    public static let maxDurationMs: Int = 2000
    public static let defaultDurationMs: Int = 900
    public static let minScaleBoostPercent: Int = 100
    public static let maxScaleBoostPercent: Int = 140
    public static let defaultScaleBoostPercent: Int = 115

    public static func isValidMinComboToShow(_ value: Int) -> Bool {
        value >= minComboToShow && value <= maxComboToShow
    }

    public static func clampMinComboToShow(_ value: Int) -> Int {
        Swift.min(maxComboToShow, Swift.max(minComboToShow, value))
    }

    public static func isValidDurationMs(_ value: Int) -> Bool {
        value >= minDurationMs && value <= maxDurationMs
    }

    public static func clampDurationMs(_ value: Int) -> Int {
        Swift.min(maxDurationMs, Swift.max(minDurationMs, value))
    }

    public static func isValidScaleBoostPercent(_ value: Int) -> Bool {
        value >= minScaleBoostPercent && value <= maxScaleBoostPercent
    }

    public static func clampScaleBoostPercent(_ value: Int) -> Int {
        Swift.min(maxScaleBoostPercent, Swift.max(minScaleBoostPercent, value))
    }
}

public enum ComboCalloutStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case compact
    case expressive

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .compact:
            return "Compact"
        case .expressive:
            return "Expressive"
        }
    }
}

public struct ComboCalloutPreferencesSnapshot: Codable, Equatable, Sendable {
    public let style: ComboCalloutStyle
    public let minComboToShow: Int
    public let durationMs: Int
    public let scaleBoostPercent: Int
    public let showMultiplierTag: Bool

    public init(
        style: ComboCalloutStyle = .compact,
        minComboToShow: Int = ComboCalloutBounds.defaultComboToShow,
        durationMs: Int = ComboCalloutBounds.defaultDurationMs,
        scaleBoostPercent: Int = ComboCalloutBounds.defaultScaleBoostPercent,
        showMultiplierTag: Bool = true
    ) {
        self.style = style
        self.minComboToShow = ComboCalloutBounds.clampMinComboToShow(minComboToShow)
        self.durationMs = ComboCalloutBounds.clampDurationMs(durationMs)
        self.scaleBoostPercent = ComboCalloutBounds.clampScaleBoostPercent(scaleBoostPercent)
        self.showMultiplierTag = showMultiplierTag
    }

    public static let `default` = ComboCalloutPreferencesSnapshot()

    public func shouldShowCallout(comboCount: Int) -> Bool {
        guard style != .off else {
            return false
        }
        return comboCount >= minComboToShow
    }

    public func effectiveScaleFactor(baseScale: Double = 1.0) -> Double {
        guard baseScale.isFinite, baseScale > 0 else {
            return 1.0
        }
        guard style != .off else {
            return baseScale
        }
        let scaled = baseScale * (Double(scaleBoostPercent) / 100.0)
        return scaled.isFinite ? scaled : baseScale
    }

    public func validated() -> ComboCalloutPreferencesSnapshot {
        ComboCalloutPreferencesSnapshot(
            style: style,
            minComboToShow: minComboToShow,
            durationMs: durationMs,
            scaleBoostPercent: scaleBoostPercent,
            showMultiplierTag: showMultiplierTag
        )
    }

    private enum CodingKeys: String, CodingKey {
        case style
        case minComboToShow
        case durationMs
        case scaleBoostPercent
        case showMultiplierTag
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let style = try container.decodeIfPresent(ComboCalloutStyle.self, forKey: .style) ?? .compact
        let minCombo = try container.decodeIfPresent(Int.self, forKey: .minComboToShow)
            ?? ComboCalloutBounds.defaultComboToShow
        let duration = try container.decodeIfPresent(Int.self, forKey: .durationMs)
            ?? ComboCalloutBounds.defaultDurationMs
        let boost = try container.decodeIfPresent(Int.self, forKey: .scaleBoostPercent)
            ?? ComboCalloutBounds.defaultScaleBoostPercent
        let showTag = try container.decodeIfPresent(Bool.self, forKey: .showMultiplierTag) ?? true

        guard ComboCalloutBounds.isValidMinComboToShow(minCombo) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minComboToShow,
                in: container,
                debugDescription: "minComboToShow out of bounds"
            )
        }
        guard ComboCalloutBounds.isValidDurationMs(duration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .durationMs,
                in: container,
                debugDescription: "durationMs out of bounds"
            )
        }
        guard ComboCalloutBounds.isValidScaleBoostPercent(boost) else {
            throw DecodingError.dataCorruptedError(
                forKey: .scaleBoostPercent,
                in: container,
                debugDescription: "scaleBoostPercent out of bounds"
            )
        }

        self.init(
            style: style,
            minComboToShow: minCombo,
            durationMs: duration,
            scaleBoostPercent: boost,
            showMultiplierTag: showTag
        )
    }
}

public enum ComboCalloutPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved combo callout settings could not be read."
        case .saveFailed(let detail):
            return "Could not save combo callout settings: \(detail)"
        }
    }
}

public protocol ComboCalloutPreferencesStore: AnyObject {
    func load() -> Result<ComboCalloutPreferencesSnapshot?, ComboCalloutPreferencesError>
    func save(_ snapshot: ComboCalloutPreferencesSnapshot) -> Result<Void, ComboCalloutPreferencesError>
    func clear() -> Result<Void, ComboCalloutPreferencesError>
}

public final class InMemoryComboCalloutPreferencesStore: ComboCalloutPreferencesStore {
    public private(set) var stored: ComboCalloutPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: ComboCalloutPreferencesError?
    public var nextSaveError: ComboCalloutPreferencesError?
    public var nextClearError: ComboCalloutPreferencesError?

    public init(initial: ComboCalloutPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<ComboCalloutPreferencesSnapshot?, ComboCalloutPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: ComboCalloutPreferencesSnapshot) -> Result<Void, ComboCalloutPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, ComboCalloutPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsComboCalloutPreferencesStore: ComboCalloutPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.comboCalloutPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsComboCalloutPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<ComboCalloutPreferencesSnapshot?, ComboCalloutPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(ComboCalloutPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: ComboCalloutPreferencesSnapshot) -> Result<Void, ComboCalloutPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, ComboCalloutPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class ComboCalloutPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ComboCalloutPreferencesSnapshot
    @Published public private(set) var error: ComboCalloutPreferencesError?

    private let store: ComboCalloutPreferencesStore

    public init(store: ComboCalloutPreferencesStore = InMemoryComboCalloutPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded?.validated() ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setStyle(_ style: ComboCalloutStyle) -> Bool {
        apply(
            ComboCalloutPreferencesSnapshot(
                style: style,
                minComboToShow: snapshot.minComboToShow,
                durationMs: snapshot.durationMs,
                scaleBoostPercent: snapshot.scaleBoostPercent,
                showMultiplierTag: snapshot.showMultiplierTag
            )
        )
    }

    @discardableResult
    public func setMinComboToShow(_ value: Int) -> Bool {
        apply(
            ComboCalloutPreferencesSnapshot(
                style: snapshot.style,
                minComboToShow: value,
                durationMs: snapshot.durationMs,
                scaleBoostPercent: snapshot.scaleBoostPercent,
                showMultiplierTag: snapshot.showMultiplierTag
            )
        )
    }

    @discardableResult
    public func setDurationMs(_ ms: Int) -> Bool {
        apply(
            ComboCalloutPreferencesSnapshot(
                style: snapshot.style,
                minComboToShow: snapshot.minComboToShow,
                durationMs: ms,
                scaleBoostPercent: snapshot.scaleBoostPercent,
                showMultiplierTag: snapshot.showMultiplierTag
            )
        )
    }

    @discardableResult
    public func setScaleBoostPercent(_ percent: Int) -> Bool {
        apply(
            ComboCalloutPreferencesSnapshot(
                style: snapshot.style,
                minComboToShow: snapshot.minComboToShow,
                durationMs: snapshot.durationMs,
                scaleBoostPercent: percent,
                showMultiplierTag: snapshot.showMultiplierTag
            )
        )
    }

    @discardableResult
    public func setShowMultiplierTag(_ enabled: Bool) -> Bool {
        apply(
            ComboCalloutPreferencesSnapshot(
                style: snapshot.style,
                minComboToShow: snapshot.minComboToShow,
                durationMs: snapshot.durationMs,
                scaleBoostPercent: snapshot.scaleBoostPercent,
                showMultiplierTag: enabled
            )
        )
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

    private func apply(_ candidate: ComboCalloutPreferencesSnapshot) -> Bool {
        let validated = candidate.validated()
        if validated == snapshot {
            error = nil
            return true
        }
        switch store.save(validated) {
        case .success:
            snapshot = validated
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

public struct ComboCalloutPreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(12)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct ComboCalloutPreferencesCardView: View {
    @ObservedObject public var controller: ComboCalloutPreferencesController

    public init(controller: ComboCalloutPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                ComboCalloutPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Combo Callout Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { _ = controller.setStyle($0) }
                )
            ) {
                ForEach(ComboCalloutStyle.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Min Combo: \(controller.snapshot.minComboToShow)x",
                value: Binding(
                    get: { controller.snapshot.minComboToShow },
                    set: { _ = controller.setMinComboToShow($0) }
                ),
                in: ComboCalloutBounds.minComboToShow...ComboCalloutBounds.maxComboToShow
            )
            .disabled(controller.snapshot.style == .off)
            Stepper(
                "Duration: \(controller.snapshot.durationMs)ms",
                value: Binding(
                    get: { controller.snapshot.durationMs },
                    set: { _ = controller.setDurationMs($0) }
                ),
                in: ComboCalloutBounds.minDurationMs...ComboCalloutBounds.maxDurationMs,
                step: 100
            )
            .disabled(controller.snapshot.style == .off)
            Stepper(
                "Scale Boost: \(controller.snapshot.scaleBoostPercent)%",
                value: Binding(
                    get: { controller.snapshot.scaleBoostPercent },
                    set: { _ = controller.setScaleBoostPercent($0) }
                ),
                in: ComboCalloutBounds.minScaleBoostPercent...ComboCalloutBounds.maxScaleBoostPercent,
                step: 5
            )
            .disabled(controller.snapshot.style == .off)
            Toggle(
                "Show Multiplier Tag",
                isOn: Binding(
                    get: { controller.snapshot.showMultiplierTag },
                    set: { _ = controller.setShowMultiplierTag($0) }
                )
            )
            .disabled(controller.snapshot.style == .off)
        }
    }
}
#endif
