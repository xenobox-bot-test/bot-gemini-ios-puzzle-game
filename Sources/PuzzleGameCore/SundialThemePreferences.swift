import Foundation

public enum SundialThemeBounds {
    public static let minDawnHour: Int = 4
    public static let maxDawnHour: Int = 9
    public static let defaultDawnHour: Int = 6

    public static let minDuskHour: Int = 16
    public static let maxDuskHour: Int = 22
    public static let defaultDuskHour: Int = 19

    public static let minShadowLengthPoints: Int = 2
    public static let maxShadowLengthPoints: Int = 18
    public static let defaultShadowLengthPoints: Int = 8

    public static func isValidDawnHour(_ value: Int) -> Bool {
        value >= minDawnHour && value <= maxDawnHour
    }

    public static func clampDawnHour(_ value: Int) -> Int {
        Swift.min(maxDawnHour, Swift.max(minDawnHour, value))
    }

    public static func isValidDuskHour(_ value: Int) -> Bool {
        value >= minDuskHour && value <= maxDuskHour
    }

    public static func clampDuskHour(_ value: Int) -> Int {
        Swift.min(maxDuskHour, Swift.max(minDuskHour, value))
    }

    public static func isValidShadowLengthPoints(_ value: Int) -> Bool {
        value >= minShadowLengthPoints && value <= maxShadowLengthPoints
    }

    public static func clampShadowLengthPoints(_ value: Int) -> Int {
        Swift.min(maxShadowLengthPoints, Swift.max(minShadowLengthPoints, value))
    }
}

public enum SundialThemePalette: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case coastal
    case desert
    case meadow

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .coastal:
            return "Coastal Morning"
        case .desert:
            return "Desert Noon"
        case .meadow:
            return "Meadow Dusk"
        }
    }
}

public struct SundialShadowOffset: Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct SundialThemePreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let palette: SundialThemePalette
    public let dawnHour: Int
    public let duskHour: Int
    public let shadowLengthPoints: Int
    public let castTileShadows: Bool

    public init(
        isEnabled: Bool = false,
        palette: SundialThemePalette = .coastal,
        dawnHour: Int = SundialThemeBounds.defaultDawnHour,
        duskHour: Int = SundialThemeBounds.defaultDuskHour,
        shadowLengthPoints: Int = SundialThemeBounds.defaultShadowLengthPoints,
        castTileShadows: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.palette = palette
        self.dawnHour = SundialThemeBounds.clampDawnHour(dawnHour)
        self.duskHour = SundialThemeBounds.clampDuskHour(duskHour)
        self.shadowLengthPoints = SundialThemeBounds.clampShadowLengthPoints(shadowLengthPoints)
        self.castTileShadows = castTileShadows
    }

    public static let `default` = SundialThemePreferencesSnapshot()

    public func isDaylight(hourOfDay: Double) -> Bool {
        guard hourOfDay.isFinite, hourOfDay >= 0, hourOfDay <= 24 else {
            return false
        }
        return hourOfDay >= Double(dawnHour) && hourOfDay <= Double(duskHour)
    }

    public func shadowOffset(hourOfDay: Double) -> SundialShadowOffset {
        guard isEnabled, castTileShadows, hourOfDay.isFinite, hourOfDay >= 0, hourOfDay <= 24 else {
            return SundialShadowOffset(x: 0, y: 0)
        }
        let dawn = Double(dawnHour)
        let dusk = Double(duskHour)
        guard dusk > dawn else {
            return SundialShadowOffset(x: 0, y: 0)
        }
        guard hourOfDay >= dawn, hourOfDay <= dusk else {
            return SundialShadowOffset(x: 0, y: 0)
        }
        let progress = (hourOfDay - dawn) / (dusk - dawn)
        let angle = progress * .pi
        let length = Double(shadowLengthPoints)
        let rawX = -cos(angle) * length
        let rawY = sin(angle) * (length * 0.5)
        guard rawX.isFinite, rawY.isFinite else {
            return SundialShadowOffset(x: 0, y: 0)
        }
        return SundialShadowOffset(
            x: abs(rawX) < 1e-12 ? 0 : rawX,
            y: abs(rawY) < 1e-12 ? 0 : rawY
        )
    }

    public func validated() -> SundialThemePreferencesSnapshot {
        SundialThemePreferencesSnapshot(
            isEnabled: isEnabled,
            palette: palette,
            dawnHour: dawnHour,
            duskHour: duskHour,
            shadowLengthPoints: shadowLengthPoints,
            castTileShadows: castTileShadows
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case palette
        case dawnHour
        case duskHour
        case shadowLengthPoints
        case castTileShadows
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let palette = try container.decode(SundialThemePalette.self, forKey: .palette)
        let dawnHour = try container.decode(Int.self, forKey: .dawnHour)
        let duskHour = try container.decode(Int.self, forKey: .duskHour)
        let shadowLengthPoints = try container.decode(Int.self, forKey: .shadowLengthPoints)
        let castTileShadows = try container.decode(Bool.self, forKey: .castTileShadows)

        guard SundialThemeBounds.isValidDawnHour(dawnHour) else {
            throw DecodingError.dataCorruptedError(forKey: .dawnHour, in: container, debugDescription: "dawnHour out of range")
        }
        guard SundialThemeBounds.isValidDuskHour(duskHour) else {
            throw DecodingError.dataCorruptedError(forKey: .duskHour, in: container, debugDescription: "duskHour out of range")
        }
        guard SundialThemeBounds.isValidShadowLengthPoints(shadowLengthPoints) else {
            throw DecodingError.dataCorruptedError(forKey: .shadowLengthPoints, in: container, debugDescription: "shadowLengthPoints out of range")
        }

        self.isEnabled = isEnabled
        self.palette = palette
        self.dawnHour = dawnHour
        self.duskHour = duskHour
        self.shadowLengthPoints = shadowLengthPoints
        self.castTileShadows = castTileShadows
    }
}

public enum SundialThemePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved sundial theme preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save sundial theme preferences: \(reason)"
        }
    }
}

public protocol SundialThemePreferencesStore: AnyObject {
    func load() -> Result<SundialThemePreferencesSnapshot?, SundialThemePreferencesError>
    func save(_ snapshot: SundialThemePreferencesSnapshot) -> Result<Void, SundialThemePreferencesError>
    func clear() -> Result<Void, SundialThemePreferencesError>
}

public final class InMemorySundialThemePreferencesStore: SundialThemePreferencesStore {
    private var stored: SundialThemePreferencesSnapshot?
    public var nextLoadError: SundialThemePreferencesError?
    public var nextSaveError: SundialThemePreferencesError?
    public var nextClearError: SundialThemePreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: SundialThemePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<SundialThemePreferencesSnapshot?, SundialThemePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: SundialThemePreferencesSnapshot) -> Result<Void, SundialThemePreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, SundialThemePreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsSundialThemePreferencesStore: SundialThemePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.sundialThemePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSundialThemePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SundialThemePreferencesSnapshot?, SundialThemePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(SundialThemePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SundialThemePreferencesSnapshot) -> Result<Void, SundialThemePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SundialThemePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class SundialThemePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SundialThemePreferencesSnapshot
    @Published public private(set) var error: SundialThemePreferencesError?

    private let store: SundialThemePreferencesStore

    public init(store: SundialThemePreferencesStore = UserDefaultsSundialThemePreferencesStore()) {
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
        apply(SundialThemePreferencesSnapshot(
            isEnabled: value,
            palette: snapshot.palette,
            dawnHour: snapshot.dawnHour,
            duskHour: snapshot.duskHour,
            shadowLengthPoints: snapshot.shadowLengthPoints,
            castTileShadows: snapshot.castTileShadows
        ))
    }

    @discardableResult
    public func setPalette(_ value: SundialThemePalette) -> Bool {
        apply(SundialThemePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            palette: value,
            dawnHour: snapshot.dawnHour,
            duskHour: snapshot.duskHour,
            shadowLengthPoints: snapshot.shadowLengthPoints,
            castTileShadows: snapshot.castTileShadows
        ))
    }

    @discardableResult
    public func setDawnHour(_ value: Int) -> Bool {
        apply(SundialThemePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            palette: snapshot.palette,
            dawnHour: value,
            duskHour: snapshot.duskHour,
            shadowLengthPoints: snapshot.shadowLengthPoints,
            castTileShadows: snapshot.castTileShadows
        ))
    }

    @discardableResult
    public func setDuskHour(_ value: Int) -> Bool {
        apply(SundialThemePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            palette: snapshot.palette,
            dawnHour: snapshot.dawnHour,
            duskHour: value,
            shadowLengthPoints: snapshot.shadowLengthPoints,
            castTileShadows: snapshot.castTileShadows
        ))
    }

    @discardableResult
    public func setShadowLengthPoints(_ value: Int) -> Bool {
        apply(SundialThemePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            palette: snapshot.palette,
            dawnHour: snapshot.dawnHour,
            duskHour: snapshot.duskHour,
            shadowLengthPoints: value,
            castTileShadows: snapshot.castTileShadows
        ))
    }

    @discardableResult
    public func setCastTileShadows(_ value: Bool) -> Bool {
        apply(SundialThemePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            palette: snapshot.palette,
            dawnHour: snapshot.dawnHour,
            duskHour: snapshot.duskHour,
            shadowLengthPoints: snapshot.shadowLengthPoints,
            castTileShadows: value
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

    private func apply(_ candidate: SundialThemePreferencesSnapshot) -> Bool {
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

public struct SundialThemePreferencesErrorBannerView: View {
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

public struct SundialThemePreferencesCardView: View {
    @ObservedObject private var controller: SundialThemePreferencesController

    public init(controller: SundialThemePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Sundial Theme")
                .font(.headline)

            if let error = controller.error {
                SundialThemePreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Sundial Lighting",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Palette",
                selection: Binding(
                    get: { controller.snapshot.palette },
                    set: { controller.setPalette($0) }
                )
            ) {
                ForEach(SundialThemePalette.allCases) { palette in
                    Text(palette.displayName).tag(palette)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.dawnHour },
                    set: { controller.setDawnHour($0) }
                ),
                in: SundialThemeBounds.minDawnHour...SundialThemeBounds.maxDawnHour
            ) {
                Text("Dawn Hour: \(controller.snapshot.dawnHour):00")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.duskHour },
                    set: { controller.setDuskHour($0) }
                ),
                in: SundialThemeBounds.minDuskHour...SundialThemeBounds.maxDuskHour
            ) {
                Text("Dusk Hour: \(controller.snapshot.duskHour):00")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.shadowLengthPoints },
                    set: { controller.setShadowLengthPoints($0) }
                ),
                in: SundialThemeBounds.minShadowLengthPoints...SundialThemeBounds.maxShadowLengthPoints,
                step: 2
            ) {
                Text("Shadow Length: \(controller.snapshot.shadowLengthPoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled || !controller.snapshot.castTileShadows)

            Toggle(
                "Cast Tile Shadows",
                isOn: Binding(
                    get: { controller.snapshot.castTileShadows },
                    set: { controller.setCastTileShadows($0) }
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
