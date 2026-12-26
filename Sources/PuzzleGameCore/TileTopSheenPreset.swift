import Foundation

public enum TileTopSheenStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case delicate
    case glossy
    case crisp

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .delicate:
            return "Delicate"
        case .glossy:
            return "Glossy"
        case .crisp:
            return "Crisp"
        }
    }

    public var sheenOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .delicate:
            return 0.06
        case .glossy:
            return 0.14
        case .crisp:
            return 0.24
        }
    }
}

public struct TileTopSheenPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileTopSheenStyle
    public let tiltWithDeviceAngle: Bool
    public let softenInDarkMode: Bool

    public init(
        style: TileTopSheenStyle = .delicate,
        tiltWithDeviceAngle: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.tiltWithDeviceAngle = tiltWithDeviceAngle
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveTopSheenOpacity(isTilted: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.sheenOpacity
        if tiltWithDeviceAngle && isTilted {
            value *= 1.2
        }
        if softenInDarkMode && isDarkMode {
            value *= 0.65
        }
        return min(1.0, max(0.0, value))
    }

    public var statusLabel: String {
        guard isEnabled else {
            return style.displayName
        }
        var suffixes: [String] = []
        if tiltWithDeviceAngle {
            suffixes.append("angle-tilt")
        }
        if softenInDarkMode {
            suffixes.append("dark-soften")
        }
        guard !suffixes.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileTopSheenPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile top sheen preset data could not be loaded."
        case .saveFailed:
            return "Tile top sheen preset data could not be saved."
        }
    }
}

public protocol TileTopSheenPresetStore {
    func load() throws -> TileTopSheenPresetSnapshot
    func save(_ snapshot: TileTopSheenPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileTopSheenPresetStore: TileTopSheenPresetStore {
    private var snapshot: TileTopSheenPresetSnapshot

    public init(initialSnapshot: TileTopSheenPresetSnapshot = TileTopSheenPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileTopSheenPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileTopSheenPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileTopSheenPresetSnapshot()
    }
}

public final class UserDefaultsTileTopSheenPresetStore: TileTopSheenPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_top_sheen_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileTopSheenPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileTopSheenPresetSnapshot()
        }
        do {
            return try decoder.decode(TileTopSheenPresetSnapshot.self, from: data)
        } catch {
            throw TileTopSheenPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileTopSheenPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileTopSheenPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileTopSheenPresetController {
    private let store: TileTopSheenPresetStore
    public private(set) var snapshot: TileTopSheenPresetSnapshot
    public private(set) var lastError: TileTopSheenPresetError?

    public init(store: TileTopSheenPresetStore = InMemoryTileTopSheenPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileTopSheenPresetError {
            self.snapshot = TileTopSheenPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileTopSheenPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileTopSheenStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileTopSheenPresetSnapshot(
            style: style,
            tiltWithDeviceAngle: snapshot.tiltWithDeviceAngle,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setTiltWithDeviceAngle(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.tiltWithDeviceAngle != enabled else {
            return false
        }
        let next = TileTopSheenPresetSnapshot(
            style: snapshot.style,
            tiltWithDeviceAngle: enabled,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softenInDarkMode != enabled else {
            return false
        }
        let next = TileTopSheenPresetSnapshot(
            style: snapshot.style,
            tiltWithDeviceAngle: snapshot.tiltWithDeviceAngle,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileTopSheenPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileTopSheenPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileTopSheenPresetError {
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
public enum TileTopSheenPresetVisualState: Equatable, Sendable {
    case off
    case gentle
    case polished
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileTopSheenPresetCardView: View {
    public let snapshot: TileTopSheenPresetSnapshot
    public let onSelectStyle: ((TileTopSheenStyle) -> Void)?
    public let onToggleTiltWithDeviceAngle: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileTopSheenPresetSnapshot,
        onSelectStyle: ((TileTopSheenStyle) -> Void)? = nil,
        onToggleTiltWithDeviceAngle: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleTiltWithDeviceAngle = onToggleTiltWithDeviceAngle
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileTopSheenPresetVisualState {
        guard snapshot.isEnabled else {
            return .off
        }
        if snapshot.style == .crisp {
            return .polished
        }
        return .gentle
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Angle Tilt: Disabled"
        }
        return snapshot.tiltWithDeviceAngle ? "Angle Tilt: On" : "Angle Tilt: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soften: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soften: On" : "Dark Soften: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile top sheen: \(snapshot.statusLabel)"]
        if snapshot.isEnabled && snapshot.tiltWithDeviceAngle {
            parts.append("Angle tilt enabled")
        }
        if snapshot.isEnabled && snapshot.softenInDarkMode {
            parts.append("Dark soften enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Top Sheen")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileTopSheenStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleTiltWithDeviceAngle?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(secondToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileTopSheenPresetErrorBannerView: View {
    public let error: TileTopSheenPresetError
    public let onReset: (() -> Void)?

    public init(error: TileTopSheenPresetError, onReset: (() -> Void)? = nil) {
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
