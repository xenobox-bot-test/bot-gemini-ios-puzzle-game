import Foundation

public enum TileLabelWeightOption: String, Codable, Equatable, Sendable, CaseIterable {
    case regular
    case semibold
    case bold
    case heavy

    public var displayName: String {
        switch self {
        case .regular:
            return "Regular"
        case .semibold:
            return "Semibold"
        case .bold:
            return "Bold"
        case .heavy:
            return "Heavy"
        }
    }

    public var numericWeight: Int {
        switch self {
        case .regular:
            return 400
        case .semibold:
            return 600
        case .bold:
            return 700
        case .heavy:
            return 800
        }
    }
}

public struct TileLabelWeightPresetSnapshot: Codable, Equatable, Sendable {
    public let weight: TileLabelWeightOption
    public let respectLegibilitySetting: Bool
    public let lightenHighValueTiles: Bool

    public init(
        weight: TileLabelWeightOption = .bold,
        respectLegibilitySetting: Bool = true,
        lightenHighValueTiles: Bool = false
    ) {
        self.weight = weight
        self.respectLegibilitySetting = respectLegibilitySetting
        self.lightenHighValueTiles = lightenHighValueTiles
    }

    public func effectiveNumericWeight(tileValue: Int = 2, boldTextEnabled: Bool = false) -> Int {
        var resolved = weight.numericWeight
        if respectLegibilitySetting && boldTextEnabled {
            resolved = max(resolved, TileLabelWeightOption.bold.numericWeight)
        }
        if lightenHighValueTiles && tileValue >= 1024 {
            let floorWeight = min(resolved, TileLabelWeightOption.semibold.numericWeight)
            resolved = max(floorWeight, resolved - 100)
        }
        return resolved
    }

    public var canLightenHighValueTiles: Bool {
        weight.numericWeight > TileLabelWeightOption.semibold.numericWeight || respectLegibilitySetting
    }

    public var statusLabel: String {
        var suffixes: [String] = []
        if respectLegibilitySetting {
            suffixes.append("legible")
        }
        if lightenHighValueTiles && canLightenHighValueTiles {
            suffixes.append("high-light")
        }
        if suffixes.isEmpty {
            return weight.displayName
        }
        return "\(weight.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileLabelWeightPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile label weight preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile label weight preset changes. Please try again."
        }
    }
}

public protocol TileLabelWeightPresetStore {
    func load() throws -> TileLabelWeightPresetSnapshot
    func save(_ snapshot: TileLabelWeightPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileLabelWeightPresetStore: TileLabelWeightPresetStore {
    private var snapshot: TileLabelWeightPresetSnapshot

    public init(initialSnapshot: TileLabelWeightPresetSnapshot = TileLabelWeightPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileLabelWeightPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileLabelWeightPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileLabelWeightPresetSnapshot()
    }
}

public final class UserDefaultsTileLabelWeightPresetStore: TileLabelWeightPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_label_weight_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileLabelWeightPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileLabelWeightPresetSnapshot()
        }
        do {
            return try decoder.decode(TileLabelWeightPresetSnapshot.self, from: data)
        } catch {
            throw TileLabelWeightPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileLabelWeightPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileLabelWeightPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileLabelWeightPresetController {
    private let store: TileLabelWeightPresetStore
    public private(set) var snapshot: TileLabelWeightPresetSnapshot
    public private(set) var lastError: TileLabelWeightPresetError?

    public init(store: TileLabelWeightPresetStore = InMemoryTileLabelWeightPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileLabelWeightPresetError {
            self.snapshot = TileLabelWeightPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileLabelWeightPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectWeight(_ weight: TileLabelWeightOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.weight != weight else {
            return false
        }
        let next = TileLabelWeightPresetSnapshot(
            weight: weight,
            respectLegibilitySetting: snapshot.respectLegibilitySetting,
            lightenHighValueTiles: snapshot.lightenHighValueTiles
        )
        return persist(next)
    }

    @discardableResult
    public func setRespectLegibilitySetting(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.respectLegibilitySetting != enabled else {
            return false
        }
        let next = TileLabelWeightPresetSnapshot(
            weight: snapshot.weight,
            respectLegibilitySetting: enabled,
            lightenHighValueTiles: snapshot.lightenHighValueTiles
        )
        return persist(next)
    }

    @discardableResult
    public func setLightenHighValueTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.canLightenHighValueTiles else {
            return false
        }
        guard snapshot.lightenHighValueTiles != enabled else {
            return false
        }
        let next = TileLabelWeightPresetSnapshot(
            weight: snapshot.weight,
            respectLegibilitySetting: snapshot.respectLegibilitySetting,
            lightenHighValueTiles: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileLabelWeightPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileLabelWeightPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileLabelWeightPresetError {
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

public enum TileLabelWeightPresetVisualState: Equatable, Sendable {
    case light
    case medium
    case strong
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileLabelWeightPresetCardView: View {
    public let snapshot: TileLabelWeightPresetSnapshot
    public let onSelectWeight: ((TileLabelWeightOption) -> Void)?
    public let onToggleRespectLegibilitySetting: (() -> Void)?
    public let onToggleLightenHighValueTiles: (() -> Void)?

    public init(
        snapshot: TileLabelWeightPresetSnapshot,
        onSelectWeight: ((TileLabelWeightOption) -> Void)? = nil,
        onToggleRespectLegibilitySetting: (() -> Void)? = nil,
        onToggleLightenHighValueTiles: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectWeight = onSelectWeight
        self.onToggleRespectLegibilitySetting = onToggleRespectLegibilitySetting
        self.onToggleLightenHighValueTiles = onToggleLightenHighValueTiles
    }

    public var visualState: TileLabelWeightPresetVisualState {
        switch snapshot.weight {
        case .regular:
            return .light
        case .semibold:
            return .medium
        case .bold, .heavy:
            return .strong
        }
    }

    public var lightenButtonLabel: String {
        guard snapshot.canLightenHighValueTiles else {
            return "Lighten 1024+: Disabled"
        }
        return snapshot.lightenHighValueTiles ? "Lighten 1024+: On" : "Lighten 1024+: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile label weight: \(snapshot.statusLabel)"]
        if snapshot.respectLegibilitySetting {
            parts.append("Bold Text legibility respected")
        }
        if snapshot.lightenHighValueTiles && snapshot.canLightenHighValueTiles {
            parts.append("High-value tiles lightened")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Label Weight")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileLabelWeightOption.allCases, id: \.self) { weight in
                    Button(action: { onSelectWeight?(weight) }) {
                        Text(weight.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleRespectLegibilitySetting?() }) {
                    Text(snapshot.respectLegibilitySetting ? "Legible: On" : "Legible: Off")
                        .font(.caption)
                }
                Button(action: { onToggleLightenHighValueTiles?() }) {
                    Text(lightenButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.canLightenHighValueTiles)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileLabelWeightPresetErrorBannerView: View {
    public let error: TileLabelWeightPresetError
    public let onReset: (() -> Void)?

    public init(error: TileLabelWeightPresetError, onReset: (() -> Void)? = nil) {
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
