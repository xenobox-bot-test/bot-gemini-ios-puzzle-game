import Foundation

public enum AppLanguageOption: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case system
    case english
    case korean
    case japanese
    case spanish
    case french
    case german
    case simplifiedChinese

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .system:
            return "System Default"
        case .english:
            return "English"
        case .korean:
            return "한국어"
        case .japanese:
            return "日本語"
        case .spanish:
            return "Español"
        case .french:
            return "Français"
        case .german:
            return "Deutsch"
        case .simplifiedChinese:
            return "简体中文"
        }
    }

    public var languageCode: String? {
        switch self {
        case .system:
            return nil
        case .english:
            return "en"
        case .korean:
            return "ko"
        case .japanese:
            return "ja"
        case .spanish:
            return "es"
        case .french:
            return "fr"
        case .german:
            return "de"
        case .simplifiedChinese:
            return "zh-Hans"
        }
    }

    public var isRightToLeft: Bool {
        false
    }
}

public enum ScoreNumberFormatStyle: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case grouped
    case plain
    case compact

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .grouped:
            return "Grouped (1,234)"
        case .plain:
            return "Plain (1234)"
        case .compact:
            return "Compact (1.2K)"
        }
    }
}

public enum RelativeDateDisplayStyle: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case relative
    case shortNumeric
    case mediumText

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .relative:
            return "Relative"
        case .shortNumeric:
            return "Short Numeric"
        case .mediumText:
            return "Medium Text"
        }
    }
}

public struct LanguageLocalizationPreferencesSnapshot: Codable, Equatable, Sendable {
    public let language: AppLanguageOption
    public let numberFormat: ScoreNumberFormatStyle
    public let useLocalizedDigits: Bool
    public let dateStyle: RelativeDateDisplayStyle

    public init(
        language: AppLanguageOption = .system,
        numberFormat: ScoreNumberFormatStyle = .grouped,
        useLocalizedDigits: Bool = false,
        dateStyle: RelativeDateDisplayStyle = .relative
    ) {
        self.language = language
        self.numberFormat = numberFormat
        self.useLocalizedDigits = useLocalizedDigits
        self.dateStyle = dateStyle
    }

    public static let `default` = LanguageLocalizationPreferencesSnapshot()

    public func effectiveLocaleIdentifier(systemLocaleIdentifier: String = "en_US") -> String {
        language.languageCode ?? systemLocaleIdentifier
    }

    public func formatScore(_ score: Int, systemLocaleIdentifier: String = "en_US") -> String {
        let clampedScore = max(0, score)
        let localeID = effectiveLocaleIdentifier(systemLocaleIdentifier: systemLocaleIdentifier)
        switch numberFormat {
        case .plain:
            return String(clampedScore)
        case .grouped:
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.locale = Locale(identifier: localeID)
            formatter.usesGroupingSeparator = true
            if useLocalizedDigits {
                return formatter.string(from: NSNumber(value: clampedScore)) ?? String(clampedScore)
            }
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.groupingSeparator = ","
            return formatter.string(from: NSNumber(value: clampedScore)) ?? String(clampedScore)
        case .compact:
            if clampedScore >= 1_000_000 {
                let value = Double(clampedScore) / 1_000_000.0
                return String(format: "%.1fM", locale: Locale(identifier: "en_US_POSIX"), value)
            } else if clampedScore >= 1_000 {
                let value = Double(clampedScore) / 1_000.0
                return String(format: "%.1fK", locale: Locale(identifier: "en_US_POSIX"), value)
            } else {
                return String(clampedScore)
            }
        }
    }
}

public enum LanguageLocalizationPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case persistenceFailure(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved language preferences could not be read. Reset to defaults to continue."
        case .persistenceFailure(let detail):
            return "Could not save language preferences: \(detail)"
        }
    }
}

public protocol LanguageLocalizationPreferencesStore: AnyObject {
    func load() throws -> LanguageLocalizationPreferencesSnapshot?
    func save(_ snapshot: LanguageLocalizationPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryLanguageLocalizationPreferencesStore: LanguageLocalizationPreferencesStore {
    public var storedSnapshot: LanguageLocalizationPreferencesSnapshot?
    public var loadError: LanguageLocalizationPreferencesError?
    public var saveError: LanguageLocalizationPreferencesError?
    public var clearError: LanguageLocalizationPreferencesError?
    public private(set) var saveCallCount: Int = 0

    public init(initial: LanguageLocalizationPreferencesSnapshot? = nil) {
        self.storedSnapshot = initial
    }

    public func load() throws -> LanguageLocalizationPreferencesSnapshot? {
        if let loadError {
            throw loadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: LanguageLocalizationPreferencesSnapshot) throws {
        if let saveError {
            throw saveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        if let clearError {
            throw clearError
        }
        storedSnapshot = nil
    }
}

public final class UserDefaultsLanguageLocalizationPreferencesStore: LanguageLocalizationPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.language_localization_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> LanguageLocalizationPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(LanguageLocalizationPreferencesSnapshot.self, from: data)
        } catch {
            throw LanguageLocalizationPreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: LanguageLocalizationPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw LanguageLocalizationPreferencesError.persistenceFailure(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class LanguageLocalizationPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: LanguageLocalizationPreferencesSnapshot
    @Published public private(set) var error: LanguageLocalizationPreferencesError?
    @Published public private(set) var isCorrupted: Bool = false

    private let store: LanguageLocalizationPreferencesStore

    public init(store: LanguageLocalizationPreferencesStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? .default
        } catch let prefError as LanguageLocalizationPreferencesError {
            self.snapshot = .default
            self.error = prefError
            if prefError == .corruptedData {
                self.isCorrupted = true
            }
        } catch {
            self.snapshot = .default
            self.error = .persistenceFailure(error.localizedDescription)
        }
    }

    @discardableResult
    public func setLanguage(_ language: AppLanguageOption) -> Bool {
        update(
            LanguageLocalizationPreferencesSnapshot(
                language: language,
                numberFormat: snapshot.numberFormat,
                useLocalizedDigits: snapshot.useLocalizedDigits,
                dateStyle: snapshot.dateStyle
            )
        )
    }

    @discardableResult
    public func setNumberFormat(_ numberFormat: ScoreNumberFormatStyle) -> Bool {
        update(
            LanguageLocalizationPreferencesSnapshot(
                language: snapshot.language,
                numberFormat: numberFormat,
                useLocalizedDigits: snapshot.useLocalizedDigits,
                dateStyle: snapshot.dateStyle
            )
        )
    }

    @discardableResult
    public func setUseLocalizedDigits(_ useLocalizedDigits: Bool) -> Bool {
        update(
            LanguageLocalizationPreferencesSnapshot(
                language: snapshot.language,
                numberFormat: snapshot.numberFormat,
                useLocalizedDigits: useLocalizedDigits,
                dateStyle: snapshot.dateStyle
            )
        )
    }

    @discardableResult
    public func setDateStyle(_ dateStyle: RelativeDateDisplayStyle) -> Bool {
        update(
            LanguageLocalizationPreferencesSnapshot(
                language: snapshot.language,
                numberFormat: snapshot.numberFormat,
                useLocalizedDigits: snapshot.useLocalizedDigits,
                dateStyle: dateStyle
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            isCorrupted = false
            return true
        } catch let prefError as LanguageLocalizationPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }

    private func update(_ next: LanguageLocalizationPreferencesSnapshot) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard next != snapshot else {
            return true
        }
        do {
            try store.save(next)
            snapshot = next
            error = nil
            return true
        } catch let prefError as LanguageLocalizationPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct LanguageLocalizationPreferencesErrorBannerView: View {
    public let error: LanguageLocalizationPreferencesError
    public let onReset: () -> Void

    public init(error: LanguageLocalizationPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(error.userMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
    }
}

public struct LanguageLocalizationPreferencesCardView: View {
    @ObservedObject private var controller: LanguageLocalizationPreferencesController

    public init(controller: LanguageLocalizationPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                LanguageLocalizationPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Language",
                selection: Binding(
                    get: { controller.snapshot.language },
                    set: { _ = controller.setLanguage($0) }
                )
            ) {
                ForEach(AppLanguageOption.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Picker(
                "Score Format",
                selection: Binding(
                    get: { controller.snapshot.numberFormat },
                    set: { _ = controller.setNumberFormat($0) }
                )
            ) {
                ForEach(ScoreNumberFormatStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            Toggle(
                "Use Localized Digits",
                isOn: Binding(
                    get: { controller.snapshot.useLocalizedDigits },
                    set: { _ = controller.setUseLocalizedDigits($0) }
                )
            )
            Picker(
                "Date Style",
                selection: Binding(
                    get: { controller.snapshot.dateStyle },
                    set: { _ = controller.setDateStyle($0) }
                )
            ) {
                ForEach(RelativeDateDisplayStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
        }
    }
}
#endif
