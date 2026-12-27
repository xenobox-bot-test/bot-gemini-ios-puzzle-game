import Foundation

public enum ParchmentPaperStock: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case ivory
    case linen
    case aged

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .ivory:
            return "Ivory"
        case .linen:
            return "Linen"
        case .aged:
            return "Aged"
        }
    }

    public var baseContrast: Double {
        switch self {
        case .ivory:
            return 0.92
        case .linen:
            return 0.84
        case .aged:
            return 0.72
        }
    }
}

public enum ParchmentHintScrollBounds {
    public static let minUnrollSpeed: Double = 0.2
    public static let maxUnrollSpeed: Double = 2.0
    public static let defaultUnrollSpeed: Double = 1.0

    public static let minInkOpacity: Double = 0.2
    public static let maxInkOpacity: Double = 1.0
    public static let defaultInkOpacity: Double = 0.85

    public static let defaultPaperStock: ParchmentPaperStock = .ivory
    public static let defaultWaxSealEnabled: Bool = true

    public static let maxScrollLineCount: Int = 20
    public static let baseSecondsPerLine: Double = 0.12
    public static let minTextScale: Double = 0.5
    public static let maxTextScale: Double = 2.0

    public static func isValidUnrollSpeed(_ value: Double) -> Bool {
        value.isFinite && value >= minUnrollSpeed && value <= maxUnrollSpeed
    }

    public static func clampUnrollSpeed(_ value: Double) -> Double {
        guard value.isFinite else { return defaultUnrollSpeed }
        let clamped = min(max(value, minUnrollSpeed), maxUnrollSpeed)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidInkOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minInkOpacity && value <= maxInkOpacity
    }

    public static func clampInkOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultInkOpacity }
        let clamped = min(max(value, minInkOpacity), maxInkOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct ParchmentHintScrollPreferencesSnapshot: Codable, Equatable, Sendable {
    public var paperStock: ParchmentPaperStock
    public var unrollSpeed: Double
    public var inkOpacity: Double
    public var waxSealEnabled: Bool

    public static let `default` = ParchmentHintScrollPreferencesSnapshot(
        paperStock: ParchmentHintScrollBounds.defaultPaperStock,
        unrollSpeed: ParchmentHintScrollBounds.defaultUnrollSpeed,
        inkOpacity: ParchmentHintScrollBounds.defaultInkOpacity,
        waxSealEnabled: ParchmentHintScrollBounds.defaultWaxSealEnabled
    )

    public init(
        paperStock: ParchmentPaperStock = ParchmentHintScrollBounds.defaultPaperStock,
        unrollSpeed: Double = ParchmentHintScrollBounds.defaultUnrollSpeed,
        inkOpacity: Double = ParchmentHintScrollBounds.defaultInkOpacity,
        waxSealEnabled: Bool = ParchmentHintScrollBounds.defaultWaxSealEnabled
    ) {
        self.paperStock = paperStock
        self.unrollSpeed = ParchmentHintScrollBounds.clampUnrollSpeed(unrollSpeed)
        self.inkOpacity = ParchmentHintScrollBounds.clampInkOpacity(inkOpacity)
        self.waxSealEnabled = waxSealEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case paperStock
        case unrollSpeed
        case inkOpacity
        case waxSealEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStock = try container.decode(ParchmentPaperStock.self, forKey: .paperStock)
        let decodedSpeed = try container.decode(Double.self, forKey: .unrollSpeed)
        let decodedOpacity = try container.decode(Double.self, forKey: .inkOpacity)
        let decodedSeal = try container.decode(Bool.self, forKey: .waxSealEnabled)

        guard ParchmentHintScrollBounds.isValidUnrollSpeed(decodedSpeed) else {
            throw DecodingError.dataCorruptedError(
                forKey: .unrollSpeed,
                in: container,
                debugDescription: "unrollSpeed must be finite and within [0.2, 2.0]."
            )
        }
        guard ParchmentHintScrollBounds.isValidInkOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .inkOpacity,
                in: container,
                debugDescription: "inkOpacity must be finite and within [0.2, 1.0]."
            )
        }

        self.paperStock = decodedStock
        self.unrollSpeed = decodedSpeed == 0.0 ? 0.0 : decodedSpeed
        self.inkOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.waxSealEnabled = decodedSeal
    }

    public func validated() -> ParchmentHintScrollPreferencesSnapshot {
        ParchmentHintScrollPreferencesSnapshot(
            paperStock: paperStock,
            unrollSpeed: unrollSpeed,
            inkOpacity: inkOpacity,
            waxSealEnabled: waxSealEnabled
        )
    }

    public func unrollDurationSeconds(lineCount: Int) -> Double {
        guard lineCount > 0, unrollSpeed.isFinite, unrollSpeed > 0.0 else { return 0.0 }
        let boundedLines = min(lineCount, ParchmentHintScrollBounds.maxScrollLineCount)
        let sealOffset = waxSealEnabled ? 0.15 : 0.0
        let raw = (Double(boundedLines) * ParchmentHintScrollBounds.baseSecondsPerLine + sealOffset) / unrollSpeed
        guard raw.isFinite, raw >= 0.0 else { return 0.0 }
        return raw == 0.0 ? 0.0 : raw
    }

    public func legibilityScore(textScale: Double) -> Double {
        guard textScale.isFinite, textScale > 0.0 else { return 0.0 }
        let clampedScale = min(
            max(textScale, ParchmentHintScrollBounds.minTextScale),
            ParchmentHintScrollBounds.maxTextScale
        )
        let scaleFactor = 0.6 + 0.4 * (clampedScale / ParchmentHintScrollBounds.maxTextScale)
        let score = paperStock.baseContrast * inkOpacity * scaleFactor
        guard score.isFinite else { return 0.0 }
        let clamped = min(max(score, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum ParchmentHintScrollPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol ParchmentHintScrollPreferencesStore: Sendable {
    func load() -> Result<ParchmentHintScrollPreferencesSnapshot, ParchmentHintScrollPreferencesError>
    func save(_ snapshot: ParchmentHintScrollPreferencesSnapshot) -> Result<Void, ParchmentHintScrollPreferencesError>
    func clear() -> Result<Void, ParchmentHintScrollPreferencesError>
}

public final class InMemoryParchmentHintScrollPreferencesStore: ParchmentHintScrollPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: ParchmentHintScrollPreferencesSnapshot
    private var forcedSaveError: ParchmentHintScrollPreferencesError?
    private var forcedLoadError: ParchmentHintScrollPreferencesError?

    public init(initial: ParchmentHintScrollPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: ParchmentHintScrollPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: ParchmentHintScrollPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<ParchmentHintScrollPreferencesSnapshot, ParchmentHintScrollPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: ParchmentHintScrollPreferencesSnapshot) -> Result<Void, ParchmentHintScrollPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, ParchmentHintScrollPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsParchmentHintScrollPreferencesStore: ParchmentHintScrollPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.parchmentHintScrollPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsParchmentHintScrollPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<ParchmentHintScrollPreferencesSnapshot, ParchmentHintScrollPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(ParchmentHintScrollPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: ParchmentHintScrollPreferencesSnapshot) -> Result<Void, ParchmentHintScrollPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, ParchmentHintScrollPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class ParchmentHintScrollPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ParchmentHintScrollPreferencesSnapshot
    @Published public private(set) var error: ParchmentHintScrollPreferencesError?

    private let store: any ParchmentHintScrollPreferencesStore

    public init(store: any ParchmentHintScrollPreferencesStore = UserDefaultsParchmentHintScrollPreferencesStore()) {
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

    public func setPaperStock(_ stock: ParchmentPaperStock) {
        var next = snapshot
        next.paperStock = stock
        apply(next)
    }

    public func setUnrollSpeed(_ speed: Double) {
        var next = snapshot
        next.unrollSpeed = ParchmentHintScrollBounds.clampUnrollSpeed(speed)
        apply(next)
    }

    public func setInkOpacity(_ opacity: Double) {
        var next = snapshot
        next.inkOpacity = ParchmentHintScrollBounds.clampInkOpacity(opacity)
        apply(next)
    }

    public func setWaxSealEnabled(_ enabled: Bool) {
        var next = snapshot
        next.waxSealEnabled = enabled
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

    private func apply(_ candidate: ParchmentHintScrollPreferencesSnapshot) {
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

public struct ParchmentHintScrollErrorBannerView: View {
    public let error: ParchmentHintScrollPreferencesError
    public let onDismiss: () -> Void

    public init(error: ParchmentHintScrollPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved parchment scroll settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save parchment scroll settings: \(reason)"
        }
    }
}

public struct ParchmentHintScrollCardView: View {
    @ObservedObject public var controller: ParchmentHintScrollPreferencesController

    public init(controller: ParchmentHintScrollPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Parchment Hint Scroll")
                .font(.headline)

            if let error = controller.error {
                ParchmentHintScrollErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Paper Stock",
                selection: Binding(
                    get: { controller.snapshot.paperStock },
                    set: { controller.setPaperStock($0) }
                )
            ) {
                ForEach(ParchmentPaperStock.allCases) { stock in
                    Text(stock.displayName).tag(stock)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Unroll Speed: \(String(format: "%.1fx", controller.snapshot.unrollSpeed))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.unrollSpeed },
                        set: { controller.setUnrollSpeed($0) }
                    ),
                    in: ParchmentHintScrollBounds.minUnrollSpeed...ParchmentHintScrollBounds.maxUnrollSpeed
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Ink Opacity: \(Int((controller.snapshot.inkOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.inkOpacity },
                        set: { controller.setInkOpacity($0) }
                    ),
                    in: ParchmentHintScrollBounds.minInkOpacity...ParchmentHintScrollBounds.maxInkOpacity
                )
            }

            Toggle(
                "Wax Seal Animation",
                isOn: Binding(
                    get: { controller.snapshot.waxSealEnabled },
                    set: { controller.setWaxSealEnabled($0) }
                )
            )

            Button("Reset Scroll Defaults") {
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
