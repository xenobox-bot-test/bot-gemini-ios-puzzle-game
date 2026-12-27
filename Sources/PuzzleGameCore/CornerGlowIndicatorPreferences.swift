import Foundation

public enum CornerGlowIndicatorBounds {
    public static let minHoldMoves: Int = 1
    public static let maxHoldMoves: Int = 20
    public static let defaultHoldMoves: Int = 3

    public static let minOpacityPercent: Int = 20
    public static let maxOpacityPercent: Int = 100
    public static let defaultOpacityPercent: Int = 65

    public static func isValidHoldMoves(_ value: Int) -> Bool {
        value >= minHoldMoves && value <= maxHoldMoves
    }

    public static func clampHoldMoves(_ value: Int) -> Int {
        Swift.min(maxHoldMoves, Swift.max(minHoldMoves, value))
    }

    public static func isValidOpacityPercent(_ value: Int) -> Bool {
        value >= minOpacityPercent && value <= maxOpacityPercent
    }

    public static func clampOpacityPercent(_ value: Int) -> Int {
        Swift.min(maxOpacityPercent, Swift.max(minOpacityPercent, value))
    }
}

public enum CornerGlowIndicatorStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case ring
    case softGlow
    case cornerDot

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .ring:
            return "Outline Ring"
        case .softGlow:
            return "Soft Glow"
        case .cornerDot:
            return "Corner Dot"
        }
    }
}

public struct CornerGlowIndicatorPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let style: CornerGlowIndicatorStyle
    public let minHoldMoves: Int
    public let opacityPercent: Int
    public let pulseOnCornerExit: Bool

    public init(
        isEnabled: Bool = true,
        style: CornerGlowIndicatorStyle = .softGlow,
        minHoldMoves: Int = CornerGlowIndicatorBounds.defaultHoldMoves,
        opacityPercent: Int = CornerGlowIndicatorBounds.defaultOpacityPercent,
        pulseOnCornerExit: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.minHoldMoves = CornerGlowIndicatorBounds.clampHoldMoves(minHoldMoves)
        self.opacityPercent = CornerGlowIndicatorBounds.clampOpacityPercent(opacityPercent)
        self.pulseOnCornerExit = pulseOnCornerExit
    }

    public static let `default` = CornerGlowIndicatorPreferencesSnapshot()

    public func isVisible(consecutiveCornerMoves: Int) -> Bool {
        guard isEnabled, consecutiveCornerMoves >= 0 else {
            return false
        }
        return consecutiveCornerMoves >= minHoldMoves
    }

    public func resolvedOpacity(consecutiveCornerMoves: Double) -> Double {
        guard isEnabled, consecutiveCornerMoves.isFinite, consecutiveCornerMoves >= Double(minHoldMoves) else {
            return 0
        }
        let base = Double(opacityPercent) / 100.0
        guard base.isFinite else {
            return 0
        }
        return Swift.min(1.0, Swift.max(0.0, base))
    }

    public func validated() -> CornerGlowIndicatorPreferencesSnapshot {
        CornerGlowIndicatorPreferencesSnapshot(
            isEnabled: isEnabled,
            style: style,
            minHoldMoves: minHoldMoves,
            opacityPercent: opacityPercent,
            pulseOnCornerExit: pulseOnCornerExit
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case style
        case minHoldMoves
        case opacityPercent
        case pulseOnCornerExit
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let style = try container.decode(CornerGlowIndicatorStyle.self, forKey: .style)
        let minHoldMoves = try container.decode(Int.self, forKey: .minHoldMoves)
        let opacityPercent = try container.decode(Int.self, forKey: .opacityPercent)
        let pulseOnCornerExit = try container.decode(Bool.self, forKey: .pulseOnCornerExit)

        guard CornerGlowIndicatorBounds.isValidHoldMoves(minHoldMoves) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minHoldMoves,
                in: container,
                debugDescription: "minHoldMoves out of range"
            )
        }
        guard CornerGlowIndicatorBounds.isValidOpacityPercent(opacityPercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .opacityPercent,
                in: container,
                debugDescription: "opacityPercent out of range"
            )
        }

        self.isEnabled = isEnabled
        self.style = style
        self.minHoldMoves = minHoldMoves
        self.opacityPercent = opacityPercent
        self.pulseOnCornerExit = pulseOnCornerExit
    }
}

public enum CornerGlowIndicatorPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved corner glow indicator preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save corner glow indicator preferences: \(reason)"
        }
    }
}

public protocol CornerGlowIndicatorPreferencesStore: AnyObject {
    func load() -> Result<CornerGlowIndicatorPreferencesSnapshot?, CornerGlowIndicatorPreferencesError>
    func save(_ snapshot: CornerGlowIndicatorPreferencesSnapshot) -> Result<Void, CornerGlowIndicatorPreferencesError>
    func clear() -> Result<Void, CornerGlowIndicatorPreferencesError>
}

public final class InMemoryCornerGlowIndicatorPreferencesStore: CornerGlowIndicatorPreferencesStore {
    private var stored: CornerGlowIndicatorPreferencesSnapshot?
    public var nextLoadError: CornerGlowIndicatorPreferencesError?
    public var nextSaveError: CornerGlowIndicatorPreferencesError?
    public var nextClearError: CornerGlowIndicatorPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: CornerGlowIndicatorPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<CornerGlowIndicatorPreferencesSnapshot?, CornerGlowIndicatorPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: CornerGlowIndicatorPreferencesSnapshot) -> Result<Void, CornerGlowIndicatorPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, CornerGlowIndicatorPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsCornerGlowIndicatorPreferencesStore: CornerGlowIndicatorPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.cornerGlowIndicatorPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsCornerGlowIndicatorPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<CornerGlowIndicatorPreferencesSnapshot?, CornerGlowIndicatorPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(CornerGlowIndicatorPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: CornerGlowIndicatorPreferencesSnapshot) -> Result<Void, CornerGlowIndicatorPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, CornerGlowIndicatorPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class CornerGlowIndicatorPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: CornerGlowIndicatorPreferencesSnapshot
    @Published public private(set) var error: CornerGlowIndicatorPreferencesError?

    private let store: CornerGlowIndicatorPreferencesStore

    public init(store: CornerGlowIndicatorPreferencesStore = UserDefaultsCornerGlowIndicatorPreferencesStore()) {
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
        apply(CornerGlowIndicatorPreferencesSnapshot(
            isEnabled: value,
            style: snapshot.style,
            minHoldMoves: snapshot.minHoldMoves,
            opacityPercent: snapshot.opacityPercent,
            pulseOnCornerExit: snapshot.pulseOnCornerExit
        ))
    }

    @discardableResult
    public func setStyle(_ value: CornerGlowIndicatorStyle) -> Bool {
        apply(CornerGlowIndicatorPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: value,
            minHoldMoves: snapshot.minHoldMoves,
            opacityPercent: snapshot.opacityPercent,
            pulseOnCornerExit: snapshot.pulseOnCornerExit
        ))
    }

    @discardableResult
    public func setMinHoldMoves(_ value: Int) -> Bool {
        apply(CornerGlowIndicatorPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            minHoldMoves: value,
            opacityPercent: snapshot.opacityPercent,
            pulseOnCornerExit: snapshot.pulseOnCornerExit
        ))
    }

    @discardableResult
    public func setOpacityPercent(_ value: Int) -> Bool {
        apply(CornerGlowIndicatorPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            minHoldMoves: snapshot.minHoldMoves,
            opacityPercent: value,
            pulseOnCornerExit: snapshot.pulseOnCornerExit
        ))
    }

    @discardableResult
    public func setPulseOnCornerExit(_ value: Bool) -> Bool {
        apply(CornerGlowIndicatorPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            minHoldMoves: snapshot.minHoldMoves,
            opacityPercent: snapshot.opacityPercent,
            pulseOnCornerExit: value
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

    private func apply(_ candidate: CornerGlowIndicatorPreferencesSnapshot) -> Bool {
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

public struct CornerGlowIndicatorPreferencesErrorBannerView: View {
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

public struct CornerGlowIndicatorPreferencesCardView: View {
    @ObservedObject private var controller: CornerGlowIndicatorPreferencesController

    public init(controller: CornerGlowIndicatorPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Corner Glow Indicator")
                .font(.headline)

            if let error = controller.error {
                CornerGlowIndicatorPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Show Corner Glow",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Glow Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { controller.setStyle($0) }
                )
            ) {
                ForEach(CornerGlowIndicatorStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.minHoldMoves },
                    set: { controller.setMinHoldMoves($0) }
                ),
                in: CornerGlowIndicatorBounds.minHoldMoves...CornerGlowIndicatorBounds.maxHoldMoves
            ) {
                Text("Min Hold Moves: \(controller.snapshot.minHoldMoves)")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.opacityPercent },
                    set: { controller.setOpacityPercent($0) }
                ),
                in: CornerGlowIndicatorBounds.minOpacityPercent...CornerGlowIndicatorBounds.maxOpacityPercent,
                step: 5
            ) {
                Text("Glow Opacity: \(controller.snapshot.opacityPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Pulse on Corner Exit",
                isOn: Binding(
                    get: { controller.snapshot.pulseOnCornerExit },
                    set: { controller.setPulseOnCornerExit($0) }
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
