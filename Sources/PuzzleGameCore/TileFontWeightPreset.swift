import Foundation

public enum TileFontWeightOption: String, Codable, Equatable, Sendable, CaseIterable {
    case light
    case regular
    case bold
    case black

    public var displayName: String {
        switch self {
        case .light:
            return "Light"
        case .regular:
            return "Regular"
        case .bold:
            return "Bold"
        case .black:
            return "Black"
        }
    }

    public var strokeScale: Double {
        switch self {
        case .light:
            return 0.85
        case .regular:
            return 1.0
        case .bold:
            return 1.15
        case .black:
            return 1.3
        }
    }
}

public struct TileFontWeightPresetSnapshot: Codable, Equatable, Sendable {
    public let weight: TileFontWeightOption
    public let autoShrinkLargeValues: Bool
    public let tabularDigits: Bool

    public init(
        weight: TileFontWeightOption = .bold,
        autoShrinkLargeValues: Bool = true,
        tabularDigits: Bool = true
    ) {
        self.weight = weight
        self.autoShrinkLargeValues = autoShrinkLargeValues
        self.tabularDigits = tabularDigits
    }

    public func effectiveFontSizePoints(forDigitCount digitCount: Int, basePoints: Double = 28.0) -> Double {
        guard basePoints.isFinite, basePoints > 0.0 else {
            return 0.0
        }
        guard autoShrinkLargeValues, digitCount > 2 else {
            return basePoints
        }
        switch digitCount {
        case 3:
            return basePoints * 0.88
        case 4:
            return basePoints * 0.76
        default:
            return basePoints * 0.64
        }
    }

    public var statusLabel: String {
        var flags: [String] = []
        if autoShrinkLargeValues {
            flags.append("auto-fit")
        }
        if tabularDigits {
            flags.append("tabular")
        }
        guard !flags.isEmpty else {
            return weight.displayName
        }
        return "\(weight.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum TileFontWeightPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile font weight settings could not be loaded."
        case .saveFailed:
            return "Tile font weight settings could not be saved."
        }
    }
}

public protocol TileFontWeightPresetStore {
    func load() throws -> TileFontWeightPresetSnapshot
    func save(_ snapshot: TileFontWeightPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileFontWeightPresetStore: TileFontWeightPresetStore {
    private var snapshot: TileFontWeightPresetSnapshot

    public init(initialSnapshot: TileFontWeightPresetSnapshot = TileFontWeightPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileFontWeightPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileFontWeightPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileFontWeightPresetSnapshot()
    }
}

public final class UserDefaultsTileFontWeightPresetStore: TileFontWeightPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_font_weight_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileFontWeightPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileFontWeightPresetSnapshot()
        }
        do {
            return try decoder.decode(TileFontWeightPresetSnapshot.self, from: data)
        } catch {
            throw TileFontWeightPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileFontWeightPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileFontWeightPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileFontWeightPresetController {
    private let store: TileFontWeightPresetStore
    public private(set) var snapshot: TileFontWeightPresetSnapshot
    public private(set) var lastError: TileFontWeightPresetError?

    public init(store: TileFontWeightPresetStore = InMemoryTileFontWeightPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileFontWeightPresetError {
            self.snapshot = TileFontWeightPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileFontWeightPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectWeight(_ weight: TileFontWeightOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.weight != weight else {
            return false
        }
        return persist(TileFontWeightPresetSnapshot(
            weight: weight,
            autoShrinkLargeValues: snapshot.autoShrinkLargeValues,
            tabularDigits: snapshot.tabularDigits
        ))
    }

    @discardableResult
    public func setAutoShrinkLargeValues(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.autoShrinkLargeValues != enabled else {
            return false
        }
        return persist(TileFontWeightPresetSnapshot(
            weight: snapshot.weight,
            autoShrinkLargeValues: enabled,
            tabularDigits: snapshot.tabularDigits
        ))
    }

    @discardableResult
    public func setTabularDigits(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.tabularDigits != enabled else {
            return false
        }
        return persist(TileFontWeightPresetSnapshot(
            weight: snapshot.weight,
            autoShrinkLargeValues: snapshot.autoShrinkLargeValues,
            tabularDigits: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TileFontWeightPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TileFontWeightPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileFontWeightPresetError {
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

@available(macOS 11.0, iOS 14.0, *)
public enum TileFontWeightPresetVisualState: Equatable, Sendable {
    case delicate
    case balanced
    case heavy
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileFontWeightPresetCardView: View {
    public let snapshot: TileFontWeightPresetSnapshot
    public let onSelectWeight: ((TileFontWeightOption) -> Void)?
    public let onToggleAutoShrinkLargeValues: (() -> Void)?
    public let onToggleTabularDigits: (() -> Void)?

    public init(
        snapshot: TileFontWeightPresetSnapshot,
        onSelectWeight: ((TileFontWeightOption) -> Void)? = nil,
        onToggleAutoShrinkLargeValues: (() -> Void)? = nil,
        onToggleTabularDigits: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectWeight = onSelectWeight
        self.onToggleAutoShrinkLargeValues = onToggleAutoShrinkLargeValues
        self.onToggleTabularDigits = onToggleTabularDigits
    }

    public var visualState: TileFontWeightPresetVisualState {
        switch snapshot.weight {
        case .light:
            return .delicate
        case .regular:
            return .balanced
        case .bold, .black:
            return .heavy
        }
    }

    public var accessibilitySummary: String {
        var parts = ["Tile font weight: \(snapshot.statusLabel)"]
        if snapshot.autoShrinkLargeValues {
            parts.append("Auto-fit for large values enabled")
        }
        if snapshot.tabularDigits {
            parts.append("Tabular digits enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Font Weight")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileFontWeightOption.allCases, id: \.self) { weight in
                    Button(action: { onSelectWeight?(weight) }) {
                        Text(weight.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleAutoShrinkLargeValues?() }) {
                    Text(snapshot.autoShrinkLargeValues ? "Auto-Fit: On" : "Auto-Fit: Off")
                        .font(.caption)
                }
                Button(action: { onToggleTabularDigits?() }) {
                    Text(snapshot.tabularDigits ? "Tabular: On" : "Tabular: Off")
                        .font(.caption)
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileFontWeightPresetErrorBannerView: View {
    public let error: TileFontWeightPresetError
    public let onReset: (() -> Void)?

    public init(error: TileFontWeightPresetError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption)
            }
        }
        .padding(8)
    }
}
#endif
