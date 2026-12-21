public enum GameStatusBannerKey: Hashable, Sendable {
    case saveError
    case restoreFallback
    case dailyChallenge
}

public enum GameStatusBannerKind: Equatable, Sendable {
    case saveError
    case restoreFallback
    case dailyChallenge(dateIdentifier: String)

    public var key: GameStatusBannerKey {
        switch self {
        case .saveError:
            return .saveError
        case .restoreFallback:
            return .restoreFallback
        case .dailyChallenge:
            return .dailyChallenge
        }
    }
}

public struct GameStatusBanner: Equatable, Sendable {
    public let kind: GameStatusBannerKind
    public let message: String
    public let isDismissible: Bool

    public init(kind: GameStatusBannerKind, message: String, isDismissible: Bool = true) {
        self.kind = kind
        self.message = message
        self.isDismissible = isDismissible
    }

    public static func resolve(
        hasSaveError: Bool,
        restoreError: GamePersistenceError?,
        activeDailyDateIdentifier: String?,
        dismissedKeys: Set<GameStatusBannerKey> = []
    ) -> GameStatusBanner? {
        if hasSaveError && !dismissedKeys.contains(.saveError) {
            return GameStatusBanner(
                kind: .saveError,
                message: "Could not save your progress.",
                isDismissible: true
            )
        }

        if let restoreError, !dismissedKeys.contains(.restoreFallback) {
            return GameStatusBanner(
                kind: .restoreFallback,
                message: restoreMessage(for: restoreError),
                isDismissible: true
            )
        }

        if let dateIdentifier = activeDailyDateIdentifier, !dismissedKeys.contains(.dailyChallenge) {
            return GameStatusBanner(
                kind: .dailyChallenge(dateIdentifier: dateIdentifier),
                message: "Daily Challenge \(dateIdentifier)",
                isDismissible: true
            )
        }

        return nil
    }

    public static func resolve(
        from coordinator: PuzzleGameCoordinator,
        dismissedKeys: Set<GameStatusBannerKey> = []
    ) -> GameStatusBanner? {
        resolve(
            hasSaveError: coordinator.lastSaveError != nil,
            restoreError: coordinator.lastRestoreError,
            activeDailyDateIdentifier: coordinator.activeDailyDateIdentifier,
            dismissedKeys: dismissedKeys
        )
    }

    private static func restoreMessage(for error: GamePersistenceError) -> String {
        switch error {
        case .unsupportedSchemaVersion:
            return "Saved game version is unsupported. Started a new game."
        case .corruptedData:
            return "Saved game was corrupted. Started a new game."
        case .invalidScore, .invalidBestScore, .invalidBoardSize:
            return "Saved game was invalid. Started a new game."
        }
    }
}
