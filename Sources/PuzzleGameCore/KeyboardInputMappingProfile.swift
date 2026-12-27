import Foundation

public enum KeyboardAction: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case moveUp
    case moveDown
    case moveLeft
    case moveRight
    case undo
    case pause
    case restart

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .moveUp:
            return "Move Up"
        case .moveDown:
            return "Move Down"
        case .moveLeft:
            return "Move Left"
        case .moveRight:
            return "Move Right"
        case .undo:
            return "Undo"
        case .pause:
            return "Pause"
        case .restart:
            return "Restart"
        }
    }
}

public enum KeyboardBindingPreset: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case arrows
    case wasd
    case vim
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .arrows:
            return "Arrows"
        case .wasd:
            return "WASD"
        case .vim:
            return "HJKL"
        case .custom:
            return "Custom"
        }
    }

    public var defaultBindings: [KeyboardAction: String] {
        switch self {
        case .arrows, .custom:
            return [
                .moveUp: "arrowup",
                .moveDown: "arrowdown",
                .moveLeft: "arrowleft",
                .moveRight: "arrowright",
                .undo: "z",
                .pause: "p",
                .restart: "r"
            ]
        case .wasd:
            return [
                .moveUp: "w",
                .moveDown: "s",
                .moveLeft: "a",
                .moveRight: "d",
                .undo: "z",
                .pause: "p",
                .restart: "r"
            ]
        case .vim:
            return [
                .moveUp: "k",
                .moveDown: "j",
                .moveLeft: "h",
                .moveRight: "l",
                .undo: "u",
                .pause: "p",
                .restart: "r"
            ]
        }
    }
}

public enum KeyboardKeyNormalizer {
    private static let namedKeys: Set<String> = [
        "arrowup",
        "arrowdown",
        "arrowleft",
        "arrowright",
        "space",
        "escape",
        "enter",
        "backspace"
    ]

    public static func normalize(_ rawKey: String) -> String? {
        let normalized = rawKey
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        guard !normalized.isEmpty else {
            return nil
        }
        if namedKeys.contains(normalized) {
            return normalized
        }
        if normalized.count == 1, let scalar = normalized.unicodeScalars.first {
            let isLowerAlpha = scalar.value >= 97 && scalar.value <= 122
            let isDigit = scalar.value >= 48 && scalar.value <= 57
            if isLowerAlpha || isDigit {
                return normalized
            }
        }
        return nil
    }
}

public struct KeyboardInputMappingSnapshot: Codable, Equatable, Sendable {
    public let preset: KeyboardBindingPreset
    public let bindings: [KeyboardAction: String]

    public init(
        preset: KeyboardBindingPreset = .arrows,
        bindings: [KeyboardAction: String]? = nil
    ) {
        self.preset = preset
        self.bindings = bindings ?? preset.defaultBindings
    }

    public var isValid: Bool {
        guard bindings.count == KeyboardAction.allCases.count else {
            return false
        }
        var seenKeys: Set<String> = []
        for action in KeyboardAction.allCases {
            guard let rawKey = bindings[action],
                  let normalized = KeyboardKeyNormalizer.normalize(rawKey),
                  normalized == rawKey,
                  !seenKeys.contains(normalized) else {
                return false
            }
            seenKeys.insert(normalized)
        }
        return true
    }

    public func key(for action: KeyboardAction) -> String? {
        bindings[action]
    }

    public func action(forKey rawKey: String) -> KeyboardAction? {
        guard let normalized = KeyboardKeyNormalizer.normalize(rawKey) else {
            return nil
        }
        return bindings.first(where: { $0.value == normalized })?.key
    }
}

public enum KeyboardInputMappingError: Error, Equatable, Sendable {
    case invalidKey
    case duplicateBinding(existingAction: KeyboardAction)
    case corruptedData
    case persistenceFailure

    public var message: String {
        switch self {
        case .invalidKey:
            return "Enter a single letter, digit, or supported navigation key."
        case .duplicateBinding(let existingAction):
            return "That key is already assigned to \(existingAction.displayName)."
        case .corruptedData:
            return "Saved keyboard mappings are corrupted. Reset to restore editing."
        case .persistenceFailure:
            return "Unable to save keyboard mapping settings."
        }
    }
}

public protocol KeyboardInputMappingStore {
    func load() throws -> KeyboardInputMappingSnapshot?
    func save(_ snapshot: KeyboardInputMappingSnapshot) throws
    func clear() throws
}

public final class InMemoryKeyboardInputMappingStore: KeyboardInputMappingStore {
    private var stored: KeyboardInputMappingSnapshot?
    public var shouldFailLoad: Bool = false
    public var shouldFailSave: Bool = false
    public var shouldFailClear: Bool = false
    public private(set) var saveCallCount: Int = 0

    public init(initial: KeyboardInputMappingSnapshot? = nil) {
        self.stored = initial
    }

    public func load() throws -> KeyboardInputMappingSnapshot? {
        if shouldFailLoad {
            throw KeyboardInputMappingError.corruptedData
        }
        return stored
    }

    public func save(_ snapshot: KeyboardInputMappingSnapshot) throws {
        if shouldFailSave {
            throw KeyboardInputMappingError.persistenceFailure
        }
        guard snapshot.isValid else {
            throw KeyboardInputMappingError.corruptedData
        }
        stored = snapshot
        saveCallCount += 1
    }

    public func clear() throws {
        if shouldFailClear {
            throw KeyboardInputMappingError.persistenceFailure
        }
        stored = nil
    }
}

public final class UserDefaultsKeyboardInputMappingStore: KeyboardInputMappingStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle.keyboardInputMappingProfile.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> KeyboardInputMappingSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        guard let decoded = try? decoder.decode(KeyboardInputMappingSnapshot.self, from: data),
              decoded.isValid else {
            throw KeyboardInputMappingError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: KeyboardInputMappingSnapshot) throws {
        guard snapshot.isValid else {
            throw KeyboardInputMappingError.corruptedData
        }
        guard let data = try? encoder.encode(snapshot) else {
            throw KeyboardInputMappingError.persistenceFailure
        }
        userDefaults.set(data, forKey: key)
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class KeyboardInputMappingController: ObservableObject {
    @Published public private(set) var snapshot: KeyboardInputMappingSnapshot
    @Published public private(set) var lastError: KeyboardInputMappingError?

    private let store: KeyboardInputMappingStore

    public init(store: KeyboardInputMappingStore = InMemoryKeyboardInputMappingStore()) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.lastError = nil
            } else {
                self.snapshot = KeyboardInputMappingSnapshot()
                self.lastError = nil
            }
        } catch let error as KeyboardInputMappingError {
            self.snapshot = KeyboardInputMappingSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = KeyboardInputMappingSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func applyPreset(_ preset: KeyboardBindingPreset) -> Bool {
        guard ensureEditable() else { return false }
        let targetBindings = preset == .custom ? snapshot.bindings : preset.defaultBindings
        let candidate = KeyboardInputMappingSnapshot(preset: preset, bindings: targetBindings)
        return persist(candidate)
    }

    @discardableResult
    public func setKey(_ rawKey: String, for action: KeyboardAction) -> Bool {
        guard ensureEditable() else { return false }
        guard let normalized = KeyboardKeyNormalizer.normalize(rawKey) else {
            lastError = .invalidKey
            return false
        }
        if let existing = snapshot.bindings.first(where: { $0.key != action && $0.value == normalized })?.key {
            lastError = .duplicateBinding(existingAction: existing)
            return false
        }
        var updated = snapshot.bindings
        updated[action] = normalized
        let matchedPreset = Self.matchingPreset(for: updated)
        let candidate = KeyboardInputMappingSnapshot(preset: matchedPreset, bindings: updated)
        return persist(candidate)
    }

    public func resolveAction(forKey rawKey: String) -> KeyboardAction? {
        snapshot.action(forKey: rawKey)
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = KeyboardInputMappingSnapshot()
            lastError = nil
            return true
        } catch let error as KeyboardInputMappingError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }

    private static func matchingPreset(for bindings: [KeyboardAction: String]) -> KeyboardBindingPreset {
        for preset in [KeyboardBindingPreset.arrows, .wasd, .vim] {
            if bindings == preset.defaultBindings {
                return preset
            }
        }
        return .custom
    }

    private func ensureEditable() -> Bool {
        if lastError == .corruptedData {
            return false
        }
        return true
    }

    private func persist(_ candidate: KeyboardInputMappingSnapshot) -> Bool {
        guard candidate != snapshot else {
            lastError = nil
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as KeyboardInputMappingError {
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

public struct KeyboardInputMappingErrorBannerView: View {
    public let error: KeyboardInputMappingError
    public let onReset: () -> Void

    public init(error: KeyboardInputMappingError, onReset: @escaping () -> Void) {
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

public struct KeyboardInputMappingCardView: View {
    @ObservedObject public var controller: KeyboardInputMappingController

    public init(controller: KeyboardInputMappingController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Keyboard Input Mapping")
                .font(.headline)

            if let error = controller.lastError {
                KeyboardInputMappingErrorBannerView(error: error) {
                    controller.reset()
                }
            }

            Picker(
                "Preset",
                selection: Binding(
                    get: { controller.snapshot.preset },
                    set: { controller.applyPreset($0) }
                )
            ) {
                ForEach(KeyboardBindingPreset.allCases) { preset in
                    Text(preset.displayName).tag(preset)
                }
            }
            .pickerStyle(.segmented)

            ForEach(KeyboardAction.allCases) { action in
                HStack {
                    Text(action.displayName)
                    Spacer()
                    Text((controller.snapshot.key(for: action) ?? "-").uppercased())
                        .font(.system(.body, design: .monospaced))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.15))
                        .cornerRadius(6)
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
