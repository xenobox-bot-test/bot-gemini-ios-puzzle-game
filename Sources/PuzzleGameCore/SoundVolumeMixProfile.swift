import Foundation

public enum SoundVolumeChannel: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case effects
    case ambience
    case uiClicks

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .effects:
            return "Sound Effects"
        case .ambience:
            return "Ambience"
        case .uiClicks:
            return "UI Clicks"
        }
    }
}

public enum SoundVolumeMixBounds {
    public static let minVolume: Double = 0.0
    public static let maxVolume: Double = 1.0
    public static let defaultMasterVolume: Double = 0.85

    public static func isValidVolume(_ value: Double) -> Bool {
        value.isFinite && value >= minVolume && value <= maxVolume
    }
}

public struct SoundVolumeMixProfileSnapshot: Codable, Equatable, Sendable {
    public let isMuted: Bool
    public let masterVolume: Double
    public let channelVolumes: [String: Double]

    public static var defaultChannelVolumes: [String: Double] {
        [
            SoundVolumeChannel.effects.rawValue: 0.9,
            SoundVolumeChannel.ambience.rawValue: 0.45,
            SoundVolumeChannel.uiClicks.rawValue: 0.6
        ]
    }

    public init(
        isMuted: Bool = false,
        masterVolume: Double = SoundVolumeMixBounds.defaultMasterVolume,
        channelVolumes: [String: Double] = SoundVolumeMixProfileSnapshot.defaultChannelVolumes
    ) {
        self.isMuted = isMuted
        self.masterVolume = masterVolume
        self.channelVolumes = channelVolumes
    }

    public func volume(for channel: SoundVolumeChannel) -> Double {
        channelVolumes[channel.rawValue] ?? 0.0
    }

    public func effectiveVolume(for channel: SoundVolumeChannel) -> Double {
        guard !isMuted,
              SoundVolumeMixBounds.isValidVolume(masterVolume) else {
            return 0.0
        }
        let channelLevel = volume(for: channel)
        guard SoundVolumeMixBounds.isValidVolume(channelLevel) else {
            return 0.0
        }
        return masterVolume * channelLevel
    }

    public var isValid: Bool {
        let validKeys = Set(SoundVolumeChannel.allCases.map(\.rawValue))
        return SoundVolumeMixBounds.isValidVolume(masterVolume) &&
            channelVolumes.keys.allSatisfy { validKeys.contains($0) } &&
            channelVolumes.values.allSatisfy { SoundVolumeMixBounds.isValidVolume($0) }
    }

    public var summaryLabel: String {
        if isMuted || masterVolume == 0.0 {
            return "Muted"
        }
        let percent = Int((masterVolume * 100.0).rounded())
        return "Master \(percent)%"
    }
}

public enum SoundVolumeMixProfileError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidVolume

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Audio mixer settings could not be loaded."
        case .saveFailed:
            return "Audio mixer settings could not be saved."
        case .invalidVolume:
            return "Volume levels must be between 0% and 100%."
        }
    }
}

public protocol SoundVolumeMixProfileStore: AnyObject {
    func load() throws -> SoundVolumeMixProfileSnapshot?
    func save(_ snapshot: SoundVolumeMixProfileSnapshot) throws
    func clear()
}

public final class InMemorySoundVolumeMixProfileStore: SoundVolumeMixProfileStore {
    private var snapshot: SoundVolumeMixProfileSnapshot?

    public init(initialSnapshot: SoundVolumeMixProfileSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> SoundVolumeMixProfileSnapshot? {
        snapshot
    }

    public func save(_ snapshot: SoundVolumeMixProfileSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsSoundVolumeMixProfileStore: SoundVolumeMixProfileStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.sound_volume_mix_profile.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SoundVolumeMixProfileSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: SoundVolumeMixProfileSnapshot
        do {
            decoded = try decoder.decode(SoundVolumeMixProfileSnapshot.self, from: data)
        } catch {
            throw SoundVolumeMixProfileError.corruptedData
        }
        guard decoded.isValid else {
            throw SoundVolumeMixProfileError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: SoundVolumeMixProfileSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw SoundVolumeMixProfileError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SoundVolumeMixProfileController: ObservableObject {
    @Published public private(set) var snapshot: SoundVolumeMixProfileSnapshot
    @Published public private(set) var lastError: SoundVolumeMixProfileError?

    private let store: SoundVolumeMixProfileStore

    public init(store: SoundVolumeMixProfileStore = InMemorySoundVolumeMixProfileStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? SoundVolumeMixProfileSnapshot()
            self.lastError = nil
        } catch let error as SoundVolumeMixProfileError {
            self.snapshot = SoundVolumeMixProfileSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = SoundVolumeMixProfileSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setMuted(_ muted: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.isMuted == muted {
            return lastError == nil
        }
        return persist(SoundVolumeMixProfileSnapshot(
            isMuted: muted,
            masterVolume: snapshot.masterVolume,
            channelVolumes: snapshot.channelVolumes
        ))
    }

    @discardableResult
    public func setMasterVolume(_ volume: Double) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard SoundVolumeMixBounds.isValidVolume(volume) else {
            lastError = .invalidVolume
            return false
        }
        if snapshot.masterVolume == volume {
            return lastError == nil
        }
        return persist(SoundVolumeMixProfileSnapshot(
            isMuted: snapshot.isMuted,
            masterVolume: volume,
            channelVolumes: snapshot.channelVolumes
        ))
    }

    @discardableResult
    public func setVolume(_ volume: Double, for channel: SoundVolumeChannel) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard SoundVolumeMixBounds.isValidVolume(volume) else {
            lastError = .invalidVolume
            return false
        }
        if snapshot.channelVolumes[channel.rawValue] == volume {
            return lastError == nil
        }
        var updated = snapshot.channelVolumes
        updated[channel.rawValue] = volume
        return persist(SoundVolumeMixProfileSnapshot(
            isMuted: snapshot.isMuted,
            masterVolume: snapshot.masterVolume,
            channelVolumes: updated
        ))
    }

    public func reset() {
        store.clear()
        snapshot = SoundVolumeMixProfileSnapshot()
        lastError = nil
    }

    public func clearError() {
        lastError = nil
    }

    private func persist(_ updated: SoundVolumeMixProfileSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as SoundVolumeMixProfileError {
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
public struct SoundVolumeMixProfileErrorBannerView: View {
    public let error: SoundVolumeMixProfileError
    public let onDismiss: () -> Void

    public init(error: SoundVolumeMixProfileError, onDismiss: @escaping () -> Void) {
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
public struct SoundVolumeMixProfileCardView: View {
    @ObservedObject public var controller: SoundVolumeMixProfileController

    public init(controller: SoundVolumeMixProfileController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Audio Mixer")
                    .font(.headline)
                Spacer()
                Text(controller.snapshot.summaryLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            ForEach(SoundVolumeChannel.allCases) { channel in
                HStack {
                    Text(channel.displayName)
                        .font(.subheadline)
                    Spacer()
                    Text("\(Int((controller.snapshot.effectiveVolume(for: channel) * 100.0).rounded()))%")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if let error = controller.lastError {
                SoundVolumeMixProfileErrorBannerView(error: error) {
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
