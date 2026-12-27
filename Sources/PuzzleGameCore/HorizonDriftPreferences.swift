import Foundation

public enum HorizonDriftBounds {
    public static let minParallaxPoints: Int = 2
    public static let maxParallaxPoints: Int = 24
    public static let defaultParallaxPoints: Int = 10

    public static let minDampingPercent: Int = 20
    public static let maxDampingPercent: Int = 95
    public static let defaultDampingPercent: Int = 65

    public static func isValidParallaxPoints(_ value: Int) -> Bool {
        value >= minParallaxPoints && value <= maxParallaxPoints
    }

    public static func clampParallaxPoints(_ value: Int) -> Int {
        Swift.min(maxParallaxPoints, Swift.max(minParallaxPoints, value))
    }

    public static func isValidDampingPercent(_ value: Int) -> Bool {
        value >= minDampingPercent && value <= maxDampingPercent
    }

    public static func clampDampingPercent(_ value: Int) -> Int {
        Swift.min(maxDampingPercent, Swift.max(minDampingPercent, value))
    }
}

public enum HorizonDriftAxis: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case horizontal
    case vertical
    case both

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .horizontal:
            return "Horizontal Only"
        case .vertical:
            return "Vertical Only"
        case .both:
            return "Both Axes"
        }
    }
}

public struct HorizonDriftOffset: Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct HorizonDriftPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let axis: HorizonDriftAxis
    public let parallaxPoints: Int
    public let dampingPercent: Int
    public let respectReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        axis: HorizonDriftAxis = .both,
        parallaxPoints: Int = HorizonDriftBounds.defaultParallaxPoints,
        dampingPercent: Int = HorizonDriftBounds.defaultDampingPercent,
        respectReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.axis = axis
        self.parallaxPoints = HorizonDriftBounds.clampParallaxPoints(parallaxPoints)
        self.dampingPercent = HorizonDriftBounds.clampDampingPercent(dampingPercent)
        self.respectReduceMotion = respectReduceMotion
    }

    public static let `default` = HorizonDriftPreferencesSnapshot()

    public func offset(tiltX: Double, tiltY: Double, reduceMotionEnabled: Bool) -> HorizonDriftOffset {
        guard isEnabled, !(respectReduceMotion && reduceMotionEnabled) else {
            return HorizonDriftOffset(x: 0, y: 0)
        }
        guard tiltX.isFinite, tiltY.isFinite else {
            return HorizonDriftOffset(x: 0, y: 0)
        }
        let scale = Double(parallaxPoints) * (Double(dampingPercent) / 100.0)
        guard scale.isFinite else {
            return HorizonDriftOffset(x: 0, y: 0)
        }
        let clampedX = Swift.min(1.0, Swift.max(-1.0, tiltX))
        let clampedY = Swift.min(1.0, Swift.max(-1.0, tiltY))
        let rawX = (axis == .vertical) ? 0 : clampedX * scale
        let rawY = (axis == .horizontal) ? 0 : clampedY * scale
        guard rawX.isFinite, rawY.isFinite else {
            return HorizonDriftOffset(x: 0, y: 0)
        }
        return HorizonDriftOffset(
            x: abs(rawX) < 1e-12 ? 0 : rawX,
            y: abs(rawY) < 1e-12 ? 0 : rawY
        )
    }

    public func validated() -> HorizonDriftPreferencesSnapshot {
        HorizonDriftPreferencesSnapshot(
            isEnabled: isEnabled,
            axis: axis,
            parallaxPoints: parallaxPoints,
            dampingPercent: dampingPercent,
            respectReduceMotion: respectReduceMotion
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case axis
        case parallaxPoints
        case dampingPercent
        case respectReduceMotion
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let axis = try container.decode(HorizonDriftAxis.self, forKey: .axis)
        let parallaxPoints = try container.decode(Int.self, forKey: .parallaxPoints)
        let dampingPercent = try container.decode(Int.self, forKey: .dampingPercent)
        let respectReduceMotion = try container.decode(Bool.self, forKey: .respectReduceMotion)

        guard HorizonDriftBounds.isValidParallaxPoints(parallaxPoints) else {
            throw DecodingError.dataCorruptedError(forKey: .parallaxPoints, in: container, debugDescription: "parallaxPoints out of range")
        }
        guard HorizonDriftBounds.isValidDampingPercent(dampingPercent) else {
            throw DecodingError.dataCorruptedError(forKey: .dampingPercent, in: container, debugDescription: "dampingPercent out of range")
        }

        self.isEnabled = isEnabled
        self.axis = axis
        self.parallaxPoints = parallaxPoints
        self.dampingPercent = dampingPercent
        self.respectReduceMotion = respectReduceMotion
    }
}

public enum HorizonDriftPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved horizon drift preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save horizon drift preferences: \(reason)"
        }
    }
}

public protocol HorizonDriftPreferencesStore: AnyObject {
    func load() -> Result<HorizonDriftPreferencesSnapshot?, HorizonDriftPreferencesError>
    func save(_ snapshot: HorizonDriftPreferencesSnapshot) -> Result<Void, HorizonDriftPreferencesError>
    func clear() -> Result<Void, HorizonDriftPreferencesError>
}

public final class InMemoryHorizonDriftPreferencesStore: HorizonDriftPreferencesStore {
    private var stored: HorizonDriftPreferencesSnapshot?
    public var nextLoadError: HorizonDriftPreferencesError?
    public var nextSaveError: HorizonDriftPreferencesError?
    public var nextClearError: HorizonDriftPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: HorizonDriftPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<HorizonDriftPreferencesSnapshot?, HorizonDriftPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: HorizonDriftPreferencesSnapshot) -> Result<Void, HorizonDriftPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, HorizonDriftPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsHorizonDriftPreferencesStore: HorizonDriftPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.horizonDriftPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsHorizonDriftPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<HorizonDriftPreferencesSnapshot?, HorizonDriftPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(HorizonDriftPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: HorizonDriftPreferencesSnapshot) -> Result<Void, HorizonDriftPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, HorizonDriftPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class HorizonDriftPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: HorizonDriftPreferencesSnapshot
    @Published public private(set) var error: HorizonDriftPreferencesError?

    private let store: HorizonDriftPreferencesStore

    public init(store: HorizonDriftPreferencesStore = UserDefaultsHorizonDriftPreferencesStore()) {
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
        apply(HorizonDriftPreferencesSnapshot(
            isEnabled: value,
            axis: snapshot.axis,
            parallaxPoints: snapshot.parallaxPoints,
            dampingPercent: snapshot.dampingPercent,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setAxis(_ value: HorizonDriftAxis) -> Bool {
        apply(HorizonDriftPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            axis: value,
            parallaxPoints: snapshot.parallaxPoints,
            dampingPercent: snapshot.dampingPercent,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setParallaxPoints(_ value: Int) -> Bool {
        apply(HorizonDriftPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            axis: snapshot.axis,
            parallaxPoints: value,
            dampingPercent: snapshot.dampingPercent,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setDampingPercent(_ value: Int) -> Bool {
        apply(HorizonDriftPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            axis: snapshot.axis,
            parallaxPoints: snapshot.parallaxPoints,
            dampingPercent: value,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setRespectReduceMotion(_ value: Bool) -> Bool {
        apply(HorizonDriftPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            axis: snapshot.axis,
            parallaxPoints: snapshot.parallaxPoints,
            dampingPercent: snapshot.dampingPercent,
            respectReduceMotion: value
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

    private func apply(_ candidate: HorizonDriftPreferencesSnapshot) -> Bool {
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

public struct HorizonDriftPreferencesErrorBannerView: View {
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

public struct HorizonDriftPreferencesCardView: View {
    @ObservedObject private var controller: HorizonDriftPreferencesController

    public init(controller: HorizonDriftPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Horizon Drift")
                .font(.headline)

            if let error = controller.error {
                HorizonDriftPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Background Parallax",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Drift Axis",
                selection: Binding(
                    get: { controller.snapshot.axis },
                    set: { controller.setAxis($0) }
                )
            ) {
                ForEach(HorizonDriftAxis.allCases) { axis in
                    Text(axis.displayName).tag(axis)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.parallaxPoints },
                    set: { controller.setParallaxPoints($0) }
                ),
                in: HorizonDriftBounds.minParallaxPoints...HorizonDriftBounds.maxParallaxPoints,
                step: 2
            ) {
                Text("Parallax Range: \(controller.snapshot.parallaxPoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.dampingPercent },
                    set: { controller.setDampingPercent($0) }
                ),
                in: HorizonDriftBounds.minDampingPercent...HorizonDriftBounds.maxDampingPercent,
                step: 5
            ) {
                Text("Motion Damping: \(controller.snapshot.dampingPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Respect Reduce Motion",
                isOn: Binding(
                    get: { controller.snapshot.respectReduceMotion },
                    set: { controller.setRespectReduceMotion($0) }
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
