import Foundation

public enum ZirconHintStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case arrow
    case outline
    case shimmer

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .arrow:
            return "Arrow"
        case .outline:
            return "Outline"
        case .shimmer:
            return "Shimmer"
        }
    }

    public var opacityMultiplier: Double {
        switch self {
        case .arrow:
            return 1.0
        case .outline:
            return 0.9
        case .shimmer:
            return 1.1
        }
    }
}

public enum ZirconMoveHintBounds {
    public static let minRevealDelay: Double = 0.0
    public static let maxRevealDelay: Double = 10.0
    public static let defaultRevealDelay: Double = 2.0

    public static let minArrowOpacity: Double = 0.1
    public static let maxArrowOpacity: Double = 1.0
    public static let defaultArrowOpacity: Double = 0.85
    public static let maxEffectiveOpacity: Double = 1.0

    public static let minIdleSeconds: Double = 0.0
    public static let maxIdleSeconds: Double = 60.0

    public static let defaultHintStyle: ZirconHintStyle = .arrow
    public static let defaultAutoFadeEnabled: Bool = true

    public static func isValidRevealDelay(_ value: Double) -> Bool {
        value.isFinite && value >= minRevealDelay && value <= maxRevealDelay
    }

    public static func clampRevealDelay(_ value: Double) -> Double {
        guard value.isFinite else { return defaultRevealDelay }
        let clamped = min(max(value, minRevealDelay), maxRevealDelay)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidArrowOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minArrowOpacity && value <= maxArrowOpacity
    }

    public static func clampArrowOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultArrowOpacity }
        let clamped = min(max(value, minArrowOpacity), maxArrowOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct ZirconMoveHintPreferencesSnapshot: Codable, Equatable, Sendable {
    public var hintStyle: ZirconHintStyle
    public var revealDelay: Double
    public var arrowOpacity: Double
    public var autoFadeEnabled: Bool

    public static let `default` = ZirconMoveHintPreferencesSnapshot(
        hintStyle: ZirconMoveHintBounds.defaultHintStyle,
        revealDelay: ZirconMoveHintBounds.defaultRevealDelay,
        arrowOpacity: ZirconMoveHintBounds.defaultArrowOpacity,
        autoFadeEnabled: ZirconMoveHintBounds.defaultAutoFadeEnabled
    )

    public init(
        hintStyle: ZirconHintStyle = ZirconMoveHintBounds.defaultHintStyle,
        revealDelay: Double = ZirconMoveHintBounds.defaultRevealDelay,
        arrowOpacity: Double = ZirconMoveHintBounds.defaultArrowOpacity,
        autoFadeEnabled: Bool = ZirconMoveHintBounds.defaultAutoFadeEnabled
    ) {
        self.hintStyle = hintStyle
        self.revealDelay = ZirconMoveHintBounds.clampRevealDelay(revealDelay)
        self.arrowOpacity = ZirconMoveHintBounds.clampArrowOpacity(arrowOpacity)
        self.autoFadeEnabled = autoFadeEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case hintStyle
        case revealDelay
        case arrowOpacity
        case autoFadeEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(ZirconHintStyle.self, forKey: .hintStyle)
        let decodedDelay = try container.decode(Double.self, forKey: .revealDelay)
        let decodedOpacity = try container.decode(Double.self, forKey: .arrowOpacity)
        let decodedAutoFade = try container.decode(Bool.self, forKey: .autoFadeEnabled)

        guard ZirconMoveHintBounds.isValidRevealDelay(decodedDelay) else {
            throw DecodingError.dataCorruptedError(
                forKey: .revealDelay,
                in: container,
                debugDescription: "revealDelay must be finite and within [0.0, 10.0]."
            )
        }
        guard ZirconMoveHintBounds.isValidArrowOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .arrowOpacity,
                in: container,
                debugDescription: "arrowOpacity must be finite and within [0.1, 1.0]."
            )
        }

        self.hintStyle = decodedStyle
        self.revealDelay = decodedDelay == 0.0 ? 0.0 : decodedDelay
        self.arrowOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.autoFadeEnabled = decodedAutoFade
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(hintStyle, forKey: .hintStyle)
        try container.encode(revealDelay == 0.0 ? 0.0 : revealDelay, forKey: .revealDelay)
        try container.encode(arrowOpacity == 0.0 ? 0.0 : arrowOpacity, forKey: .arrowOpacity)
        try container.encode(autoFadeEnabled, forKey: .autoFadeEnabled)
    }

    public func shouldShowHint(idleSeconds: Double, isReduceMotionActive: Bool) -> Bool {
        if idleSeconds == .infinity {
            return true
        }
        guard idleSeconds.isFinite else {
            return false
        }
        let safeIdle = idleSeconds == 0.0 ? 0.0 : min(max(idleSeconds, ZirconMoveHintBounds.minIdleSeconds), ZirconMoveHintBounds.maxIdleSeconds)
        let requiredDelay = ZirconMoveHintBounds.clampRevealDelay(revealDelay)
        if isReduceMotionActive && hintStyle == .shimmer {
            return safeIdle >= requiredDelay
        }
        return safeIdle >= requiredDelay
    }

    public func effectiveHintOpacity(idleSeconds: Double, isReduceMotionActive: Bool) -> Double {
        guard shouldShowHint(idleSeconds: idleSeconds, isReduceMotionActive: isReduceMotionActive) else {
            return 0.0
        }
        let baseOpacity = ZirconMoveHintBounds.clampArrowOpacity(arrowOpacity)
        let multiplier = (isReduceMotionActive && hintStyle == .shimmer) ? 1.0 : hintStyle.opacityMultiplier
        let fadeFactor: Double
        if autoFadeEnabled {
            let safeIdle: Double
            if idleSeconds == .infinity {
                safeIdle = ZirconMoveHintBounds.maxIdleSeconds
            } else {
                safeIdle = min(max(idleSeconds, 0.0), ZirconMoveHintBounds.maxIdleSeconds)
            }
            let elapsedPastDelay = max(safeIdle - ZirconMoveHintBounds.clampRevealDelay(revealDelay), 0.0)
            fadeFactor = elapsedPastDelay > 10.0 ? 0.65 : 1.0
        } else {
            fadeFactor = 1.0
        }
        let raw = baseOpacity * multiplier * fadeFactor
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, ZirconMoveHintBounds.maxEffectiveOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum ZirconMoveHintPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved move hint preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save move hint preferences: \(reason)"
        }
    }
}

public protocol ZirconMoveHintPreferencesStore: Sendable {
    func load() -> Result<ZirconMoveHintPreferencesSnapshot, ZirconMoveHintPreferencesError>
    func save(_ snapshot: ZirconMoveHintPreferencesSnapshot) -> Result<Void, ZirconMoveHintPreferencesError>
    func clear() -> Result<Void, ZirconMoveHintPreferencesError>
}

public final class UserDefaultsZirconMoveHintPreferencesStore: ZirconMoveHintPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.zirconMoveHintPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsZirconMoveHintPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<ZirconMoveHintPreferencesSnapshot, ZirconMoveHintPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(ZirconMoveHintPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: ZirconMoveHintPreferencesSnapshot) -> Result<Void, ZirconMoveHintPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, ZirconMoveHintPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryZirconMoveHintPreferencesStore: ZirconMoveHintPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: ZirconMoveHintPreferencesSnapshot?
    private var forcedLoadError: ZirconMoveHintPreferencesError?
    private var forcedSaveError: ZirconMoveHintPreferencesError?

    public init(initialSnapshot: ZirconMoveHintPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: ZirconMoveHintPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: ZirconMoveHintPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<ZirconMoveHintPreferencesSnapshot, ZirconMoveHintPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: ZirconMoveHintPreferencesSnapshot) -> Result<Void, ZirconMoveHintPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, ZirconMoveHintPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        snapshot = nil
        return .success(())
    }
}

#if canImport(Combine) && canImport(SwiftUI)
import Combine
import SwiftUI

@MainActor
public final class ZirconMoveHintPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ZirconMoveHintPreferencesSnapshot
    @Published public private(set) var error: ZirconMoveHintPreferencesError?

    private let store: ZirconMoveHintPreferencesStore

    public init(store: ZirconMoveHintPreferencesStore = UserDefaultsZirconMoveHintPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setHintStyle(_ style: ZirconHintStyle) {
        var next = snapshot
        next.hintStyle = style
        persist(next)
    }

    public func setRevealDelay(_ delay: Double) {
        var next = snapshot
        next.revealDelay = ZirconMoveHintBounds.clampRevealDelay(delay)
        persist(next)
    }

    public func setArrowOpacity(_ opacity: Double) {
        var next = snapshot
        next.arrowOpacity = ZirconMoveHintBounds.clampArrowOpacity(opacity)
        persist(next)
    }

    public func setAutoFadeEnabled(_ enabled: Bool) {
        var next = snapshot
        next.autoFadeEnabled = enabled
        persist(next)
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

    private func persist(_ next: ZirconMoveHintPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct ZirconMoveHintErrorBannerView: View {
    public let error: ZirconMoveHintPreferencesError
    public let onDismiss: () -> Void

    public init(error: ZirconMoveHintPreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(8)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

public struct ZirconMoveHintPreferencesCardView: View {
    @ObservedObject public var controller: ZirconMoveHintPreferencesController

    public init(controller: ZirconMoveHintPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Move Hints")
                .font(.headline)

            if let error = controller.error {
                ZirconMoveHintErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Style",
                selection: Binding(
                    get: { controller.snapshot.hintStyle },
                    set: { controller.setHintStyle($0) }
                )
            ) {
                ForEach(ZirconHintStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Reveal Delay: %.1fs", controller.snapshot.revealDelay))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.revealDelay },
                        set: { controller.setRevealDelay($0) }
                    ),
                    in: ZirconMoveHintBounds.minRevealDelay...ZirconMoveHintBounds.maxRevealDelay
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Opacity: \(Int((controller.snapshot.arrowOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.arrowOpacity },
                        set: { controller.setArrowOpacity($0) }
                    ),
                    in: ZirconMoveHintBounds.minArrowOpacity...ZirconMoveHintBounds.maxArrowOpacity
                )
            }

            Toggle(
                "Auto-Fade After Delay",
                isOn: Binding(
                    get: { controller.snapshot.autoFadeEnabled },
                    set: { controller.setAutoFadeEnabled($0) }
                )
            )

            Button("Reset to Default") {
                controller.reset()
            }
            .font(.subheadline)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
