import Foundation

public enum DeviceOrientationKind: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case portrait
    case portraitUpsideDown
    case landscapeLeft
    case landscapeRight

    public var id: String { rawValue }

    public var angleDegrees: Int {
        switch self {
        case .portrait:
            return 0
        case .landscapeRight:
            return 90
        case .portraitUpsideDown:
            return 180
        case .landscapeLeft:
            return 270
        }
    }

    public static func from(angleDegrees: Int) -> DeviceOrientationKind? {
        switch angleDegrees {
        case 0:
            return .portrait
        case 90:
            return .landscapeRight
        case 180:
            return .portraitUpsideDown
        case 270:
            return .landscapeLeft
        default:
            return nil
        }
    }

    public var isPortrait: Bool {
        self == .portrait || self == .portraitUpsideDown
    }

    public var isLandscape: Bool {
        self == .landscapeLeft || self == .landscapeRight
    }
}

public enum BoardOrientationLockMode: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case followDevice
    case portraitOnly
    case landscapeOnly
    case lockedAngle

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .followDevice:
            return "Follow Device"
        case .portraitOnly:
            return "Portrait Only"
        case .landscapeOnly:
            return "Landscape Only"
        case .lockedAngle:
            return "Lock Specific Angle"
        }
    }
}

public enum BoardRotationAngleValidation {
    public static let validAngles: Set<Int> = [0, 90, 180, 270]

    public static func isValid(_ angleDegrees: Int) -> Bool {
        validAngles.contains(angleDegrees)
    }
}

public struct BoardRotationLockPreferencesSnapshot: Codable, Equatable, Sendable {
    public let lockMode: BoardOrientationLockMode
    public let allowUpsideDownPortrait: Bool
    public let respectSystemOrientationLock: Bool
    public let lockedAngleDegrees: Int

    public init(
        lockMode: BoardOrientationLockMode = .portraitOnly,
        allowUpsideDownPortrait: Bool = false,
        respectSystemOrientationLock: Bool = true,
        lockedAngleDegrees: Int = 0
    ) {
        self.lockMode = lockMode
        self.allowUpsideDownPortrait = allowUpsideDownPortrait
        self.respectSystemOrientationLock = respectSystemOrientationLock
        self.lockedAngleDegrees = BoardRotationAngleValidation.isValid(lockedAngleDegrees) ? lockedAngleDegrees : 0
    }

    private enum CodingKeys: String, CodingKey {
        case lockMode
        case allowUpsideDownPortrait
        case respectSystemOrientationLock
        case lockedAngleDegrees
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let angle = try container.decode(Int.self, forKey: .lockedAngleDegrees)
        guard BoardRotationAngleValidation.isValid(angle) else {
            throw DecodingError.dataCorruptedError(
                forKey: .lockedAngleDegrees,
                in: container,
                debugDescription: "lockedAngleDegrees must be one of 0, 90, 180, 270"
            )
        }
        self.lockMode = try container.decode(BoardOrientationLockMode.self, forKey: .lockMode)
        self.allowUpsideDownPortrait = try container.decode(Bool.self, forKey: .allowUpsideDownPortrait)
        self.respectSystemOrientationLock = try container.decode(Bool.self, forKey: .respectSystemOrientationLock)
        self.lockedAngleDegrees = angle
    }

    public static let `default` = BoardRotationLockPreferencesSnapshot()

    public func effectiveOrientation(
        for requested: DeviceOrientationKind,
        current: DeviceOrientationKind = .portrait,
        systemLocked: Bool = false
    ) -> DeviceOrientationKind {
        if respectSystemOrientationLock && systemLocked {
            return current
        }
        switch lockMode {
        case .followDevice:
            if requested == .portraitUpsideDown && !allowUpsideDownPortrait {
                return .portrait
            }
            return requested
        case .portraitOnly:
            if requested == .portraitUpsideDown && allowUpsideDownPortrait {
                return .portraitUpsideDown
            }
            return .portrait
        case .landscapeOnly:
            if requested.isLandscape {
                return requested
            }
            return current.isLandscape ? current : .landscapeRight
        case .lockedAngle:
            return DeviceOrientationKind.from(angleDegrees: lockedAngleDegrees) ?? .portrait
        }
    }
}

public enum BoardRotationLockPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case invalidLockAngle(Int)
    case persistenceFailure(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved rotation lock preferences could not be read. Reset to defaults to continue."
        case .invalidLockAngle(let angle):
            return "Rotation angle \(angle)° is invalid. Choose 0°, 90°, 180°, or 270°."
        case .persistenceFailure(let detail):
            return "Could not save rotation lock preferences: \(detail)"
        }
    }
}

public protocol BoardRotationLockPreferencesStore: AnyObject {
    func load() throws -> BoardRotationLockPreferencesSnapshot?
    func save(_ snapshot: BoardRotationLockPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryBoardRotationLockPreferencesStore: BoardRotationLockPreferencesStore {
    public var storedSnapshot: BoardRotationLockPreferencesSnapshot?
    public var loadError: BoardRotationLockPreferencesError?
    public var saveError: BoardRotationLockPreferencesError?
    public var clearError: BoardRotationLockPreferencesError?
    public private(set) var saveCallCount: Int = 0

    public init(initial: BoardRotationLockPreferencesSnapshot? = nil) {
        self.storedSnapshot = initial
    }

    public func load() throws -> BoardRotationLockPreferencesSnapshot? {
        if let loadError {
            throw loadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: BoardRotationLockPreferencesSnapshot) throws {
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

public final class UserDefaultsBoardRotationLockPreferencesStore: BoardRotationLockPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_rotation_lock_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardRotationLockPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(BoardRotationLockPreferencesSnapshot.self, from: data)
        } catch {
            throw BoardRotationLockPreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: BoardRotationLockPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardRotationLockPreferencesError.persistenceFailure(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class BoardRotationLockPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BoardRotationLockPreferencesSnapshot
    @Published public private(set) var error: BoardRotationLockPreferencesError?
    @Published public private(set) var isCorrupted: Bool = false

    private let store: BoardRotationLockPreferencesStore

    public init(store: BoardRotationLockPreferencesStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? .default
        } catch let prefError as BoardRotationLockPreferencesError {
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
    public func setLockMode(_ lockMode: BoardOrientationLockMode) -> Bool {
        update(
            BoardRotationLockPreferencesSnapshot(
                lockMode: lockMode,
                allowUpsideDownPortrait: snapshot.allowUpsideDownPortrait,
                respectSystemOrientationLock: snapshot.respectSystemOrientationLock,
                lockedAngleDegrees: snapshot.lockedAngleDegrees
            )
        )
    }

    @discardableResult
    public func setAllowUpsideDownPortrait(_ enabled: Bool) -> Bool {
        update(
            BoardRotationLockPreferencesSnapshot(
                lockMode: snapshot.lockMode,
                allowUpsideDownPortrait: enabled,
                respectSystemOrientationLock: snapshot.respectSystemOrientationLock,
                lockedAngleDegrees: snapshot.lockedAngleDegrees
            )
        )
    }

    @discardableResult
    public func setRespectSystemOrientationLock(_ enabled: Bool) -> Bool {
        update(
            BoardRotationLockPreferencesSnapshot(
                lockMode: snapshot.lockMode,
                allowUpsideDownPortrait: snapshot.allowUpsideDownPortrait,
                respectSystemOrientationLock: enabled,
                lockedAngleDegrees: snapshot.lockedAngleDegrees
            )
        )
    }

    @discardableResult
    public func setLockedAngleDegrees(_ angleDegrees: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard BoardRotationAngleValidation.isValid(angleDegrees) else {
            error = .invalidLockAngle(angleDegrees)
            return false
        }
        return update(
            BoardRotationLockPreferencesSnapshot(
                lockMode: snapshot.lockMode,
                allowUpsideDownPortrait: snapshot.allowUpsideDownPortrait,
                respectSystemOrientationLock: snapshot.respectSystemOrientationLock,
                lockedAngleDegrees: angleDegrees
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
        } catch let prefError as BoardRotationLockPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }

    private func update(_ next: BoardRotationLockPreferencesSnapshot) -> Bool {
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
        } catch let prefError as BoardRotationLockPreferencesError {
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

public struct BoardRotationLockPreferencesErrorBannerView: View {
    public let error: BoardRotationLockPreferencesError
    public let onReset: () -> Void

    public init(error: BoardRotationLockPreferencesError, onReset: @escaping () -> Void) {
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

public struct BoardRotationLockPreferencesCardView: View {
    @ObservedObject private var controller: BoardRotationLockPreferencesController

    public init(controller: BoardRotationLockPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                BoardRotationLockPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Rotation Lock",
                selection: Binding(
                    get: { controller.snapshot.lockMode },
                    set: { _ = controller.setLockMode($0) }
                )
            ) {
                ForEach(BoardOrientationLockMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            Toggle(
                "Allow Upside-Down Portrait",
                isOn: Binding(
                    get: { controller.snapshot.allowUpsideDownPortrait },
                    set: { _ = controller.setAllowUpsideDownPortrait($0) }
                )
            )
            Toggle(
                "Respect System Orientation Lock",
                isOn: Binding(
                    get: { controller.snapshot.respectSystemOrientationLock },
                    set: { _ = controller.setRespectSystemOrientationLock($0) }
                )
            )
            if controller.snapshot.lockMode == .lockedAngle {
                Picker(
                    "Locked Angle",
                    selection: Binding(
                        get: { controller.snapshot.lockedAngleDegrees },
                        set: { _ = controller.setLockedAngleDegrees($0) }
                    )
                ) {
                    ForEach([0, 90, 180, 270], id: \.self) { angle in
                        Text("\(angle)°").tag(angle)
                    }
                }
            }
        }
    }
}
#endif
