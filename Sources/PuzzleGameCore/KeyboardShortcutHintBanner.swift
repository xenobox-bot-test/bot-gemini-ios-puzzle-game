import Foundation

public enum KeyboardShortcutHintLayout: String, Codable, Equatable, Sendable, CaseIterable {
    case arrows
    case wasd
    case vim

    public var displayName: String {
        switch self {
        case .arrows:
            return "Arrows"
        case .wasd:
            return "WASD"
        case .vim:
            return "HJKL"
        }
    }

    public var keyLegend: String {
        switch self {
        case .arrows:
            return "← ↑ ↓ →"
        case .wasd:
            return "W A S D"
        case .vim:
            return "H J K L"
        }
    }
}

public struct KeyboardShortcutHintBannerSnapshot: Codable, Equatable, Sendable {
    public let isVisible: Bool
    public let layout: KeyboardShortcutHintLayout
    public let dismissedCount: Int

    public init(
        isVisible: Bool = true,
        layout: KeyboardShortcutHintLayout = .arrows,
        dismissedCount: Int = 0
    ) {
        self.isVisible = isVisible
        self.layout = layout
        self.dismissedCount = max(0, dismissedCount)
    }

    public var statusLabel: String {
        isVisible ? "Keys: \(layout.keyLegend)" : "Shortcut hints hidden"
    }
}

public enum KeyboardShortcutHintBannerError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Keyboard shortcut hint data could not be loaded."
        case .saveFailed:
            return "Keyboard shortcut hint data could not be saved."
        }
    }
}

public protocol KeyboardShortcutHintBannerStore {
    func load() throws -> KeyboardShortcutHintBannerSnapshot
    func save(_ snapshot: KeyboardShortcutHintBannerSnapshot) throws
    func clear()
}

public final class InMemoryKeyboardShortcutHintBannerStore: KeyboardShortcutHintBannerStore {
    private var snapshot: KeyboardShortcutHintBannerSnapshot

    public init(initialSnapshot: KeyboardShortcutHintBannerSnapshot = KeyboardShortcutHintBannerSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> KeyboardShortcutHintBannerSnapshot {
        snapshot
    }

    public func save(_ snapshot: KeyboardShortcutHintBannerSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = KeyboardShortcutHintBannerSnapshot()
    }
}

public final class UserDefaultsKeyboardShortcutHintBannerStore: KeyboardShortcutHintBannerStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let isVisible: Bool
        let layout: KeyboardShortcutHintLayout
        let dismissedCount: Int
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.keyboard_shortcut_hint_banner.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> KeyboardShortcutHintBannerSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return KeyboardShortcutHintBannerSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard raw.dismissedCount >= 0 else {
                throw KeyboardShortcutHintBannerError.corruptedData
            }
            return KeyboardShortcutHintBannerSnapshot(
                isVisible: raw.isVisible,
                layout: raw.layout,
                dismissedCount: raw.dismissedCount
            )
        } catch let error as KeyboardShortcutHintBannerError {
            throw error
        } catch {
            throw KeyboardShortcutHintBannerError.corruptedData
        }
    }

    public func save(_ snapshot: KeyboardShortcutHintBannerSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw KeyboardShortcutHintBannerError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class KeyboardShortcutHintBannerController {
    private let store: KeyboardShortcutHintBannerStore
    public private(set) var snapshot: KeyboardShortcutHintBannerSnapshot
    public private(set) var lastError: KeyboardShortcutHintBannerError?

    public init(store: KeyboardShortcutHintBannerStore = InMemoryKeyboardShortcutHintBannerStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as KeyboardShortcutHintBannerError {
            self.snapshot = KeyboardShortcutHintBannerSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = KeyboardShortcutHintBannerSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectLayout(_ layout: KeyboardShortcutHintLayout) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.layout != layout else {
            return false
        }
        return persist(KeyboardShortcutHintBannerSnapshot(
            isVisible: snapshot.isVisible,
            layout: layout,
            dismissedCount: snapshot.dismissedCount
        ))
    }

    @discardableResult
    public func dismiss() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        return persist(KeyboardShortcutHintBannerSnapshot(
            isVisible: false,
            layout: snapshot.layout,
            dismissedCount: snapshot.dismissedCount + 1
        ))
    }

    @discardableResult
    public func show() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard !snapshot.isVisible else {
            return false
        }
        return persist(KeyboardShortcutHintBannerSnapshot(
            isVisible: true,
            layout: snapshot.layout,
            dismissedCount: snapshot.dismissedCount
        ))
    }

    public func reset() {
        store.clear()
        snapshot = KeyboardShortcutHintBannerSnapshot()
        lastError = nil
    }

    private func persist(_ updated: KeyboardShortcutHintBannerSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as KeyboardShortcutHintBannerError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum KeyboardShortcutHintBannerVisualState: String, Equatable, Sendable {
    case visible
    case hidden
}

@available(macOS 11.0, iOS 14.0, *)
public struct KeyboardShortcutHintBannerCardView: View {
    public let snapshot: KeyboardShortcutHintBannerSnapshot
    public let onSelectLayout: ((KeyboardShortcutHintLayout) -> Void)?
    public let onDismiss: (() -> Void)?
    public let onShow: (() -> Void)?

    public init(
        snapshot: KeyboardShortcutHintBannerSnapshot,
        onSelectLayout: ((KeyboardShortcutHintLayout) -> Void)? = nil,
        onDismiss: (() -> Void)? = nil,
        onShow: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectLayout = onSelectLayout
        self.onDismiss = onDismiss
        self.onShow = onShow
    }

    public var visualState: KeyboardShortcutHintBannerVisualState {
        snapshot.isVisible ? .visible : .hidden
    }

    public var accessibilitySummary: String {
        if snapshot.isVisible {
            return "Keyboard shortcut hints showing \(snapshot.layout.displayName) keys."
        }
        return "Keyboard shortcut hints are hidden."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.isVisible ? "keyboard" : "keyboard.badge.ellipsis")
                    .foregroundColor(snapshot.isVisible ? .accentColor : .secondary)
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if snapshot.isVisible, let onDismiss {
                    Button("Hide", action: onDismiss)
                        .font(.caption2.weight(.semibold))
                } else if !snapshot.isVisible, let onShow {
                    Button("Show", action: onShow)
                        .font(.caption2.weight(.semibold))
                }
            }
            if snapshot.isVisible, let onSelectLayout {
                HStack(spacing: 6) {
                    ForEach(KeyboardShortcutHintLayout.allCases, id: \.self) { layout in
                        Button(layout.displayName) {
                            onSelectLayout(layout)
                        }
                        .font(.caption2.weight(snapshot.layout == layout ? .bold : .regular))
                    }
                }
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct KeyboardShortcutHintBannerErrorView: View {
    public let error: KeyboardShortcutHintBannerError
    public let onReset: (() -> Void)?

    public init(error: KeyboardShortcutHintBannerError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(error.userFacingMessage))
    }
}
#endif
