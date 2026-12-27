import Foundation

public enum SwipePreviewLineBounds {
    public static let minOpacityPercent: Int = 15
    public static let maxOpacityPercent: Int = 90
    public static let defaultOpacityPercent: Int = 55
    public static let minLengthPoints: Int = 20
    public static let maxLengthPoints: Int = 120
    public static let defaultLengthPoints: Int = 60

    public static func isValidOpacityPercent(_ value: Int) -> Bool {
        value >= minOpacityPercent && value <= maxOpacityPercent
    }

    public static func clampOpacityPercent(_ value: Int) -> Int {
        Swift.min(maxOpacityPercent, Swift.max(minOpacityPercent, value))
    }

    public static func isValidLengthPoints(_ value: Int) -> Bool {
        value >= minLengthPoints && value <= maxLengthPoints
    }

    public static func clampLengthPoints(_ value: Int) -> Int {
        Swift.min(maxLengthPoints, Swift.max(minLengthPoints, value))
    }
}

public enum SwipePreviewLineStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case arrow
    case subtleLine

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .arrow:
            return "Arrow"
        case .subtleLine:
            return "Subtle Line"
        }
    }
}

public struct SwipePreviewLinePreferencesSnapshot: Codable, Equatable, Sendable {
    public let style: SwipePreviewLineStyle
    public let opacityPercent: Int
    public let lengthPoints: Int
    public let snapToCardinalAxis: Bool
    public let fadeOnRelease: Bool

    public init(
        style: SwipePreviewLineStyle = .arrow,
        opacityPercent: Int = SwipePreviewLineBounds.defaultOpacityPercent,
        lengthPoints: Int = SwipePreviewLineBounds.defaultLengthPoints,
        snapToCardinalAxis: Bool = true,
        fadeOnRelease: Bool = true
    ) {
        self.style = style
        self.opacityPercent = SwipePreviewLineBounds.clampOpacityPercent(opacityPercent)
        self.lengthPoints = SwipePreviewLineBounds.clampLengthPoints(lengthPoints)
        self.snapToCardinalAxis = snapToCardinalAxis
        self.fadeOnRelease = fadeOnRelease
    }

    public static let `default` = SwipePreviewLinePreferencesSnapshot()

    public func clampedDrawLength(dragDistance: Double) -> Double {
        guard style != .off, dragDistance.isFinite, dragDistance > 0 else {
            return 0
        }
        return Swift.min(Double(lengthPoints), dragDistance)
    }

    public func validated() -> SwipePreviewLinePreferencesSnapshot {
        SwipePreviewLinePreferencesSnapshot(
            style: style,
            opacityPercent: opacityPercent,
            lengthPoints: lengthPoints,
            snapToCardinalAxis: snapToCardinalAxis,
            fadeOnRelease: fadeOnRelease
        )
    }

    private enum CodingKeys: String, CodingKey {
        case style
        case opacityPercent
        case lengthPoints
        case snapToCardinalAxis
        case fadeOnRelease
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let style = try container.decodeIfPresent(SwipePreviewLineStyle.self, forKey: .style) ?? .arrow
        let opacity = try container.decodeIfPresent(Int.self, forKey: .opacityPercent)
            ?? SwipePreviewLineBounds.defaultOpacityPercent
        let length = try container.decodeIfPresent(Int.self, forKey: .lengthPoints)
            ?? SwipePreviewLineBounds.defaultLengthPoints
        let snap = try container.decodeIfPresent(Bool.self, forKey: .snapToCardinalAxis) ?? true
        let fade = try container.decodeIfPresent(Bool.self, forKey: .fadeOnRelease) ?? true

        guard SwipePreviewLineBounds.isValidOpacityPercent(opacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .opacityPercent,
                in: container,
                debugDescription: "opacityPercent out of bounds"
            )
        }
        guard SwipePreviewLineBounds.isValidLengthPoints(length) else {
            throw DecodingError.dataCorruptedError(
                forKey: .lengthPoints,
                in: container,
                debugDescription: "lengthPoints out of bounds"
            )
        }

        self.init(
            style: style,
            opacityPercent: opacity,
            lengthPoints: length,
            snapToCardinalAxis: snap,
            fadeOnRelease: fade
        )
    }
}

public enum SwipePreviewLinePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved swipe preview line settings could not be read."
        case .saveFailed(let detail):
            return "Could not save swipe preview line settings: \(detail)"
        }
    }
}

public protocol SwipePreviewLinePreferencesStore: AnyObject {
    func load() -> Result<SwipePreviewLinePreferencesSnapshot?, SwipePreviewLinePreferencesError>
    func save(_ snapshot: SwipePreviewLinePreferencesSnapshot) -> Result<Void, SwipePreviewLinePreferencesError>
    func clear() -> Result<Void, SwipePreviewLinePreferencesError>
}

public final class InMemorySwipePreviewLinePreferencesStore: SwipePreviewLinePreferencesStore {
    public private(set) var stored: SwipePreviewLinePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: SwipePreviewLinePreferencesError?
    public var nextSaveError: SwipePreviewLinePreferencesError?
    public var nextClearError: SwipePreviewLinePreferencesError?

    public init(initial: SwipePreviewLinePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<SwipePreviewLinePreferencesSnapshot?, SwipePreviewLinePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: SwipePreviewLinePreferencesSnapshot) -> Result<Void, SwipePreviewLinePreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, SwipePreviewLinePreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsSwipePreviewLinePreferencesStore: SwipePreviewLinePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.swipePreviewLinePreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSwipePreviewLinePreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SwipePreviewLinePreferencesSnapshot?, SwipePreviewLinePreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(SwipePreviewLinePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SwipePreviewLinePreferencesSnapshot) -> Result<Void, SwipePreviewLinePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SwipePreviewLinePreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class SwipePreviewLinePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SwipePreviewLinePreferencesSnapshot
    @Published public private(set) var error: SwipePreviewLinePreferencesError?

    private let store: SwipePreviewLinePreferencesStore

    public init(store: SwipePreviewLinePreferencesStore = InMemorySwipePreviewLinePreferencesStore()) {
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
    public func setStyle(_ style: SwipePreviewLineStyle) -> Bool {
        apply(
            SwipePreviewLinePreferencesSnapshot(
                style: style,
                opacityPercent: snapshot.opacityPercent,
                lengthPoints: snapshot.lengthPoints,
                snapToCardinalAxis: snapshot.snapToCardinalAxis,
                fadeOnRelease: snapshot.fadeOnRelease
            )
        )
    }

    @discardableResult
    public func setOpacityPercent(_ percent: Int) -> Bool {
        apply(
            SwipePreviewLinePreferencesSnapshot(
                style: snapshot.style,
                opacityPercent: percent,
                lengthPoints: snapshot.lengthPoints,
                snapToCardinalAxis: snapshot.snapToCardinalAxis,
                fadeOnRelease: snapshot.fadeOnRelease
            )
        )
    }

    @discardableResult
    public func setLengthPoints(_ length: Int) -> Bool {
        apply(
            SwipePreviewLinePreferencesSnapshot(
                style: snapshot.style,
                opacityPercent: snapshot.opacityPercent,
                lengthPoints: length,
                snapToCardinalAxis: snapshot.snapToCardinalAxis,
                fadeOnRelease: snapshot.fadeOnRelease
            )
        )
    }

    @discardableResult
    public func setSnapToCardinalAxis(_ enabled: Bool) -> Bool {
        apply(
            SwipePreviewLinePreferencesSnapshot(
                style: snapshot.style,
                opacityPercent: snapshot.opacityPercent,
                lengthPoints: snapshot.lengthPoints,
                snapToCardinalAxis: enabled,
                fadeOnRelease: snapshot.fadeOnRelease
            )
        )
    }

    @discardableResult
    public func setFadeOnRelease(_ enabled: Bool) -> Bool {
        apply(
            SwipePreviewLinePreferencesSnapshot(
                style: snapshot.style,
                opacityPercent: snapshot.opacityPercent,
                lengthPoints: snapshot.lengthPoints,
                snapToCardinalAxis: snapshot.snapToCardinalAxis,
                fadeOnRelease: enabled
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

    private func apply(_ candidate: SwipePreviewLinePreferencesSnapshot) -> Bool {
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

public struct SwipePreviewLinePreferencesErrorBannerView: View {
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

public struct SwipePreviewLinePreferencesCardView: View {
    @ObservedObject public var controller: SwipePreviewLinePreferencesController

    public init(controller: SwipePreviewLinePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                SwipePreviewLinePreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Preview Line Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { _ = controller.setStyle($0) }
                )
            ) {
                ForEach(SwipePreviewLineStyle.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Opacity: \(controller.snapshot.opacityPercent)%",
                value: Binding(
                    get: { controller.snapshot.opacityPercent },
                    set: { _ = controller.setOpacityPercent($0) }
                ),
                in: SwipePreviewLineBounds.minOpacityPercent...SwipePreviewLineBounds.maxOpacityPercent,
                step: 5
            )
            .disabled(controller.snapshot.style == .off)
            Stepper(
                "Length: \(controller.snapshot.lengthPoints)pt",
                value: Binding(
                    get: { controller.snapshot.lengthPoints },
                    set: { _ = controller.setLengthPoints($0) }
                ),
                in: SwipePreviewLineBounds.minLengthPoints...SwipePreviewLineBounds.maxLengthPoints,
                step: 10
            )
            .disabled(controller.snapshot.style == .off)
            Toggle(
                "Snap to Cardinal Axis",
                isOn: Binding(
                    get: { controller.snapshot.snapToCardinalAxis },
                    set: { _ = controller.setSnapToCardinalAxis($0) }
                )
            )
            .disabled(controller.snapshot.style == .off)
            Toggle(
                "Fade on Release",
                isOn: Binding(
                    get: { controller.snapshot.fadeOnRelease },
                    set: { _ = controller.setFadeOnRelease($0) }
                )
            )
            .disabled(controller.snapshot.style == .off)
        }
    }
}
#endif
