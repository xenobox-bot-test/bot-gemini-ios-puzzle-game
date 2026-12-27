import Foundation

public enum DyslexiaTypographyBounds {
    public static let minLetterSpacing: Double = 0.0
    public static let maxLetterSpacing: Double = 3.0
    public static let minLineSpacingMultiplier: Double = 1.0
    public static let maxLineSpacingMultiplier: Double = 2.0

    public static func isValidLetterSpacing(_ value: Double) -> Bool {
        value.isFinite && value >= minLetterSpacing && value <= maxLetterSpacing
    }

    public static func isValidLineSpacingMultiplier(_ value: Double) -> Bool {
        value.isFinite && value >= minLineSpacingMultiplier && value <= maxLineSpacingMultiplier
    }
}

public enum DigitLegibilityStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case standard
    case tabular
    case slashedZero

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard:
            return "Standard"
        case .tabular:
            return "Tabular"
        case .slashedZero:
            return "Slashed Zero"
        }
    }
}

public struct DyslexiaFriendlyTypographyPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let letterSpacingPoints: Double
    public let lineSpacingMultiplier: Double
    public let digitStyle: DigitLegibilityStyle
    public let boldHUDLabels: Bool

    public init(
        enabled: Bool = false,
        letterSpacingPoints: Double = 0.8,
        lineSpacingMultiplier: Double = 1.25,
        digitStyle: DigitLegibilityStyle = .tabular,
        boldHUDLabels: Bool = true
    ) {
        self.enabled = enabled
        self.letterSpacingPoints = Self.clamp(
            letterSpacingPoints,
            min: DyslexiaTypographyBounds.minLetterSpacing,
            max: DyslexiaTypographyBounds.maxLetterSpacing,
            fallback: 0.8
        )
        self.lineSpacingMultiplier = Self.clamp(
            lineSpacingMultiplier,
            min: DyslexiaTypographyBounds.minLineSpacingMultiplier,
            max: DyslexiaTypographyBounds.maxLineSpacingMultiplier,
            fallback: 1.25
        )
        self.digitStyle = digitStyle
        self.boldHUDLabels = boldHUDLabels
    }

    private static func clamp(_ value: Double, min lower: Double, max upper: Double, fallback: Double) -> Double {
        guard value.isFinite else {
            return fallback
        }
        return Swift.min(upper, Swift.max(lower, value))
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case letterSpacingPoints
        case lineSpacingMultiplier
        case digitStyle
        case boldHUDLabels
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedLetterSpacing = try container.decode(Double.self, forKey: .letterSpacingPoints)
        guard DyslexiaTypographyBounds.isValidLetterSpacing(decodedLetterSpacing) else {
            throw DecodingError.dataCorruptedError(
                forKey: .letterSpacingPoints,
                in: container,
                debugDescription: "letterSpacingPoints must be between 0.0 and 3.0"
            )
        }
        let decodedLineMultiplier = try container.decode(Double.self, forKey: .lineSpacingMultiplier)
        guard DyslexiaTypographyBounds.isValidLineSpacingMultiplier(decodedLineMultiplier) else {
            throw DecodingError.dataCorruptedError(
                forKey: .lineSpacingMultiplier,
                in: container,
                debugDescription: "lineSpacingMultiplier must be between 1.0 and 2.0"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.letterSpacingPoints = decodedLetterSpacing
        self.lineSpacingMultiplier = decodedLineMultiplier
        self.digitStyle = try container.decode(DigitLegibilityStyle.self, forKey: .digitStyle)
        self.boldHUDLabels = try container.decode(Bool.self, forKey: .boldHUDLabels)
    }

    public static let `default` = DyslexiaFriendlyTypographyPreferencesSnapshot()

    public func effectiveLetterSpacing() -> Double {
        enabled ? letterSpacingPoints : 0.0
    }

    public func effectiveLineSpacing(basePointSize: Double) -> Double {
        guard enabled, basePointSize.isFinite, basePointSize > 0 else {
            return 0.0
        }
        return basePointSize * (lineSpacingMultiplier - 1.0)
    }

    public func effectiveDigitStyle() -> DigitLegibilityStyle {
        enabled ? digitStyle : .standard
    }
}

public enum DyslexiaFriendlyTypographyPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load typography preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save typography preferences: \(detail)"
        case .corruptedData(let detail):
            return "Typography preferences were corrupted: \(detail)"
        }
    }
}

public protocol DyslexiaFriendlyTypographyPreferencesStore: AnyObject {
    func load() throws -> DyslexiaFriendlyTypographyPreferencesSnapshot?
    func save(_ snapshot: DyslexiaFriendlyTypographyPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryDyslexiaFriendlyTypographyPreferencesStore: DyslexiaFriendlyTypographyPreferencesStore {
    public private(set) var storedSnapshot: DyslexiaFriendlyTypographyPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: DyslexiaFriendlyTypographyPreferencesError?
    public var forcedSaveError: DyslexiaFriendlyTypographyPreferencesError?

    public init(initialSnapshot: DyslexiaFriendlyTypographyPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> DyslexiaFriendlyTypographyPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: DyslexiaFriendlyTypographyPreferencesSnapshot) throws {
        if let forcedSaveError {
            throw forcedSaveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        clearCallCount += 1
        storedSnapshot = nil
    }
}

public final class UserDefaultsDyslexiaFriendlyTypographyPreferencesStore: DyslexiaFriendlyTypographyPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.dyslexiaTypographyPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> DyslexiaFriendlyTypographyPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(DyslexiaFriendlyTypographyPreferencesSnapshot.self, from: data)
        } catch {
            throw DyslexiaFriendlyTypographyPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: DyslexiaFriendlyTypographyPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw DyslexiaFriendlyTypographyPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class DyslexiaFriendlyTypographyPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: DyslexiaFriendlyTypographyPreferencesSnapshot
    @Published public private(set) var error: DyslexiaFriendlyTypographyPreferencesError?

    private let store: DyslexiaFriendlyTypographyPreferencesStore

    public init(store: DyslexiaFriendlyTypographyPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as DyslexiaFriendlyTypographyPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        apply(
            DyslexiaFriendlyTypographyPreferencesSnapshot(
                enabled: enabled,
                letterSpacingPoints: snapshot.letterSpacingPoints,
                lineSpacingMultiplier: snapshot.lineSpacingMultiplier,
                digitStyle: snapshot.digitStyle,
                boldHUDLabels: snapshot.boldHUDLabels
            )
        )
    }

    @discardableResult
    public func setLetterSpacingPoints(_ points: Double) -> Bool {
        apply(
            DyslexiaFriendlyTypographyPreferencesSnapshot(
                enabled: snapshot.enabled,
                letterSpacingPoints: points,
                lineSpacingMultiplier: snapshot.lineSpacingMultiplier,
                digitStyle: snapshot.digitStyle,
                boldHUDLabels: snapshot.boldHUDLabels
            )
        )
    }

    @discardableResult
    public func setLineSpacingMultiplier(_ multiplier: Double) -> Bool {
        apply(
            DyslexiaFriendlyTypographyPreferencesSnapshot(
                enabled: snapshot.enabled,
                letterSpacingPoints: snapshot.letterSpacingPoints,
                lineSpacingMultiplier: multiplier,
                digitStyle: snapshot.digitStyle,
                boldHUDLabels: snapshot.boldHUDLabels
            )
        )
    }

    @discardableResult
    public func setDigitStyle(_ style: DigitLegibilityStyle) -> Bool {
        apply(
            DyslexiaFriendlyTypographyPreferencesSnapshot(
                enabled: snapshot.enabled,
                letterSpacingPoints: snapshot.letterSpacingPoints,
                lineSpacingMultiplier: snapshot.lineSpacingMultiplier,
                digitStyle: style,
                boldHUDLabels: snapshot.boldHUDLabels
            )
        )
    }

    @discardableResult
    public func setBoldHUDLabels(_ bold: Bool) -> Bool {
        apply(
            DyslexiaFriendlyTypographyPreferencesSnapshot(
                enabled: snapshot.enabled,
                letterSpacingPoints: snapshot.letterSpacingPoints,
                lineSpacingMultiplier: snapshot.lineSpacingMultiplier,
                digitStyle: snapshot.digitStyle,
                boldHUDLabels: bold
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            return true
        } catch let prefError as DyslexiaFriendlyTypographyPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }

    public func clearError() {
        error = nil
    }

    private func apply(_ candidate: DyslexiaFriendlyTypographyPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as DyslexiaFriendlyTypographyPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct DyslexiaFriendlyTypographyErrorBannerView: View {
    public let error: DyslexiaFriendlyTypographyPreferencesError
    public let onReset: () -> Void

    public init(error: DyslexiaFriendlyTypographyPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.08))
        .cornerRadius(8)
    }
}

public struct DyslexiaFriendlyTypographyCardView: View {
    @ObservedObject private var controller: DyslexiaFriendlyTypographyPreferencesController

    public init(controller: DyslexiaFriendlyTypographyPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                DyslexiaFriendlyTypographyErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Dyslexia-Friendly Typography",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            VStack(alignment: .leading, spacing: 4) {
                Text("Letter Spacing: \(String(format: "%.1f", controller.snapshot.letterSpacingPoints)) pt")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.letterSpacingPoints },
                        set: { _ = controller.setLetterSpacingPoints($0) }
                    ),
                    in: DyslexiaTypographyBounds.minLetterSpacing...DyslexiaTypographyBounds.maxLetterSpacing,
                    step: 0.2
                )
            }
            .disabled(!controller.snapshot.enabled)
            VStack(alignment: .leading, spacing: 4) {
                Text("Line Spacing: \(Int((controller.snapshot.lineSpacingMultiplier * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.lineSpacingMultiplier },
                        set: { _ = controller.setLineSpacingMultiplier($0) }
                    ),
                    in: DyslexiaTypographyBounds.minLineSpacingMultiplier...DyslexiaTypographyBounds.maxLineSpacingMultiplier,
                    step: 0.05
                )
            }
            .disabled(!controller.snapshot.enabled)
            Picker(
                "Digit Style",
                selection: Binding(
                    get: { controller.snapshot.digitStyle },
                    set: { _ = controller.setDigitStyle($0) }
                )
            ) {
                ForEach(DigitLegibilityStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Bold HUD Labels",
                isOn: Binding(
                    get: { controller.snapshot.boldHUDLabels },
                    set: { _ = controller.setBoldHUDLabels($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
        }
    }
}
#endif
