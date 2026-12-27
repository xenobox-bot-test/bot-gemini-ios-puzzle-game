import Foundation

public enum SwipeFeedbackArrowBounds {
    public static let minOpacity: Double = 0.2
    public static let maxOpacity: Double = 1.0
    public static let defaultOpacity: Double = 0.75
    public static let minFadeDurationMilliseconds: Int = 80
    public static let maxFadeDurationMilliseconds: Int = 500
    public static let defaultFadeDurationMilliseconds: Int = 200

    public static func isValidOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minOpacity && value <= maxOpacity
    }

    public static func clampOpacity(_ value: Double) -> Double {
        guard value.isFinite else {
            return defaultOpacity
        }
        return Swift.min(maxOpacity, Swift.max(minOpacity, value))
    }

    public static func isValidFadeDurationMilliseconds(_ value: Int) -> Bool {
        value >= minFadeDurationMilliseconds && value <= maxFadeDurationMilliseconds
    }

    public static func clampFadeDurationMilliseconds(_ value: Int) -> Int {
        Swift.min(maxFadeDurationMilliseconds, Swift.max(minFadeDurationMilliseconds, value))
    }
}

public enum SwipeFeedbackArrowStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case chevron
    case solidArrow
    case glowTrail

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .chevron:
            return "Chevron"
        case .solidArrow:
            return "Solid Arrow"
        case .glowTrail:
            return "Glow Trail"
        }
    }
}

public struct SwipeFeedbackArrowPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let style: SwipeFeedbackArrowStyle
    public let opacity: Double
    public let fadeDurationMilliseconds: Int

    public init(
        isEnabled: Bool = true,
        style: SwipeFeedbackArrowStyle = .chevron,
        opacity: Double = SwipeFeedbackArrowBounds.defaultOpacity,
        fadeDurationMilliseconds: Int = SwipeFeedbackArrowBounds.defaultFadeDurationMilliseconds
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.opacity = SwipeFeedbackArrowBounds.clampOpacity(opacity)
        self.fadeDurationMilliseconds = SwipeFeedbackArrowBounds.clampFadeDurationMilliseconds(
            fadeDurationMilliseconds
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case style
        case opacity
        case fadeDurationMilliseconds
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedOpacity = try container.decode(Double.self, forKey: .opacity)
        guard SwipeFeedbackArrowBounds.isValidOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .opacity,
                in: container,
                debugDescription: "opacity must be finite and between 0.2 and 1.0"
            )
        }
        let decodedDuration = try container.decode(Int.self, forKey: .fadeDurationMilliseconds)
        guard SwipeFeedbackArrowBounds.isValidFadeDurationMilliseconds(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .fadeDurationMilliseconds,
                in: container,
                debugDescription: "fadeDurationMilliseconds must be between 80 and 500"
            )
        }
        self.isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        self.style = try container.decode(SwipeFeedbackArrowStyle.self, forKey: .style)
        self.opacity = decodedOpacity
        self.fadeDurationMilliseconds = decodedDuration
    }

    public static let `default` = SwipeFeedbackArrowPreferencesSnapshot()

    public func effectiveOpacity(reduceMotionEnabled: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        return reduceMotionEnabled ? opacity * 0.6 : opacity
    }

    public func effectiveFadeDurationMilliseconds(reduceMotionEnabled: Bool = false) -> Int {
        guard isEnabled else {
            return 0
        }
        return reduceMotionEnabled ? Swift.min(fadeDurationMilliseconds, 120) : fadeDurationMilliseconds
    }
}

public enum SwipeFeedbackArrowPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load swipe feedback arrow preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save swipe feedback arrow preferences: \(detail)"
        case .corruptedData(let detail):
            return "Swipe feedback arrow preferences were corrupted: \(detail)"
        }
    }
}

public protocol SwipeFeedbackArrowPreferencesStore: AnyObject {
    func load() throws -> SwipeFeedbackArrowPreferencesSnapshot?
    func save(_ snapshot: SwipeFeedbackArrowPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemorySwipeFeedbackArrowPreferencesStore: SwipeFeedbackArrowPreferencesStore {
    public private(set) var storedSnapshot: SwipeFeedbackArrowPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: SwipeFeedbackArrowPreferencesError?
    public var forcedSaveError: SwipeFeedbackArrowPreferencesError?

    public init(initialSnapshot: SwipeFeedbackArrowPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> SwipeFeedbackArrowPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: SwipeFeedbackArrowPreferencesSnapshot) throws {
        if let forcedSaveError {
            throw forcedSaveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        clearCallCount += 1
        storedSnapshot = nil
    }
}

public final class UserDefaultsSwipeFeedbackArrowPreferencesStore: SwipeFeedbackArrowPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.swipeFeedbackArrowPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> SwipeFeedbackArrowPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(SwipeFeedbackArrowPreferencesSnapshot.self, from: data)
        } catch {
            throw SwipeFeedbackArrowPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: SwipeFeedbackArrowPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw SwipeFeedbackArrowPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class SwipeFeedbackArrowPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SwipeFeedbackArrowPreferencesSnapshot
    @Published public private(set) var error: SwipeFeedbackArrowPreferencesError?

    private let store: SwipeFeedbackArrowPreferencesStore

    public init(store: SwipeFeedbackArrowPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as SwipeFeedbackArrowPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ isEnabled: Bool) -> Bool {
        apply(
            SwipeFeedbackArrowPreferencesSnapshot(
                isEnabled: isEnabled,
                style: snapshot.style,
                opacity: snapshot.opacity,
                fadeDurationMilliseconds: snapshot.fadeDurationMilliseconds
            )
        )
    }

    @discardableResult
    public func setStyle(_ style: SwipeFeedbackArrowStyle) -> Bool {
        apply(
            SwipeFeedbackArrowPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                style: style,
                opacity: snapshot.opacity,
                fadeDurationMilliseconds: snapshot.fadeDurationMilliseconds
            )
        )
    }

    @discardableResult
    public func setOpacity(_ opacity: Double) -> Bool {
        apply(
            SwipeFeedbackArrowPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                style: snapshot.style,
                opacity: opacity,
                fadeDurationMilliseconds: snapshot.fadeDurationMilliseconds
            )
        )
    }

    @discardableResult
    public func setFadeDurationMilliseconds(_ milliseconds: Int) -> Bool {
        apply(
            SwipeFeedbackArrowPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                style: snapshot.style,
                opacity: snapshot.opacity,
                fadeDurationMilliseconds: milliseconds
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            return true
        } catch let prefError as SwipeFeedbackArrowPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }

    public func clearError() {
        error = nil
    }

    private func apply(_ candidate: SwipeFeedbackArrowPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as SwipeFeedbackArrowPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct SwipeFeedbackArrowPreferencesErrorBannerView: View {
    public let error: SwipeFeedbackArrowPreferencesError
    public let onReset: () -> Void

    public init(error: SwipeFeedbackArrowPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.08))
        .cornerRadius(8)
    }
}

public struct SwipeFeedbackArrowPreferencesCardView: View {
    @ObservedObject private var controller: SwipeFeedbackArrowPreferencesController

    public init(controller: SwipeFeedbackArrowPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                SwipeFeedbackArrowPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Show Swipe Feedback Arrows",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Arrow Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { _ = controller.setStyle($0) }
                )
            ) {
                ForEach(SwipeFeedbackArrowStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.isEnabled)
            VStack(alignment: .leading, spacing: 4) {
                Text("Arrow Opacity: \(Int((controller.snapshot.opacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.opacity },
                        set: { _ = controller.setOpacity($0) }
                    ),
                    in: SwipeFeedbackArrowBounds.minOpacity...SwipeFeedbackArrowBounds.maxOpacity,
                    step: 0.1
                )
            }
            .disabled(!controller.snapshot.isEnabled)
            Stepper(
                "Fade Duration: \(controller.snapshot.fadeDurationMilliseconds) ms",
                value: Binding(
                    get: { controller.snapshot.fadeDurationMilliseconds },
                    set: { _ = controller.setFadeDurationMilliseconds($0) }
                ),
                in: SwipeFeedbackArrowBounds.minFadeDurationMilliseconds...SwipeFeedbackArrowBounds.maxFadeDurationMilliseconds,
                step: 20
            )
            .disabled(!controller.snapshot.isEnabled)
        }
    }
}
#endif
