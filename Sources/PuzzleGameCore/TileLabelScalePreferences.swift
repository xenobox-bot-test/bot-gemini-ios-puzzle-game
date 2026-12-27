import Foundation

public enum TileLabelScaleBounds {
    public static let minScalePercent: Int = 80
    public static let maxScalePercent: Int = 140
    public static let defaultScalePercent: Int = 100
    public static let minCompactDigitCount: Int = 3
    public static let maxCompactDigitCount: Int = 6
    public static let defaultCompactDigitCount: Int = 4

    public static func isValidScalePercent(_ value: Int) -> Bool {
        value >= minScalePercent && value <= maxScalePercent
    }

    public static func clampScalePercent(_ value: Int) -> Int {
        Swift.min(maxScalePercent, Swift.max(minScalePercent, value))
    }

    public static func isValidCompactDigitCount(_ value: Int) -> Bool {
        value >= minCompactDigitCount && value <= maxCompactDigitCount
    }

    public static func clampCompactDigitCount(_ value: Int) -> Int {
        Swift.min(maxCompactDigitCount, Swift.max(minCompactDigitCount, value))
    }
}

public enum TileLabelWeight: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case regular
    case semibold
    case heavy

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .regular:
            return "Regular"
        case .semibold:
            return "Semibold"
        case .heavy:
            return "Heavy"
        }
    }
}

public struct TileLabelScalePreferencesSnapshot: Codable, Equatable, Sendable {
    public let scalePercent: Int
    public let weight: TileLabelWeight
    public let useTabularDigits: Bool
    public let autoShrinkLongNumbers: Bool
    public let compactStartDigitCount: Int

    public init(
        scalePercent: Int = TileLabelScaleBounds.defaultScalePercent,
        weight: TileLabelWeight = .semibold,
        useTabularDigits: Bool = true,
        autoShrinkLongNumbers: Bool = true,
        compactStartDigitCount: Int = TileLabelScaleBounds.defaultCompactDigitCount
    ) {
        self.scalePercent = TileLabelScaleBounds.clampScalePercent(scalePercent)
        self.weight = weight
        self.useTabularDigits = useTabularDigits
        self.autoShrinkLongNumbers = autoShrinkLongNumbers
        self.compactStartDigitCount = TileLabelScaleBounds.clampCompactDigitCount(compactStartDigitCount)
    }

    public static let `default` = TileLabelScalePreferencesSnapshot()

    public func effectiveScaleFactor(forTileValue value: Int) -> Double {
        let baseFactor = Double(scalePercent) / 100.0
        guard autoShrinkLongNumbers else {
            return baseFactor
        }
        let digits = String(Swift.max(0, value)).count
        if digits < compactStartDigitCount {
            return baseFactor
        }
        let overflow = digits - compactStartDigitCount + 1
        let shrink = Swift.max(0.65, 1.0 - (Double(overflow) * 0.1))
        return baseFactor * shrink
    }

    public func validated() -> TileLabelScalePreferencesSnapshot {
        TileLabelScalePreferencesSnapshot(
            scalePercent: scalePercent,
            weight: weight,
            useTabularDigits: useTabularDigits,
            autoShrinkLongNumbers: autoShrinkLongNumbers,
            compactStartDigitCount: compactStartDigitCount
        )
    }

    private enum CodingKeys: String, CodingKey {
        case scalePercent
        case weight
        case useTabularDigits
        case autoShrinkLongNumbers
        case compactStartDigitCount
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let scalePercent = try container.decodeIfPresent(Int.self, forKey: .scalePercent)
            ?? TileLabelScaleBounds.defaultScalePercent
        let weight = try container.decodeIfPresent(TileLabelWeight.self, forKey: .weight) ?? .semibold
        let useTabularDigits = try container.decodeIfPresent(Bool.self, forKey: .useTabularDigits) ?? true
        let autoShrinkLongNumbers = try container.decodeIfPresent(Bool.self, forKey: .autoShrinkLongNumbers) ?? true
        let compactStartDigitCount = try container.decodeIfPresent(Int.self, forKey: .compactStartDigitCount)
            ?? TileLabelScaleBounds.defaultCompactDigitCount

        guard TileLabelScaleBounds.isValidScalePercent(scalePercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .scalePercent,
                in: container,
                debugDescription: "scalePercent out of bounds"
            )
        }
        guard TileLabelScaleBounds.isValidCompactDigitCount(compactStartDigitCount) else {
            throw DecodingError.dataCorruptedError(
                forKey: .compactStartDigitCount,
                in: container,
                debugDescription: "compactStartDigitCount out of bounds"
            )
        }

        self.init(
            scalePercent: scalePercent,
            weight: weight,
            useTabularDigits: useTabularDigits,
            autoShrinkLongNumbers: autoShrinkLongNumbers,
            compactStartDigitCount: compactStartDigitCount
        )
    }
}

public enum TileLabelScalePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile label scale settings could not be read."
        case .saveFailed(let detail):
            return "Could not save tile label scale settings: \(detail)"
        }
    }
}

public protocol TileLabelScalePreferencesStore: AnyObject {
    func load() -> Result<TileLabelScalePreferencesSnapshot?, TileLabelScalePreferencesError>
    func save(_ snapshot: TileLabelScalePreferencesSnapshot) -> Result<Void, TileLabelScalePreferencesError>
    func clear() -> Result<Void, TileLabelScalePreferencesError>
}

public final class InMemoryTileLabelScalePreferencesStore: TileLabelScalePreferencesStore {
    public private(set) var stored: TileLabelScalePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: TileLabelScalePreferencesError?
    public var nextSaveError: TileLabelScalePreferencesError?
    public var nextClearError: TileLabelScalePreferencesError?

    public init(initial: TileLabelScalePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<TileLabelScalePreferencesSnapshot?, TileLabelScalePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: TileLabelScalePreferencesSnapshot) -> Result<Void, TileLabelScalePreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, TileLabelScalePreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsTileLabelScalePreferencesStore: TileLabelScalePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.tileLabelScalePreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsTileLabelScalePreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<TileLabelScalePreferencesSnapshot?, TileLabelScalePreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(TileLabelScalePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: TileLabelScalePreferencesSnapshot) -> Result<Void, TileLabelScalePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, TileLabelScalePreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class TileLabelScalePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TileLabelScalePreferencesSnapshot
    @Published public private(set) var error: TileLabelScalePreferencesError?

    private let store: TileLabelScalePreferencesStore

    public init(store: TileLabelScalePreferencesStore = InMemoryTileLabelScalePreferencesStore()) {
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
    public func setScalePercent(_ percent: Int) -> Bool {
        apply(
            TileLabelScalePreferencesSnapshot(
                scalePercent: percent,
                weight: snapshot.weight,
                useTabularDigits: snapshot.useTabularDigits,
                autoShrinkLongNumbers: snapshot.autoShrinkLongNumbers,
                compactStartDigitCount: snapshot.compactStartDigitCount
            )
        )
    }

    @discardableResult
    public func setWeight(_ weight: TileLabelWeight) -> Bool {
        apply(
            TileLabelScalePreferencesSnapshot(
                scalePercent: snapshot.scalePercent,
                weight: weight,
                useTabularDigits: snapshot.useTabularDigits,
                autoShrinkLongNumbers: snapshot.autoShrinkLongNumbers,
                compactStartDigitCount: snapshot.compactStartDigitCount
            )
        )
    }

    @discardableResult
    public func setUseTabularDigits(_ enabled: Bool) -> Bool {
        apply(
            TileLabelScalePreferencesSnapshot(
                scalePercent: snapshot.scalePercent,
                weight: snapshot.weight,
                useTabularDigits: enabled,
                autoShrinkLongNumbers: snapshot.autoShrinkLongNumbers,
                compactStartDigitCount: snapshot.compactStartDigitCount
            )
        )
    }

    @discardableResult
    public func setAutoShrinkLongNumbers(_ enabled: Bool) -> Bool {
        apply(
            TileLabelScalePreferencesSnapshot(
                scalePercent: snapshot.scalePercent,
                weight: snapshot.weight,
                useTabularDigits: snapshot.useTabularDigits,
                autoShrinkLongNumbers: enabled,
                compactStartDigitCount: snapshot.compactStartDigitCount
            )
        )
    }

    @discardableResult
    public func setCompactStartDigitCount(_ count: Int) -> Bool {
        apply(
            TileLabelScalePreferencesSnapshot(
                scalePercent: snapshot.scalePercent,
                weight: snapshot.weight,
                useTabularDigits: snapshot.useTabularDigits,
                autoShrinkLongNumbers: snapshot.autoShrinkLongNumbers,
                compactStartDigitCount: count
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

    private func apply(_ candidate: TileLabelScalePreferencesSnapshot) -> Bool {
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

public struct TileLabelScalePreferencesErrorBannerView: View {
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

public struct TileLabelScalePreferencesCardView: View {
    @ObservedObject public var controller: TileLabelScalePreferencesController

    public init(controller: TileLabelScalePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                TileLabelScalePreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Stepper(
                "Label Scale: \(controller.snapshot.scalePercent)%",
                value: Binding(
                    get: { controller.snapshot.scalePercent },
                    set: { _ = controller.setScalePercent($0) }
                ),
                in: TileLabelScaleBounds.minScalePercent...TileLabelScaleBounds.maxScalePercent,
                step: 5
            )
            Picker(
                "Font Weight",
                selection: Binding(
                    get: { controller.snapshot.weight },
                    set: { _ = controller.setWeight($0) }
                )
            ) {
                ForEach(TileLabelWeight.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Toggle(
                "Use Tabular Digits",
                isOn: Binding(
                    get: { controller.snapshot.useTabularDigits },
                    set: { _ = controller.setUseTabularDigits($0) }
                )
            )
            Toggle(
                "Auto-Shrink Long Numbers",
                isOn: Binding(
                    get: { controller.snapshot.autoShrinkLongNumbers },
                    set: { _ = controller.setAutoShrinkLongNumbers($0) }
                )
            )
            Stepper(
                "Compact From Digits: \(controller.snapshot.compactStartDigitCount)",
                value: Binding(
                    get: { controller.snapshot.compactStartDigitCount },
                    set: { _ = controller.setCompactStartDigitCount($0) }
                ),
                in: TileLabelScaleBounds.minCompactDigitCount...TileLabelScaleBounds.maxCompactDigitCount
            )
            .disabled(!controller.snapshot.autoShrinkLongNumbers)
        }
    }
}
#endif
