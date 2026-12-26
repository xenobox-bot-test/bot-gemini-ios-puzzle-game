import Foundation

public enum TouchTargetSizeOption: String, Codable, Equatable, Sendable, CaseIterable {
    case compact
    case regular
    case large

    public var displayName: String {
        switch self {
        case .compact:
            return "Compact"
        case .regular:
            return "Regular"
        case .large:
            return "Large"
        }
    }

    public var minimumPoints: Double {
        switch self {
        case .compact:
            return 40
        case .regular:
            return 44
        case .large:
            return 52
        }
    }
}

public struct TouchTargetSizePreferenceSnapshot: Codable, Equatable, Sendable {
    public let sizeOption: TouchTargetSizeOption
    public let expandSwipeMargins: Bool

    public init(
        sizeOption: TouchTargetSizeOption = .regular,
        expandSwipeMargins: Bool = false
    ) {
        self.sizeOption = sizeOption
        self.expandSwipeMargins = expandSwipeMargins
    }

    public var statusLabel: String {
        let base = "\(sizeOption.displayName) (\(Int(sizeOption.minimumPoints))pt)"
        return expandSwipeMargins ? "\(base) + margins" : base
    }
}

public enum TouchTargetSizePreferenceError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Touch target size preference could not be loaded."
        case .saveFailed:
            return "Touch target size preference could not be saved."
        }
    }
}

public protocol TouchTargetSizePreferenceStore {
    func load() throws -> TouchTargetSizePreferenceSnapshot
    func save(_ snapshot: TouchTargetSizePreferenceSnapshot) throws
    func clear()
}

public final class InMemoryTouchTargetSizePreferenceStore: TouchTargetSizePreferenceStore {
    private var snapshot: TouchTargetSizePreferenceSnapshot

    public init(initialSnapshot: TouchTargetSizePreferenceSnapshot = TouchTargetSizePreferenceSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TouchTargetSizePreferenceSnapshot {
        snapshot
    }

    public func save(_ snapshot: TouchTargetSizePreferenceSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TouchTargetSizePreferenceSnapshot()
    }
}

public final class UserDefaultsTouchTargetSizePreferenceStore: TouchTargetSizePreferenceStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.touch_target_size_preference.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TouchTargetSizePreferenceSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TouchTargetSizePreferenceSnapshot()
        }
        do {
            return try decoder.decode(TouchTargetSizePreferenceSnapshot.self, from: data)
        } catch {
            throw TouchTargetSizePreferenceError.corruptedData
        }
    }

    public func save(_ snapshot: TouchTargetSizePreferenceSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TouchTargetSizePreferenceError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TouchTargetSizePreferenceController {
    private let store: TouchTargetSizePreferenceStore
    public private(set) var snapshot: TouchTargetSizePreferenceSnapshot
    public private(set) var lastError: TouchTargetSizePreferenceError?

    public init(store: TouchTargetSizePreferenceStore = InMemoryTouchTargetSizePreferenceStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TouchTargetSizePreferenceError {
            self.snapshot = TouchTargetSizePreferenceSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TouchTargetSizePreferenceSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectSizeOption(_ option: TouchTargetSizeOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.sizeOption != option else {
            return false
        }
        return persist(TouchTargetSizePreferenceSnapshot(
            sizeOption: option,
            expandSwipeMargins: snapshot.expandSwipeMargins
        ))
    }

    @discardableResult
    public func setExpandSwipeMargins(_ expand: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.expandSwipeMargins != expand else {
            return false
        }
        return persist(TouchTargetSizePreferenceSnapshot(
            sizeOption: snapshot.sizeOption,
            expandSwipeMargins: expand
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TouchTargetSizePreferenceSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TouchTargetSizePreferenceSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TouchTargetSizePreferenceError {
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

public enum TouchTargetSizePreferenceVisualState: String, Equatable, Sendable {
    case compact
    case regular
    case large
}

@available(macOS 11.0, iOS 14.0, *)
public struct TouchTargetSizePreferenceCardView: View {
    public let snapshot: TouchTargetSizePreferenceSnapshot
    public let onSelectOption: ((TouchTargetSizeOption) -> Void)?
    public let onToggleExpandMargins: (() -> Void)?

    public init(
        snapshot: TouchTargetSizePreferenceSnapshot,
        onSelectOption: ((TouchTargetSizeOption) -> Void)? = nil,
        onToggleExpandMargins: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectOption = onSelectOption
        self.onToggleExpandMargins = onToggleExpandMargins
    }

    public var visualState: TouchTargetSizePreferenceVisualState {
        switch snapshot.sizeOption {
        case .compact:
            return .compact
        case .regular:
            return .regular
        case .large:
            return .large
        }
    }

    public var accessibilitySummary: String {
        let marginNote = snapshot.expandSwipeMargins ? " Expanded swipe margins enabled." : ""
        return "Touch targets set to \(snapshot.sizeOption.displayName), minimum \(Int(snapshot.sizeOption.minimumPoints)) points.\(marginNote)"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "hand.tap")
                    .foregroundColor(.accentColor)
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if let onToggleExpandMargins {
                    Button(snapshot.expandSwipeMargins ? "Margins: On" : "Margins: Off", action: onToggleExpandMargins)
                        .font(.caption2.weight(.semibold))
                }
            }
            if let onSelectOption {
                HStack(spacing: 6) {
                    ForEach(TouchTargetSizeOption.allCases, id: \.self) { option in
                        Button(option.displayName) {
                            onSelectOption(option)
                        }
                        .font(.caption2.weight(snapshot.sizeOption == option ? .bold : .regular))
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
public struct TouchTargetSizePreferenceErrorBannerView: View {
    public let error: TouchTargetSizePreferenceError
    public let onReset: (() -> Void)?

    public init(error: TouchTargetSizePreferenceError, onReset: (() -> Void)? = nil) {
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
