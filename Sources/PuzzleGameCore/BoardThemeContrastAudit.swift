import Foundation

public struct BoardContrastColor: Equatable, Hashable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = min(max(red, 0.0), 1.0)
        self.green = min(max(green, 0.0), 1.0)
        self.blue = min(max(blue, 0.0), 1.0)
    }

    public init?(hex: String) {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("#") {
            cleaned.removeFirst()
        }
        guard cleaned.count == 6, let value = UInt32(cleaned, radix: 16) else {
            return nil
        }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }

    public var relativeLuminance: Double {
        let r = BoardContrastColor.linearize(red)
        let g = BoardContrastColor.linearize(green)
        let b = BoardContrastColor.linearize(blue)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }

    public func contrastRatio(against other: BoardContrastColor) -> Double {
        let l1 = max(relativeLuminance, other.relativeLuminance)
        let l2 = min(relativeLuminance, other.relativeLuminance)
        return (l1 + 0.05) / (l2 + 0.05)
    }

    private static func linearize(_ channel: Double) -> Double {
        if channel <= 0.03928 {
            return channel / 12.92
        }
        return pow((channel + 0.055) / 1.055, 2.4)
    }
}

public enum BoardContrastRating: String, Codable, CaseIterable, Equatable, Sendable {
    case fail
    case aaLarge
    case aaNormal
    case aaa

    public init(ratio: Double) {
        if ratio >= 7.0 {
            self = .aaa
        } else if ratio >= 4.5 {
            self = .aaNormal
        } else if ratio >= 3.0 {
            self = .aaLarge
        } else {
            self = .fail
        }
    }

    public var displayName: String {
        switch self {
        case .fail:
            return "Fail"
        case .aaLarge:
            return "AA Large"
        case .aaNormal:
            return "AA"
        case .aaa:
            return "AAA"
        }
    }
}

public struct BoardContrastAuditPresetResult: Equatable, Sendable, Identifiable {
    public let preset: TilePalettePreset
    public let ratio: Double
    public let rating: BoardContrastRating
    public let passesThreshold: Bool

    public var id: String { preset.id }

    public init(preset: TilePalettePreset, minimumRatio: Double) {
        self.preset = preset
        if let accent = BoardContrastColor(hex: preset.accentHex),
           let background = BoardContrastColor(hex: preset.backgroundHex) {
            let computed = accent.contrastRatio(against: background)
            self.ratio = computed
            self.rating = BoardContrastRating(ratio: computed)
            self.passesThreshold = computed >= minimumRatio
        } else {
            self.ratio = 1.0
            self.rating = .fail
            self.passesThreshold = false
        }
    }

    public var formattedRatio: String {
        String(format: "%.2f:1", ratio)
    }
}

public enum BoardThemeContrastAuditBounds {
    public static let minContrastRatio: Double = 3.0
    public static let maxContrastRatio: Double = 21.0
    public static let defaultMinimumRatio: Double = 4.5

    public static func isValidRatio(_ value: Double) -> Bool {
        value.isFinite && value >= minContrastRatio && value <= maxContrastRatio
    }
}

public struct BoardThemeContrastAuditSnapshot: Codable, Equatable, Sendable {
    public let minimumContrastRatio: Double
    public let requireHighContrastFallback: Bool
    public let lastAuditedPresetID: String?

    public init(
        minimumContrastRatio: Double = BoardThemeContrastAuditBounds.defaultMinimumRatio,
        requireHighContrastFallback: Bool = false,
        lastAuditedPresetID: String? = nil
    ) {
        self.minimumContrastRatio = minimumContrastRatio
        self.requireHighContrastFallback = requireHighContrastFallback
        self.lastAuditedPresetID = lastAuditedPresetID
    }

    public func audit(preset: TilePalettePreset) -> BoardContrastAuditPresetResult {
        BoardContrastAuditPresetResult(preset: preset, minimumRatio: minimumContrastRatio)
    }

    public func auditAll() -> [BoardContrastAuditPresetResult] {
        TilePalettePreset.allCases.map { audit(preset: $0) }
    }

    public var passingPresets: [TilePalettePreset] {
        auditAll().filter(\.passesThreshold).map(\.preset)
    }

    public var summaryLabel: String {
        let passed = passingPresets.count
        let total = TilePalettePreset.allCases.count
        return "\(passed)/\(total) pass · ≥\(String(format: "%.1f", minimumContrastRatio)):1"
    }
}

public enum BoardThemeContrastAuditError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidMinimumRatio

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Contrast audit preferences could not be loaded."
        case .saveFailed:
            return "Contrast audit preferences could not be saved."
        case .invalidMinimumRatio:
            return "Minimum contrast ratio must be between 3.0 and 21.0."
        }
    }
}

public protocol BoardThemeContrastAuditStore: AnyObject {
    func load() throws -> BoardThemeContrastAuditSnapshot?
    func save(_ snapshot: BoardThemeContrastAuditSnapshot) throws
    func clear()
}

public final class InMemoryBoardThemeContrastAuditStore: BoardThemeContrastAuditStore {
    private var snapshot: BoardThemeContrastAuditSnapshot?

    public init(initialSnapshot: BoardThemeContrastAuditSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardThemeContrastAuditSnapshot? {
        snapshot
    }

    public func save(_ snapshot: BoardThemeContrastAuditSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsBoardThemeContrastAuditStore: BoardThemeContrastAuditStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_theme_contrast_audit.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardThemeContrastAuditSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: BoardThemeContrastAuditSnapshot
        do {
            decoded = try decoder.decode(BoardThemeContrastAuditSnapshot.self, from: data)
        } catch {
            throw BoardThemeContrastAuditError.corruptedData
        }
        guard BoardThemeContrastAuditBounds.isValidRatio(decoded.minimumContrastRatio) else {
            throw BoardThemeContrastAuditError.corruptedData
        }
        if let presetID = decoded.lastAuditedPresetID, TilePalettePreset(rawValue: presetID) == nil {
            throw BoardThemeContrastAuditError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: BoardThemeContrastAuditSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardThemeContrastAuditError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardThemeContrastAuditController: ObservableObject {
    @Published public private(set) var snapshot: BoardThemeContrastAuditSnapshot
    @Published public private(set) var lastError: BoardThemeContrastAuditError?

    private let store: BoardThemeContrastAuditStore

    public init(store: BoardThemeContrastAuditStore = InMemoryBoardThemeContrastAuditStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? BoardThemeContrastAuditSnapshot()
            self.lastError = nil
        } catch let error as BoardThemeContrastAuditError {
            self.snapshot = BoardThemeContrastAuditSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardThemeContrastAuditSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setMinimumContrastRatio(_ ratio: Double) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard BoardThemeContrastAuditBounds.isValidRatio(ratio) else {
            lastError = .invalidMinimumRatio
            return false
        }
        if snapshot.minimumContrastRatio == ratio {
            return lastError == nil
        }
        return persist(BoardThemeContrastAuditSnapshot(
            minimumContrastRatio: ratio,
            requireHighContrastFallback: snapshot.requireHighContrastFallback,
            lastAuditedPresetID: snapshot.lastAuditedPresetID
        ))
    }

    @discardableResult
    public func setRequireHighContrastFallback(_ required: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.requireHighContrastFallback == required {
            return lastError == nil
        }
        return persist(BoardThemeContrastAuditSnapshot(
            minimumContrastRatio: snapshot.minimumContrastRatio,
            requireHighContrastFallback: required,
            lastAuditedPresetID: snapshot.lastAuditedPresetID
        ))
    }

    @discardableResult
    public func recordAudit(for preset: TilePalettePreset) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.lastAuditedPresetID == preset.rawValue {
            return lastError == nil
        }
        return persist(BoardThemeContrastAuditSnapshot(
            minimumContrastRatio: snapshot.minimumContrastRatio,
            requireHighContrastFallback: snapshot.requireHighContrastFallback,
            lastAuditedPresetID: preset.rawValue
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardThemeContrastAuditSnapshot()
        lastError = nil
    }

    public func clearError() {
        lastError = nil
    }

    private func persist(_ updated: BoardThemeContrastAuditSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardThemeContrastAuditError {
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
public struct BoardThemeContrastAuditErrorBannerView: View {
    public let error: BoardThemeContrastAuditError
    public let onDismiss: () -> Void

    public init(error: BoardThemeContrastAuditError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 8) {
            Text(error.userFacingMessage)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(10)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardThemeContrastAuditCardView: View {
    @ObservedObject public var controller: BoardThemeContrastAuditController

    public init(controller: BoardThemeContrastAuditController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Contrast Audit")
                    .font(.headline)
                Spacer()
                Text(controller.snapshot.summaryLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            ForEach(controller.snapshot.auditAll()) { result in
                HStack {
                    Text(result.preset.displayName)
                        .font(.subheadline)
                    Spacer()
                    Text("\(result.formattedRatio) · \(result.rating.displayName)")
                        .font(.caption)
                        .foregroundColor(result.passesThreshold ? .green : .orange)
                }
            }

            if let error = controller.lastError {
                BoardThemeContrastAuditErrorBannerView(error: error) {
                    controller.clearError()
                }
            }
        }
        .padding(14)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
