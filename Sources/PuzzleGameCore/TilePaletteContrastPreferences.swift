import Foundation

public enum TilePaletteContrastBounds {
    public static let minContrastPercent: Int = 100
    public static let maxContrastPercent: Int = 150
    public static let defaultContrastPercent: Int = 115

    public static let minBackdropDimPercent: Int = 0
    public static let maxBackdropDimPercent: Int = 40
    public static let defaultBackdropDimPercent: Int = 10

    public static func isValidContrastPercent(_ value: Int) -> Bool {
        value >= minContrastPercent && value <= maxContrastPercent
    }

    public static func clampContrastPercent(_ value: Int) -> Int {
        Swift.min(maxContrastPercent, Swift.max(minContrastPercent, value))
    }

    public static func isValidBackdropDimPercent(_ value: Int) -> Bool {
        value >= minBackdropDimPercent && value <= maxBackdropDimPercent
    }

    public static func clampBackdropDimPercent(_ value: Int) -> Int {
        Swift.min(maxBackdropDimPercent, Swift.max(minBackdropDimPercent, value))
    }
}

public enum TilePaletteContrastProfile: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case balanced
    case crisp
    case maximum

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .balanced:
            return "Balanced"
        case .crisp:
            return "Crisp"
        case .maximum:
            return "Maximum"
        }
    }

    public var boostFactor: Double {
        switch self {
        case .balanced:
            return 1.0
        case .crisp:
            return 1.1
        case .maximum:
            return 1.25
        }
    }
}

public struct TilePaletteContrastPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let profile: TilePaletteContrastProfile
    public let contrastPercent: Int
    public let backdropDimPercent: Int
    public let thickenTileOutlines: Bool

    public init(
        isEnabled: Bool = false,
        profile: TilePaletteContrastProfile = .balanced,
        contrastPercent: Int = TilePaletteContrastBounds.defaultContrastPercent,
        backdropDimPercent: Int = TilePaletteContrastBounds.defaultBackdropDimPercent,
        thickenTileOutlines: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.profile = profile
        self.contrastPercent = TilePaletteContrastBounds.clampContrastPercent(contrastPercent)
        self.backdropDimPercent = TilePaletteContrastBounds.clampBackdropDimPercent(backdropDimPercent)
        self.thickenTileOutlines = thickenTileOutlines
    }

    public static let `default` = TilePaletteContrastPreferencesSnapshot()

    public func adjustedContrastRatio(baseRatio: Double) -> Double {
        guard baseRatio.isFinite, baseRatio > 0 else {
            return 1.0
        }
        guard isEnabled else {
            return baseRatio
        }
        let scale = (Double(contrastPercent) / 100.0) * profile.boostFactor
        guard scale.isFinite else {
            return baseRatio
        }
        let adjusted = baseRatio * scale
        return adjusted.isFinite ? adjusted : baseRatio
    }

    public func backdropDimOpacity() -> Double {
        guard isEnabled else {
            return 0
        }
        let opacity = Double(backdropDimPercent) / 100.0
        return opacity.isFinite ? Swift.min(1.0, Swift.max(0.0, opacity)) : 0
    }

    public func validated() -> TilePaletteContrastPreferencesSnapshot {
        TilePaletteContrastPreferencesSnapshot(
            isEnabled: isEnabled,
            profile: profile,
            contrastPercent: contrastPercent,
            backdropDimPercent: backdropDimPercent,
            thickenTileOutlines: thickenTileOutlines
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case profile
        case contrastPercent
        case backdropDimPercent
        case thickenTileOutlines
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let profile = try container.decode(TilePaletteContrastProfile.self, forKey: .profile)
        let contrastPercent = try container.decode(Int.self, forKey: .contrastPercent)
        let backdropDimPercent = try container.decode(Int.self, forKey: .backdropDimPercent)
        let thickenTileOutlines = try container.decode(Bool.self, forKey: .thickenTileOutlines)

        guard TilePaletteContrastBounds.isValidContrastPercent(contrastPercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .contrastPercent,
                in: container,
                debugDescription: "contrastPercent out of range"
            )
        }
        guard TilePaletteContrastBounds.isValidBackdropDimPercent(backdropDimPercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .backdropDimPercent,
                in: container,
                debugDescription: "backdropDimPercent out of range"
            )
        }

        self.isEnabled = isEnabled
        self.profile = profile
        self.contrastPercent = contrastPercent
        self.backdropDimPercent = backdropDimPercent
        self.thickenTileOutlines = thickenTileOutlines
    }
}

public enum TilePaletteContrastPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile contrast preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save tile contrast preferences: \(reason)"
        }
    }
}

public protocol TilePaletteContrastPreferencesStore: AnyObject {
    func load() -> Result<TilePaletteContrastPreferencesSnapshot?, TilePaletteContrastPreferencesError>
    func save(_ snapshot: TilePaletteContrastPreferencesSnapshot) -> Result<Void, TilePaletteContrastPreferencesError>
    func clear() -> Result<Void, TilePaletteContrastPreferencesError>
}

public final class InMemoryTilePaletteContrastPreferencesStore: TilePaletteContrastPreferencesStore {
    private var stored: TilePaletteContrastPreferencesSnapshot?
    public var nextLoadError: TilePaletteContrastPreferencesError?
    public var nextSaveError: TilePaletteContrastPreferencesError?
    public var nextClearError: TilePaletteContrastPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: TilePaletteContrastPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<TilePaletteContrastPreferencesSnapshot?, TilePaletteContrastPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: TilePaletteContrastPreferencesSnapshot) -> Result<Void, TilePaletteContrastPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, TilePaletteContrastPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsTilePaletteContrastPreferencesStore: TilePaletteContrastPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.tilePaletteContrastPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsTilePaletteContrastPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<TilePaletteContrastPreferencesSnapshot?, TilePaletteContrastPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(TilePaletteContrastPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: TilePaletteContrastPreferencesSnapshot) -> Result<Void, TilePaletteContrastPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, TilePaletteContrastPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class TilePaletteContrastPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TilePaletteContrastPreferencesSnapshot
    @Published public private(set) var error: TilePaletteContrastPreferencesError?

    private let store: TilePaletteContrastPreferencesStore

    public init(store: TilePaletteContrastPreferencesStore = UserDefaultsTilePaletteContrastPreferencesStore()) {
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
        apply(TilePaletteContrastPreferencesSnapshot(
            isEnabled: value,
            profile: snapshot.profile,
            contrastPercent: snapshot.contrastPercent,
            backdropDimPercent: snapshot.backdropDimPercent,
            thickenTileOutlines: snapshot.thickenTileOutlines
        ))
    }

    @discardableResult
    public func setProfile(_ value: TilePaletteContrastProfile) -> Bool {
        apply(TilePaletteContrastPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: value,
            contrastPercent: snapshot.contrastPercent,
            backdropDimPercent: snapshot.backdropDimPercent,
            thickenTileOutlines: snapshot.thickenTileOutlines
        ))
    }

    @discardableResult
    public func setContrastPercent(_ value: Int) -> Bool {
        apply(TilePaletteContrastPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: snapshot.profile,
            contrastPercent: value,
            backdropDimPercent: snapshot.backdropDimPercent,
            thickenTileOutlines: snapshot.thickenTileOutlines
        ))
    }

    @discardableResult
    public func setBackdropDimPercent(_ value: Int) -> Bool {
        apply(TilePaletteContrastPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: snapshot.profile,
            contrastPercent: snapshot.contrastPercent,
            backdropDimPercent: value,
            thickenTileOutlines: snapshot.thickenTileOutlines
        ))
    }

    @discardableResult
    public func setThickenTileOutlines(_ value: Bool) -> Bool {
        apply(TilePaletteContrastPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: snapshot.profile,
            contrastPercent: snapshot.contrastPercent,
            backdropDimPercent: snapshot.backdropDimPercent,
            thickenTileOutlines: value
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

    private func apply(_ candidate: TilePaletteContrastPreferencesSnapshot) -> Bool {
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

public struct TilePaletteContrastPreferencesErrorBannerView: View {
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

public struct TilePaletteContrastPreferencesCardView: View {
    @ObservedObject private var controller: TilePaletteContrastPreferencesController

    public init(controller: TilePaletteContrastPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Tile Palette Contrast")
                .font(.headline)

            if let error = controller.error {
                TilePaletteContrastPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Boost Tile Contrast",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Contrast Profile",
                selection: Binding(
                    get: { controller.snapshot.profile },
                    set: { controller.setProfile($0) }
                )
            ) {
                ForEach(TilePaletteContrastProfile.allCases) { profile in
                    Text(profile.displayName).tag(profile)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.contrastPercent },
                    set: { controller.setContrastPercent($0) }
                ),
                in: TilePaletteContrastBounds.minContrastPercent...TilePaletteContrastBounds.maxContrastPercent,
                step: 5
            ) {
                Text("Contrast Level: \(controller.snapshot.contrastPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.backdropDimPercent },
                    set: { controller.setBackdropDimPercent($0) }
                ),
                in: TilePaletteContrastBounds.minBackdropDimPercent...TilePaletteContrastBounds.maxBackdropDimPercent,
                step: 5
            ) {
                Text("Backdrop Dimming: \(controller.snapshot.backdropDimPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Thicken Tile Outlines",
                isOn: Binding(
                    get: { controller.snapshot.thickenTileOutlines },
                    set: { controller.setThickenTileOutlines($0) }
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
