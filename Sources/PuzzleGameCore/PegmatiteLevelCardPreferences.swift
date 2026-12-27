import Foundation

public enum PegmatiteCardDensity: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case compact
    case comfortable
    case spacious

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .compact:
            return "Compact"
        case .comfortable:
            return "Comfortable"
        case .spacious:
            return "Spacious"
        }
    }

    public var heightScaleFactor: Double {
        switch self {
        case .compact:
            return 0.85
        case .comfortable:
            return 1.0
        case .spacious:
            return 1.2
        }
    }
}

public enum PegmatiteLevelCardBounds {
    public static let minCornerRadiusPoints: Double = 4.0
    public static let maxCornerRadiusPoints: Double = 24.0
    public static let defaultCornerRadiusPoints: Double = 12.0

    public static let minStarIndicatorScale: Double = 0.75
    public static let maxStarIndicatorScale: Double = 1.5
    public static let defaultStarIndicatorScale: Double = 1.0

    public static let defaultCardDensity: PegmatiteCardDensity = .comfortable
    public static let defaultShowBestTimeEnabled: Bool = true

    public static func isValidCornerRadiusPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minCornerRadiusPoints && value <= maxCornerRadiusPoints
    }

    public static func clampCornerRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultCornerRadiusPoints }
        let clamped = min(max(value, minCornerRadiusPoints), maxCornerRadiusPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidStarIndicatorScale(_ value: Double) -> Bool {
        value.isFinite && value >= minStarIndicatorScale && value <= maxStarIndicatorScale
    }

    public static func clampStarIndicatorScale(_ value: Double) -> Double {
        guard value.isFinite else { return defaultStarIndicatorScale }
        let clamped = min(max(value, minStarIndicatorScale), maxStarIndicatorScale)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct PegmatiteLevelCardPreferencesSnapshot: Codable, Equatable, Sendable {
    public var cardDensity: PegmatiteCardDensity
    public var cornerRadiusPoints: Double
    public var starIndicatorScale: Double
    public var showBestTimeEnabled: Bool

    public static let `default` = PegmatiteLevelCardPreferencesSnapshot(
        cardDensity: PegmatiteLevelCardBounds.defaultCardDensity,
        cornerRadiusPoints: PegmatiteLevelCardBounds.defaultCornerRadiusPoints,
        starIndicatorScale: PegmatiteLevelCardBounds.defaultStarIndicatorScale,
        showBestTimeEnabled: PegmatiteLevelCardBounds.defaultShowBestTimeEnabled
    )

    public init(
        cardDensity: PegmatiteCardDensity = PegmatiteLevelCardBounds.defaultCardDensity,
        cornerRadiusPoints: Double = PegmatiteLevelCardBounds.defaultCornerRadiusPoints,
        starIndicatorScale: Double = PegmatiteLevelCardBounds.defaultStarIndicatorScale,
        showBestTimeEnabled: Bool = PegmatiteLevelCardBounds.defaultShowBestTimeEnabled
    ) {
        self.cardDensity = cardDensity
        self.cornerRadiusPoints = PegmatiteLevelCardBounds.clampCornerRadiusPoints(cornerRadiusPoints)
        self.starIndicatorScale = PegmatiteLevelCardBounds.clampStarIndicatorScale(starIndicatorScale)
        self.showBestTimeEnabled = showBestTimeEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case cardDensity
        case cornerRadiusPoints
        case starIndicatorScale
        case showBestTimeEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedDensity = try container.decode(PegmatiteCardDensity.self, forKey: .cardDensity)
        let decodedRadius = try container.decode(Double.self, forKey: .cornerRadiusPoints)
        let decodedScale = try container.decode(Double.self, forKey: .starIndicatorScale)
        let decodedBestTime = try container.decode(Bool.self, forKey: .showBestTimeEnabled)

        guard PegmatiteLevelCardBounds.isValidCornerRadiusPoints(decodedRadius) else {
            throw DecodingError.dataCorruptedError(
                forKey: .cornerRadiusPoints,
                in: container,
                debugDescription: "cornerRadiusPoints must be finite and within [4.0, 24.0]."
            )
        }
        guard PegmatiteLevelCardBounds.isValidStarIndicatorScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .starIndicatorScale,
                in: container,
                debugDescription: "starIndicatorScale must be finite and within [0.75, 1.5]."
            )
        }

        self.cardDensity = decodedDensity
        self.cornerRadiusPoints = decodedRadius == 0.0 ? 0.0 : decodedRadius
        self.starIndicatorScale = decodedScale == 0.0 ? 0.0 : decodedScale
        self.showBestTimeEnabled = decodedBestTime
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(cardDensity, forKey: .cardDensity)
        try container.encode(cornerRadiusPoints == 0.0 ? 0.0 : cornerRadiusPoints, forKey: .cornerRadiusPoints)
        try container.encode(starIndicatorScale == 0.0 ? 0.0 : starIndicatorScale, forKey: .starIndicatorScale)
        try container.encode(showBestTimeEnabled, forKey: .showBestTimeEnabled)
    }

    public func effectiveCardHeightPoints(baseHeightPoints: Double) -> Double {
        guard baseHeightPoints.isFinite, baseHeightPoints > 0.0 else { return 0.0 }
        let result = baseHeightPoints * cardDensity.heightScaleFactor
        guard result.isFinite, result > 0.0 else { return 0.0 }
        return result == 0.0 ? 0.0 : result
    }

    public func effectiveStarDiameterPoints(baseDiameterPoints: Double) -> Double {
        guard baseDiameterPoints.isFinite, baseDiameterPoints > 0.0 else { return 0.0 }
        let safeScale = PegmatiteLevelCardBounds.clampStarIndicatorScale(starIndicatorScale)
        let result = baseDiameterPoints * safeScale
        guard result.isFinite, result > 0.0 else { return 0.0 }
        return result == 0.0 ? 0.0 : result
    }
}

public enum PegmatiteLevelCardPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved level card preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save level card preferences: \(reason)"
        }
    }
}

public protocol PegmatiteLevelCardPreferencesStore: Sendable {
    func load() -> Result<PegmatiteLevelCardPreferencesSnapshot, PegmatiteLevelCardPreferencesError>
    func save(_ snapshot: PegmatiteLevelCardPreferencesSnapshot) -> Result<Void, PegmatiteLevelCardPreferencesError>
    func clear() -> Result<Void, PegmatiteLevelCardPreferencesError>
}

public final class UserDefaultsPegmatiteLevelCardPreferencesStore: PegmatiteLevelCardPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.pegmatiteLevelCardPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsPegmatiteLevelCardPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<PegmatiteLevelCardPreferencesSnapshot, PegmatiteLevelCardPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(PegmatiteLevelCardPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: PegmatiteLevelCardPreferencesSnapshot) -> Result<Void, PegmatiteLevelCardPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, PegmatiteLevelCardPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryPegmatiteLevelCardPreferencesStore: PegmatiteLevelCardPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: PegmatiteLevelCardPreferencesSnapshot?
    private var forcedLoadError: PegmatiteLevelCardPreferencesError?
    private var forcedSaveError: PegmatiteLevelCardPreferencesError?

    public init(initialSnapshot: PegmatiteLevelCardPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: PegmatiteLevelCardPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: PegmatiteLevelCardPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<PegmatiteLevelCardPreferencesSnapshot, PegmatiteLevelCardPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: PegmatiteLevelCardPreferencesSnapshot) -> Result<Void, PegmatiteLevelCardPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, PegmatiteLevelCardPreferencesError> {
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
public final class PegmatiteLevelCardPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: PegmatiteLevelCardPreferencesSnapshot
    @Published public private(set) var error: PegmatiteLevelCardPreferencesError?

    private let store: PegmatiteLevelCardPreferencesStore

    public init(store: PegmatiteLevelCardPreferencesStore = UserDefaultsPegmatiteLevelCardPreferencesStore()) {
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

    public func setCardDensity(_ density: PegmatiteCardDensity) {
        var next = snapshot
        next.cardDensity = density
        persist(next)
    }

    public func setCornerRadiusPoints(_ points: Double) {
        var next = snapshot
        next.cornerRadiusPoints = PegmatiteLevelCardBounds.clampCornerRadiusPoints(points)
        persist(next)
    }

    public func setStarIndicatorScale(_ scale: Double) {
        var next = snapshot
        next.starIndicatorScale = PegmatiteLevelCardBounds.clampStarIndicatorScale(scale)
        persist(next)
    }

    public func setShowBestTimeEnabled(_ enabled: Bool) {
        var next = snapshot
        next.showBestTimeEnabled = enabled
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

    private func persist(_ next: PegmatiteLevelCardPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct PegmatiteLevelCardErrorBannerView: View {
    public let error: PegmatiteLevelCardPreferencesError
    public let onDismiss: () -> Void

    public init(error: PegmatiteLevelCardPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct PegmatiteLevelCardPreferencesCardView: View {
    @ObservedObject public var controller: PegmatiteLevelCardPreferencesController

    public init(controller: PegmatiteLevelCardPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Level Card")
                .font(.headline)

            if let error = controller.error {
                PegmatiteLevelCardErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Density",
                selection: Binding(
                    get: { controller.snapshot.cardDensity },
                    set: { controller.setCardDensity($0) }
                )
            ) {
                ForEach(PegmatiteCardDensity.allCases) { density in
                    Text(density.displayName).tag(density)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Corner radius: \(Int(controller.snapshot.cornerRadiusPoints.rounded())) pt")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.cornerRadiusPoints },
                        set: { controller.setCornerRadiusPoints($0) }
                    ),
                    in: PegmatiteLevelCardBounds.minCornerRadiusPoints...PegmatiteLevelCardBounds.maxCornerRadiusPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Star scale: \(Int((controller.snapshot.starIndicatorScale * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.starIndicatorScale },
                        set: { controller.setStarIndicatorScale($0) }
                    ),
                    in: PegmatiteLevelCardBounds.minStarIndicatorScale...PegmatiteLevelCardBounds.maxStarIndicatorScale
                )
            }

            Toggle(
                "Show best time",
                isOn: Binding(
                    get: { controller.snapshot.showBestTimeEnabled },
                    set: { controller.setShowBestTimeEnabled($0) }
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
