import Foundation

public enum TileLabelFormatOption: String, Codable, Equatable, Sendable, CaseIterable {
    case standard
    case compact
    case exponent
    case shortHex

    public var displayName: String {
        switch self {
        case .standard:
            return "Standard"
        case .compact:
            return "Compact"
        case .exponent:
            return "Exponent"
        case .shortHex:
            return "Short Hex"
        }
    }
}

public struct TileLabelFormatPresetSnapshot: Codable, Equatable, Sendable {
    public let format: TileLabelFormatOption
    public let uppercaseSuffix: Bool
    public let showBasePrefix: Bool

    public init(
        format: TileLabelFormatOption = .standard,
        uppercaseSuffix: Bool = true,
        showBasePrefix: Bool = false
    ) {
        self.format = format
        self.uppercaseSuffix = uppercaseSuffix
        self.showBasePrefix = showBasePrefix
    }

    public func formattedLabel(forValue value: Int) -> String {
        guard value > 0 else {
            return ""
        }
        switch format {
        case .standard:
            return "\(value)"
        case .compact:
            let suffix = uppercaseSuffix ? "K" : "k"
            if value >= 1024 && value % 1024 == 0 {
                let kilos = value / 1024
                return "\(kilos)\(suffix)"
            }
            return "\(value)"
        case .exponent:
            guard value & (value - 1) == 0 else {
                return "\(value)"
            }
            var power = 0
            var current = value
            while current > 1 {
                current >>= 1
                power += 1
            }
            return showBasePrefix ? "2^\(power)" : "^\(power)"
        case .shortHex:
            let hex = String(value, radix: 16, uppercase: uppercaseSuffix)
            return showBasePrefix ? "0x\(hex)" : hex
        }
    }

    public var supportsUppercaseSuffix: Bool {
        format == .compact || format == .shortHex
    }

    public var supportsBasePrefix: Bool {
        format == .exponent || format == .shortHex
    }

    public var statusLabel: String {
        var flags: [String] = []
        if uppercaseSuffix && supportsUppercaseSuffix {
            flags.append("upper")
        }
        if showBasePrefix && supportsBasePrefix {
            flags.append("prefix")
        }
        guard !flags.isEmpty else {
            return format.displayName
        }
        return "\(format.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum TileLabelFormatPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile label format settings could not be loaded."
        case .saveFailed:
            return "Tile label format settings could not be saved."
        }
    }
}

public protocol TileLabelFormatPresetStore {
    func load() throws -> TileLabelFormatPresetSnapshot
    func save(_ snapshot: TileLabelFormatPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileLabelFormatPresetStore: TileLabelFormatPresetStore {
    private var snapshot: TileLabelFormatPresetSnapshot

    public init(initialSnapshot: TileLabelFormatPresetSnapshot = TileLabelFormatPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileLabelFormatPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileLabelFormatPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileLabelFormatPresetSnapshot()
    }
}

public final class UserDefaultsTileLabelFormatPresetStore: TileLabelFormatPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_label_format_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileLabelFormatPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileLabelFormatPresetSnapshot()
        }
        do {
            return try decoder.decode(TileLabelFormatPresetSnapshot.self, from: data)
        } catch {
            throw TileLabelFormatPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileLabelFormatPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileLabelFormatPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileLabelFormatPresetController {
    private let store: TileLabelFormatPresetStore
    public private(set) var snapshot: TileLabelFormatPresetSnapshot
    public private(set) var lastError: TileLabelFormatPresetError?

    public init(store: TileLabelFormatPresetStore = InMemoryTileLabelFormatPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileLabelFormatPresetError {
            self.snapshot = TileLabelFormatPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileLabelFormatPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectFormat(_ format: TileLabelFormatOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.format != format else {
            return false
        }
        return persist(TileLabelFormatPresetSnapshot(
            format: format,
            uppercaseSuffix: snapshot.uppercaseSuffix,
            showBasePrefix: snapshot.showBasePrefix
        ))
    }

    @discardableResult
    public func setUppercaseSuffix(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.supportsUppercaseSuffix else {
            return false
        }
        guard snapshot.uppercaseSuffix != enabled else {
            return false
        }
        return persist(TileLabelFormatPresetSnapshot(
            format: snapshot.format,
            uppercaseSuffix: enabled,
            showBasePrefix: snapshot.showBasePrefix
        ))
    }

    @discardableResult
    public func setShowBasePrefix(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.supportsBasePrefix else {
            return false
        }
        guard snapshot.showBasePrefix != enabled else {
            return false
        }
        return persist(TileLabelFormatPresetSnapshot(
            format: snapshot.format,
            uppercaseSuffix: snapshot.uppercaseSuffix,
            showBasePrefix: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TileLabelFormatPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TileLabelFormatPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileLabelFormatPresetError {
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
public enum TileLabelFormatPresetVisualState: Equatable, Sendable {
    case numeric
    case abbreviated
    case technical
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileLabelFormatPresetCardView: View {
    public let snapshot: TileLabelFormatPresetSnapshot
    public let onSelectFormat: ((TileLabelFormatOption) -> Void)?
    public let onToggleUppercaseSuffix: (() -> Void)?
    public let onToggleShowBasePrefix: (() -> Void)?

    public init(
        snapshot: TileLabelFormatPresetSnapshot,
        onSelectFormat: ((TileLabelFormatOption) -> Void)? = nil,
        onToggleUppercaseSuffix: (() -> Void)? = nil,
        onToggleShowBasePrefix: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectFormat = onSelectFormat
        self.onToggleUppercaseSuffix = onToggleUppercaseSuffix
        self.onToggleShowBasePrefix = onToggleShowBasePrefix
    }

    public var visualState: TileLabelFormatPresetVisualState {
        switch snapshot.format {
        case .standard:
            return .numeric
        case .compact:
            return .abbreviated
        case .exponent, .shortHex:
            return .technical
        }
    }

    public var uppercaseButtonLabel: String {
        guard snapshot.supportsUppercaseSuffix else {
            return "Uppercase: Disabled"
        }
        return snapshot.uppercaseSuffix ? "Uppercase: On" : "Uppercase: Off"
    }

    public var prefixButtonLabel: String {
        guard snapshot.supportsBasePrefix else {
            return "Prefix: Disabled"
        }
        return snapshot.showBasePrefix ? "Prefix: On" : "Prefix: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile label format: \(snapshot.statusLabel)"]
        if snapshot.uppercaseSuffix && snapshot.supportsUppercaseSuffix {
            parts.append("Uppercase suffix enabled")
        }
        if snapshot.showBasePrefix && snapshot.supportsBasePrefix {
            parts.append("Base prefix enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Label Format")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileLabelFormatOption.allCases, id: \.self) { format in
                    Button(action: { onSelectFormat?(format) }) {
                        Text(format.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleUppercaseSuffix?() }) {
                    Text(uppercaseButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.supportsUppercaseSuffix)
                Button(action: { onToggleShowBasePrefix?() }) {
                    Text(prefixButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.supportsBasePrefix)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileLabelFormatPresetErrorBannerView: View {
    public let error: TileLabelFormatPresetError
    public let onReset: (() -> Void)?

    public init(error: TileLabelFormatPresetError, onReset: (() -> Void)? = nil) {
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
