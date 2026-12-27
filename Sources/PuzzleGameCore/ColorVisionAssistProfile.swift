import Foundation

public enum ColorVisionMode: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case none
    case protanopia
    case deuteranopia
    case tritanopia
    case monochromacy

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none:
            return "Standard"
        case .protanopia:
            return "Protanopia"
        case .deuteranopia:
            return "Deuteranopia"
        case .tritanopia:
            return "Tritanopia"
        case .monochromacy:
            return "Monochromacy"
        }
    }

    public var recommendsShapeMarkers: Bool {
        self != .none
    }
}

public enum TileAssistShapeMarker: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case dot
    case triangle
    case square
    case diamond
    case hexagon

    public static func marker(forTileValue value: Int) -> TileAssistShapeMarker {
        guard value > 1 else { return .dot }
        var tier = 0
        var remaining = value
        while remaining > 1 {
            remaining /= 2
            tier += 1
        }
        let cases = TileAssistShapeMarker.allCases
        return cases[(tier - 1) % cases.count]
    }
}

public struct AdaptedRGBColor: Equatable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public static func clampChannel(_ value: Double) -> Double {
        guard value.isFinite else {
            return value == .infinity ? 1 : 0
        }
        return min(max(value, 0), 1)
    }

    public init(red: Double, green: Double, blue: Double) {
        self.red = Self.clampChannel(red)
        self.green = Self.clampChannel(green)
        self.blue = Self.clampChannel(blue)
    }
}

public enum ColorVisionAssistBounds {
    public static let minContrastBoostPercent: Int = 0
    public static let maxContrastBoostPercent: Int = 40
    public static let stepPercent: Int = 5

    public static func isValidContrastBoostPercent(_ value: Int) -> Bool {
        value >= minContrastBoostPercent &&
            value <= maxContrastBoostPercent &&
            value % stepPercent == 0
    }
}

public struct ColorVisionAssistProfileSnapshot: Codable, Equatable, Sendable {
    public let mode: ColorVisionMode
    public let showShapeMarkers: Bool
    public let contrastBoostPercent: Int

    public init(
        mode: ColorVisionMode = .none,
        showShapeMarkers: Bool = false,
        contrastBoostPercent: Int = 0
    ) {
        self.mode = mode
        self.showShapeMarkers = showShapeMarkers
        self.contrastBoostPercent = contrastBoostPercent
    }

    public var isValid: Bool {
        guard ColorVisionAssistBounds.isValidContrastBoostPercent(contrastBoostPercent) else {
            return false
        }
        return true
    }

    public func markerIfEnabled(forTileValue value: Int) -> TileAssistShapeMarker? {
        guard showShapeMarkers, value > 0 else {
            return nil
        }
        return TileAssistShapeMarker.marker(forTileValue: value)
    }

    public func adaptColor(red: Double, green: Double, blue: Double) -> AdaptedRGBColor {
        let clampedRed = AdaptedRGBColor.clampChannel(red)
        let clampedGreen = AdaptedRGBColor.clampChannel(green)
        let clampedBlue = AdaptedRGBColor.clampChannel(blue)

        var adaptedRed: Double
        var adaptedGreen: Double
        var adaptedBlue: Double

        switch mode {
        case .none:
            adaptedRed = clampedRed
            adaptedGreen = clampedGreen
            adaptedBlue = clampedBlue
        case .protanopia:
            adaptedRed = 0.567 * clampedRed + 0.433 * clampedGreen
            adaptedGreen = 0.558 * clampedRed + 0.442 * clampedGreen
            adaptedBlue = 0.242 * clampedGreen + 0.758 * clampedBlue
        case .deuteranopia:
            adaptedRed = 0.625 * clampedRed + 0.375 * clampedGreen
            adaptedGreen = 0.700 * clampedRed + 0.300 * clampedGreen
            adaptedBlue = 0.300 * clampedGreen + 0.700 * clampedBlue
        case .tritanopia:
            adaptedRed = 0.950 * clampedRed + 0.050 * clampedGreen
            adaptedGreen = 0.433 * clampedGreen + 0.567 * clampedBlue
            adaptedBlue = 0.475 * clampedGreen + 0.525 * clampedBlue
        case .monochromacy:
            let luminance = 0.2126 * clampedRed + 0.7152 * clampedGreen + 0.0722 * clampedBlue
            adaptedRed = luminance
            adaptedGreen = luminance
            adaptedBlue = luminance
        }

        if contrastBoostPercent > 0 {
            let factor = 1.0 + Double(contrastBoostPercent) / 100.0
            adaptedRed = 0.5 + (adaptedRed - 0.5) * factor
            adaptedGreen = 0.5 + (adaptedGreen - 0.5) * factor
            adaptedBlue = 0.5 + (adaptedBlue - 0.5) * factor
        }

        return AdaptedRGBColor(red: adaptedRed, green: adaptedGreen, blue: adaptedBlue)
    }
}

public enum ColorVisionAssistProfileError: Error, Equatable, Sendable {
    case invalidContrastBoost
    case corruptedData
    case persistenceFailure

    public var message: String {
        switch self {
        case .invalidContrastBoost:
            return "Contrast boost must be between 0% and 40% in 5% increments."
        case .corruptedData:
            return "Saved color vision settings are corrupted. Reset to restore editing."
        case .persistenceFailure:
            return "Unable to save color vision assist settings."
        }
    }
}

public protocol ColorVisionAssistProfileStore {
    func load() throws -> ColorVisionAssistProfileSnapshot?
    func save(_ snapshot: ColorVisionAssistProfileSnapshot) throws
    func clear() throws
}

public final class InMemoryColorVisionAssistProfileStore: ColorVisionAssistProfileStore {
    private var stored: ColorVisionAssistProfileSnapshot?
    public var shouldFailLoad: Bool = false
    public var shouldFailSave: Bool = false
    public var shouldFailClear: Bool = false
    public private(set) var saveCallCount: Int = 0

    public init(initial: ColorVisionAssistProfileSnapshot? = nil) {
        self.stored = initial
    }

    public func load() throws -> ColorVisionAssistProfileSnapshot? {
        if shouldFailLoad {
            throw ColorVisionAssistProfileError.corruptedData
        }
        return stored
    }

    public func save(_ snapshot: ColorVisionAssistProfileSnapshot) throws {
        if shouldFailSave {
            throw ColorVisionAssistProfileError.persistenceFailure
        }
        guard snapshot.isValid else {
            throw ColorVisionAssistProfileError.corruptedData
        }
        stored = snapshot
        saveCallCount += 1
    }

    public func clear() throws {
        if shouldFailClear {
            throw ColorVisionAssistProfileError.persistenceFailure
        }
        stored = nil
    }
}

public final class UserDefaultsColorVisionAssistProfileStore: ColorVisionAssistProfileStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle.colorVisionAssistProfile.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> ColorVisionAssistProfileSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        guard let decoded = try? decoder.decode(ColorVisionAssistProfileSnapshot.self, from: data),
              decoded.isValid else {
            throw ColorVisionAssistProfileError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: ColorVisionAssistProfileSnapshot) throws {
        guard snapshot.isValid else {
            throw ColorVisionAssistProfileError.corruptedData
        }
        guard let data = try? encoder.encode(snapshot) else {
            throw ColorVisionAssistProfileError.persistenceFailure
        }
        userDefaults.set(data, forKey: key)
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class ColorVisionAssistProfileController: ObservableObject {
    @Published public private(set) var snapshot: ColorVisionAssistProfileSnapshot
    @Published public private(set) var lastError: ColorVisionAssistProfileError?

    private let store: ColorVisionAssistProfileStore

    public init(store: ColorVisionAssistProfileStore = InMemoryColorVisionAssistProfileStore()) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.lastError = nil
            } else {
                self.snapshot = ColorVisionAssistProfileSnapshot()
                self.lastError = nil
            }
        } catch let error as ColorVisionAssistProfileError {
            self.snapshot = ColorVisionAssistProfileSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = ColorVisionAssistProfileSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setMode(_ mode: ColorVisionMode, autoEnableMarkers: Bool = true) -> Bool {
        guard ensureEditable() else { return false }
        let markers = autoEnableMarkers ? mode.recommendsShapeMarkers : snapshot.showShapeMarkers
        let candidate = ColorVisionAssistProfileSnapshot(
            mode: mode,
            showShapeMarkers: markers,
            contrastBoostPercent: snapshot.contrastBoostPercent
        )
        return persist(candidate)
    }

    @discardableResult
    public func setShowShapeMarkers(_ enabled: Bool) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = ColorVisionAssistProfileSnapshot(
            mode: snapshot.mode,
            showShapeMarkers: enabled,
            contrastBoostPercent: snapshot.contrastBoostPercent
        )
        return persist(candidate)
    }

    @discardableResult
    public func setContrastBoostPercent(_ percent: Int) -> Bool {
        guard ensureEditable() else { return false }
        guard ColorVisionAssistBounds.isValidContrastBoostPercent(percent) else {
            lastError = .invalidContrastBoost
            return false
        }
        let candidate = ColorVisionAssistProfileSnapshot(
            mode: snapshot.mode,
            showShapeMarkers: snapshot.showShapeMarkers,
            contrastBoostPercent: percent
        )
        return persist(candidate)
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = ColorVisionAssistProfileSnapshot()
            lastError = nil
            return true
        } catch let error as ColorVisionAssistProfileError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }

    private func ensureEditable() -> Bool {
        if lastError == .corruptedData {
            return false
        }
        return true
    }

    private func persist(_ candidate: ColorVisionAssistProfileSnapshot) -> Bool {
        guard candidate != snapshot else {
            lastError = nil
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as ColorVisionAssistProfileError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct ColorVisionAssistErrorBannerView: View {
    public let error: ColorVisionAssistProfileError
    public let onReset: () -> Void

    public init(error: ColorVisionAssistProfileError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            if error == .corruptedData {
                Button("Reset", action: onReset)
                    .font(.footnote.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(8)
    }
}

public struct ColorVisionAssistCardView: View {
    @ObservedObject public var controller: ColorVisionAssistProfileController

    public init(controller: ColorVisionAssistProfileController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Color Vision Assist")
                .font(.headline)

            if let error = controller.lastError {
                ColorVisionAssistErrorBannerView(error: error) {
                    controller.reset()
                }
            }

            Picker(
                "Mode",
                selection: Binding(
                    get: { controller.snapshot.mode },
                    set: { controller.setMode($0) }
                )
            ) {
                ForEach(ColorVisionMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }

            Toggle(
                "Show Shape Markers on Tiles",
                isOn: Binding(
                    get: { controller.snapshot.showShapeMarkers },
                    set: { controller.setShowShapeMarkers($0) }
                )
            )

            Stepper(
                "Contrast Boost: \(controller.snapshot.contrastBoostPercent)%",
                value: Binding(
                    get: { controller.snapshot.contrastBoostPercent },
                    set: { controller.setContrastBoostPercent($0) }
                ),
                in: ColorVisionAssistBounds.minContrastBoostPercent...ColorVisionAssistBounds.maxContrastBoostPercent,
                step: ColorVisionAssistBounds.stepPercent
            )
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
