import Foundation

public enum BerylPinShape: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case diamond
    case octagon
    case cabochon

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .diamond:
            return "Diamond"
        case .octagon:
            return "Octagon"
        case .cabochon:
            return "Cabochon"
        }
    }

    public var scaleMultiplier: Double {
        switch self {
        case .diamond:
            return 1.0
        case .octagon:
            return 1.15
        case .cabochon:
            return 0.90
        }
    }
}

public enum BerylCornerPinBounds {
    public static let minPinSizePoints: Double = 4.0
    public static let maxPinSizePoints: Double = 24.0
    public static let defaultPinSizePoints: Double = 10.0

    public static let minClarityOpacity: Double = 0.0
    public static let maxClarityOpacity: Double = 1.0
    public static let defaultClarityOpacity: Double = 0.70

    public static let defaultPinShape: BerylPinShape = .diamond
    public static let defaultHideOnCompactBoardsEnabled: Bool = false

    public static let minInsetPoints: Double = 0.0
    public static let maxInsetPoints: Double = 20.0

    public static func isValidPinSizePoints(_ value: Double) -> Bool {
        value.isFinite && value >= minPinSizePoints && value <= maxPinSizePoints
    }

    public static func clampPinSizePoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultPinSizePoints }
        let clamped = min(max(value, minPinSizePoints), maxPinSizePoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidClarityOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minClarityOpacity && value <= maxClarityOpacity
    }

    public static func clampClarityOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultClarityOpacity }
        let clamped = min(max(value, minClarityOpacity), maxClarityOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct BerylCornerPinPreferencesSnapshot: Codable, Equatable, Sendable {
    public var pinShape: BerylPinShape
    public var pinSizePoints: Double
    public var clarityOpacity: Double
    public var hideOnCompactBoardsEnabled: Bool

    public static let `default` = BerylCornerPinPreferencesSnapshot(
        pinShape: BerylCornerPinBounds.defaultPinShape,
        pinSizePoints: BerylCornerPinBounds.defaultPinSizePoints,
        clarityOpacity: BerylCornerPinBounds.defaultClarityOpacity,
        hideOnCompactBoardsEnabled: BerylCornerPinBounds.defaultHideOnCompactBoardsEnabled
    )

    public init(
        pinShape: BerylPinShape = BerylCornerPinBounds.defaultPinShape,
        pinSizePoints: Double = BerylCornerPinBounds.defaultPinSizePoints,
        clarityOpacity: Double = BerylCornerPinBounds.defaultClarityOpacity,
        hideOnCompactBoardsEnabled: Bool = BerylCornerPinBounds.defaultHideOnCompactBoardsEnabled
    ) {
        self.pinShape = pinShape
        self.pinSizePoints = BerylCornerPinBounds.clampPinSizePoints(pinSizePoints)
        self.clarityOpacity = BerylCornerPinBounds.clampClarityOpacity(clarityOpacity)
        self.hideOnCompactBoardsEnabled = hideOnCompactBoardsEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case pinShape
        case pinSizePoints
        case clarityOpacity
        case hideOnCompactBoardsEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedShape = try container.decode(BerylPinShape.self, forKey: .pinShape)
        let decodedSize = try container.decode(Double.self, forKey: .pinSizePoints)
        let decodedOpacity = try container.decode(Double.self, forKey: .clarityOpacity)
        let decodedHide = try container.decode(Bool.self, forKey: .hideOnCompactBoardsEnabled)

        guard BerylCornerPinBounds.isValidPinSizePoints(decodedSize) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pinSizePoints,
                in: container,
                debugDescription: "pinSizePoints must be finite and within [4.0, 24.0]."
            )
        }
        guard BerylCornerPinBounds.isValidClarityOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .clarityOpacity,
                in: container,
                debugDescription: "clarityOpacity must be finite and within [0.0, 1.0]."
            )
        }

        self.pinShape = decodedShape
        self.pinSizePoints = decodedSize == 0.0 ? 0.0 : decodedSize
        self.clarityOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.hideOnCompactBoardsEnabled = decodedHide
    }

    public func validated() -> BerylCornerPinPreferencesSnapshot {
        BerylCornerPinPreferencesSnapshot(
            pinShape: pinShape,
            pinSizePoints: pinSizePoints,
            clarityOpacity: clarityOpacity,
            hideOnCompactBoardsEnabled: hideOnCompactBoardsEnabled
        )
    }

    public func effectivePinSizePoints(isCompactBoard: Bool) -> Double {
        if hideOnCompactBoardsEnabled && isCompactBoard {
            return 0.0
        }
        let raw = pinSizePoints * pinShape.scaleMultiplier
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        return raw == 0.0 ? 0.0 : raw
    }

    public func cornerInsetPoints(boardCornerRadius: Double) -> Double {
        if boardCornerRadius == .infinity {
            return BerylCornerPinBounds.maxInsetPoints
        }
        let safeRadius = boardCornerRadius.isFinite ? max(boardCornerRadius, 0.0) : 0.0
        let raw = safeRadius * 0.35 + pinSizePoints * 0.25
        guard raw.isFinite, raw >= 0.0 else { return 0.0 }
        let clamped = min(max(raw, BerylCornerPinBounds.minInsetPoints), BerylCornerPinBounds.maxInsetPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum BerylCornerPinPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol BerylCornerPinPreferencesStore: Sendable {
    func load() -> Result<BerylCornerPinPreferencesSnapshot, BerylCornerPinPreferencesError>
    func save(_ snapshot: BerylCornerPinPreferencesSnapshot) -> Result<Void, BerylCornerPinPreferencesError>
    func clear() -> Result<Void, BerylCornerPinPreferencesError>
}

public final class InMemoryBerylCornerPinPreferencesStore: BerylCornerPinPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: BerylCornerPinPreferencesSnapshot
    private var forcedSaveError: BerylCornerPinPreferencesError?
    private var forcedLoadError: BerylCornerPinPreferencesError?

    public init(initial: BerylCornerPinPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: BerylCornerPinPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: BerylCornerPinPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<BerylCornerPinPreferencesSnapshot, BerylCornerPinPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: BerylCornerPinPreferencesSnapshot) -> Result<Void, BerylCornerPinPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, BerylCornerPinPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsBerylCornerPinPreferencesStore: BerylCornerPinPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.berylCornerPinPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsBerylCornerPinPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<BerylCornerPinPreferencesSnapshot, BerylCornerPinPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(BerylCornerPinPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: BerylCornerPinPreferencesSnapshot) -> Result<Void, BerylCornerPinPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, BerylCornerPinPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class BerylCornerPinPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BerylCornerPinPreferencesSnapshot
    @Published public private(set) var error: BerylCornerPinPreferencesError?

    private let store: any BerylCornerPinPreferencesStore

    public init(store: any BerylCornerPinPreferencesStore = UserDefaultsBerylCornerPinPreferencesStore()) {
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

    public func setPinShape(_ shape: BerylPinShape) {
        var next = snapshot
        next.pinShape = shape
        apply(next)
    }

    public func setPinSizePoints(_ size: Double) {
        var next = snapshot
        next.pinSizePoints = BerylCornerPinBounds.clampPinSizePoints(size)
        apply(next)
    }

    public func setClarityOpacity(_ opacity: Double) {
        var next = snapshot
        next.clarityOpacity = BerylCornerPinBounds.clampClarityOpacity(opacity)
        apply(next)
    }

    public func setHideOnCompactBoardsEnabled(_ enabled: Bool) {
        var next = snapshot
        next.hideOnCompactBoardsEnabled = enabled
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

    private func apply(_ candidate: BerylCornerPinPreferencesSnapshot) {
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

public struct BerylCornerPinErrorBannerView: View {
    public let error: BerylCornerPinPreferencesError
    public let onDismiss: () -> Void

    public init(error: BerylCornerPinPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved beryl corner pin settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save beryl corner pin settings: \(reason)"
        }
    }
}

public struct BerylCornerPinCardView: View {
    @ObservedObject public var controller: BerylCornerPinPreferencesController

    public init(controller: BerylCornerPinPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Beryl Corner Pin")
                .font(.headline)

            if let error = controller.error {
                BerylCornerPinErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Pin Shape",
                selection: Binding(
                    get: { controller.snapshot.pinShape },
                    set: { controller.setPinShape($0) }
                )
            ) {
                ForEach(BerylPinShape.allCases) { shape in
                    Text(shape.displayName).tag(shape)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Pin Size: \(String(format: "%.0fpt", controller.snapshot.pinSizePoints))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.pinSizePoints },
                        set: { controller.setPinSizePoints($0) }
                    ),
                    in: BerylCornerPinBounds.minPinSizePoints...BerylCornerPinBounds.maxPinSizePoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Clarity Opacity: \(Int((controller.snapshot.clarityOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.clarityOpacity },
                        set: { controller.setClarityOpacity($0) }
                    ),
                    in: BerylCornerPinBounds.minClarityOpacity...BerylCornerPinBounds.maxClarityOpacity
                )
            }

            Toggle(
                "Hide on Compact Boards",
                isOn: Binding(
                    get: { controller.snapshot.hideOnCompactBoardsEnabled },
                    set: { controller.setHideOnCompactBoardsEnabled($0) }
                )
            )

            Button("Reset Pin Defaults") {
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
