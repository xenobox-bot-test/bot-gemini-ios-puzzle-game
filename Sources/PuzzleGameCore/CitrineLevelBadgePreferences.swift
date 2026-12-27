import Foundation

public enum CitrineBadgeShape: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case crest
    case medallion
    case ribbon

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .crest:
            return "Crest"
        case .medallion:
            return "Medallion"
        case .ribbon:
            return "Ribbon"
        }
    }

    public var sizeMultiplier: Double {
        switch self {
        case .crest:
            return 1.05
        case .medallion:
            return 1.0
        case .ribbon:
            return 0.95
        }
    }
}

public enum CitrineLevelBadgeBounds {
    public static let minBadgeSize: Double = 24.0
    public static let maxBadgeSize: Double = 64.0
    public static let defaultBadgeSize: Double = 40.0
    public static let maxEffectiveSize: Double = 72.0

    public static let minAccentOpacity: Double = 0.2
    public static let maxAccentOpacity: Double = 1.0
    public static let defaultAccentOpacity: Double = 0.85

    public static let minStarCount: Double = 0.0
    public static let maxStarCount: Double = 3.0

    public static let defaultBadgeShape: CitrineBadgeShape = .medallion
    public static let defaultShowCrownOnPerfectEnabled: Bool = true

    public static func isValidBadgeSize(_ value: Double) -> Bool {
        value.isFinite && value >= minBadgeSize && value <= maxBadgeSize
    }

    public static func clampBadgeSize(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBadgeSize }
        let clamped = min(max(value, minBadgeSize), maxBadgeSize)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidAccentOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minAccentOpacity && value <= maxAccentOpacity
    }

    public static func clampAccentOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultAccentOpacity }
        let clamped = min(max(value, minAccentOpacity), maxAccentOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct CitrineLevelBadgePreferencesSnapshot: Codable, Equatable, Sendable {
    public var badgeShape: CitrineBadgeShape
    public var badgeSize: Double
    public var accentOpacity: Double
    public var showCrownOnPerfectEnabled: Bool

    public static let `default` = CitrineLevelBadgePreferencesSnapshot(
        badgeShape: CitrineLevelBadgeBounds.defaultBadgeShape,
        badgeSize: CitrineLevelBadgeBounds.defaultBadgeSize,
        accentOpacity: CitrineLevelBadgeBounds.defaultAccentOpacity,
        showCrownOnPerfectEnabled: CitrineLevelBadgeBounds.defaultShowCrownOnPerfectEnabled
    )

    public init(
        badgeShape: CitrineBadgeShape = CitrineLevelBadgeBounds.defaultBadgeShape,
        badgeSize: Double = CitrineLevelBadgeBounds.defaultBadgeSize,
        accentOpacity: Double = CitrineLevelBadgeBounds.defaultAccentOpacity,
        showCrownOnPerfectEnabled: Bool = CitrineLevelBadgeBounds.defaultShowCrownOnPerfectEnabled
    ) {
        self.badgeShape = badgeShape
        self.badgeSize = CitrineLevelBadgeBounds.clampBadgeSize(badgeSize)
        self.accentOpacity = CitrineLevelBadgeBounds.clampAccentOpacity(accentOpacity)
        self.showCrownOnPerfectEnabled = showCrownOnPerfectEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case badgeShape
        case badgeSize
        case accentOpacity
        case showCrownOnPerfectEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedShape = try container.decode(CitrineBadgeShape.self, forKey: .badgeShape)
        let decodedSize = try container.decode(Double.self, forKey: .badgeSize)
        let decodedOpacity = try container.decode(Double.self, forKey: .accentOpacity)
        let decodedCrown = try container.decode(Bool.self, forKey: .showCrownOnPerfectEnabled)

        guard CitrineLevelBadgeBounds.isValidBadgeSize(decodedSize) else {
            throw DecodingError.dataCorruptedError(
                forKey: .badgeSize,
                in: container,
                debugDescription: "badgeSize must be finite and within [24.0, 64.0]."
            )
        }
        guard CitrineLevelBadgeBounds.isValidAccentOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .accentOpacity,
                in: container,
                debugDescription: "accentOpacity must be finite and within [0.2, 1.0]."
            )
        }

        self.badgeShape = decodedShape
        self.badgeSize = decodedSize == 0.0 ? 0.0 : decodedSize
        self.accentOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.showCrownOnPerfectEnabled = decodedCrown
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(badgeShape, forKey: .badgeShape)
        try container.encode(badgeSize == 0.0 ? 0.0 : badgeSize, forKey: .badgeSize)
        try container.encode(accentOpacity == 0.0 ? 0.0 : accentOpacity, forKey: .accentOpacity)
        try container.encode(showCrownOnPerfectEnabled, forKey: .showCrownOnPerfectEnabled)
    }

    public func effectiveBadgeSize(starCount: Double) -> Double {
        let baseSize = CitrineLevelBadgeBounds.clampBadgeSize(badgeSize)
        let safeStars: Double
        if starCount == .infinity {
            safeStars = CitrineLevelBadgeBounds.maxStarCount
        } else if starCount == -.infinity {
            safeStars = CitrineLevelBadgeBounds.minStarCount
        } else if starCount.isFinite {
            safeStars = min(max(starCount, CitrineLevelBadgeBounds.minStarCount), CitrineLevelBadgeBounds.maxStarCount)
        } else {
            safeStars = 0.0
        }
        let crownBoost = (showCrownOnPerfectEnabled && safeStars >= 3.0) ? 1.1 : 1.0
        let raw = baseSize * badgeShape.sizeMultiplier * crownBoost
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, CitrineLevelBadgeBounds.maxEffectiveSize)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func shouldShowCrown(starCount: Double) -> Bool {
        guard showCrownOnPerfectEnabled else {
            return false
        }
        if starCount == .infinity {
            return true
        }
        guard starCount.isFinite else {
            return false
        }
        let safeStars = starCount == 0.0 ? 0.0 : starCount
        return safeStars >= 3.0
    }
}

public enum CitrineLevelBadgePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved level badge preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save level badge preferences: \(reason)"
        }
    }
}

public protocol CitrineLevelBadgePreferencesStore: Sendable {
    func load() -> Result<CitrineLevelBadgePreferencesSnapshot, CitrineLevelBadgePreferencesError>
    func save(_ snapshot: CitrineLevelBadgePreferencesSnapshot) -> Result<Void, CitrineLevelBadgePreferencesError>
    func clear() -> Result<Void, CitrineLevelBadgePreferencesError>
}

public final class UserDefaultsCitrineLevelBadgePreferencesStore: CitrineLevelBadgePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.citrineLevelBadgePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsCitrineLevelBadgePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<CitrineLevelBadgePreferencesSnapshot, CitrineLevelBadgePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(CitrineLevelBadgePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: CitrineLevelBadgePreferencesSnapshot) -> Result<Void, CitrineLevelBadgePreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, CitrineLevelBadgePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryCitrineLevelBadgePreferencesStore: CitrineLevelBadgePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: CitrineLevelBadgePreferencesSnapshot?
    private var forcedLoadError: CitrineLevelBadgePreferencesError?
    private var forcedSaveError: CitrineLevelBadgePreferencesError?

    public init(initialSnapshot: CitrineLevelBadgePreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: CitrineLevelBadgePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: CitrineLevelBadgePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<CitrineLevelBadgePreferencesSnapshot, CitrineLevelBadgePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: CitrineLevelBadgePreferencesSnapshot) -> Result<Void, CitrineLevelBadgePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, CitrineLevelBadgePreferencesError> {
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
public final class CitrineLevelBadgePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: CitrineLevelBadgePreferencesSnapshot
    @Published public private(set) var error: CitrineLevelBadgePreferencesError?

    private let store: CitrineLevelBadgePreferencesStore

    public init(store: CitrineLevelBadgePreferencesStore = UserDefaultsCitrineLevelBadgePreferencesStore()) {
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

    public func setBadgeShape(_ shape: CitrineBadgeShape) {
        var next = snapshot
        next.badgeShape = shape
        persist(next)
    }

    public func setBadgeSize(_ size: Double) {
        var next = snapshot
        next.badgeSize = CitrineLevelBadgeBounds.clampBadgeSize(size)
        persist(next)
    }

    public func setAccentOpacity(_ opacity: Double) {
        var next = snapshot
        next.accentOpacity = CitrineLevelBadgeBounds.clampAccentOpacity(opacity)
        persist(next)
    }

    public func setShowCrownOnPerfectEnabled(_ enabled: Bool) {
        var next = snapshot
        next.showCrownOnPerfectEnabled = enabled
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

    private func persist(_ next: CitrineLevelBadgePreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct CitrineLevelBadgeErrorBannerView: View {
    public let error: CitrineLevelBadgePreferencesError
    public let onDismiss: () -> Void

    public init(error: CitrineLevelBadgePreferencesError, onDismiss: @escaping () -> Void) {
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

public struct CitrineLevelBadgePreferencesCardView: View {
    @ObservedObject public var controller: CitrineLevelBadgePreferencesController

    public init(controller: CitrineLevelBadgePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Level Badge")
                .font(.headline)

            if let error = controller.error {
                CitrineLevelBadgeErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Shape",
                selection: Binding(
                    get: { controller.snapshot.badgeShape },
                    set: { controller.setBadgeShape($0) }
                )
            ) {
                ForEach(CitrineBadgeShape.allCases) { shape in
                    Text(shape.displayName).tag(shape)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Size: %.0fpt", controller.snapshot.badgeSize))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.badgeSize },
                        set: { controller.setBadgeSize($0) }
                    ),
                    in: CitrineLevelBadgeBounds.minBadgeSize...CitrineLevelBadgeBounds.maxBadgeSize
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Accent Opacity: \(Int((controller.snapshot.accentOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.accentOpacity },
                        set: { controller.setAccentOpacity($0) }
                    ),
                    in: CitrineLevelBadgeBounds.minAccentOpacity...CitrineLevelBadgeBounds.maxAccentOpacity
                )
            }

            Toggle(
                "Show Crown on Perfect",
                isOn: Binding(
                    get: { controller.snapshot.showCrownOnPerfectEnabled },
                    set: { controller.setShowCrownOnPerfectEnabled($0) }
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
