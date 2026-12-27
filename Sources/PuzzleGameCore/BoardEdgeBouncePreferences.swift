import Foundation

public enum BoardEdgeBounceBounds {
    public static let minIntensityPercent: Int = 10
    public static let maxIntensityPercent: Int = 100
    public static let defaultIntensityPercent: Int = 60
    public static let minDurationMs: Int = 60
    public static let maxDurationMs: Int = 300
    public static let defaultDurationMs: Int = 140

    public static func isValidIntensityPercent(_ value: Int) -> Bool {
        value >= minIntensityPercent && value <= maxIntensityPercent
    }

    public static func clampIntensityPercent(_ value: Int) -> Int {
        Swift.min(maxIntensityPercent, Swift.max(minIntensityPercent, value))
    }

    public static func isValidDurationMs(_ value: Int) -> Bool {
        value >= minDurationMs && value <= maxDurationMs
    }

    public static func clampDurationMs(_ value: Int) -> Int {
        Swift.min(maxDurationMs, Swift.max(minDurationMs, value))
    }
}

public enum BoardEdgeBounceStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case subtle
    case snappy

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .snappy:
            return "Snappy"
        }
    }
}

public struct BoardEdgeBouncePreferencesSnapshot: Codable, Equatable, Sendable {
    public let style: BoardEdgeBounceStyle
    public let intensityPercent: Int
    public let durationMs: Int
    public let playBumpHaptic: Bool
    public let flashBlockedBorder: Bool

    public init(
        style: BoardEdgeBounceStyle = .subtle,
        intensityPercent: Int = BoardEdgeBounceBounds.defaultIntensityPercent,
        durationMs: Int = BoardEdgeBounceBounds.defaultDurationMs,
        playBumpHaptic: Bool = true,
        flashBlockedBorder: Bool = true
    ) {
        self.style = style
        self.intensityPercent = BoardEdgeBounceBounds.clampIntensityPercent(intensityPercent)
        self.durationMs = BoardEdgeBounceBounds.clampDurationMs(durationMs)
        self.playBumpHaptic = playBumpHaptic
        self.flashBlockedBorder = flashBlockedBorder
    }

    public static let `default` = BoardEdgeBouncePreferencesSnapshot()

    public func displacementPoints(baseOffset: Double = 10.0) -> Double {
        guard style != .off, baseOffset.isFinite, baseOffset > 0 else {
            return 0
        }
        let styleMultiplier: Double = style == .snappy ? 1.25 : 0.75
        return baseOffset * (Double(intensityPercent) / 100.0) * styleMultiplier
    }

    public func validated() -> BoardEdgeBouncePreferencesSnapshot {
        BoardEdgeBouncePreferencesSnapshot(
            style: style,
            intensityPercent: intensityPercent,
            durationMs: durationMs,
            playBumpHaptic: playBumpHaptic,
            flashBlockedBorder: flashBlockedBorder
        )
    }

    private enum CodingKeys: String, CodingKey {
        case style
        case intensityPercent
        case durationMs
        case playBumpHaptic
        case flashBlockedBorder
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let style = try container.decodeIfPresent(BoardEdgeBounceStyle.self, forKey: .style) ?? .subtle
        let intensity = try container.decodeIfPresent(Int.self, forKey: .intensityPercent)
            ?? BoardEdgeBounceBounds.defaultIntensityPercent
        let duration = try container.decodeIfPresent(Int.self, forKey: .durationMs)
            ?? BoardEdgeBounceBounds.defaultDurationMs
        let haptic = try container.decodeIfPresent(Bool.self, forKey: .playBumpHaptic) ?? true
        let flash = try container.decodeIfPresent(Bool.self, forKey: .flashBlockedBorder) ?? true

        guard BoardEdgeBounceBounds.isValidIntensityPercent(intensity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .intensityPercent,
                in: container,
                debugDescription: "intensityPercent out of bounds"
            )
        }
        guard BoardEdgeBounceBounds.isValidDurationMs(duration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .durationMs,
                in: container,
                debugDescription: "durationMs out of bounds"
            )
        }

        self.init(
            style: style,
            intensityPercent: intensity,
            durationMs: duration,
            playBumpHaptic: haptic,
            flashBlockedBorder: flash
        )
    }
}

public enum BoardEdgeBouncePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved edge bounce settings could not be read."
        case .saveFailed(let detail):
            return "Could not save edge bounce settings: \(detail)"
        }
    }
}

public protocol BoardEdgeBouncePreferencesStore: AnyObject {
    func load() -> Result<BoardEdgeBouncePreferencesSnapshot?, BoardEdgeBouncePreferencesError>
    func save(_ snapshot: BoardEdgeBouncePreferencesSnapshot) -> Result<Void, BoardEdgeBouncePreferencesError>
    func clear() -> Result<Void, BoardEdgeBouncePreferencesError>
}

public final class InMemoryBoardEdgeBouncePreferencesStore: BoardEdgeBouncePreferencesStore {
    public private(set) var stored: BoardEdgeBouncePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: BoardEdgeBouncePreferencesError?
    public var nextSaveError: BoardEdgeBouncePreferencesError?
    public var nextClearError: BoardEdgeBouncePreferencesError?

    public init(initial: BoardEdgeBouncePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<BoardEdgeBouncePreferencesSnapshot?, BoardEdgeBouncePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: BoardEdgeBouncePreferencesSnapshot) -> Result<Void, BoardEdgeBouncePreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, BoardEdgeBouncePreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsBoardEdgeBouncePreferencesStore: BoardEdgeBouncePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.boardEdgeBouncePreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsBoardEdgeBouncePreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<BoardEdgeBouncePreferencesSnapshot?, BoardEdgeBouncePreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(BoardEdgeBouncePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: BoardEdgeBouncePreferencesSnapshot) -> Result<Void, BoardEdgeBouncePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, BoardEdgeBouncePreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class BoardEdgeBouncePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BoardEdgeBouncePreferencesSnapshot
    @Published public private(set) var error: BoardEdgeBouncePreferencesError?

    private let store: BoardEdgeBouncePreferencesStore

    public init(store: BoardEdgeBouncePreferencesStore = InMemoryBoardEdgeBouncePreferencesStore()) {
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
    public func setStyle(_ style: BoardEdgeBounceStyle) -> Bool {
        apply(
            BoardEdgeBouncePreferencesSnapshot(
                style: style,
                intensityPercent: snapshot.intensityPercent,
                durationMs: snapshot.durationMs,
                playBumpHaptic: snapshot.playBumpHaptic,
                flashBlockedBorder: snapshot.flashBlockedBorder
            )
        )
    }

    @discardableResult
    public func setIntensityPercent(_ percent: Int) -> Bool {
        apply(
            BoardEdgeBouncePreferencesSnapshot(
                style: snapshot.style,
                intensityPercent: percent,
                durationMs: snapshot.durationMs,
                playBumpHaptic: snapshot.playBumpHaptic,
                flashBlockedBorder: snapshot.flashBlockedBorder
            )
        )
    }

    @discardableResult
    public func setDurationMs(_ ms: Int) -> Bool {
        apply(
            BoardEdgeBouncePreferencesSnapshot(
                style: snapshot.style,
                intensityPercent: snapshot.intensityPercent,
                durationMs: ms,
                playBumpHaptic: snapshot.playBumpHaptic,
                flashBlockedBorder: snapshot.flashBlockedBorder
            )
        )
    }

    @discardableResult
    public func setPlayBumpHaptic(_ enabled: Bool) -> Bool {
        apply(
            BoardEdgeBouncePreferencesSnapshot(
                style: snapshot.style,
                intensityPercent: snapshot.intensityPercent,
                durationMs: snapshot.durationMs,
                playBumpHaptic: enabled,
                flashBlockedBorder: snapshot.flashBlockedBorder
            )
        )
    }

    @discardableResult
    public func setFlashBlockedBorder(_ enabled: Bool) -> Bool {
        apply(
            BoardEdgeBouncePreferencesSnapshot(
                style: snapshot.style,
                intensityPercent: snapshot.intensityPercent,
                durationMs: snapshot.durationMs,
                playBumpHaptic: snapshot.playBumpHaptic,
                flashBlockedBorder: enabled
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

    private func apply(_ candidate: BoardEdgeBouncePreferencesSnapshot) -> Bool {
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

public struct BoardEdgeBouncePreferencesErrorBannerView: View {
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

public struct BoardEdgeBouncePreferencesCardView: View {
    @ObservedObject public var controller: BoardEdgeBouncePreferencesController

    public init(controller: BoardEdgeBouncePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                BoardEdgeBouncePreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Edge Bounce Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { _ = controller.setStyle($0) }
                )
            ) {
                ForEach(BoardEdgeBounceStyle.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Intensity: \(controller.snapshot.intensityPercent)%",
                value: Binding(
                    get: { controller.snapshot.intensityPercent },
                    set: { _ = controller.setIntensityPercent($0) }
                ),
                in: BoardEdgeBounceBounds.minIntensityPercent...BoardEdgeBounceBounds.maxIntensityPercent,
                step: 10
            )
            .disabled(controller.snapshot.style == .off)
            Stepper(
                "Duration: \(controller.snapshot.durationMs)ms",
                value: Binding(
                    get: { controller.snapshot.durationMs },
                    set: { _ = controller.setDurationMs($0) }
                ),
                in: BoardEdgeBounceBounds.minDurationMs...BoardEdgeBounceBounds.maxDurationMs,
                step: 20
            )
            .disabled(controller.snapshot.style == .off)
            Toggle(
                "Play Bump Haptic",
                isOn: Binding(
                    get: { controller.snapshot.playBumpHaptic },
                    set: { _ = controller.setPlayBumpHaptic($0) }
                )
            )
            .disabled(controller.snapshot.style == .off)
            Toggle(
                "Flash Blocked Border",
                isOn: Binding(
                    get: { controller.snapshot.flashBlockedBorder },
                    set: { _ = controller.setFlashBlockedBorder($0) }
                )
            )
            .disabled(controller.snapshot.style == .off)
        }
    }
}
#endif
