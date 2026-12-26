import Foundation

public enum MilestoneAudioCueStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case chime
    case bell
    case synth

    public var displayName: String {
        switch self {
        case .chime:
            return "Chime"
        case .bell:
            return "Bell"
        case .synth:
            return "Synth"
        }
    }
}

public struct MilestoneAudioCuePreferencesSnapshot: Codable, Equatable, Sendable {
    public static let minimumMilestoneTile: Int = 64
    public static let supportedMilestoneTiles: [Int] = [64, 128, 256, 512, 1024, 2048]

    public let isEnabled: Bool
    public let cueStyle: MilestoneAudioCueStyle
    public let minimumTileValue: Int

    public init(
        isEnabled: Bool = true,
        cueStyle: MilestoneAudioCueStyle = .chime,
        minimumTileValue: Int = 256
    ) {
        self.isEnabled = isEnabled
        self.cueStyle = cueStyle
        if Self.supportedMilestoneTiles.contains(minimumTileValue) {
            self.minimumTileValue = minimumTileValue
        } else {
            self.minimumTileValue = 256
        }
    }

    public func shouldPlayCue(for tileValue: Int) -> Bool {
        isEnabled && tileValue >= minimumTileValue
    }

    public var statusLabel: String {
        isEnabled ? "\(cueStyle.displayName) at \(minimumTileValue)+" : "Audio cues muted"
    }
}

public enum MilestoneAudioCuePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Milestone audio cue preferences could not be loaded."
        case .saveFailed:
            return "Milestone audio cue preferences could not be saved."
        }
    }
}

public protocol MilestoneAudioCuePreferencesStore {
    func load() throws -> MilestoneAudioCuePreferencesSnapshot
    func save(_ snapshot: MilestoneAudioCuePreferencesSnapshot) throws
    func clear()
}

public final class InMemoryMilestoneAudioCuePreferencesStore: MilestoneAudioCuePreferencesStore {
    private var snapshot: MilestoneAudioCuePreferencesSnapshot

    public init(initialSnapshot: MilestoneAudioCuePreferencesSnapshot = MilestoneAudioCuePreferencesSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MilestoneAudioCuePreferencesSnapshot {
        snapshot
    }

    public func save(_ snapshot: MilestoneAudioCuePreferencesSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MilestoneAudioCuePreferencesSnapshot()
    }
}

public final class UserDefaultsMilestoneAudioCuePreferencesStore: MilestoneAudioCuePreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let isEnabled: Bool
        let cueStyle: MilestoneAudioCueStyle
        let minimumTileValue: Int
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.milestone_audio_cue_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MilestoneAudioCuePreferencesSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MilestoneAudioCuePreferencesSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard MilestoneAudioCuePreferencesSnapshot.supportedMilestoneTiles.contains(raw.minimumTileValue) else {
                throw MilestoneAudioCuePreferencesError.corruptedData
            }
            return MilestoneAudioCuePreferencesSnapshot(
                isEnabled: raw.isEnabled,
                cueStyle: raw.cueStyle,
                minimumTileValue: raw.minimumTileValue
            )
        } catch let error as MilestoneAudioCuePreferencesError {
            throw error
        } catch {
            throw MilestoneAudioCuePreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: MilestoneAudioCuePreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MilestoneAudioCuePreferencesError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MilestoneAudioCuePreferencesController {
    private let store: MilestoneAudioCuePreferencesStore
    public private(set) var snapshot: MilestoneAudioCuePreferencesSnapshot
    public private(set) var lastError: MilestoneAudioCuePreferencesError?

    public init(store: MilestoneAudioCuePreferencesStore = InMemoryMilestoneAudioCuePreferencesStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MilestoneAudioCuePreferencesError {
            self.snapshot = MilestoneAudioCuePreferencesSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MilestoneAudioCuePreferencesSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setEnabled(_ isEnabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled != isEnabled else {
            return false
        }
        let updated = MilestoneAudioCuePreferencesSnapshot(
            isEnabled: isEnabled,
            cueStyle: snapshot.cueStyle,
            minimumTileValue: snapshot.minimumTileValue
        )
        return persist(updated)
    }

    @discardableResult
    public func selectCueStyle(_ style: MilestoneAudioCueStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.cueStyle != style else {
            return false
        }
        let updated = MilestoneAudioCuePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            cueStyle: style,
            minimumTileValue: snapshot.minimumTileValue
        )
        return persist(updated)
    }

    @discardableResult
    public func setMinimumTileValue(_ tileValue: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard MilestoneAudioCuePreferencesSnapshot.supportedMilestoneTiles.contains(tileValue),
              snapshot.minimumTileValue != tileValue else {
            return false
        }
        let updated = MilestoneAudioCuePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            cueStyle: snapshot.cueStyle,
            minimumTileValue: tileValue
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = MilestoneAudioCuePreferencesSnapshot()
        lastError = nil
    }

    private func persist(_ updated: MilestoneAudioCuePreferencesSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MilestoneAudioCuePreferencesError {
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

public enum MilestoneAudioCuePreferencesVisualState: String, Equatable, Sendable {
    case active
    case muted
}

@available(macOS 11.0, iOS 14.0, *)
public struct MilestoneAudioCuePreferencesCardView: View {
    public let snapshot: MilestoneAudioCuePreferencesSnapshot
    public let onToggleEnabled: (() -> Void)?
    public let onSelectStyle: ((MilestoneAudioCueStyle) -> Void)?
    public let onSelectMinimumTile: ((Int) -> Void)?

    public init(
        snapshot: MilestoneAudioCuePreferencesSnapshot,
        onToggleEnabled: (() -> Void)? = nil,
        onSelectStyle: ((MilestoneAudioCueStyle) -> Void)? = nil,
        onSelectMinimumTile: ((Int) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onToggleEnabled = onToggleEnabled
        self.onSelectStyle = onSelectStyle
        self.onSelectMinimumTile = onSelectMinimumTile
    }

    public var visualState: MilestoneAudioCuePreferencesVisualState {
        snapshot.isEnabled ? .active : .muted
    }

    public var accessibilitySummary: String {
        if snapshot.isEnabled {
            return "Milestone audio cues enabled. Style \(snapshot.cueStyle.displayName) starting at tile \(snapshot.minimumTileValue)."
        }
        return "Milestone audio cues muted."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.isEnabled ? "speaker.wave.2.fill" : "speaker.slash")
                    .foregroundColor(snapshot.isEnabled ? .accentColor : .secondary)
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if let onToggleEnabled {
                    Button(snapshot.isEnabled ? "Mute" : "Enable", action: onToggleEnabled)
                        .font(.caption2.weight(.semibold))
                }
            }
            if snapshot.isEnabled, let onSelectStyle {
                HStack(spacing: 6) {
                    ForEach(MilestoneAudioCueStyle.allCases, id: \.self) { style in
                        Button(style.displayName) {
                            onSelectStyle(style)
                        }
                        .font(.caption2.weight(snapshot.cueStyle == style ? .bold : .regular))
                    }
                }
            }
            if snapshot.isEnabled, let onSelectMinimumTile {
                HStack(spacing: 6) {
                    ForEach(MilestoneAudioCuePreferencesSnapshot.supportedMilestoneTiles, id: \.self) { tile in
                        Button("\(tile)+") {
                            onSelectMinimumTile(tile)
                        }
                        .font(.caption2.monospacedDigit().weight(snapshot.minimumTileValue == tile ? .bold : .regular))
                    }
                }
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct MilestoneAudioCuePreferencesErrorBannerView: View {
    public let error: MilestoneAudioCuePreferencesError
    public let onReset: (() -> Void)?

    public init(error: MilestoneAudioCuePreferencesError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(error.userFacingMessage))
    }
}
#endif
