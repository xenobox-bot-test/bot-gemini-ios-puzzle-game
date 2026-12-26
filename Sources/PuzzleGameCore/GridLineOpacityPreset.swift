import Foundation

public enum GridLineOpacityLevel: String, Codable, Equatable, Sendable, CaseIterable {
    case hidden
    case subtle
    case balanced
    case prominent

    public var displayName: String {
        switch self {
        case .hidden:
            return "Hidden"
        case .subtle:
            return "Subtle"
        case .balanced:
            return "Balanced"
        case .prominent:
            return "Prominent"
        }
    }

    public var opacityValue: Double {
        switch self {
        case .hidden:
            return 0.0
        case .subtle:
            return 0.20
        case .balanced:
            return 0.45
        case .prominent:
            return 0.80
        }
    }
}

public struct GridLineOpacityPresetSnapshot: Codable, Equatable, Sendable {
    public let level: GridLineOpacityLevel
    public let showCornerGuideDots: Bool
    public let thickerOuterBorder: Bool

    public init(
        level: GridLineOpacityLevel = .balanced,
        showCornerGuideDots: Bool = false,
        thickerOuterBorder: Bool = false
    ) {
        self.level = level
        self.showCornerGuideDots = showCornerGuideDots
        self.thickerOuterBorder = thickerOuterBorder
    }

    public var isVisible: Bool {
        level != .hidden
    }

    public var effectiveLineOpacity: Double {
        level.opacityValue
    }

    public var outerBorderWidthPoints: Double {
        guard isVisible else {
            return 1.0
        }
        return thickerOuterBorder ? 2.5 : 1.0
    }

    public var statusLabel: String {
        guard isVisible else {
            return level.displayName
        }
        var modifiers: [String] = []
        if showCornerGuideDots {
            modifiers.append("dots")
        }
        if thickerOuterBorder {
            modifiers.append("thick border")
        }
        guard !modifiers.isEmpty else {
            return level.displayName
        }
        return "\(level.displayName) (\(modifiers.joined(separator: ", ")))"
    }
}

public enum GridLineOpacityPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Grid line opacity preset data could not be loaded."
        case .saveFailed:
            return "Grid line opacity preset data could not be saved."
        }
    }
}

public protocol GridLineOpacityPresetStore {
    func load() throws -> GridLineOpacityPresetSnapshot
    func save(_ snapshot: GridLineOpacityPresetSnapshot) throws
    func clear()
}

public final class InMemoryGridLineOpacityPresetStore: GridLineOpacityPresetStore {
    private var snapshot: GridLineOpacityPresetSnapshot

    public init(initialSnapshot: GridLineOpacityPresetSnapshot = GridLineOpacityPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> GridLineOpacityPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: GridLineOpacityPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = GridLineOpacityPresetSnapshot()
    }
}

public final class UserDefaultsGridLineOpacityPresetStore: GridLineOpacityPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.grid_line_opacity_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> GridLineOpacityPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return GridLineOpacityPresetSnapshot()
        }
        do {
            return try decoder.decode(GridLineOpacityPresetSnapshot.self, from: data)
        } catch {
            throw GridLineOpacityPresetError.corruptedData
        }
    }

    public func save(_ snapshot: GridLineOpacityPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw GridLineOpacityPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class GridLineOpacityPresetController {
    private let store: GridLineOpacityPresetStore
    public private(set) var snapshot: GridLineOpacityPresetSnapshot
    public private(set) var lastError: GridLineOpacityPresetError?

    public init(store: GridLineOpacityPresetStore = InMemoryGridLineOpacityPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as GridLineOpacityPresetError {
            self.snapshot = GridLineOpacityPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = GridLineOpacityPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectLevel(_ level: GridLineOpacityLevel) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.level != level else {
            return false
        }
        return persist(GridLineOpacityPresetSnapshot(
            level: level,
            showCornerGuideDots: snapshot.showCornerGuideDots,
            thickerOuterBorder: snapshot.thickerOuterBorder
        ))
    }

    @discardableResult
    public func setShowCornerGuideDots(_ show: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.showCornerGuideDots != show else {
            return false
        }
        return persist(GridLineOpacityPresetSnapshot(
            level: snapshot.level,
            showCornerGuideDots: show,
            thickerOuterBorder: snapshot.thickerOuterBorder
        ))
    }

    @discardableResult
    public func setThickerOuterBorder(_ thicker: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.thickerOuterBorder != thicker else {
            return false
        }
        return persist(GridLineOpacityPresetSnapshot(
            level: snapshot.level,
            showCornerGuideDots: snapshot.showCornerGuideDots,
            thickerOuterBorder: thicker
        ))
    }

    public func reset() {
        store.clear()
        snapshot = GridLineOpacityPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: GridLineOpacityPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as GridLineOpacityPresetError {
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
public enum GridLineOpacityPresetVisualState: Equatable, Sendable {
    case hidden
    case visible
    case accented
}

@available(macOS 11.0, iOS 14.0, *)
public struct GridLineOpacityPresetCardView: View {
    public let snapshot: GridLineOpacityPresetSnapshot
    public let onSelectLevel: ((GridLineOpacityLevel) -> Void)?
    public let onToggleCornerGuideDots: (() -> Void)?
    public let onToggleThickerOuterBorder: (() -> Void)?

    public init(
        snapshot: GridLineOpacityPresetSnapshot,
        onSelectLevel: ((GridLineOpacityLevel) -> Void)? = nil,
        onToggleCornerGuideDots: (() -> Void)? = nil,
        onToggleThickerOuterBorder: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectLevel = onSelectLevel
        self.onToggleCornerGuideDots = onToggleCornerGuideDots
        self.onToggleThickerOuterBorder = onToggleThickerOuterBorder
    }

    public var visualState: GridLineOpacityPresetVisualState {
        if snapshot.level == .hidden {
            return .hidden
        }
        if snapshot.showCornerGuideDots || snapshot.thickerOuterBorder || snapshot.level == .prominent {
            return .accented
        }
        return .visible
    }

    public var cornerGuideDotsButtonLabel: String {
        guard snapshot.isVisible else {
            return "Guide Dots: Disabled"
        }
        return snapshot.showCornerGuideDots ? "Guide Dots: On" : "Guide Dots: Off"
    }

    public var thickerOuterBorderButtonLabel: String {
        guard snapshot.isVisible else {
            return "Outer Border: Disabled"
        }
        return snapshot.thickerOuterBorder ? "Outer Border: Thick" : "Outer Border: Standard"
    }

    public var accessibilitySummary: String {
        var parts = ["Grid line opacity: \(snapshot.statusLabel)"]
        if snapshot.isVisible && snapshot.showCornerGuideDots {
            parts.append("Corner guide dots enabled")
        }
        if snapshot.isVisible && snapshot.thickerOuterBorder {
            parts.append("Thicker outer border enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Grid Line Opacity")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(GridLineOpacityLevel.allCases, id: \.self) { level in
                    Button(action: { onSelectLevel?(level) }) {
                        Text(level.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleCornerGuideDots?() }) {
                    Text(cornerGuideDotsButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
                Button(action: { onToggleThickerOuterBorder?() }) {
                    Text(thickerOuterBorderButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct GridLineOpacityPresetErrorBannerView: View {
    public let error: GridLineOpacityPresetError
    public let onReset: (() -> Void)?

    public init(error: GridLineOpacityPresetError, onReset: (() -> Void)? = nil) {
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
