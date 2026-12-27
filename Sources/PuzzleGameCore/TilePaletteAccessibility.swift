import Foundation

public enum TilePaletteMode: String, CaseIterable, Equatable, Codable, Sendable, Identifiable {
    case standard
    case highContrast
    case deuteranopia
    case protanopia
    case tritanopia

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard:
            return "Standard"
        case .highContrast:
            return "High Contrast"
        case .deuteranopia:
            return "Deuteranopia"
        case .protanopia:
            return "Protanopia"
        case .tritanopia:
            return "Tritanopia"
        }
    }
}

public struct TilePaletteAccessibilitySnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var paletteMode: TilePaletteMode
    public private(set) var usesBoldLabels: Bool
    public private(set) var reducesMotion: Bool

    public init(
        schemaVersion: Int = TilePaletteAccessibilitySnapshot.currentSchemaVersion,
        paletteMode: TilePaletteMode = .standard,
        usesBoldLabels: Bool = false,
        reducesMotion: Bool = false
    ) {
        self.schemaVersion = schemaVersion
        self.paletteMode = paletteMode
        self.usesBoldLabels = usesBoldLabels
        self.reducesMotion = reducesMotion
    }

    public var isDefault: Bool {
        paletteMode == .standard && !usesBoldLabels && !reducesMotion
    }

    public mutating func setPaletteMode(_ mode: TilePaletteMode) {
        paletteMode = mode
    }

    public mutating func setUsesBoldLabels(_ enabled: Bool) {
        usesBoldLabels = enabled
    }

    public mutating func setReducesMotion(_ enabled: Bool) {
        reducesMotion = enabled
    }
}

public enum TilePaletteAccessibilityError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .unsupportedSchemaVersion(let version):
            return "Saved accessibility palette settings use an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved accessibility palette settings could not be read."
        }
    }
}

public protocol TilePaletteAccessibilityStore {
    func load() throws -> TilePaletteAccessibilitySnapshot?
    func save(_ snapshot: TilePaletteAccessibilitySnapshot) throws
    func clear()
}

public final class InMemoryTilePaletteAccessibilityStore: TilePaletteAccessibilityStore {
    private var stored: TilePaletteAccessibilitySnapshot?

    public init(initialSnapshot: TilePaletteAccessibilitySnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> TilePaletteAccessibilitySnapshot? {
        stored
    }

    public func save(_ snapshot: TilePaletteAccessibilitySnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsTilePaletteAccessibilityStore: TilePaletteAccessibilityStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_palette_accessibility.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TilePaletteAccessibilitySnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: TilePaletteAccessibilitySnapshot
        do {
            decoded = try decoder.decode(TilePaletteAccessibilitySnapshot.self, from: data)
        } catch {
            throw TilePaletteAccessibilityError.corruptedData
        }
        guard decoded.schemaVersion == TilePaletteAccessibilitySnapshot.currentSchemaVersion else {
            throw TilePaletteAccessibilityError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: TilePaletteAccessibilitySnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TilePaletteAccessibilityController {
    private let store: TilePaletteAccessibilityStore
    public private(set) var snapshot: TilePaletteAccessibilitySnapshot
    public private(set) var lastError: TilePaletteAccessibilityError?

    public init(store: TilePaletteAccessibilityStore = UserDefaultsTilePaletteAccessibilityStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? TilePaletteAccessibilitySnapshot()
            self.lastError = nil
        } catch let error as TilePaletteAccessibilityError {
            self.snapshot = TilePaletteAccessibilitySnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TilePaletteAccessibilitySnapshot()
            self.lastError = .corruptedData
        }
    }

    public func selectPaletteMode(_ mode: TilePaletteMode) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.setPaletteMode(mode)
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func setUsesBoldLabels(_ enabled: Bool) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.setUsesBoldLabels(enabled)
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func setReducesMotion(_ enabled: Bool) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.setReducesMotion(enabled)
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func clearError() {
        guard lastError != .corruptedData else {
            return
        }
        lastError = nil
    }

    public func reset() {
        store.clear()
        snapshot = TilePaletteAccessibilitySnapshot()
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: TilePaletteAccessibilitySnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as TilePaletteAccessibilityError {
            lastError = error
            return false
        } catch {
            lastError = .corruptedData
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct TilePaletteAccessibilityCardView: View {
    public enum VisualState: Equatable {
        case standard
        case enhanced
    }

    public let snapshot: TilePaletteAccessibilitySnapshot
    public let onSelectMode: ((TilePaletteMode) -> Void)?
    public let onToggleBoldLabels: (() -> Void)?
    public let onToggleReducedMotion: (() -> Void)?

    public init(
        snapshot: TilePaletteAccessibilitySnapshot,
        onSelectMode: ((TilePaletteMode) -> Void)? = nil,
        onToggleBoldLabels: (() -> Void)? = nil,
        onToggleReducedMotion: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectMode = onSelectMode
        self.onToggleBoldLabels = onToggleBoldLabels
        self.onToggleReducedMotion = onToggleReducedMotion
    }

    public var visualState: VisualState {
        snapshot.isDefault ? .standard : .enhanced
    }

    public var summaryText: String {
        var flags: [String] = [snapshot.paletteMode.displayName]
        if snapshot.usesBoldLabels {
            flags.append("Bold")
        }
        if snapshot.reducesMotion {
            flags.append("Reduced Motion")
        }
        return flags.joined(separator: " · ")
    }

    public var accessibilitySummary: String {
        "Display and accessibility: \(summaryText)"
    }

    public var accessibilityHint: String {
        visualState == .enhanced
            ? "Enhanced display options active. Choose a palette mode or toggle bold labels and reduced motion"
            : "Choose a palette mode or toggle bold labels and reduced motion"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Display & Accessibility")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                Spacer()
                Text(summaryText)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            if let onSelectMode {
                HStack(spacing: 6) {
                    ForEach(TilePaletteMode.allCases) { mode in
                        Button(mode.displayName) {
                            onSelectMode(mode)
                        }
                        .font(.caption2.weight(.semibold))
                        .buttonStyle(PlainButtonStyle())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            snapshot.paletteMode == mode
                                ? Color.accentColor.opacity(0.22)
                                : Color.secondary.opacity(0.10)
                        )
                        .foregroundColor(snapshot.paletteMode == mode ? .accentColor : .secondary)
                        .clipShape(Capsule())
                    }
                }
            }
            HStack(spacing: 8) {
                if let onToggleBoldLabels {
                    Button(snapshot.usesBoldLabels ? "Bold: On" : "Bold: Off", action: onToggleBoldLabels)
                        .font(.caption2.weight(.semibold))
                        .buttonStyle(PlainButtonStyle())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.12))
                        .clipShape(Capsule())
                }
                if let onToggleReducedMotion {
                    Button(snapshot.reducesMotion ? "Motion: Reduced" : "Motion: Full", action: onToggleReducedMotion)
                        .font(.caption2.weight(.semibold))
                        .buttonStyle(PlainButtonStyle())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.12))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(12)
        .background(visualState == .enhanced ? Color.accentColor.opacity(0.08) : Color.secondary.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    visualState == .enhanced ? Color.accentColor.opacity(0.35) : Color.clear,
                    lineWidth: 1
                )
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHint))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TilePaletteAccessibilityErrorBannerView: View {
    public let error: TilePaletteAccessibilityError
    public let onReset: (() -> Void)?

    public init(error: TilePaletteAccessibilityError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Display and accessibility error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore display and accessibility settings"
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.orange)
                .padding(6)
                .background(Color.orange.opacity(0.16))
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text(error.userFacingMessage)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
            Spacer(minLength: 4)
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.orange.opacity(0.18))
                    .foregroundColor(.orange)
                    .clipShape(Capsule())
                    .accessibilityLabel("Reset accessibility palette settings")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
        )
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHint))
    }
}
#endif
