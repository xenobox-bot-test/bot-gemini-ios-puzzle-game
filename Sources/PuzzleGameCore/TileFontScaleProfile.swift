import Foundation

public enum TileFontScalePreset: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case compact
    case standard
    case large
    case accessibility

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .compact:
            return "Compact"
        case .standard:
            return "Standard"
        case .large:
            return "Large"
        case .accessibility:
            return "Accessibility"
        }
    }

    public var baseScaleFactor: Double {
        switch self {
        case .compact:
            return 0.85
        case .standard:
            return 1.0
        case .large:
            return 1.15
        case .accessibility:
            return 1.35
        }
    }
}

public enum TileFontScaleProfileBounds {
    public static let minCustomScale: Double = 0.75
    public static let maxCustomScale: Double = 1.6
    public static let minBasePointSize: Double = 12.0
    public static let maxBasePointSize: Double = 48.0

    public static func isValidCustomScale(_ value: Double) -> Bool {
        value.isFinite && value >= minCustomScale && value <= maxCustomScale
    }

    public static func isValidBasePointSize(_ value: Double) -> Bool {
        value.isFinite && value >= minBasePointSize && value <= maxBasePointSize
    }
}

public struct TileFontScaleProfileSnapshot: Codable, Equatable, Sendable {
    public let preset: TileFontScalePreset
    public let customScaleMultiplier: Double
    public let useBoldDigits: Bool
    public let autoShrinkLongDigits: Bool

    public init(
        preset: TileFontScalePreset = .standard,
        customScaleMultiplier: Double = 1.0,
        useBoldDigits: Bool = true,
        autoShrinkLongDigits: Bool = true
    ) {
        self.preset = preset
        self.customScaleMultiplier = customScaleMultiplier
        self.useBoldDigits = useBoldDigits
        self.autoShrinkLongDigits = autoShrinkLongDigits
    }

    public var effectiveScaleFactor: Double {
        preset.baseScaleFactor * customScaleMultiplier
    }

    public var isValid: Bool {
        TileFontScaleProfileBounds.isValidCustomScale(customScaleMultiplier)
    }

    public func pointSize(forTileValue value: Int, baseSize: Double = 28.0) -> Double {
        guard TileFontScaleProfileBounds.isValidBasePointSize(baseSize) else {
            return 0.0
        }
        let digits = String(max(abs(value), 0)).count
        let shrinkFactor: Double
        if autoShrinkLongDigits && digits >= 5 {
            shrinkFactor = 0.65
        } else if autoShrinkLongDigits && digits == 4 {
            shrinkFactor = 0.78
        } else if autoShrinkLongDigits && digits == 3 {
            shrinkFactor = 0.9
        } else {
            shrinkFactor = 1.0
        }
        return baseSize * effectiveScaleFactor * shrinkFactor
    }

    public var summaryLabel: String {
        let percent = Int((effectiveScaleFactor * 100.0).rounded())
        return "\(preset.displayName) · \(percent)%"
    }
}

public enum TileFontScaleProfileError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidScaleMultiplier

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile font scale settings could not be loaded."
        case .saveFailed:
            return "Tile font scale settings could not be saved."
        case .invalidScaleMultiplier:
            return "Custom scale multiplier must be between 0.75 and 1.60."
        }
    }
}

public protocol TileFontScaleProfileStore: AnyObject {
    func load() throws -> TileFontScaleProfileSnapshot?
    func save(_ snapshot: TileFontScaleProfileSnapshot) throws
    func clear()
}

public final class InMemoryTileFontScaleProfileStore: TileFontScaleProfileStore {
    private var snapshot: TileFontScaleProfileSnapshot?

    public init(initialSnapshot: TileFontScaleProfileSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileFontScaleProfileSnapshot? {
        snapshot
    }

    public func save(_ snapshot: TileFontScaleProfileSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsTileFontScaleProfileStore: TileFontScaleProfileStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_font_scale_profile.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileFontScaleProfileSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: TileFontScaleProfileSnapshot
        do {
            decoded = try decoder.decode(TileFontScaleProfileSnapshot.self, from: data)
        } catch {
            throw TileFontScaleProfileError.corruptedData
        }
        guard decoded.isValid else {
            throw TileFontScaleProfileError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: TileFontScaleProfileSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileFontScaleProfileError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileFontScaleProfileController: ObservableObject {
    @Published public private(set) var snapshot: TileFontScaleProfileSnapshot
    @Published public private(set) var lastError: TileFontScaleProfileError?

    private let store: TileFontScaleProfileStore

    public init(store: TileFontScaleProfileStore = InMemoryTileFontScaleProfileStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? TileFontScaleProfileSnapshot()
            self.lastError = nil
        } catch let error as TileFontScaleProfileError {
            self.snapshot = TileFontScaleProfileSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileFontScaleProfileSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectPreset(_ preset: TileFontScalePreset) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.preset == preset {
            return lastError == nil
        }
        return persist(TileFontScaleProfileSnapshot(
            preset: preset,
            customScaleMultiplier: snapshot.customScaleMultiplier,
            useBoldDigits: snapshot.useBoldDigits,
            autoShrinkLongDigits: snapshot.autoShrinkLongDigits
        ))
    }

    @discardableResult
    public func setCustomScaleMultiplier(_ multiplier: Double) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard TileFontScaleProfileBounds.isValidCustomScale(multiplier) else {
            lastError = .invalidScaleMultiplier
            return false
        }
        if snapshot.customScaleMultiplier == multiplier {
            return lastError == nil
        }
        return persist(TileFontScaleProfileSnapshot(
            preset: snapshot.preset,
            customScaleMultiplier: multiplier,
            useBoldDigits: snapshot.useBoldDigits,
            autoShrinkLongDigits: snapshot.autoShrinkLongDigits
        ))
    }

    @discardableResult
    public func setUseBoldDigits(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.useBoldDigits == enabled {
            return lastError == nil
        }
        return persist(TileFontScaleProfileSnapshot(
            preset: snapshot.preset,
            customScaleMultiplier: snapshot.customScaleMultiplier,
            useBoldDigits: enabled,
            autoShrinkLongDigits: snapshot.autoShrinkLongDigits
        ))
    }

    @discardableResult
    public func setAutoShrinkLongDigits(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.autoShrinkLongDigits == enabled {
            return lastError == nil
        }
        return persist(TileFontScaleProfileSnapshot(
            preset: snapshot.preset,
            customScaleMultiplier: snapshot.customScaleMultiplier,
            useBoldDigits: snapshot.useBoldDigits,
            autoShrinkLongDigits: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TileFontScaleProfileSnapshot()
        lastError = nil
    }

    public func clearError() {
        lastError = nil
    }

    private func persist(_ updated: TileFontScaleProfileSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileFontScaleProfileError {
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
public struct TileFontScaleProfileErrorBannerView: View {
    public let error: TileFontScaleProfileError
    public let onDismiss: () -> Void

    public init(error: TileFontScaleProfileError, onDismiss: @escaping () -> Void) {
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
public struct TileFontScaleProfileCardView: View {
    @ObservedObject public var controller: TileFontScaleProfileController

    public init(controller: TileFontScaleProfileController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Tile Typography")
                    .font(.headline)
                Spacer()
                Text(controller.snapshot.summaryLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("2048 Preview Size")
                    .font(.subheadline)
                Spacer()
                Text(String(format: "%.1f pt", controller.snapshot.pointSize(forTileValue: 2048)))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if let error = controller.lastError {
                TileFontScaleProfileErrorBannerView(error: error) {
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
