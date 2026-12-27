import Foundation

public enum ScreenshotAspectRatio: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case square
    case portraitStory
    case landscapeCard

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .square:
            return "Square (1:1)"
        case .portraitStory:
            return "Story (9:16)"
        case .landscapeCard:
            return "Card (16:9)"
        }
    }

    public var widthUnits: Int {
        switch self {
        case .square:
            return 1
        case .portraitStory:
            return 9
        case .landscapeCard:
            return 16
        }
    }

    public var heightUnits: Int {
        switch self {
        case .square:
            return 1
        case .portraitStory:
            return 16
        case .landscapeCard:
            return 9
        }
    }
}

public enum ScreenshotBackgroundTheme: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case matchBoard
    case minimalLight
    case darkCarbon
    case brandAccent

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .matchBoard:
            return "Match Board"
        case .minimalLight:
            return "Minimal Light"
        case .darkCarbon:
            return "Dark Carbon"
        case .brandAccent:
            return "Brand Accent"
        }
    }
}

public enum ScreenshotWatermarkPosition: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case hidden
    case bottomRight
    case bottomLeft
    case topRight

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .hidden:
            return "Hidden"
        case .bottomRight:
            return "Bottom Right"
        case .bottomLeft:
            return "Bottom Left"
        case .topRight:
            return "Top Right"
        }
    }

    public var isVisible: Bool {
        self != .hidden
    }
}

public struct ScreenshotSharingPreferencesSnapshot: Codable, Equatable, Sendable {
    public let aspectRatio: ScreenshotAspectRatio
    public let backgroundTheme: ScreenshotBackgroundTheme
    public let watermarkPosition: ScreenshotWatermarkPosition
    public let includePlayerNickname: Bool
    public let includeMoveCount: Bool
    public let includeDateStamp: Bool
    public let hideLowScoreThreshold: Int

    public init(
        aspectRatio: ScreenshotAspectRatio = .square,
        backgroundTheme: ScreenshotBackgroundTheme = .matchBoard,
        watermarkPosition: ScreenshotWatermarkPosition = .bottomRight,
        includePlayerNickname: Bool = true,
        includeMoveCount: Bool = true,
        includeDateStamp: Bool = false,
        hideLowScoreThreshold: Int = 0
    ) {
        self.aspectRatio = aspectRatio
        self.backgroundTheme = backgroundTheme
        self.watermarkPosition = watermarkPosition
        self.includePlayerNickname = includePlayerNickname
        self.includeMoveCount = includeMoveCount
        self.includeDateStamp = includeDateStamp
        self.hideLowScoreThreshold = max(0, hideLowScoreThreshold)
    }

    private enum CodingKeys: String, CodingKey {
        case aspectRatio
        case backgroundTheme
        case watermarkPosition
        case includePlayerNickname
        case includeMoveCount
        case includeDateStamp
        case hideLowScoreThreshold
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let threshold = try container.decode(Int.self, forKey: .hideLowScoreThreshold)
        guard threshold >= 0 else {
            throw DecodingError.dataCorruptedError(
                forKey: .hideLowScoreThreshold,
                in: container,
                debugDescription: "hideLowScoreThreshold must be non-negative"
            )
        }
        self.aspectRatio = try container.decode(ScreenshotAspectRatio.self, forKey: .aspectRatio)
        self.backgroundTheme = try container.decode(ScreenshotBackgroundTheme.self, forKey: .backgroundTheme)
        self.watermarkPosition = try container.decode(ScreenshotWatermarkPosition.self, forKey: .watermarkPosition)
        self.includePlayerNickname = try container.decode(Bool.self, forKey: .includePlayerNickname)
        self.includeMoveCount = try container.decode(Bool.self, forKey: .includeMoveCount)
        self.includeDateStamp = try container.decode(Bool.self, forKey: .includeDateStamp)
        self.hideLowScoreThreshold = threshold
    }

    public static let `default` = ScreenshotSharingPreferencesSnapshot()

    public func shouldIncludeScoreBadge(score: Int) -> Bool {
        guard score >= 0 else {
            return false
        }
        if hideLowScoreThreshold == 0 {
            return true
        }
        return score >= hideLowScoreThreshold
    }

    public func resolvedPixelDimensions(baseWidth: Int) -> (width: Int, height: Int) {
        let safeWidth = max(1, baseWidth)
        let height = max(1, (safeWidth * aspectRatio.heightUnits) / aspectRatio.widthUnits)
        return (width: safeWidth, height: height)
    }
}

public enum ScreenshotSharingPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case invalidScoreThreshold(Int)
    case persistenceFailure(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved screenshot sharing preferences could not be read. Reset to defaults to continue."
        case .invalidScoreThreshold(let value):
            return "Score threshold \(value) cannot be negative."
        case .persistenceFailure(let detail):
            return "Could not save screenshot sharing preferences: \(detail)"
        }
    }
}

public protocol ScreenshotSharingPreferencesStore: AnyObject {
    func load() throws -> ScreenshotSharingPreferencesSnapshot?
    func save(_ snapshot: ScreenshotSharingPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryScreenshotSharingPreferencesStore: ScreenshotSharingPreferencesStore {
    public var storedSnapshot: ScreenshotSharingPreferencesSnapshot?
    public var loadError: ScreenshotSharingPreferencesError?
    public var saveError: ScreenshotSharingPreferencesError?
    public var clearError: ScreenshotSharingPreferencesError?
    public private(set) var saveCallCount: Int = 0

    public init(initial: ScreenshotSharingPreferencesSnapshot? = nil) {
        self.storedSnapshot = initial
    }

    public func load() throws -> ScreenshotSharingPreferencesSnapshot? {
        if let loadError {
            throw loadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: ScreenshotSharingPreferencesSnapshot) throws {
        if let saveError {
            throw saveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        if let clearError {
            throw clearError
        }
        storedSnapshot = nil
    }
}

public final class UserDefaultsScreenshotSharingPreferencesStore: ScreenshotSharingPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.screenshot_sharing_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> ScreenshotSharingPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(ScreenshotSharingPreferencesSnapshot.self, from: data)
        } catch {
            throw ScreenshotSharingPreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: ScreenshotSharingPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw ScreenshotSharingPreferencesError.persistenceFailure(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class ScreenshotSharingPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ScreenshotSharingPreferencesSnapshot
    @Published public private(set) var error: ScreenshotSharingPreferencesError?
    @Published public private(set) var isCorrupted: Bool = false

    private let store: ScreenshotSharingPreferencesStore

    public init(store: ScreenshotSharingPreferencesStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? .default
        } catch let prefError as ScreenshotSharingPreferencesError {
            self.snapshot = .default
            self.error = prefError
            if prefError == .corruptedData {
                self.isCorrupted = true
            }
        } catch {
            self.snapshot = .default
            self.error = .persistenceFailure(error.localizedDescription)
        }
    }

    @discardableResult
    public func setAspectRatio(_ aspectRatio: ScreenshotAspectRatio) -> Bool {
        update(
            ScreenshotSharingPreferencesSnapshot(
                aspectRatio: aspectRatio,
                backgroundTheme: snapshot.backgroundTheme,
                watermarkPosition: snapshot.watermarkPosition,
                includePlayerNickname: snapshot.includePlayerNickname,
                includeMoveCount: snapshot.includeMoveCount,
                includeDateStamp: snapshot.includeDateStamp,
                hideLowScoreThreshold: snapshot.hideLowScoreThreshold
            )
        )
    }

    @discardableResult
    public func setBackgroundTheme(_ backgroundTheme: ScreenshotBackgroundTheme) -> Bool {
        update(
            ScreenshotSharingPreferencesSnapshot(
                aspectRatio: snapshot.aspectRatio,
                backgroundTheme: backgroundTheme,
                watermarkPosition: snapshot.watermarkPosition,
                includePlayerNickname: snapshot.includePlayerNickname,
                includeMoveCount: snapshot.includeMoveCount,
                includeDateStamp: snapshot.includeDateStamp,
                hideLowScoreThreshold: snapshot.hideLowScoreThreshold
            )
        )
    }

    @discardableResult
    public func setWatermarkPosition(_ watermarkPosition: ScreenshotWatermarkPosition) -> Bool {
        update(
            ScreenshotSharingPreferencesSnapshot(
                aspectRatio: snapshot.aspectRatio,
                backgroundTheme: snapshot.backgroundTheme,
                watermarkPosition: watermarkPosition,
                includePlayerNickname: snapshot.includePlayerNickname,
                includeMoveCount: snapshot.includeMoveCount,
                includeDateStamp: snapshot.includeDateStamp,
                hideLowScoreThreshold: snapshot.hideLowScoreThreshold
            )
        )
    }

    @discardableResult
    public func setIncludePlayerNickname(_ enabled: Bool) -> Bool {
        update(
            ScreenshotSharingPreferencesSnapshot(
                aspectRatio: snapshot.aspectRatio,
                backgroundTheme: snapshot.backgroundTheme,
                watermarkPosition: snapshot.watermarkPosition,
                includePlayerNickname: enabled,
                includeMoveCount: snapshot.includeMoveCount,
                includeDateStamp: snapshot.includeDateStamp,
                hideLowScoreThreshold: snapshot.hideLowScoreThreshold
            )
        )
    }

    @discardableResult
    public func setIncludeMoveCount(_ enabled: Bool) -> Bool {
        update(
            ScreenshotSharingPreferencesSnapshot(
                aspectRatio: snapshot.aspectRatio,
                backgroundTheme: snapshot.backgroundTheme,
                watermarkPosition: snapshot.watermarkPosition,
                includePlayerNickname: snapshot.includePlayerNickname,
                includeMoveCount: enabled,
                includeDateStamp: snapshot.includeDateStamp,
                hideLowScoreThreshold: snapshot.hideLowScoreThreshold
            )
        )
    }

    @discardableResult
    public func setIncludeDateStamp(_ enabled: Bool) -> Bool {
        update(
            ScreenshotSharingPreferencesSnapshot(
                aspectRatio: snapshot.aspectRatio,
                backgroundTheme: snapshot.backgroundTheme,
                watermarkPosition: snapshot.watermarkPosition,
                includePlayerNickname: snapshot.includePlayerNickname,
                includeMoveCount: snapshot.includeMoveCount,
                includeDateStamp: enabled,
                hideLowScoreThreshold: snapshot.hideLowScoreThreshold
            )
        )
    }

    @discardableResult
    public func setHideLowScoreThreshold(_ threshold: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard threshold >= 0 else {
            error = .invalidScoreThreshold(threshold)
            return false
        }
        return update(
            ScreenshotSharingPreferencesSnapshot(
                aspectRatio: snapshot.aspectRatio,
                backgroundTheme: snapshot.backgroundTheme,
                watermarkPosition: snapshot.watermarkPosition,
                includePlayerNickname: snapshot.includePlayerNickname,
                includeMoveCount: snapshot.includeMoveCount,
                includeDateStamp: snapshot.includeDateStamp,
                hideLowScoreThreshold: threshold
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            isCorrupted = false
            return true
        } catch let prefError as ScreenshotSharingPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }

    private func update(_ next: ScreenshotSharingPreferencesSnapshot) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard next != snapshot else {
            return true
        }
        do {
            try store.save(next)
            snapshot = next
            error = nil
            return true
        } catch let prefError as ScreenshotSharingPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct ScreenshotSharingPreferencesErrorBannerView: View {
    public let error: ScreenshotSharingPreferencesError
    public let onReset: () -> Void

    public init(error: ScreenshotSharingPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(error.userMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
    }
}

public struct ScreenshotSharingPreferencesCardView: View {
    @ObservedObject private var controller: ScreenshotSharingPreferencesController

    public init(controller: ScreenshotSharingPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                ScreenshotSharingPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Aspect Ratio",
                selection: Binding(
                    get: { controller.snapshot.aspectRatio },
                    set: { _ = controller.setAspectRatio($0) }
                )
            ) {
                ForEach(ScreenshotAspectRatio.allCases) { ratio in
                    Text(ratio.displayName).tag(ratio)
                }
            }
            Picker(
                "Background",
                selection: Binding(
                    get: { controller.snapshot.backgroundTheme },
                    set: { _ = controller.setBackgroundTheme($0) }
                )
            ) {
                ForEach(ScreenshotBackgroundTheme.allCases) { theme in
                    Text(theme.displayName).tag(theme)
                }
            }
            Picker(
                "Watermark",
                selection: Binding(
                    get: { controller.snapshot.watermarkPosition },
                    set: { _ = controller.setWatermarkPosition($0) }
                )
            ) {
                ForEach(ScreenshotWatermarkPosition.allCases) { position in
                    Text(position.displayName).tag(position)
                }
            }
            Toggle(
                "Include Player Nickname",
                isOn: Binding(
                    get: { controller.snapshot.includePlayerNickname },
                    set: { _ = controller.setIncludePlayerNickname($0) }
                )
            )
            Toggle(
                "Include Move Count",
                isOn: Binding(
                    get: { controller.snapshot.includeMoveCount },
                    set: { _ = controller.setIncludeMoveCount($0) }
                )
            )
            Toggle(
                "Include Date Stamp",
                isOn: Binding(
                    get: { controller.snapshot.includeDateStamp },
                    set: { _ = controller.setIncludeDateStamp($0) }
                )
            )
        }
    }
}
#endif
