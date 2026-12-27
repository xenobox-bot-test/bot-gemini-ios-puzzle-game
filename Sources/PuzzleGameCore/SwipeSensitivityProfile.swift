import Foundation

public enum SwipeSensitivityPreset: String, Codable, CaseIterable, Equatable, Sendable {
    case low
    case balanced
    case high

    public var defaultMinimumDistance: Double {
        switch self {
        case .low:
            return 36.0
        case .balanced:
            return 24.0
        case .high:
            return 14.0
        }
    }

    public var displayName: String {
        switch self {
        case .low:
            return "Gentle"
        case .balanced:
            return "Balanced"
        case .high:
            return "Responsive"
        }
    }
}

public enum SwipeSensitivityError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
}

public struct SwipeSensitivitySnapshot: Codable, Equatable, Sendable {
    public var preset: SwipeSensitivityPreset
    public var minimumDistance: Double
    public var allowDiagonalTolerance: Bool

    public init(
        preset: SwipeSensitivityPreset = .balanced,
        minimumDistance: Double? = nil,
        allowDiagonalTolerance: Bool = true
    ) {
        self.preset = preset
        let resolved = minimumDistance ?? preset.defaultMinimumDistance
        self.minimumDistance = min(80.0, max(8.0, resolved))
        self.allowDiagonalTolerance = allowDiagonalTolerance
    }

    public var isDefault: Bool {
        preset == .balanced && minimumDistance == SwipeSensitivityPreset.balanced.defaultMinimumDistance && allowDiagonalTolerance
    }

    public func acceptsTranslation(dx: Double, dy: Double) -> Bool {
        let magnitude = max(abs(dx), abs(dy))
        guard magnitude >= minimumDistance else {
            return false
        }
        if allowDiagonalTolerance {
            return true
        }
        let minor = min(abs(dx), abs(dy))
        return minor <= magnitude * 0.6
    }
}

public protocol SwipeSensitivityStore {
    func load() throws -> SwipeSensitivitySnapshot?
    func save(_ snapshot: SwipeSensitivitySnapshot) throws
    func clear()
}

public final class InMemorySwipeSensitivityStore: SwipeSensitivityStore {
    public var storedSnapshot: SwipeSensitivitySnapshot?
    public var shouldThrowCorrupted: Bool
    public var shouldThrowOnSave: Bool

    public init(
        storedSnapshot: SwipeSensitivitySnapshot? = nil,
        shouldThrowCorrupted: Bool = false,
        shouldThrowOnSave: Bool = false
    ) {
        self.storedSnapshot = storedSnapshot
        self.shouldThrowCorrupted = shouldThrowCorrupted
        self.shouldThrowOnSave = shouldThrowOnSave
    }

    public func load() throws -> SwipeSensitivitySnapshot? {
        if shouldThrowCorrupted {
            throw SwipeSensitivityError.corruptedData
        }
        return storedSnapshot
    }

    public func save(_ snapshot: SwipeSensitivitySnapshot) throws {
        if shouldThrowOnSave {
            throw SwipeSensitivityError.saveFailed
        }
        storedSnapshot = snapshot
    }

    public func clear() {
        storedSnapshot = nil
    }
}

public final class UserDefaultsSwipeSensitivityStore: SwipeSensitivityStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(userDefaults: UserDefaults = .standard, key: String = "puzzle_game.swipe_sensitivity.v1") {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SwipeSensitivitySnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(SwipeSensitivitySnapshot.self, from: data)
        } catch {
            throw SwipeSensitivityError.corruptedData
        }
    }

    public func save(_ snapshot: SwipeSensitivitySnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw SwipeSensitivityError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SwipeSensitivityController {
    private let store: SwipeSensitivityStore
    public private(set) var snapshot: SwipeSensitivitySnapshot
    public private(set) var lastError: SwipeSensitivityError?

    public init(store: SwipeSensitivityStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? SwipeSensitivitySnapshot()
            self.lastError = nil
        } catch let error as SwipeSensitivityError {
            self.snapshot = SwipeSensitivitySnapshot()
            self.lastError = error
        } catch {
            self.snapshot = SwipeSensitivitySnapshot()
            self.lastError = .corruptedData
        }
    }

    public func selectPreset(_ preset: SwipeSensitivityPreset) {
        guard lastError != .corruptedData else {
            return
        }
        let next = SwipeSensitivitySnapshot(
            preset: preset,
            minimumDistance: preset.defaultMinimumDistance,
            allowDiagonalTolerance: snapshot.allowDiagonalTolerance
        )
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func setMinimumDistance(_ distance: Double) {
        guard lastError != .corruptedData else {
            return
        }
        let next = SwipeSensitivitySnapshot(
            preset: snapshot.preset,
            minimumDistance: distance,
            allowDiagonalTolerance: snapshot.allowDiagonalTolerance
        )
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func toggleDiagonalTolerance() {
        guard lastError != .corruptedData else {
            return
        }
        let next = SwipeSensitivitySnapshot(
            preset: snapshot.preset,
            minimumDistance: snapshot.minimumDistance,
            allowDiagonalTolerance: !snapshot.allowDiagonalTolerance
        )
        persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = SwipeSensitivitySnapshot()
        lastError = nil
    }

    private func persist(_ next: SwipeSensitivitySnapshot) {
        guard lastError != .corruptedData else {
            return
        }
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
        } catch let error as SwipeSensitivityError {
            lastError = error
        } catch {
            lastError = .saveFailed
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct SwipeSensitivityCardView: View {
    public enum VisualState: Equatable, Sendable {
        case normal
        case warning
        case error
    }

    public let snapshot: SwipeSensitivitySnapshot
    public let error: SwipeSensitivityError?
    public let onSelectPreset: ((SwipeSensitivityPreset) -> Void)?
    public let onToggleDiagonalTolerance: (() -> Void)?
    public let onReset: (() -> Void)?

    public init(
        snapshot: SwipeSensitivitySnapshot,
        error: SwipeSensitivityError? = nil,
        onSelectPreset: ((SwipeSensitivityPreset) -> Void)? = nil,
        onToggleDiagonalTolerance: (() -> Void)? = nil,
        onReset: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.error = error
        self.onSelectPreset = onSelectPreset
        self.onToggleDiagonalTolerance = onToggleDiagonalTolerance
        self.onReset = onReset
    }

    public var visualState: VisualState {
        if error != nil {
            return .error
        }
        if !snapshot.allowDiagonalTolerance {
            return .warning
        }
        return .normal
    }

    public var errorDetailText: String? {
        guard let error else { return nil }
        switch error {
        case .corruptedData:
            return "Swipe sensitivity settings could not be loaded."
        case .saveFailed:
            return "Swipe sensitivity changes could not be saved."
        }
    }

    public var summaryText: String {
        if error != nil {
            return "Swipe: Error"
        }
        return "Swipe: \(snapshot.preset.displayName) (\(Int(snapshot.minimumDistance))pt)"
    }

    public var diagonalStatusText: String {
        snapshot.allowDiagonalTolerance ? "Diagonal On" : "Diagonal Off"
    }

    public var accessibilitySummary: String {
        if let errorDetailText {
            return "\(summaryText), \(errorDetailText)"
        }
        let diagonalText = snapshot.allowDiagonalTolerance ? "diagonal on" : "diagonal off"
        return "\(summaryText), \(diagonalText)"
    }

    public var accessibilityHint: String {
        if error != nil {
            return "Reset to restore default swipe sensitivity settings"
        }
        if !snapshot.allowDiagonalTolerance {
            return "Strict cardinal swipes active. Choose a preset or enable diagonal tolerance"
        }
        return "Choose a swipe sensitivity preset or adjust diagonal tolerance"
    }

    public var body: some View {
        let backgroundColor: Color
        switch visualState {
        case .error:
            backgroundColor = Color.red.opacity(0.12)
        case .warning:
            backgroundColor = Color.orange.opacity(0.12)
        case .normal:
            backgroundColor = Color.secondary.opacity(0.08)
        }
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(summaryText)
                    .font(.caption.weight(.semibold))
                Spacer()
                if let onReset, (!snapshot.isDefault || error != nil) {
                    Button("Reset", action: onReset)
                        .font(.caption2.weight(.semibold))
                        .accessibilityLabel("Reset swipe sensitivity")
                }
            }
            if let errorDetailText {
                Text(errorDetailText)
                    .font(.caption2)
                    .foregroundColor(.red)
            } else {
                HStack(spacing: 8) {
                    ForEach(SwipeSensitivityPreset.allCases, id: \.self) { preset in
                        Button(preset.displayName) {
                            onSelectPreset?(preset)
                        }
                        .font(.caption2.weight(preset == snapshot.preset ? .bold : .regular))
                        .accessibilityLabel("Swipe preset \(preset.displayName)")
                    }
                    Spacer()
                    if let onToggleDiagonalTolerance {
                        Button(diagonalStatusText, action: onToggleDiagonalTolerance)
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(snapshot.allowDiagonalTolerance ? .accentColor : .orange)
                            .accessibilityLabel(snapshot.allowDiagonalTolerance ? "Disable diagonal swipe tolerance" : "Enable diagonal swipe tolerance")
                    } else {
                        Text(diagonalStatusText)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding(10)
        .background(backgroundColor)
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
