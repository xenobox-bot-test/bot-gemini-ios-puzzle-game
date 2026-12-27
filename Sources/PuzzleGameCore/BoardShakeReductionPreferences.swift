import Foundation

public enum BoardShakeReductionBounds {
    public static let minAmplitudePercent: Int = 0
    public static let maxAmplitudePercent: Int = 100
    public static let defaultAmplitudePercent: Int = 50
    public static let minMaxEventsPerSecond: Int = 1
    public static let maxMaxEventsPerSecond: Int = 6
    public static let defaultMaxEventsPerSecond: Int = 3

    public static func isValidAmplitudePercent(_ value: Int) -> Bool {
        value >= minAmplitudePercent && value <= maxAmplitudePercent
    }

    public static func clampAmplitudePercent(_ value: Int) -> Int {
        Swift.min(maxAmplitudePercent, Swift.max(minAmplitudePercent, value))
    }

    public static func isValidMaxEventsPerSecond(_ value: Int) -> Bool {
        value >= minMaxEventsPerSecond && value <= maxMaxEventsPerSecond
    }

    public static func clampMaxEventsPerSecond(_ value: Int) -> Int {
        Swift.min(maxMaxEventsPerSecond, Swift.max(minMaxEventsPerSecond, value))
    }
}

public enum BoardShakeReductionLevel: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case full
    case reduced
    case off

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .full:
            return "Full Motion"
        case .reduced:
            return "Reduced Shake"
        case .off:
            return "No Shake"
        }
    }
}

public struct BoardShakeReductionPreferencesSnapshot: Codable, Equatable, Sendable {
    public let level: BoardShakeReductionLevel
    public let amplitudePercent: Int
    public let maxEventsPerSecond: Int
    public let disableOnLowPowerMode: Bool
    public let replaceWithBorderFlash: Bool

    public init(
        level: BoardShakeReductionLevel = .reduced,
        amplitudePercent: Int = BoardShakeReductionBounds.defaultAmplitudePercent,
        maxEventsPerSecond: Int = BoardShakeReductionBounds.defaultMaxEventsPerSecond,
        disableOnLowPowerMode: Bool = true,
        replaceWithBorderFlash: Bool = true
    ) {
        self.level = level
        self.amplitudePercent = BoardShakeReductionBounds.clampAmplitudePercent(amplitudePercent)
        self.maxEventsPerSecond = BoardShakeReductionBounds.clampMaxEventsPerSecond(maxEventsPerSecond)
        self.disableOnLowPowerMode = disableOnLowPowerMode
        self.replaceWithBorderFlash = replaceWithBorderFlash
    }

    public static let `default` = BoardShakeReductionPreferencesSnapshot()

    public func effectiveAmplitude(basePoints: Double, isLowPowerMode: Bool) -> Double {
        guard basePoints.isFinite, basePoints > 0, level != .off else {
            return 0
        }
        if disableOnLowPowerMode && isLowPowerMode {
            return 0
        }
        let scale = level == .full ? 1.0 : 0.5
        return basePoints * (Double(amplitudePercent) / 100.0) * scale
    }

    public func validated() -> BoardShakeReductionPreferencesSnapshot {
        BoardShakeReductionPreferencesSnapshot(
            level: level,
            amplitudePercent: amplitudePercent,
            maxEventsPerSecond: maxEventsPerSecond,
            disableOnLowPowerMode: disableOnLowPowerMode,
            replaceWithBorderFlash: replaceWithBorderFlash
        )
    }

    private enum CodingKeys: String, CodingKey {
        case level
        case amplitudePercent
        case maxEventsPerSecond
        case disableOnLowPowerMode
        case replaceWithBorderFlash
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let level = try container.decodeIfPresent(BoardShakeReductionLevel.self, forKey: .level) ?? .reduced
        let amplitude = try container.decodeIfPresent(Int.self, forKey: .amplitudePercent)
            ?? BoardShakeReductionBounds.defaultAmplitudePercent
        let maxEvents = try container.decodeIfPresent(Int.self, forKey: .maxEventsPerSecond)
            ?? BoardShakeReductionBounds.defaultMaxEventsPerSecond
        let disableLowPower = try container.decodeIfPresent(Bool.self, forKey: .disableOnLowPowerMode) ?? true
        let borderFlash = try container.decodeIfPresent(Bool.self, forKey: .replaceWithBorderFlash) ?? true

        guard BoardShakeReductionBounds.isValidAmplitudePercent(amplitude) else {
            throw DecodingError.dataCorruptedError(
                forKey: .amplitudePercent,
                in: container,
                debugDescription: "amplitudePercent out of bounds"
            )
        }
        guard BoardShakeReductionBounds.isValidMaxEventsPerSecond(maxEvents) else {
            throw DecodingError.dataCorruptedError(
                forKey: .maxEventsPerSecond,
                in: container,
                debugDescription: "maxEventsPerSecond out of bounds"
            )
        }

        self.init(
            level: level,
            amplitudePercent: amplitude,
            maxEventsPerSecond: maxEvents,
            disableOnLowPowerMode: disableLowPower,
            replaceWithBorderFlash: borderFlash
        )
    }
}

public enum BoardShakeReductionPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved shake reduction settings could not be read."
        case .saveFailed(let detail):
            return "Could not save shake reduction settings: \(detail)"
        }
    }
}

public protocol BoardShakeReductionPreferencesStore: AnyObject {
    func load() -> Result<BoardShakeReductionPreferencesSnapshot?, BoardShakeReductionPreferencesError>
    func save(_ snapshot: BoardShakeReductionPreferencesSnapshot) -> Result<Void, BoardShakeReductionPreferencesError>
    func clear() -> Result<Void, BoardShakeReductionPreferencesError>
}

public final class InMemoryBoardShakeReductionPreferencesStore: BoardShakeReductionPreferencesStore {
    public private(set) var stored: BoardShakeReductionPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: BoardShakeReductionPreferencesError?
    public var nextSaveError: BoardShakeReductionPreferencesError?
    public var nextClearError: BoardShakeReductionPreferencesError?

    public init(initial: BoardShakeReductionPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<BoardShakeReductionPreferencesSnapshot?, BoardShakeReductionPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: BoardShakeReductionPreferencesSnapshot) -> Result<Void, BoardShakeReductionPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, BoardShakeReductionPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsBoardShakeReductionPreferencesStore: BoardShakeReductionPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.boardShakeReductionPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsBoardShakeReductionPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<BoardShakeReductionPreferencesSnapshot?, BoardShakeReductionPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(BoardShakeReductionPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: BoardShakeReductionPreferencesSnapshot) -> Result<Void, BoardShakeReductionPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, BoardShakeReductionPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class BoardShakeReductionPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BoardShakeReductionPreferencesSnapshot
    @Published public private(set) var error: BoardShakeReductionPreferencesError?

    private let store: BoardShakeReductionPreferencesStore

    public init(store: BoardShakeReductionPreferencesStore = InMemoryBoardShakeReductionPreferencesStore()) {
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
    public func setLevel(_ level: BoardShakeReductionLevel) -> Bool {
        apply(
            BoardShakeReductionPreferencesSnapshot(
                level: level,
                amplitudePercent: snapshot.amplitudePercent,
                maxEventsPerSecond: snapshot.maxEventsPerSecond,
                disableOnLowPowerMode: snapshot.disableOnLowPowerMode,
                replaceWithBorderFlash: snapshot.replaceWithBorderFlash
            )
        )
    }

    @discardableResult
    public func setAmplitudePercent(_ percent: Int) -> Bool {
        apply(
            BoardShakeReductionPreferencesSnapshot(
                level: snapshot.level,
                amplitudePercent: percent,
                maxEventsPerSecond: snapshot.maxEventsPerSecond,
                disableOnLowPowerMode: snapshot.disableOnLowPowerMode,
                replaceWithBorderFlash: snapshot.replaceWithBorderFlash
            )
        )
    }

    @discardableResult
    public func setMaxEventsPerSecond(_ count: Int) -> Bool {
        apply(
            BoardShakeReductionPreferencesSnapshot(
                level: snapshot.level,
                amplitudePercent: snapshot.amplitudePercent,
                maxEventsPerSecond: count,
                disableOnLowPowerMode: snapshot.disableOnLowPowerMode,
                replaceWithBorderFlash: snapshot.replaceWithBorderFlash
            )
        )
    }

    @discardableResult
    public func setDisableOnLowPowerMode(_ enabled: Bool) -> Bool {
        apply(
            BoardShakeReductionPreferencesSnapshot(
                level: snapshot.level,
                amplitudePercent: snapshot.amplitudePercent,
                maxEventsPerSecond: snapshot.maxEventsPerSecond,
                disableOnLowPowerMode: enabled,
                replaceWithBorderFlash: snapshot.replaceWithBorderFlash
            )
        )
    }

    @discardableResult
    public func setReplaceWithBorderFlash(_ enabled: Bool) -> Bool {
        apply(
            BoardShakeReductionPreferencesSnapshot(
                level: snapshot.level,
                amplitudePercent: snapshot.amplitudePercent,
                maxEventsPerSecond: snapshot.maxEventsPerSecond,
                disableOnLowPowerMode: snapshot.disableOnLowPowerMode,
                replaceWithBorderFlash: enabled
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

    private func apply(_ candidate: BoardShakeReductionPreferencesSnapshot) -> Bool {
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

public struct BoardShakeReductionPreferencesErrorBannerView: View {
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

public struct BoardShakeReductionPreferencesCardView: View {
    @ObservedObject public var controller: BoardShakeReductionPreferencesController

    public init(controller: BoardShakeReductionPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                BoardShakeReductionPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Shake Level",
                selection: Binding(
                    get: { controller.snapshot.level },
                    set: { _ = controller.setLevel($0) }
                )
            ) {
                ForEach(BoardShakeReductionLevel.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Amplitude: \(controller.snapshot.amplitudePercent)%",
                value: Binding(
                    get: { controller.snapshot.amplitudePercent },
                    set: { _ = controller.setAmplitudePercent($0) }
                ),
                in: BoardShakeReductionBounds.minAmplitudePercent...BoardShakeReductionBounds.maxAmplitudePercent,
                step: 10
            )
            .disabled(controller.snapshot.level == .off)
            Stepper(
                "Max Shakes/sec: \(controller.snapshot.maxEventsPerSecond)",
                value: Binding(
                    get: { controller.snapshot.maxEventsPerSecond },
                    set: { _ = controller.setMaxEventsPerSecond($0) }
                ),
                in: BoardShakeReductionBounds.minMaxEventsPerSecond...BoardShakeReductionBounds.maxMaxEventsPerSecond
            )
            .disabled(controller.snapshot.level == .off)
            Toggle(
                "Disable on Low Power Mode",
                isOn: Binding(
                    get: { controller.snapshot.disableOnLowPowerMode },
                    set: { _ = controller.setDisableOnLowPowerMode($0) }
                )
            )
            .disabled(controller.snapshot.level == .off)
            Toggle(
                "Replace With Border Flash",
                isOn: Binding(
                    get: { controller.snapshot.replaceWithBorderFlash },
                    set: { _ = controller.setReplaceWithBorderFlash($0) }
                )
            )
        }
    }
}
#endif
