#if canImport(SwiftUI)
import SwiftUI

public enum StoreErrorRecoverySeverity: String, Equatable, Sendable {
    case none
    case single
    case multiple
}

public enum StatusBarLayoutMode: String, Equatable, Sendable {
    case compactTwoRow
    case regularSingleRow
}

private struct StatusBarWidthPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleRootView: View {
    public let state: PuzzleRootState
    public let palette: PuzzleThemePalette
    public let onUndo: () -> Void
    public let onReset: () -> Void
    public let onSelectSize: (BoardSizeOption) -> Void
    public let onHint: (() -> Void)?
    public let dailyDateIdentifier: String?
    public let onShareResult: ((String) -> Void)?
    public let onContinueEndless: (() -> Void)?
    public let achievementSnapshot: PlayerAchievementSnapshot?
    public let milestoneSnapshot: TileMilestoneSnapshot?
    public let milestoneUnlockNotice: TileMilestoneUnlockNotice?
    public let onDismissMilestoneNotice: (() -> Void)?
    public let milestoneStoreError: TileMilestoneStoreError?
    public let onResetMilestones: (() -> Void)?
    public let dailyPlayGoalSnapshot: DailyPlayGoalSnapshot?
    public let dailyPlayGoalStoreError: DailyPlayGoalStoreError?
    public let onResetDailyPlayGoal: (() -> Void)?
    public let coinWalletSnapshot: CoinWalletSnapshot?
    public let coinWalletError: CoinWalletError?
    public let onResetCoinWallet: (() -> Void)?
    public let hintQuotaSnapshot: HintQuotaSnapshot?
    public let hintQuotaCountdownSeconds: Int
    public let hintQuotaError: HintQuotaError?
    public let onResetHintQuota: (() -> Void)?
    public let powerUpSnapshot: BoardPowerUpInventorySnapshot?
    public let powerUpErrorMessage: String?
    public let onSelectPowerUp: ((BoardPowerUpType) -> Void)?
    public let onResetPowerUps: (() -> Void)?
    public let weeklyLeaderboardSnapshot: WeeklyLeaderboardSnapshot?
    public let weeklyLeaderboardStoreError: WeeklyLeaderboardStoreError?
    public let onResetWeeklyLeaderboard: (() -> Void)?
    public let loginStreakSnapshot: LoginStreakRewardSnapshot?
    public let loginStreakError: LoginStreakRewardError?
    public let onClaimLoginStreak: (() -> Void)?
    public let onResetLoginStreak: (() -> Void)?
    public let weeklyQuestSnapshot: WeeklyQuestSnapshot?
    public let weeklyQuestError: WeeklyQuestError?
    public let onClaimWeeklyQuest: ((String) -> Void)?
    public let onResetWeeklyQuests: (() -> Void)?
    public let boardSkinSnapshot: BoardSkinUnlockSnapshot?
    public let boardSkinError: BoardSkinUnlockError?
    public let onSelectBoardSkin: ((BoardSkinID) -> Void)?
    public let onResetBoardSkins: (() -> Void)?
    public let soundHapticsProfileSnapshot: SoundAndHapticsProfileSnapshot?
    public let soundHapticsProfileError: SoundAndHapticsProfileError?
    public let onSelectFeedbackPreset: ((FeedbackProfilePreset) -> Void)?
    public let onToggleFeedbackMute: (() -> Void)?
    public let onResetSoundHapticsProfile: (() -> Void)?
    public let moveUndoQuotaSnapshot: MoveUndoQuotaSnapshot?
    public let moveUndoQuotaError: MoveUndoQuotaError?
    public let onResetMoveUndoQuota: (() -> Void)?
    public let comboStreakSnapshot: ComboStreakSnapshot?
    public let comboStreakError: ComboStreakError?
    public let onResetComboStreak: (() -> Void)?
    public let playtimeSessionSnapshot: PlaytimeSessionSnapshot?
    public let playtimeSessionError: PlaytimeSessionError?
    public let onResetPlaytimeSession: (() -> Void)?
    public let tilePaletteAccessibilitySnapshot: TilePaletteAccessibilitySnapshot?
    public let tilePaletteAccessibilityError: TilePaletteAccessibilityError?
    public let boardSnapshotGallerySnapshot: BoardSnapshotGallerySnapshot?
    public let boardSnapshotGalleryError: BoardSnapshotGalleryError?
    public let onResetBoardSnapshotGallery: (() -> Void)?
    public let tileLabelContrastPreference: TileLabelContrastPreference?
    public let tileLabelContrastError: TileLabelContrastError?
    public let dailyStreakShieldSnapshot: DailyStreakShieldSnapshot?
    public let dailyStreakShieldError: DailyStreakShieldError?
    public let onUseDailyStreakShield: (() -> Void)?
    public let onResetDailyStreakShield: (() -> Void)?
    public let moveReplayTimelineSnapshot: MoveReplayTimelineSnapshot?
    public let moveReplayTimelineError: MoveReplayTimelineError?
    public let onStepReplayBackward: (() -> Void)?
    public let onToggleReplayPlayback: (() -> Void)?
    public let onStepReplayForward: (() -> Void)?
    public let onResetMoveReplayTimeline: (() -> Void)?
    public let gameOverInsightSnapshot: GameOverInsightSnapshot?
    public let gameOverInsightError: GameOverInsightError?
    public let onResetGameOverInsights: (() -> Void)?
    public let swipeSensitivitySnapshot: SwipeSensitivitySnapshot?
    public let swipeSensitivityError: SwipeSensitivityError?
    public let onSelectSwipeSensitivityPreset: ((SwipeSensitivityPreset) -> Void)?
    public let onToggleSwipeDiagonalTolerance: (() -> Void)?
    public let onResetSwipeSensitivity: (() -> Void)?
    public let onSelectTilePaletteMode: ((TilePaletteMode) -> Void)?
    public let onToggleBoldTileLabels: (() -> Void)?
    public let onToggleReducedMotion: (() -> Void)?
    public let onResetTilePaletteAccessibility: (() -> Void)?
    public let quickPauseSnapshot: QuickPauseResumeSnapshot?
    public let quickPauseError: QuickPauseResumeError?
    public let onResumeGame: (() -> Void)?
    public let onResetQuickPause: (() -> Void)?
    public let tutorialOnboardingSnapshot: TutorialOnboardingSnapshot?
    public let tutorialOnboardingError: TutorialOnboardingError?
    public let onSkipTutorial: (() -> Void)?
    public let onRestartTutorial: (() -> Void)?
    public let sessionBookmarkSnapshot: SessionBookmarkSnapshot?
    public let sessionBookmarkError: SessionBookmarkError?
    public let onRemoveSessionBookmark: ((String) -> Void)?
    public let onResetSessionBookmarks: (() -> Void)?
    public let movePaceSnapshot: MovePaceSnapshot?
    public let movePaceError: MovePaceError?
    public let onResetMovePace: (() -> Void)?
    public let focusModeSnapshot: FocusModeSnapshot?
    public let focusModeError: FocusModeError?
    public let onSelectFocusModePreset: ((FocusModePreset) -> Void)?
    public let onResetFocusMode: (() -> Void)?
    public let personalBestArchiveSnapshot: PersonalBestArchiveSnapshot?
    public let personalBestArchiveError: PersonalBestArchiveError?
    public let onResetPersonalBestArchive: (() -> Void)?
    public let warmupDrillSnapshot: WarmupDrillSnapshot?
    public let warmupDrillError: WarmupDrillError?
    public let onResetWarmupDrill: (() -> Void)?
    public let cornerAnchorSnapshot: CornerAnchorSnapshot?
    public let cornerAnchorError: CornerAnchorError?
    public let onSelectCornerAnchor: ((BoardCornerAnchor) -> Void)?
    public let onResetCornerAnchor: (() -> Void)?
    public let mergeEfficiencySnapshot: MergeEfficiencySnapshot?
    public let mergeEfficiencyError: MergeEfficiencyError?
    public let onResetMergeEfficiency: (() -> Void)?
    public let tileGoalTargetSnapshot: TileGoalTargetSnapshot?
    public let tileGoalTargetError: TileGoalTargetError?
    public let onSelectTileGoalTarget: ((TileGoalOption) -> Void)?
    public let onResetTileGoalTarget: (() -> Void)?
    public let restReminderSnapshot: RestReminderSnapshot?
    public let restReminderError: RestReminderError?
    public let onAcknowledgeRestReminderBreak: (() -> Void)?
    public let onResetRestReminder: (() -> Void)?
    public let boardPresetFavoritesSnapshot: BoardPresetFavoritesSnapshot?
    public let boardPresetFavoritesError: BoardPresetFavoritesError?
    public let onSelectBoardPresetFavorite: ((BoardPresetFavorite) -> Void)?
    public let onResetBoardPresetFavorites: (() -> Void)?
    public let endlessScoreGoalSnapshot: EndlessScoreGoalSnapshot?
    public let endlessScoreGoalError: EndlessScoreGoalError?
    public let onSelectEndlessScoreGoalTarget: ((EndlessScoreTarget) -> Void)?
    public let onResetEndlessScoreGoal: (() -> Void)?
    public let undoStreakSnapshot: UndoStreakSnapshot?
    public let undoStreakError: UndoStreakError?
    public let onResetUndoStreak: (() -> Void)?
    public let milestoneCelebrationSnapshot: MilestoneCelebrationSnapshot?
    public let milestoneCelebrationError: MilestoneCelebrationError?
    public let onDismissMilestoneCelebration: (() -> Void)?
    public let onResetMilestoneCelebration: (() -> Void)?
    public let tileDiscoveryLogSnapshot: TileDiscoveryLogSnapshot?
    public let tileDiscoveryLogError: TileDiscoveryLogError?
    public let onResetTileDiscoveryLog: (() -> Void)?
    public let sessionGoalChecklistSnapshot: SessionGoalChecklistSnapshot?
    public let sessionGoalChecklistError: SessionGoalChecklistError?
    public let onResetSessionGoalChecklist: (() -> Void)?
    public let scoreTargetAlertSnapshot: ScoreTargetAlertSnapshot?
    public let scoreTargetAlertError: ScoreTargetAlertError?
    public let onDismissScoreTargetAlert: (() -> Void)?
    public let onSelectScoreTarget: ((Int) -> Void)?
    public let onResetScoreTargetAlert: (() -> Void)?
    public let comboBonusBannerSnapshot: ComboBonusBannerSnapshot?
    public let comboBonusBannerError: ComboBonusBannerError?
    public let onDismissComboBonusBanner: (() -> Void)?
    public let onResetComboBonusBanner: (() -> Void)?
    public let dailyStreakFreezeSnapshot: DailyStreakFreezeSnapshot?
    public let dailyStreakFreezeError: DailyStreakFreezeError?
    public let dailyStreakFreezeCurrentDateKey: String?
    public let onUseDailyStreakFreeze: (() -> Void)?
    public let onResetDailyStreakFreeze: (() -> Void)?
    public let tileThemeFavoritesSnapshot: TileThemeFavoritesSnapshot?
    public let tileThemeFavoritesError: TileThemeFavoritesError?
    public let onSelectFavoriteTileTheme: ((String) -> Void)?
    public let onResetTileThemeFavorites: (() -> Void)?
    public let milestoneAudioCuePreferencesSnapshot: MilestoneAudioCuePreferencesSnapshot?
    public let milestoneAudioCuePreferencesError: MilestoneAudioCuePreferencesError?
    public let onToggleMilestoneAudioCueEnabled: (() -> Void)?
    public let onSelectMilestoneAudioCueStyle: ((MilestoneAudioCueStyle) -> Void)?
    public let onSelectMilestoneAudioCueMinimumTile: ((Int) -> Void)?
    public let onResetMilestoneAudioCuePreferences: (() -> Void)?
    public let boardRotationHintSnapshot: BoardRotationHintSnapshot?
    public let boardRotationHintError: BoardRotationHintError?
    public let onDismissBoardRotationHint: (() -> Void)?
    public let onToggleBoardRotationHintEnabled: (() -> Void)?
    public let onSelectBoardRotationHintDirection: ((BoardRotationDirection) -> Void)?
    public let onResetBoardRotationHint: (() -> Void)?
    public let sessionTimerModeSnapshot: SessionTimerModeSnapshot?
    public let sessionTimerModeError: SessionTimerModeError?
    public let onSelectSessionTimerStyle: ((SessionTimerStyle) -> Void)?
    public let onSelectSessionTimerCountdownMinutes: ((Int) -> Void)?
    public let onToggleSessionTimerShowSeconds: (() -> Void)?
    public let onResetSessionTimerMode: (() -> Void)?
    public let quickRestartGuardSnapshot: QuickRestartGuardSnapshot?
    public let quickRestartGuardError: QuickRestartGuardError?
    public let onToggleQuickRestartGuardEnabled: (() -> Void)?
    public let onSelectQuickRestartGuardThreshold: ((Int) -> Void)?
    public let onResetQuickRestartGuard: (() -> Void)?
    public let mergeChainGoalSnapshot: MergeChainGoalSnapshot?
    public let mergeChainGoalError: MergeChainGoalError?
    public let onToggleMergeChainGoalEnabled: (() -> Void)?
    public let onSelectMergeChainGoalTarget: ((Int) -> Void)?
    public let onResetMergeChainGoal: (() -> Void)?
    public let boardContrastPresetSnapshot: BoardContrastPresetSnapshot?
    public let boardContrastPresetError: BoardContrastPresetError?
    public let onSelectBoardContrastLevel: ((BoardContrastLevel) -> Void)?
    public let onToggleBoardContrastBoldLabels: (() -> Void)?
    public let onToggleBoardContrastOutlineEmptyCells: (() -> Void)?
    public let onResetBoardContrastPreset: (() -> Void)?
    public let touchTargetSizePreferenceSnapshot: TouchTargetSizePreferenceSnapshot?
    public let touchTargetSizePreferenceError: TouchTargetSizePreferenceError?
    public let onSelectTouchTargetSizeOption: ((TouchTargetSizeOption) -> Void)?
    public let onToggleTouchTargetExpandMargins: (() -> Void)?
    public let onResetTouchTargetSizePreference: (() -> Void)?
    public let scorePopupStyleSnapshot: ScorePopupStyleSnapshot?
    public let scorePopupStyleError: ScorePopupStyleError?
    public let onSelectScorePopupStyle: ((ScorePopupStyleOption) -> Void)?
    public let onSelectScorePopupMinimumPoints: ((Int) -> Void)?
    public let onToggleScorePopupPlusSign: (() -> Void)?
    public let onResetScorePopupStyle: (() -> Void)?
    public let autoSaveIntervalPreferenceSnapshot: AutoSaveIntervalPreferenceSnapshot?
    public let autoSaveIntervalPreferenceError: AutoSaveIntervalPreferenceError?
    public let onSelectAutoSaveInterval: ((AutoSaveIntervalOption) -> Void)?
    public let onToggleAutoSaveOnBackground: (() -> Void)?
    public let onResetAutoSaveIntervalPreference: (() -> Void)?
    public let keyboardShortcutHintBannerSnapshot: KeyboardShortcutHintBannerSnapshot?
    public let keyboardShortcutHintBannerError: KeyboardShortcutHintBannerError?
    public let onSelectKeyboardShortcutHintLayout: ((KeyboardShortcutHintLayout) -> Void)?
    public let onDismissKeyboardShortcutHintBanner: (() -> Void)?
    public let onShowKeyboardShortcutHintBanner: (() -> Void)?
    public let onResetKeyboardShortcutHintBanner: (() -> Void)?
    public let idleReminderBannerSnapshot: IdleReminderBannerSnapshot?
    public let idleReminderBannerError: IdleReminderBannerError?
    public let onToggleIdleReminderBannerEnabled: (() -> Void)?
    public let onSelectIdleReminderBannerDelay: ((Int) -> Void)?
    public let onResetIdleReminderBanner: (() -> Void)?
    public let tileSpawnAnimationPresetSnapshot: TileSpawnAnimationPresetSnapshot?
    public let tileSpawnAnimationPresetError: TileSpawnAnimationPresetError?
    public let onSelectTileSpawnAnimationStyle: ((TileSpawnAnimationStyle) -> Void)?
    public let onSelectTileSpawnAnimationDuration: ((Int) -> Void)?
    public let onToggleTileSpawnAnimationReduceMotion: (() -> Void)?
    public let onResetTileSpawnAnimationPreset: (() -> Void)?
    public let undoConfirmGuardSnapshot: UndoConfirmGuardSnapshot?
    public let undoConfirmGuardError: UndoConfirmGuardError?
    public let onToggleUndoConfirmGuardEnabled: (() -> Void)?
    public let onSelectUndoConfirmGuardThreshold: ((Int) -> Void)?
    public let onToggleUndoConfirmGuardFirstUndo: (() -> Void)?
    public let onResetUndoConfirmGuard: (() -> Void)?
    public let gridLineOpacityPresetSnapshot: GridLineOpacityPresetSnapshot?
    public let gridLineOpacityPresetError: GridLineOpacityPresetError?
    public let onSelectGridLineOpacityLevel: ((GridLineOpacityLevel) -> Void)?
    public let onToggleGridLineCornerGuideDots: (() -> Void)?
    public let onToggleGridLineThickerOuterBorder: (() -> Void)?
    public let onResetGridLineOpacityPreset: (() -> Void)?
    public let movePreviewHighlightSnapshot: MovePreviewHighlightSnapshot?
    public let movePreviewHighlightError: MovePreviewHighlightError?
    public let onSelectMovePreviewIntensity: ((MovePreviewIntensity) -> Void)?
    public let onToggleMovePreviewMergeTargets: (() -> Void)?
    public let onToggleMovePreviewEmptyDestinations: (() -> Void)?
    public let onResetMovePreviewHighlight: (() -> Void)?
    public let cornerBadgeStyleSnapshot: CornerBadgeStyleSnapshot?
    public let cornerBadgeStyleError: CornerBadgeStyleError?
    public let onSelectCornerBadgeVariant: ((CornerBadgeVariant) -> Void)?
    public let onToggleCornerBadgeMultiplierText: (() -> Void)?
    public let onToggleCornerBadgePulseOnNewBest: (() -> Void)?
    public let onResetCornerBadgeStyle: (() -> Void)?
    public let hapticPatternPresetSnapshot: HapticPatternPresetSnapshot?
    public let hapticPatternPresetError: HapticPatternPresetError?
    public let onSelectHapticPatternProfile: ((HapticPatternProfile) -> Void)?
    public let onToggleHapticPatternMerge: (() -> Void)?
    public let onToggleHapticPatternBoundaryBump: (() -> Void)?
    public let onResetHapticPatternPreset: (() -> Void)?
    public let highScoreBannerStyleSnapshot: HighScoreBannerStyleSnapshot?
    public let highScoreBannerStyleError: HighScoreBannerStyleError?
    public let onSelectHighScoreBannerVariant: ((HighScoreBannerVariant) -> Void)?
    public let onToggleHighScoreBannerDeltaPoints: (() -> Void)?
    public let onSelectHighScoreBannerAutoDismissSeconds: ((Int) -> Void)?
    public let onResetHighScoreBannerStyle: (() -> Void)?
    public let gestureDeadzonePresetSnapshot: GestureDeadzonePresetSnapshot?
    public let gestureDeadzonePresetError: GestureDeadzonePresetError?
    public let onSelectGestureDeadzoneDistance: ((Int) -> Void)?
    public let onToggleGestureDeadzoneDirectionalLock: (() -> Void)?
    public let onToggleGestureDeadzoneIgnoreEdgeSwipes: (() -> Void)?
    public let onResetGestureDeadzonePreset: (() -> Void)?
    public let comboGlowStyleSnapshot: ComboGlowStyleSnapshot?
    public let comboGlowStyleError: ComboGlowStyleError?
    public let onSelectComboGlowMode: ((ComboGlowMode) -> Void)?
    public let onSelectComboGlowMinimumComboCount: ((Int) -> Void)?
    public let onToggleComboGlowPulseWithSound: (() -> Void)?
    public let onResetComboGlowStyle: (() -> Void)?
    public let pauseOverlayStyleSnapshot: PauseOverlayStyleSnapshot?
    public let pauseOverlayStyleError: PauseOverlayStyleError?
    public let onSelectPauseOverlayBackdrop: ((PauseOverlayBackdrop) -> Void)?
    public let onTogglePauseOverlayHideBoardTiles: (() -> Void)?
    public let onTogglePauseOverlayShowSessionSummary: (() -> Void)?
    public let onResetPauseOverlayStyle: (() -> Void)?
    public let moveHistoryDensitySnapshot: MoveHistoryDensitySnapshot?
    public let moveHistoryDensityError: MoveHistoryDensityError?
    public let onSelectMoveHistoryLayoutMode: ((MoveHistoryLayoutMode) -> Void)?
    public let onSelectMoveHistoryMaxEntries: ((Int) -> Void)?
    public let onToggleMoveHistoryDirectionArrows: (() -> Void)?
    public let onResetMoveHistoryDensity: (() -> Void)?
    public let tileShadowDepthSnapshot: TileShadowDepthSnapshot?
    public let tileShadowDepthError: TileShadowDepthError?
    public let onSelectTileShadowLevel: ((TileShadowLevel) -> Void)?
    public let onToggleTileShadowBoostHighValueTiles: (() -> Void)?
    public let onToggleTileShadowSoftenInDarkMode: (() -> Void)?
    public let onResetTileShadowDepth: (() -> Void)?
    public let boardPaddingPresetSnapshot: BoardPaddingPresetSnapshot?
    public let boardPaddingPresetError: BoardPaddingPresetError?
    public let onSelectBoardPaddingOption: ((BoardPaddingOption) -> Void)?
    public let onToggleBoardPaddingCenterVertically: (() -> Void)?
    public let onToggleBoardPaddingCompactInLandscape: (() -> Void)?
    public let onResetBoardPaddingPreset: (() -> Void)?
    public let tileCornerRadiusPresetSnapshot: TileCornerRadiusPresetSnapshot?
    public let tileCornerRadiusPresetError: TileCornerRadiusPresetError?
    public let onSelectTileCornerRadiusOption: ((TileCornerRadiusOption) -> Void)?
    public let onToggleTileCornerRadiusScaleWithTileSize: (() -> Void)?
    public let onToggleTileCornerRadiusMatchBoardCorner: (() -> Void)?
    public let onResetTileCornerRadiusPreset: (() -> Void)?
    public let boardBackgroundTexturePresetSnapshot: BoardBackgroundTexturePresetSnapshot?
    public let boardBackgroundTexturePresetError: BoardBackgroundTexturePresetError?
    public let onSelectBoardBackgroundTexture: ((BoardBackgroundTexture) -> Void)?
    public let onToggleBoardBackgroundHighContrastSoftening: (() -> Void)?
    public let onToggleBoardBackgroundMatchSystemAppearance: (() -> Void)?
    public let onResetBoardBackgroundTexturePreset: (() -> Void)?
    public let moveSoundPitchPresetSnapshot: MoveSoundPitchPresetSnapshot?
    public let moveSoundPitchPresetError: MoveSoundPitchPresetError?
    public let onSelectMoveSoundPitchScale: ((MoveSoundPitchScale) -> Void)?
    public let onToggleMoveSoundPitchScaleWithCombo: (() -> Void)?
    public let onToggleMoveSoundPitchRespectSilentMode: (() -> Void)?
    public let onResetMoveSoundPitchPreset: (() -> Void)?
    public let tileFontWeightPresetSnapshot: TileFontWeightPresetSnapshot?
    public let tileFontWeightPresetError: TileFontWeightPresetError?
    public let onSelectTileFontWeight: ((TileFontWeightOption) -> Void)?
    public let onToggleTileFontWeightAutoShrinkLargeValues: (() -> Void)?
    public let onToggleTileFontWeightTabularDigits: (() -> Void)?
    public let onResetTileFontWeightPreset: (() -> Void)?
    public let swipeTrailStylePresetSnapshot: SwipeTrailStylePresetSnapshot?
    public let swipeTrailStylePresetError: SwipeTrailStylePresetError?
    public let onSelectSwipeTrailStyle: ((SwipeTrailStyleOption) -> Void)?
    public let onToggleSwipeTrailScaleWithVelocity: (() -> Void)?
    public let onToggleSwipeTrailFadeOnRelease: (() -> Void)?
    public let onResetSwipeTrailStylePreset: (() -> Void)?
    public let boardGlowFramePresetSnapshot: BoardGlowFramePresetSnapshot?
    public let boardGlowFramePresetError: BoardGlowFramePresetError?
    public let onSelectBoardGlowFrameStyle: ((BoardGlowFrameOption) -> Void)?
    public let onToggleBoardGlowFramePulseOnCombo: (() -> Void)?
    public let onToggleBoardGlowFrameDimInLowPowerMode: (() -> Void)?
    public let onResetBoardGlowFramePreset: (() -> Void)?
    public let tilePopEffectPresetSnapshot: TilePopEffectPresetSnapshot?
    public let tilePopEffectPresetError: TilePopEffectPresetError?
    public let onSelectTilePopEffect: ((TilePopEffectOption) -> Void)?
    public let onToggleTilePopEffectScaleWithCombo: (() -> Void)?
    public let onToggleTilePopEffectRespectReduceMotion: (() -> Void)?
    public let onResetTilePopEffectPreset: (() -> Void)?
    public let victoryConfettiPresetSnapshot: VictoryConfettiPresetSnapshot?
    public let victoryConfettiPresetError: VictoryConfettiPresetError?
    public let onSelectVictoryConfettiStyle: ((VictoryConfettiOption) -> Void)?
    public let onToggleVictoryConfettiReduceInLowPowerMode: (() -> Void)?
    public let onToggleVictoryConfettiRespectReduceMotion: (() -> Void)?
    public let onResetVictoryConfettiPreset: (() -> Void)?
    public let boardGridStylePresetSnapshot: BoardGridStylePresetSnapshot?
    public let boardGridStylePresetError: BoardGridStylePresetError?
    public let onSelectBoardGridStyle: ((BoardGridStyleOption) -> Void)?
    public let onToggleBoardGridScaleWithBoardSize: (() -> Void)?
    public let onToggleBoardGridBoostContrastInDarkMode: (() -> Void)?
    public let onResetBoardGridStylePreset: (() -> Void)?
    public let scoreMilestoneAlertPresetSnapshot: ScoreMilestoneAlertPresetSnapshot?
    public let scoreMilestoneAlertPresetError: ScoreMilestoneAlertPresetError?
    public let onSelectScoreMilestoneAlertStyle: ((ScoreMilestoneAlertOption) -> Void)?
    public let onToggleScoreMilestoneAlertRespectDoNotDisturb: (() -> Void)?
    public let onToggleScoreMilestoneAlertBoostHighContrast: (() -> Void)?
    public let onResetScoreMilestoneAlertPreset: (() -> Void)?
    public let turnHintDelayPresetSnapshot: TurnHintDelayPresetSnapshot?
    public let turnHintDelayPresetError: TurnHintDelayPresetError?
    public let onSelectTurnHintDelayPreset: ((TurnHintDelayOption) -> Void)?
    public let onToggleTurnHintDelayShortenForBeginners: (() -> Void)?
    public let onToggleTurnHintDelayPauseWhenIdleOverLimit: (() -> Void)?
    public let onResetTurnHintDelayPreset: (() -> Void)?
    public let tileLabelFormatPresetSnapshot: TileLabelFormatPresetSnapshot?
    public let tileLabelFormatPresetError: TileLabelFormatPresetError?
    public let onSelectTileLabelFormat: ((TileLabelFormatOption) -> Void)?
    public let onToggleTileLabelFormatUppercaseSuffix: (() -> Void)?
    public let onToggleTileLabelFormatShowBasePrefix: (() -> Void)?
    public let onResetTileLabelFormatPreset: (() -> Void)?
    public let mergeStreakBannerPresetSnapshot: MergeStreakBannerPresetSnapshot?
    public let mergeStreakBannerPresetError: MergeStreakBannerPresetError?
    public let onSelectMergeStreakBannerStyle: ((MergeStreakBannerOption) -> Void)?
    public let onToggleMergeStreakBannerShowMultiplierBadge: (() -> Void)?
    public let onToggleMergeStreakBannerKeepVisibleDuringCombo: (() -> Void)?
    public let onResetMergeStreakBannerPreset: (() -> Void)?
    public let gameOverSummaryStylePresetSnapshot: GameOverSummaryStylePresetSnapshot?
    public let gameOverSummaryStylePresetError: GameOverSummaryStylePresetError?
    public let onSelectGameOverSummaryStyle: ((GameOverSummaryStyleOption) -> Void)?
    public let onToggleGameOverSummaryBoostHighContrast: (() -> Void)?
    public let onToggleGameOverSummaryIncludeShareBadge: (() -> Void)?
    public let onResetGameOverSummaryStylePreset: (() -> Void)?
    public let tileShimmerEffectPresetSnapshot: TileShimmerEffectPresetSnapshot?
    public let tileShimmerEffectPresetError: TileShimmerEffectPresetError?
    public let onSelectTileShimmerEffectStyle: ((TileShimmerEffectOption) -> Void)?
    public let onToggleTileShimmerPauseForReduceMotion: (() -> Void)?
    public let onToggleTileShimmerHighlightMergedOnly: (() -> Void)?
    public let onResetTileShimmerEffectPreset: (() -> Void)?
    public let boardBorderStylePresetSnapshot: BoardBorderStylePresetSnapshot?
    public let boardBorderStylePresetError: BoardBorderStylePresetError?
    public let onSelectBoardBorderStyle: ((BoardBorderStyleOption) -> Void)?
    public let onToggleBoardBorderAdaptToHighContrast: (() -> Void)?
    public let onToggleBoardBorderMatchBoardThemeTint: (() -> Void)?
    public let onResetBoardBorderStylePreset: (() -> Void)?
    public let tileElevationShadowPresetSnapshot: TileElevationShadowPresetSnapshot?
    public let tileElevationShadowPresetError: TileElevationShadowPresetError?
    public let onSelectTileElevationShadowDepth: ((TileElevationShadowOption) -> Void)?
    public let onToggleTileElevationShadowFlattenInDarkMode: (() -> Void)?
    public let onToggleTileElevationShadowEmphasizeHighValueTiles: (() -> Void)?
    public let onResetTileElevationShadowPreset: (() -> Void)?
    public let scoreBadgeLayoutPresetSnapshot: ScoreBadgeLayoutPresetSnapshot?
    public let scoreBadgeLayoutPresetError: ScoreBadgeLayoutPresetError?
    public let onSelectScoreBadgeLayout: ((ScoreBadgeLayoutOption) -> Void)?
    public let onToggleScoreBadgeShowBestDelta: (() -> Void)?
    public let onToggleScoreBadgeAlignNumbersTrailing: (() -> Void)?
    public let onResetScoreBadgeLayoutPreset: (() -> Void)?
    public let undoButtonPlacementPresetSnapshot: UndoButtonPlacementPresetSnapshot?
    public let undoButtonPlacementPresetError: UndoButtonPlacementPresetError?
    public let onSelectUndoButtonPlacement: ((UndoButtonPlacementOption) -> Void)?
    public let onToggleUndoButtonShowRemainingCountBadge: (() -> Void)?
    public let onToggleUndoButtonConfirmInBottomBar: (() -> Void)?
    public let onResetUndoButtonPlacementPreset: (() -> Void)?
    public let moveCounterStylePresetSnapshot: MoveCounterStylePresetSnapshot?
    public let moveCounterStylePresetError: MoveCounterStylePresetError?
    public let onSelectMoveCounterStyle: ((MoveCounterStyleOption) -> Void)?
    public let onToggleMoveCounterShowMovesPerMinute: (() -> Void)?
    public let onToggleMoveCounterHighlightLowMoves: (() -> Void)?
    public let onResetMoveCounterStylePreset: (() -> Void)?
    public let boardPaddingDensityPresetSnapshot: BoardPaddingDensityPresetSnapshot?
    public let boardPaddingDensityPresetError: BoardPaddingDensityPresetError?
    public let onSelectBoardPaddingDensity: ((BoardPaddingDensityOption) -> Void)?
    public let onToggleBoardPaddingCompactOnSmallScreens: (() -> Void)?
    public let onToggleBoardPaddingMirrorInnerSpacing: (() -> Void)?
    public let onResetBoardPaddingDensityPreset: (() -> Void)?
    public let boardThemeAccentPresetSnapshot: BoardThemeAccentPresetSnapshot?
    public let boardThemeAccentPresetError: BoardThemeAccentPresetError?
    public let onSelectBoardThemeAccent: ((BoardThemeAccentOption) -> Void)?
    public let onToggleBoardThemeSyncButtonsWithAccent: (() -> Void)?
    public let onToggleBoardThemeBoostContrastInDarkMode: (() -> Void)?
    public let onResetBoardThemeAccentPreset: (() -> Void)?
    public let boardBackdropBlurPresetSnapshot: BoardBackdropBlurPresetSnapshot?
    public let boardBackdropBlurPresetError: BoardBackdropBlurPresetError?
    public let onSelectBoardBackdropBlurStyle: ((BoardBackdropBlurOption) -> Void)?
    public let onToggleBoardBackdropBlurRespectReduceTransparency: (() -> Void)?
    public let onToggleBoardBackdropBlurTintWithThemeColor: (() -> Void)?
    public let onResetBoardBackdropBlurPreset: (() -> Void)?
    public let boardGridGapPresetSnapshot: BoardGridGapPresetSnapshot?
    public let boardGridGapPresetError: BoardGridGapPresetError?
    public let onSelectBoardGridGap: ((BoardGridGapOption) -> Void)?
    public let onToggleBoardGridGapScaleForLargeBoards: (() -> Void)?
    public let onToggleBoardGridGapMatchOuterPadding: (() -> Void)?
    public let onResetBoardGridGapPreset: (() -> Void)?
    public let tileSwipeTrailPresetSnapshot: TileSwipeTrailPresetSnapshot?
    public let tileSwipeTrailPresetError: TileSwipeTrailPresetError?
    public let onSelectTileSwipeTrailStyle: ((TileSwipeTrailOption) -> Void)?
    public let onToggleTileSwipeTrailRespectReduceMotion: (() -> Void)?
    public let onToggleTileSwipeTrailFadeOnMerge: (() -> Void)?
    public let onResetTileSwipeTrailPreset: (() -> Void)?
    public let tileMergePulsePresetSnapshot: TileMergePulsePresetSnapshot?
    public let tileMergePulsePresetError: TileMergePulsePresetError?
    public let onSelectTileMergePulseStyle: ((TileMergePulseOption) -> Void)?
    public let onToggleTileMergePulseRespectReduceMotion: (() -> Void)?
    public let onToggleTileMergePulseEmphasizeHighValueMerges: (() -> Void)?
    public let onResetTileMergePulsePreset: (() -> Void)?
    public let boardCornerStylePresetSnapshot: BoardCornerStylePresetSnapshot?
    public let boardCornerStylePresetError: BoardCornerStylePresetError?
    public let onSelectBoardCornerStyle: ((BoardCornerStyleOption) -> Void)?
    public let onToggleBoardCornerContinuousCurve: (() -> Void)?
    public let onToggleBoardCornerSyncWithTileCorners: (() -> Void)?
    public let onResetBoardCornerStylePreset: (() -> Void)?
    public let boardDropShadowPresetSnapshot: BoardDropShadowPresetSnapshot?
    public let boardDropShadowPresetError: BoardDropShadowPresetError?
    public let onSelectBoardDropShadowDepth: ((BoardDropShadowOption) -> Void)?
    public let onToggleBoardDropShadowSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardDropShadowTintWithBoardTheme: (() -> Void)?
    public let onResetBoardDropShadowPreset: (() -> Void)?
    public let boardInnerHighlightPresetSnapshot: BoardInnerHighlightPresetSnapshot?
    public let boardInnerHighlightPresetError: BoardInnerHighlightPresetError?
    public let onSelectBoardInnerHighlightStyle: ((BoardInnerHighlightOption) -> Void)?
    public let onToggleBoardInnerHighlightSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardInnerHighlightTopEdgeOnly: (() -> Void)?
    public let onResetBoardInnerHighlightPreset: (() -> Void)?
    public let tileLabelWeightPresetSnapshot: TileLabelWeightPresetSnapshot?
    public let tileLabelWeightPresetError: TileLabelWeightPresetError?
    public let onSelectTileLabelWeight: ((TileLabelWeightOption) -> Void)?
    public let onToggleTileLabelWeightRespectLegibilitySetting: (() -> Void)?
    public let onToggleTileLabelWeightLightenHighValueTiles: (() -> Void)?
    public let onResetTileLabelWeightPreset: (() -> Void)?
    public let boardSurfaceTexturePresetSnapshot: BoardSurfaceTexturePresetSnapshot?
    public let boardSurfaceTexturePresetError: BoardSurfaceTexturePresetError?
    public let onSelectBoardSurfaceTexture: ((BoardSurfaceTextureOption) -> Void)?
    public let onToggleBoardSurfaceTextureReduceInLowPowerMode: (() -> Void)?
    public let onToggleBoardSurfaceTextureSubtleInDarkMode: (() -> Void)?
    public let onResetBoardSurfaceTexturePreset: (() -> Void)?
    public let boardFrameThicknessPresetSnapshot: BoardFrameThicknessPresetSnapshot?
    public let boardFrameThicknessPresetError: BoardFrameThicknessPresetError?
    public let onSelectBoardFrameThickness: ((BoardFrameThicknessOption) -> Void)?
    public let onToggleBoardFrameThicknessAdaptForCompactWidth: (() -> Void)?
    public let onToggleBoardFrameThicknessHighContrastStroke: (() -> Void)?
    public let onResetBoardFrameThicknessPreset: (() -> Void)?
    public let boardCornerAccentPresetSnapshot: BoardCornerAccentPresetSnapshot?
    public let boardCornerAccentPresetError: BoardCornerAccentPresetError?
    public let onSelectBoardCornerAccentStyle: ((BoardCornerAccentStyle) -> Void)?
    public let onToggleBoardCornerAccentTintWithTheme: (() -> Void)?
    public let onToggleBoardCornerAccentEmphasizeOnHighScore: (() -> Void)?
    public let onResetBoardCornerAccentPreset: (() -> Void)?
    public let tileBorderGlowPresetSnapshot: TileBorderGlowPresetSnapshot?
    public let tileBorderGlowPresetError: TileBorderGlowPresetError?
    public let onSelectTileBorderGlowLevel: ((TileBorderGlowLevel) -> Void)?
    public let onToggleTileBorderGlowOnlyHighValueTiles: (() -> Void)?
    public let onToggleTileBorderGlowPulseOnMerge: (() -> Void)?
    public let onResetTileBorderGlowPreset: (() -> Void)?
    public let tileInnerBevelPresetSnapshot: TileInnerBevelPresetSnapshot?
    public let tileInnerBevelPresetError: TileInnerBevelPresetError?
    public let onSelectTileInnerBevelDepth: ((TileInnerBevelDepth) -> Void)?
    public let onToggleTileInnerBevelFlipInDarkMode: (() -> Void)?
    public let onToggleTileInnerBevelSoftenLowValueTiles: (() -> Void)?
    public let onResetTileInnerBevelPreset: (() -> Void)?
    public let boardBackdropPatternPresetSnapshot: BoardBackdropPatternPresetSnapshot?
    public let boardBackdropPatternPresetError: BoardBackdropPatternPresetError?
    public let onSelectBoardBackdropPattern: ((BoardBackdropPatternStyle) -> Void)?
    public let onToggleBoardBackdropPatternHideInLowPowerMode: (() -> Void)?
    public let onToggleBoardBackdropPatternDimBehindTiles: (() -> Void)?
    public let onResetBoardBackdropPatternPreset: (() -> Void)?
    public let tileCornerGlossPresetSnapshot: TileCornerGlossPresetSnapshot?
    public let tileCornerGlossPresetError: TileCornerGlossPresetError?
    public let onSelectTileCornerGlossStyle: ((TileCornerGlossStyle) -> Void)?
    public let onToggleTileCornerGlossReduceInDarkMode: (() -> Void)?
    public let onToggleTileCornerGlossHighlightTopCornerOnly: (() -> Void)?
    public let onResetTileCornerGlossPreset: (() -> Void)?
    public let boardOuterRimPresetSnapshot: BoardOuterRimPresetSnapshot?
    public let boardOuterRimPresetError: BoardOuterRimPresetError?
    public let onSelectBoardOuterRimStyle: ((BoardOuterRimStyle) -> Void)?
    public let onToggleBoardOuterRimScaleForCompactWidth: (() -> Void)?
    public let onToggleBoardOuterRimAccentuateInFocusMode: (() -> Void)?
    public let onResetBoardOuterRimPreset: (() -> Void)?
    public let tileEdgeHighlightPresetSnapshot: TileEdgeHighlightPresetSnapshot?
    public let tileEdgeHighlightPresetError: TileEdgeHighlightPresetError?
    public let onSelectTileEdgeHighlightStyle: ((TileEdgeHighlightStyle) -> Void)?
    public let onToggleTileEdgeHighlightDimInDarkMode: (() -> Void)?
    public let onToggleTileEdgeHighlightTopAndLeadingOnly: (() -> Void)?
    public let onResetTileEdgeHighlightPreset: (() -> Void)?
    public let boardTintOverlayPresetSnapshot: BoardTintOverlayPresetSnapshot?
    public let boardTintOverlayPresetError: BoardTintOverlayPresetError?
    public let onSelectBoardTintOverlayStrength: ((BoardTintOverlayStrength) -> Void)?
    public let onToggleBoardTintOverlayFollowSystemAppearance: (() -> Void)?
    public let onToggleBoardTintOverlayPauseWhenGameOver: (() -> Void)?
    public let onResetBoardTintOverlayPreset: (() -> Void)?
    public let tileNumberOutlinePresetSnapshot: TileNumberOutlinePresetSnapshot?
    public let tileNumberOutlinePresetError: TileNumberOutlinePresetError?
    public let onSelectTileNumberOutlineWidth: ((TileNumberOutlineWidth) -> Void)?
    public let onToggleTileNumberOutlineHighContrastOnly: (() -> Void)?
    public let onToggleTileNumberOutlineDarkModeBoost: (() -> Void)?
    public let onResetTileNumberOutlinePreset: (() -> Void)?
    public let boardInnerBevelPresetSnapshot: BoardInnerBevelPresetSnapshot?
    public let boardInnerBevelPresetError: BoardInnerBevelPresetError?
    public let onSelectBoardInnerBevelDepth: ((BoardInnerBevelDepth) -> Void)?
    public let onToggleBoardInnerBevelSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardInnerBevelMatchBoardCornerRadius: (() -> Void)?
    public let onResetBoardInnerBevelPreset: (() -> Void)?
    public let tileGlossAnglePresetSnapshot: TileGlossAnglePresetSnapshot?
    public let tileGlossAnglePresetError: TileGlossAnglePresetError?
    public let onSelectTileGlossAngle: ((TileGlossAngleOption) -> Void)?
    public let onToggleTileGlossAngleSoftInDarkMode: (() -> Void)?
    public let onToggleTileGlossAngleHighTilesOnly: (() -> Void)?
    public let onResetTileGlossAnglePreset: (() -> Void)?
    public let boardCornerGlowPresetSnapshot: BoardCornerGlowPresetSnapshot?
    public let boardCornerGlowPresetError: BoardCornerGlowPresetError?
    public let onSelectBoardCornerGlowIntensity: ((BoardCornerGlowIntensity) -> Void)?
    public let onToggleBoardCornerGlowPulseOnNewBest: (() -> Void)?
    public let onToggleBoardCornerGlowDisableInLowPowerMode: (() -> Void)?
    public let onResetBoardCornerGlowPreset: (() -> Void)?
    public let tileCornerShadePresetSnapshot: TileCornerShadePresetSnapshot?
    public let tileCornerShadePresetError: TileCornerShadePresetError?
    public let onSelectTileCornerShadeStrength: ((TileCornerShadeStrength) -> Void)?
    public let onToggleTileCornerShadeBottomCornersOnly: (() -> Void)?
    public let onToggleTileCornerShadeReduceInDarkMode: (() -> Void)?
    public let onResetTileCornerShadePreset: (() -> Void)?
    public let boardFrameGlowPresetSnapshot: BoardFrameGlowPresetSnapshot?
    public let boardFrameGlowPresetError: BoardFrameGlowPresetError?
    public let onSelectBoardFrameGlowLevel: ((BoardFrameGlowLevel) -> Void)?
    public let onToggleBoardFrameGlowTintWithTheme: (() -> Void)?
    public let onToggleBoardFrameGlowSuppressInFocusMode: (() -> Void)?
    public let onResetBoardFrameGlowPreset: (() -> Void)?
    public let tileDropShadowPresetSnapshot: TileDropShadowPresetSnapshot?
    public let tileDropShadowPresetError: TileDropShadowPresetError?
    public let onSelectTileDropShadowDepth: ((TileDropShadowDepth) -> Void)?
    public let onToggleTileDropShadowReduceInDarkMode: (() -> Void)?
    public let onToggleTileDropShadowHighTilesOnly: (() -> Void)?
    public let onResetTileDropShadowPreset: (() -> Void)?
    public let boardOuterGlowPresetSnapshot: BoardOuterGlowPresetSnapshot?
    public let boardOuterGlowPresetError: BoardOuterGlowPresetError?
    public let onSelectBoardOuterGlowIntensity: ((BoardOuterGlowIntensity) -> Void)?
    public let onToggleBoardOuterGlowPulseOnCombo: (() -> Void)?
    public let onToggleBoardOuterGlowDimInLowPowerMode: (() -> Void)?
    public let onResetBoardOuterGlowPreset: (() -> Void)?
    public let tileCornerHighlightPresetSnapshot: TileCornerHighlightPresetSnapshot?
    public let tileCornerHighlightPresetError: TileCornerHighlightPresetError?
    public let onSelectTileCornerHighlightStyle: ((TileCornerHighlightStyle) -> Void)?
    public let onToggleTileCornerHighlightTopLeadingOnly: (() -> Void)?
    public let onToggleTileCornerHighlightSoftenInDarkMode: (() -> Void)?
    public let onResetTileCornerHighlightPreset: (() -> Void)?
    public let tileCornerBorderPresetSnapshot: TileCornerBorderPresetSnapshot?
    public let tileCornerBorderPresetError: TileCornerBorderPresetError?
    public let onSelectTileCornerBorderStyle: ((TileCornerBorderStyle) -> Void)?
    public let onToggleTileCornerBorderHighTilesOnly: (() -> Void)?
    public let onToggleTileCornerBorderMuteInDarkMode: (() -> Void)?
    public let onResetTileCornerBorderPreset: (() -> Void)?
    public let boardEdgeGlowPresetSnapshot: BoardEdgeGlowPresetSnapshot?
    public let boardEdgeGlowPresetError: BoardEdgeGlowPresetError?
    public let onSelectBoardEdgeGlowLevel: ((BoardEdgeGlowLevel) -> Void)?
    public let onToggleBoardEdgeGlowPulseOnBestScore: (() -> Void)?
    public let onToggleBoardEdgeGlowDimInLowPowerMode: (() -> Void)?
    public let onResetBoardEdgeGlowPreset: (() -> Void)?
    public let tileRimLightPresetSnapshot: TileRimLightPresetSnapshot?
    public let tileRimLightPresetError: TileRimLightPresetError?
    public let onSelectTileRimLightIntensity: ((TileRimLightIntensity) -> Void)?
    public let onToggleTileRimLightTopEdgeFocus: (() -> Void)?
    public let onToggleTileRimLightDimInLowPowerMode: (() -> Void)?
    public let onResetTileRimLightPreset: (() -> Void)?
    public let boardShadowDepthPresetSnapshot: BoardShadowDepthPresetSnapshot?
    public let boardShadowDepthPresetError: BoardShadowDepthPresetError?
    public let onSelectBoardShadowDepth: ((BoardShadowDepthOption) -> Void)?
    public let onToggleBoardShadowDepthSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardShadowDepthFlattenInLowPowerMode: (() -> Void)?
    public let onResetBoardShadowDepthPreset: (() -> Void)?
    public let tileSpecularSheenPresetSnapshot: TileSpecularSheenPresetSnapshot?
    public let tileSpecularSheenPresetError: TileSpecularSheenPresetError?
    public let onSelectTileSpecularSheenStyle: ((TileSpecularSheenStyle) -> Void)?
    public let onToggleTileSpecularSheenFollowTileValue: (() -> Void)?
    public let onToggleTileSpecularSheenSoftenInDarkMode: (() -> Void)?
    public let onResetTileSpecularSheenPreset: (() -> Void)?
    public let boardMatteFinishPresetSnapshot: BoardMatteFinishPresetSnapshot?
    public let boardMatteFinishPresetError: BoardMatteFinishPresetError?
    public let onSelectBoardMatteFinishLevel: ((BoardMatteFinishLevel) -> Void)?
    public let onToggleBoardMatteFinishWarmInDarkMode: (() -> Void)?
    public let onToggleBoardMatteFinishReduceInLowPowerMode: (() -> Void)?
    public let onResetBoardMatteFinishPreset: (() -> Void)?
    public let tileInnerShadowPresetSnapshot: TileInnerShadowPresetSnapshot?
    public let tileInnerShadowPresetError: TileInnerShadowPresetError?
    public let onSelectTileInnerShadowDepth: ((TileInnerShadowDepth) -> Void)?
    public let onToggleTileInnerShadowBottomEdgeOnly: (() -> Void)?
    public let onToggleTileInnerShadowSoftenInDarkMode: (() -> Void)?
    public let onResetTileInnerShadowPreset: (() -> Void)?
    public let boardCornerBevelPresetSnapshot: BoardCornerBevelPresetSnapshot?
    public let boardCornerBevelPresetError: BoardCornerBevelPresetError?
    public let onSelectBoardCornerBevelStyle: ((BoardCornerBevelStyle) -> Void)?
    public let onToggleBoardCornerBevelMatchBoardTheme: (() -> Void)?
    public let onToggleBoardCornerBevelSoftenInDarkMode: (() -> Void)?
    public let onResetBoardCornerBevelPreset: (() -> Void)?
    public let boardSurfaceGrainPresetSnapshot: BoardSurfaceGrainPresetSnapshot?
    public let boardSurfaceGrainPresetError: BoardSurfaceGrainPresetError?
    public let onSelectBoardSurfaceGrainStyle: ((BoardSurfaceGrainStyle) -> Void)?
    public let onToggleBoardSurfaceGrainMatchBoardTheme: (() -> Void)?
    public let onToggleBoardSurfaceGrainSoftenInDarkMode: (() -> Void)?
    public let onResetBoardSurfaceGrainPreset: (() -> Void)?
    public let tileDropBouncePresetSnapshot: TileDropBouncePresetSnapshot?
    public let tileDropBouncePresetError: TileDropBouncePresetError?
    public let onSelectTileDropBounceStyle: ((TileDropBounceStyle) -> Void)?
    public let onToggleTileDropBounceScaleWithTileValue: (() -> Void)?
    public let onToggleTileDropBounceReduceInLowPowerMode: (() -> Void)?
    public let onResetTileDropBouncePreset: (() -> Void)?
    public let tileBevelEdgePresetSnapshot: TileBevelEdgePresetSnapshot?
    public let tileBevelEdgePresetError: TileBevelEdgePresetError?
    public let onSelectTileBevelEdgeStyle: ((TileBevelEdgeStyle) -> Void)?
    public let onToggleTileBevelEdgeHighlightTopEdge: (() -> Void)?
    public let onToggleTileBevelEdgeSoftenInDarkMode: (() -> Void)?
    public let onResetTileBevelEdgePreset: (() -> Void)?
    public let boardAmbientGlowPresetSnapshot: BoardAmbientGlowPresetSnapshot?
    public let boardAmbientGlowPresetError: BoardAmbientGlowPresetError?
    public let onSelectBoardAmbientGlowStyle: ((BoardAmbientGlowStyle) -> Void)?
    public let onToggleBoardAmbientGlowFollowScoreTier: (() -> Void)?
    public let onToggleBoardAmbientGlowSoftenInDarkMode: (() -> Void)?
    public let onResetBoardAmbientGlowPreset: (() -> Void)?
    public let tileHighlightRingPresetSnapshot: TileHighlightRingPresetSnapshot?
    public let tileHighlightRingPresetError: TileHighlightRingPresetError?
    public let onSelectTileHighlightRingStyle: ((TileHighlightRingStyle) -> Void)?
    public let onToggleTileHighlightRingEmphasizeHighTiles: (() -> Void)?
    public let onToggleTileHighlightRingSoftenInDarkMode: (() -> Void)?
    public let onResetTileHighlightRingPreset: (() -> Void)?
    public let boardEdgeTrimPresetSnapshot: BoardEdgeTrimPresetSnapshot?
    public let boardEdgeTrimPresetError: BoardEdgeTrimPresetError?
    public let onSelectBoardEdgeTrimStyle: ((BoardEdgeTrimStyle) -> Void)?
    public let onToggleBoardEdgeTrimMatchBoardTheme: (() -> Void)?
    public let onToggleBoardEdgeTrimDimInLowPowerMode: (() -> Void)?
    public let onResetBoardEdgeTrimPreset: (() -> Void)?
    public let boardPanelTintPresetSnapshot: BoardPanelTintPresetSnapshot?
    public let boardPanelTintPresetError: BoardPanelTintPresetError?
    public let onSelectBoardPanelTintStyle: ((BoardPanelTintStyle) -> Void)?
    public let onToggleBoardPanelTintMatchBoardTheme: (() -> Void)?
    public let onToggleBoardPanelTintSoftenInDarkMode: (() -> Void)?
    public let onResetBoardPanelTintPreset: (() -> Void)?
    public let tileAccentFramePresetSnapshot: TileAccentFramePresetSnapshot?
    public let tileAccentFramePresetError: TileAccentFramePresetError?
    public let onSelectTileAccentFrameStyle: ((TileAccentFrameStyle) -> Void)?
    public let onToggleTileAccentFrameEmphasizeHighTiles: (() -> Void)?
    public let onToggleTileAccentFrameSoftenInDarkMode: (() -> Void)?
    public let onResetTileAccentFramePreset: (() -> Void)?
    public let boardDepthRimPresetSnapshot: BoardDepthRimPresetSnapshot?
    public let boardDepthRimPresetError: BoardDepthRimPresetError?
    public let onSelectBoardDepthRimStyle: ((BoardDepthRimStyle) -> Void)?
    public let onToggleBoardDepthRimFollowScoreTier: (() -> Void)?
    public let onToggleBoardDepthRimDimInLowPowerMode: (() -> Void)?
    public let onResetBoardDepthRimPreset: (() -> Void)?
    public let boardVignetteEdgePresetSnapshot: BoardVignetteEdgePresetSnapshot?
    public let boardVignetteEdgePresetError: BoardVignetteEdgePresetError?
    public let onSelectBoardVignetteEdgeStyle: ((BoardVignetteEdgeStyle) -> Void)?
    public let onToggleBoardVignetteEdgeMatchBoardTheme: (() -> Void)?
    public let onToggleBoardVignetteEdgeSoftenInDarkMode: (() -> Void)?
    public let onResetBoardVignetteEdgePreset: (() -> Void)?
    public let tileFrostTintPresetSnapshot: TileFrostTintPresetSnapshot?
    public let tileFrostTintPresetError: TileFrostTintPresetError?
    public let onSelectTileFrostTintStyle: ((TileFrostTintStyle) -> Void)?
    public let onToggleTileFrostTintEmphasizeHighTiles: (() -> Void)?
    public let onToggleTileFrostTintSoftenInDarkMode: (() -> Void)?
    public let onResetTileFrostTintPreset: (() -> Void)?
    public let boardInlayLinePresetSnapshot: BoardInlayLinePresetSnapshot?
    public let boardInlayLinePresetError: BoardInlayLinePresetError?
    public let onSelectBoardInlayLineStyle: ((BoardInlayLineStyle) -> Void)?
    public let onToggleBoardInlayLineFollowScoreTier: (() -> Void)?
    public let onToggleBoardInlayLineDimInLowPowerMode: (() -> Void)?
    public let onResetBoardInlayLinePreset: (() -> Void)?
    public let tileOuterGlowPresetSnapshot: TileOuterGlowPresetSnapshot?
    public let tileOuterGlowPresetError: TileOuterGlowPresetError?
    public let onSelectTileOuterGlowStyle: ((TileOuterGlowStyle) -> Void)?
    public let onToggleTileOuterGlowEmphasizeHighTiles: (() -> Void)?
    public let onToggleTileOuterGlowSoftenInDarkMode: (() -> Void)?
    public let onResetTileOuterGlowPreset: (() -> Void)?
    public let boardOuterShadowPresetSnapshot: BoardOuterShadowPresetSnapshot?
    public let boardOuterShadowPresetError: BoardOuterShadowPresetError?
    public let onSelectBoardOuterShadowStyle: ((BoardOuterShadowStyle) -> Void)?
    public let onToggleBoardOuterShadowLiftOnActiveMove: (() -> Void)?
    public let onToggleBoardOuterShadowSoftenInDarkMode: (() -> Void)?
    public let onResetBoardOuterShadowPreset: (() -> Void)?
    public let tileSatinSheenPresetSnapshot: TileSatinSheenPresetSnapshot?
    public let tileSatinSheenPresetError: TileSatinSheenPresetError?
    public let onSelectTileSatinSheenStyle: ((TileSatinSheenStyle) -> Void)?
    public let onToggleTileSatinSheenBoostOnHighTiles: (() -> Void)?
    public let onToggleTileSatinSheenMuteInReducedMotion: (() -> Void)?
    public let onResetTileSatinSheenPreset: (() -> Void)?
    public let boardInnerFramePresetSnapshot: BoardInnerFramePresetSnapshot?
    public let boardInnerFramePresetError: BoardInnerFramePresetError?
    public let onSelectBoardInnerFrameStyle: ((BoardInnerFrameStyle) -> Void)?
    public let onToggleBoardInnerFrameEmphasizeOnHighScore: (() -> Void)?
    public let onToggleBoardInnerFrameDimWhenPaused: (() -> Void)?
    public let onResetBoardInnerFramePreset: (() -> Void)?
    public let tileInnerGlowPresetSnapshot: TileInnerGlowPresetSnapshot?
    public let tileInnerGlowPresetError: TileInnerGlowPresetError?
    public let onSelectTileInnerGlowStyle: ((TileInnerGlowStyle) -> Void)?
    public let onToggleTileInnerGlowBoostOnMergeChain: (() -> Void)?
    public let onToggleTileInnerGlowSoftenInDarkMode: (() -> Void)?
    public let onResetTileInnerGlowPreset: (() -> Void)?
    public let boardSurfaceSheenPresetSnapshot: BoardSurfaceSheenPresetSnapshot?
    public let boardSurfaceSheenPresetError: BoardSurfaceSheenPresetError?
    public let onSelectBoardSurfaceSheenStyle: ((BoardSurfaceSheenStyle) -> Void)?
    public let onToggleBoardSurfaceSheenShiftWithTheme: (() -> Void)?
    public let onToggleBoardSurfaceSheenDimInLowPowerMode: (() -> Void)?
    public let onResetBoardSurfaceSheenPreset: (() -> Void)?
    public let tileMatteFinishPresetSnapshot: TileMatteFinishPresetSnapshot?
    public let tileMatteFinishPresetError: TileMatteFinishPresetError?
    public let onSelectTileMatteFinishStyle: ((TileMatteFinishStyle) -> Void)?
    public let onToggleTileMatteFinishEnhanceLowTiles: (() -> Void)?
    public let onToggleTileMatteFinishReduceWhenPaused: (() -> Void)?
    public let onResetTileMatteFinishPreset: (() -> Void)?
    public let boardRimGlowPresetSnapshot: BoardRimGlowPresetSnapshot?
    public let boardRimGlowPresetError: BoardRimGlowPresetError?
    public let onSelectBoardRimGlowStyle: ((BoardRimGlowStyle) -> Void)?
    public let onToggleBoardRimGlowPulseOnHighScore: (() -> Void)?
    public let onToggleBoardRimGlowDimInLowPowerMode: (() -> Void)?
    public let onResetBoardRimGlowPreset: (() -> Void)?
    public let tileEdgeGlintPresetSnapshot: TileEdgeGlintPresetSnapshot?
    public let tileEdgeGlintPresetError: TileEdgeGlintPresetError?
    public let onSelectTileEdgeGlintStyle: ((TileEdgeGlintStyle) -> Void)?
    public let onToggleTileEdgeGlintBoostOnHighTiles: (() -> Void)?
    public let onToggleTileEdgeGlintMuteInReducedMotion: (() -> Void)?
    public let onResetTileEdgeGlintPreset: (() -> Void)?
    public let boardOuterBevelPresetSnapshot: BoardOuterBevelPresetSnapshot?
    public let boardOuterBevelPresetError: BoardOuterBevelPresetError?
    public let onSelectBoardOuterBevelStyle: ((BoardOuterBevelStyle) -> Void)?
    public let onToggleBoardOuterBevelEmphasizeInFocusMode: (() -> Void)?
    public let onToggleBoardOuterBevelSoftenInDarkMode: (() -> Void)?
    public let onResetBoardOuterBevelPreset: (() -> Void)?
    public let tileCornerTintPresetSnapshot: TileCornerTintPresetSnapshot?
    public let tileCornerTintPresetError: TileCornerTintPresetError?
    public let onSelectTileCornerTintStyle: ((TileCornerTintStyle) -> Void)?
    public let onToggleTileCornerTintAccentHighTiles: (() -> Void)?
    public let onToggleTileCornerTintSoftenInDarkMode: (() -> Void)?
    public let onResetTileCornerTintPreset: (() -> Void)?
    public let boardSoftBorderPresetSnapshot: BoardSoftBorderPresetSnapshot?
    public let boardSoftBorderPresetError: BoardSoftBorderPresetError?
    public let onSelectBoardSoftBorderStyle: ((BoardSoftBorderStyle) -> Void)?
    public let onToggleBoardSoftBorderHighlightActiveBoard: (() -> Void)?
    public let onToggleBoardSoftBorderDimWhenPaused: (() -> Void)?
    public let onResetBoardSoftBorderPreset: (() -> Void)?
    public let tileFaceGrainPresetSnapshot: TileFaceGrainPresetSnapshot?
    public let tileFaceGrainPresetError: TileFaceGrainPresetError?
    public let onSelectTileFaceGrainStyle: ((TileFaceGrainStyle) -> Void)?
    public let onToggleTileFaceGrainDeepenOnWarmTheme: (() -> Void)?
    public let onToggleTileFaceGrainReduceInLowPowerMode: (() -> Void)?
    public let onResetTileFaceGrainPreset: (() -> Void)?
    public let boardEdgeShadowPresetSnapshot: BoardEdgeShadowPresetSnapshot?
    public let boardEdgeShadowPresetError: BoardEdgeShadowPresetError?
    public let onSelectBoardEdgeShadowStyle: ((BoardEdgeShadowStyle) -> Void)?
    public let onToggleBoardEdgeShadowExpandOnMove: (() -> Void)?
    public let onToggleBoardEdgeShadowSoftenInDarkMode: (() -> Void)?
    public let onResetBoardEdgeShadowPreset: (() -> Void)?
    public let tileSubtleRimPresetSnapshot: TileSubtleRimPresetSnapshot?
    public let tileSubtleRimPresetError: TileSubtleRimPresetError?
    public let onSelectTileSubtleRimStyle: ((TileSubtleRimStyle) -> Void)?
    public let onToggleTileSubtleRimBrightenHighTiles: (() -> Void)?
    public let onToggleTileSubtleRimMuteWhenPaused: (() -> Void)?
    public let onResetTileSubtleRimPreset: (() -> Void)?
    public let boardAccentGlowPresetSnapshot: BoardAccentGlowPresetSnapshot?
    public let boardAccentGlowPresetError: BoardAccentGlowPresetError?
    public let onSelectBoardAccentGlowStyle: ((BoardAccentGlowStyle) -> Void)?
    public let onToggleBoardAccentGlowReactToNewBest: (() -> Void)?
    public let onToggleBoardAccentGlowDimInLowPowerMode: (() -> Void)?
    public let onResetBoardAccentGlowPreset: (() -> Void)?
    public let boardMatBorderPresetSnapshot: BoardMatBorderPresetSnapshot?
    public let boardMatBorderPresetError: BoardMatBorderPresetError?
    public let onSelectBoardMatBorderStyle: ((BoardMatBorderStyle) -> Void)?
    public let onToggleBoardMatBorderExpandOnLargeBoard: (() -> Void)?
    public let onToggleBoardMatBorderMuteInDarkMode: (() -> Void)?
    public let onResetBoardMatBorderPreset: (() -> Void)?
    public let tileEdgeFadePresetSnapshot: TileEdgeFadePresetSnapshot?
    public let tileEdgeFadePresetError: TileEdgeFadePresetError?
    public let onSelectTileEdgeFadeStyle: ((TileEdgeFadeStyle) -> Void)?
    public let onToggleTileEdgeFadeSoftenLowTiles: (() -> Void)?
    public let onToggleTileEdgeFadeReduceWhenPaused: (() -> Void)?
    public let onResetTileEdgeFadePreset: (() -> Void)?
    public let boardInsetGlowPresetSnapshot: BoardInsetGlowPresetSnapshot?
    public let boardInsetGlowPresetError: BoardInsetGlowPresetError?
    public let onSelectBoardInsetGlowStyle: ((BoardInsetGlowStyle) -> Void)?
    public let onToggleBoardInsetGlowBoostOnStreak: (() -> Void)?
    public let onToggleBoardInsetGlowDimInLowPowerMode: (() -> Void)?
    public let onResetBoardInsetGlowPreset: (() -> Void)?
    public let tileSurfaceHaloPresetSnapshot: TileSurfaceHaloPresetSnapshot?
    public let tileSurfaceHaloPresetError: TileSurfaceHaloPresetError?
    public let onSelectTileSurfaceHaloStyle: ((TileSurfaceHaloStyle) -> Void)?
    public let onToggleTileSurfaceHaloAmplifyOnMerge: (() -> Void)?
    public let onToggleTileSurfaceHaloSoftenInReducedMotion: (() -> Void)?
    public let onResetTileSurfaceHaloPreset: (() -> Void)?
    public let tileSoftGlowPresetSnapshot: TileSoftGlowPresetSnapshot?
    public let tileSoftGlowPresetError: TileSoftGlowPresetError?
    public let onSelectTileSoftGlowStyle: ((TileSoftGlowStyle) -> Void)?
    public let onToggleTileSoftGlowBoostOnHighTile: (() -> Void)?
    public let onToggleTileSoftGlowSoftenInNightMode: (() -> Void)?
    public let onResetTileSoftGlowPreset: (() -> Void)?
    public let tileTopSheenPresetSnapshot: TileTopSheenPresetSnapshot?
    public let tileTopSheenPresetError: TileTopSheenPresetError?
    public let onSelectTileTopSheenStyle: ((TileTopSheenStyle) -> Void)?
    public let onToggleTileTopSheenTiltWithDeviceAngle: (() -> Void)?
    public let onToggleTileTopSheenSoftenInDarkMode: (() -> Void)?
    public let onResetTileTopSheenPreset: (() -> Void)?
    public let boardEdgeSheenPresetSnapshot: BoardEdgeSheenPresetSnapshot?
    public let boardEdgeSheenPresetError: BoardEdgeSheenPresetError?
    public let onSelectBoardEdgeSheenStyle: ((BoardEdgeSheenStyle) -> Void)?
    public let onToggleBoardEdgeSheenSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardEdgeSheenBoostOnCombo: (() -> Void)?
    public let onResetBoardEdgeSheenPreset: (() -> Void)?
    public let tileInnerTintPresetSnapshot: TileInnerTintPresetSnapshot?
    public let tileInnerTintPresetError: TileInnerTintPresetError?
    public let onSelectTileInnerTintStyle: ((TileInnerTintStyle) -> Void)?
    public let onToggleTileInnerTintBoostOnMerge: (() -> Void)?
    public let onToggleTileInnerTintSoftenInLightMode: (() -> Void)?
    public let onResetTileInnerTintPreset: (() -> Void)?
    public let boardOuterTintPresetSnapshot: BoardOuterTintPresetSnapshot?
    public let boardOuterTintPresetError: BoardOuterTintPresetError?
    public let onSelectBoardOuterTintStyle: ((BoardOuterTintStyle) -> Void)?
    public let onToggleBoardOuterTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardOuterTintMatchAccentColor: (() -> Void)?
    public let onResetBoardOuterTintPreset: (() -> Void)?
    public let tileFaceTintPresetSnapshot: TileFaceTintPresetSnapshot?
    public let tileFaceTintPresetError: TileFaceTintPresetError?
    public let onSelectTileFaceTintStyle: ((TileFaceTintStyle) -> Void)?
    public let onToggleTileFaceTintSoftenInDarkMode: (() -> Void)?
    public let onToggleTileFaceTintMatchAccentColor: (() -> Void)?
    public let onResetTileFaceTintPreset: (() -> Void)?
    public let boardSubtleTintPresetSnapshot: BoardSubtleTintPresetSnapshot?
    public let boardSubtleTintPresetError: BoardSubtleTintPresetError?
    public let onSelectBoardSubtleTintStyle: ((BoardSubtleTintStyle) -> Void)?
    public let onToggleBoardSubtleTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardSubtleTintMatchAccentColor: (() -> Void)?
    public let onResetBoardSubtleTintPreset: (() -> Void)?
    public let tileEdgeTintPresetSnapshot: TileEdgeTintPresetSnapshot?
    public let tileEdgeTintPresetError: TileEdgeTintPresetError?
    public let onSelectTileEdgeTintStyle: ((TileEdgeTintStyle) -> Void)?
    public let onToggleTileEdgeTintSoftenInDarkMode: (() -> Void)?
    public let onToggleTileEdgeTintMatchAccentColor: (() -> Void)?
    public let onResetTileEdgeTintPreset: (() -> Void)?
    public let boardEdgeTintPresetSnapshot: BoardEdgeTintPresetSnapshot?
    public let boardEdgeTintPresetError: BoardEdgeTintPresetError?
    public let onSelectBoardEdgeTintStyle: ((BoardEdgeTintStyle) -> Void)?
    public let onToggleBoardEdgeTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardEdgeTintMatchAccentColor: (() -> Void)?
    public let onResetBoardEdgeTintPreset: (() -> Void)?
    public let boardTopTintPresetSnapshot: BoardTopTintPresetSnapshot?
    public let boardTopTintPresetError: BoardTopTintPresetError?
    public let onSelectBoardTopTintStyle: ((BoardTopTintStyle) -> Void)?
    public let onToggleBoardTopTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardTopTintMatchAccentColor: (() -> Void)?
    public let onResetBoardTopTintPreset: (() -> Void)?
    public let tileTopTintPresetSnapshot: TileTopTintPresetSnapshot?
    public let tileTopTintPresetError: TileTopTintPresetError?
    public let onSelectTileTopTintStyle: ((TileTopTintStyle) -> Void)?
    public let onToggleTileTopTintSoftenInDarkMode: (() -> Void)?
    public let onToggleTileTopTintMatchAccentColor: (() -> Void)?
    public let onResetTileTopTintPreset: (() -> Void)?
    public let boardBottomTintPresetSnapshot: BoardBottomTintPresetSnapshot?
    public let boardBottomTintPresetError: BoardBottomTintPresetError?
    public let onSelectBoardBottomTintStyle: ((BoardBottomTintStyle) -> Void)?
    public let onToggleBoardBottomTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardBottomTintMatchAccentColor: (() -> Void)?
    public let onResetBoardBottomTintPreset: (() -> Void)?
    public let tileBottomTintPresetSnapshot: TileBottomTintPresetSnapshot?
    public let tileBottomTintPresetError: TileBottomTintPresetError?
    public let onSelectTileBottomTintStyle: ((TileBottomTintStyle) -> Void)?
    public let onToggleTileBottomTintSoftenInDarkMode: (() -> Void)?
    public let onToggleTileBottomTintMatchAccentColor: (() -> Void)?
    public let onResetTileBottomTintPreset: (() -> Void)?
    public let boardLeftTintPresetSnapshot: BoardLeftTintPresetSnapshot?
    public let boardLeftTintPresetError: BoardLeftTintPresetError?
    public let onSelectBoardLeftTintStyle: ((BoardLeftTintStyle) -> Void)?
    public let onToggleBoardLeftTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardLeftTintMatchAccentColor: (() -> Void)?
    public let onResetBoardLeftTintPreset: (() -> Void)?
    public let boardRightTintPresetSnapshot: BoardRightTintPresetSnapshot?
    public let boardRightTintPresetError: BoardRightTintPresetError?
    public let onSelectBoardRightTintStyle: ((BoardRightTintStyle) -> Void)?
    public let onToggleBoardRightTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardRightTintMatchAccentColor: (() -> Void)?
    public let onResetBoardRightTintPreset: (() -> Void)?
    public let tileRightTintPresetSnapshot: TileRightTintPresetSnapshot?
    public let tileRightTintPresetError: TileRightTintPresetError?
    public let onSelectTileRightTintStyle: ((TileRightTintStyle) -> Void)?
    public let onToggleTileRightTintSoftenInDarkMode: (() -> Void)?
    public let onToggleTileRightTintMatchAccentColor: (() -> Void)?
    public let onResetTileRightTintPreset: (() -> Void)?
    public let tileLeftTintPresetSnapshot: TileLeftTintPresetSnapshot?
    public let tileLeftTintPresetError: TileLeftTintPresetError?
    public let onSelectTileLeftTintStyle: ((TileLeftTintStyle) -> Void)?
    public let onToggleTileLeftTintSoftenInDarkMode: (() -> Void)?
    public let onToggleTileLeftTintMatchAccentColor: (() -> Void)?
    public let onResetTileLeftTintPreset: (() -> Void)?
    public let boardCenterTintPresetSnapshot: BoardCenterTintPresetSnapshot?
    public let boardCenterTintPresetError: BoardCenterTintPresetError?
    public let onSelectBoardCenterTintStyle: ((BoardCenterTintStyle) -> Void)?
    public let onToggleBoardCenterTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardCenterTintMatchAccentColor: (() -> Void)?
    public let onResetBoardCenterTintPreset: (() -> Void)?
    public let tileCenterTintPresetSnapshot: TileCenterTintPresetSnapshot?
    public let tileCenterTintPresetError: TileCenterTintPresetError?
    public let onSelectTileCenterTintStyle: ((TileCenterTintStyle) -> Void)?
    public let onToggleTileCenterTintSoftenInDarkMode: (() -> Void)?
    public let onToggleTileCenterTintMatchAccentColor: (() -> Void)?
    public let onResetTileCenterTintPreset: (() -> Void)?
    public let boardInnerTintPresetSnapshot: BoardInnerTintPresetSnapshot?
    public let boardInnerTintPresetError: BoardInnerTintPresetError?
    public let onSelectBoardInnerTintStyle: ((BoardInnerTintStyle) -> Void)?
    public let onToggleBoardInnerTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardInnerTintMatchAccentColor: (() -> Void)?
    public let onResetBoardInnerTintPreset: (() -> Void)?
    public let boardBackTintPresetSnapshot: BoardBackTintPresetSnapshot?
    public let boardBackTintPresetError: BoardBackTintPresetError?
    public let onSelectBoardBackTintStyle: ((BoardBackTintStyle) -> Void)?
    public let onToggleBoardBackTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardBackTintMatchAccentColor: (() -> Void)?
    public let onResetBoardBackTintPreset: (() -> Void)?
    public let tileBackTintPresetSnapshot: TileBackTintPresetSnapshot?
    public let tileBackTintPresetError: TileBackTintPresetError?
    public let onSelectTileBackTintStyle: ((TileBackTintStyle) -> Void)?
    public let onToggleTileBackTintSoftenInDarkMode: (() -> Void)?
    public let onToggleTileBackTintMatchAccentColor: (() -> Void)?
    public let onResetTileBackTintPreset: (() -> Void)?
    public let boardBaseTintPresetSnapshot: BoardBaseTintPresetSnapshot?
    public let boardBaseTintPresetError: BoardBaseTintPresetError?
    public let onSelectBoardBaseTintStyle: ((BoardBaseTintStyle) -> Void)?
    public let onToggleBoardBaseTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardBaseTintMatchAccentColor: (() -> Void)?
    public let onResetBoardBaseTintPreset: (() -> Void)?
    public let tileBaseTintPresetSnapshot: TileBaseTintPresetSnapshot?
    public let tileBaseTintPresetError: TileBaseTintPresetError?
    public let onSelectTileBaseTintStyle: ((TileBaseTintStyle) -> Void)?
    public let onToggleTileBaseTintSoftenInDarkMode: (() -> Void)?
    public let onToggleTileBaseTintMatchAccentColor: (() -> Void)?
    public let onResetTileBaseTintPreset: (() -> Void)?
    public let boardSurfaceTintPresetSnapshot: BoardSurfaceTintPresetSnapshot?
    public let boardSurfaceTintPresetError: BoardSurfaceTintPresetError?
    public let onSelectBoardSurfaceTintStyle: ((BoardSurfaceTintStyle) -> Void)?
    public let onToggleBoardSurfaceTintSoftenInDarkMode: (() -> Void)?
    public let onToggleBoardSurfaceTintMatchAccentColor: (() -> Void)?
    public let onResetBoardSurfaceTintPreset: (() -> Void)?
    public let tileSurfaceTintPresetSnapshot: TileSurfaceTintPresetSnapshot?
    public let tileSurfaceTintPresetError: TileSurfaceTintPresetError?
    public let onSelectTileSurfaceTintStyle: ((TileSurfaceTintStyle) -> Void)?
    public let onToggleTileSurfaceTintSoftenInDarkMode: (() -> Void)?
    public let onToggleTileSurfaceTintMatchAccentColor: (() -> Void)?
    public let onResetTileSurfaceTintPreset: (() -> Void)?
    public let statisticsSnapshot: GameStatisticsSnapshot?
    public let recentGames: [GameHistoryEntry]?
    public let selectedHistoryFilter: GameHistoryFilter
    public let selectedHistoryBoardSizeFilter: GameHistoryBoardSizeFilter
    public let selectedHistorySortOrder: GameHistorySortOrder
    public let onSelectHistoryFilter: ((GameHistoryFilter) -> Void)?
    public let onSelectHistoryBoardSizeFilter: ((GameHistoryBoardSizeFilter) -> Void)?
    public let onSelectHistorySortOrder: ((GameHistorySortOrder) -> Void)?
    public let onResetHistoryFilters: (() -> Void)?
    public let lastSharedHistorySummaryText: String?
    public let onShareHistorySummary: ((String) -> Void)?
    @State private var measuredStatusBarWidth: CGFloat = 0

    public init(
        state: PuzzleRootState,
        palette: PuzzleThemePalette = .forTheme(.classic),
        onUndo: @escaping () -> Void,
        onReset: @escaping () -> Void,
        onSelectSize: @escaping (BoardSizeOption) -> Void,
        onHint: (() -> Void)? = nil,
        dailyDateIdentifier: String? = nil,
        onShareResult: ((String) -> Void)? = nil,
        onContinueEndless: (() -> Void)? = nil,
        achievementSnapshot: PlayerAchievementSnapshot? = nil,
        milestoneSnapshot: TileMilestoneSnapshot? = nil,
        milestoneUnlockNotice: TileMilestoneUnlockNotice? = nil,
        onDismissMilestoneNotice: (() -> Void)? = nil,
        milestoneStoreError: TileMilestoneStoreError? = nil,
        onResetMilestones: (() -> Void)? = nil,
        dailyPlayGoalSnapshot: DailyPlayGoalSnapshot? = nil,
        dailyPlayGoalStoreError: DailyPlayGoalStoreError? = nil,
        onResetDailyPlayGoal: (() -> Void)? = nil,
        coinWalletSnapshot: CoinWalletSnapshot? = nil,
        coinWalletError: CoinWalletError? = nil,
        onResetCoinWallet: (() -> Void)? = nil,
        hintQuotaSnapshot: HintQuotaSnapshot? = nil,
        hintQuotaCountdownSeconds: Int = 0,
        hintQuotaError: HintQuotaError? = nil,
        onResetHintQuota: (() -> Void)? = nil,
        powerUpSnapshot: BoardPowerUpInventorySnapshot? = nil,
        powerUpErrorMessage: String? = nil,
        onSelectPowerUp: ((BoardPowerUpType) -> Void)? = nil,
        onResetPowerUps: (() -> Void)? = nil,
        weeklyLeaderboardSnapshot: WeeklyLeaderboardSnapshot? = nil,
        weeklyLeaderboardStoreError: WeeklyLeaderboardStoreError? = nil,
        onResetWeeklyLeaderboard: (() -> Void)? = nil,
        loginStreakSnapshot: LoginStreakRewardSnapshot? = nil,
        loginStreakError: LoginStreakRewardError? = nil,
        onClaimLoginStreak: (() -> Void)? = nil,
        onResetLoginStreak: (() -> Void)? = nil,
        weeklyQuestSnapshot: WeeklyQuestSnapshot? = nil,
        weeklyQuestError: WeeklyQuestError? = nil,
        onClaimWeeklyQuest: ((String) -> Void)? = nil,
        onResetWeeklyQuests: (() -> Void)? = nil,
        boardSkinSnapshot: BoardSkinUnlockSnapshot? = nil,
        boardSkinError: BoardSkinUnlockError? = nil,
        onSelectBoardSkin: ((BoardSkinID) -> Void)? = nil,
        onResetBoardSkins: (() -> Void)? = nil,
        soundHapticsProfileSnapshot: SoundAndHapticsProfileSnapshot? = nil,
        soundHapticsProfileError: SoundAndHapticsProfileError? = nil,
        onSelectFeedbackPreset: ((FeedbackProfilePreset) -> Void)? = nil,
        onToggleFeedbackMute: (() -> Void)? = nil,
        onResetSoundHapticsProfile: (() -> Void)? = nil,
        moveUndoQuotaSnapshot: MoveUndoQuotaSnapshot? = nil,
        moveUndoQuotaError: MoveUndoQuotaError? = nil,
        onResetMoveUndoQuota: (() -> Void)? = nil,
        comboStreakSnapshot: ComboStreakSnapshot? = nil,
        comboStreakError: ComboStreakError? = nil,
        onResetComboStreak: (() -> Void)? = nil,
        playtimeSessionSnapshot: PlaytimeSessionSnapshot? = nil,
        playtimeSessionError: PlaytimeSessionError? = nil,
        onResetPlaytimeSession: (() -> Void)? = nil,
        tilePaletteAccessibilitySnapshot: TilePaletteAccessibilitySnapshot? = nil,
        tilePaletteAccessibilityError: TilePaletteAccessibilityError? = nil,
        boardSnapshotGallerySnapshot: BoardSnapshotGallerySnapshot? = nil,
        boardSnapshotGalleryError: BoardSnapshotGalleryError? = nil,
        onResetBoardSnapshotGallery: (() -> Void)? = nil,
        tileLabelContrastPreference: TileLabelContrastPreference? = nil,
        tileLabelContrastError: TileLabelContrastError? = nil,
        dailyStreakShieldSnapshot: DailyStreakShieldSnapshot? = nil,
        dailyStreakShieldError: DailyStreakShieldError? = nil,
        onUseDailyStreakShield: (() -> Void)? = nil,
        onResetDailyStreakShield: (() -> Void)? = nil,
        moveReplayTimelineSnapshot: MoveReplayTimelineSnapshot? = nil,
        moveReplayTimelineError: MoveReplayTimelineError? = nil,
        onStepReplayBackward: (() -> Void)? = nil,
        onToggleReplayPlayback: (() -> Void)? = nil,
        onStepReplayForward: (() -> Void)? = nil,
        onResetMoveReplayTimeline: (() -> Void)? = nil,
        gameOverInsightSnapshot: GameOverInsightSnapshot? = nil,
        gameOverInsightError: GameOverInsightError? = nil,
        onResetGameOverInsights: (() -> Void)? = nil,
        swipeSensitivitySnapshot: SwipeSensitivitySnapshot? = nil,
        swipeSensitivityError: SwipeSensitivityError? = nil,
        onSelectSwipeSensitivityPreset: ((SwipeSensitivityPreset) -> Void)? = nil,
        onToggleSwipeDiagonalTolerance: (() -> Void)? = nil,
        onResetSwipeSensitivity: (() -> Void)? = nil,
        onSelectTilePaletteMode: ((TilePaletteMode) -> Void)? = nil,
        onToggleBoldTileLabels: (() -> Void)? = nil,
        onToggleReducedTileMotion: (() -> Void)? = nil,
        onResetTilePaletteAccessibility: (() -> Void)? = nil,
        quickPauseSnapshot: QuickPauseResumeSnapshot? = nil,
        quickPauseError: QuickPauseResumeError? = nil,
        onResumeGame: (() -> Void)? = nil,
        onResetQuickPause: (() -> Void)? = nil,
        tutorialOnboardingSnapshot: TutorialOnboardingSnapshot? = nil,
        tutorialOnboardingError: TutorialOnboardingError? = nil,
        onSkipTutorial: (() -> Void)? = nil,
        onRestartTutorial: (() -> Void)? = nil,
        sessionBookmarkSnapshot: SessionBookmarkSnapshot? = nil,
        sessionBookmarkError: SessionBookmarkError? = nil,
        onRemoveSessionBookmark: ((String) -> Void)? = nil,
        onResetSessionBookmarks: (() -> Void)? = nil,
        movePaceSnapshot: MovePaceSnapshot? = nil,
        movePaceError: MovePaceError? = nil,
        onResetMovePace: (() -> Void)? = nil,
        focusModeSnapshot: FocusModeSnapshot? = nil,
        focusModeError: FocusModeError? = nil,
        onSelectFocusModePreset: ((FocusModePreset) -> Void)? = nil,
        onResetFocusMode: (() -> Void)? = nil,
        personalBestArchiveSnapshot: PersonalBestArchiveSnapshot? = nil,
        personalBestArchiveError: PersonalBestArchiveError? = nil,
        onResetPersonalBestArchive: (() -> Void)? = nil,
        warmupDrillSnapshot: WarmupDrillSnapshot? = nil,
        warmupDrillError: WarmupDrillError? = nil,
        onResetWarmupDrill: (() -> Void)? = nil,
        cornerAnchorSnapshot: CornerAnchorSnapshot? = nil,
        cornerAnchorError: CornerAnchorError? = nil,
        onSelectCornerAnchor: ((BoardCornerAnchor) -> Void)? = nil,
        onResetCornerAnchor: (() -> Void)? = nil,
        mergeEfficiencySnapshot: MergeEfficiencySnapshot? = nil,
        mergeEfficiencyError: MergeEfficiencyError? = nil,
        onResetMergeEfficiency: (() -> Void)? = nil,
        tileGoalTargetSnapshot: TileGoalTargetSnapshot? = nil,
        tileGoalTargetError: TileGoalTargetError? = nil,
        onSelectTileGoalTarget: ((TileGoalOption) -> Void)? = nil,
        onResetTileGoalTarget: (() -> Void)? = nil,
        restReminderSnapshot: RestReminderSnapshot? = nil,
        restReminderError: RestReminderError? = nil,
        onAcknowledgeRestReminderBreak: (() -> Void)? = nil,
        onResetRestReminder: (() -> Void)? = nil,
        boardPresetFavoritesSnapshot: BoardPresetFavoritesSnapshot? = nil,
        boardPresetFavoritesError: BoardPresetFavoritesError? = nil,
        onSelectBoardPresetFavorite: ((BoardPresetFavorite) -> Void)? = nil,
        onResetBoardPresetFavorites: (() -> Void)? = nil,
        endlessScoreGoalSnapshot: EndlessScoreGoalSnapshot? = nil,
        endlessScoreGoalError: EndlessScoreGoalError? = nil,
        onSelectEndlessScoreGoalTarget: ((EndlessScoreTarget) -> Void)? = nil,
        onResetEndlessScoreGoal: (() -> Void)? = nil,
        undoStreakSnapshot: UndoStreakSnapshot? = nil,
        undoStreakError: UndoStreakError? = nil,
        onResetUndoStreak: (() -> Void)? = nil,
        milestoneCelebrationSnapshot: MilestoneCelebrationSnapshot? = nil,
        milestoneCelebrationError: MilestoneCelebrationError? = nil,
        onDismissMilestoneCelebration: (() -> Void)? = nil,
        onResetMilestoneCelebration: (() -> Void)? = nil,
        tileDiscoveryLogSnapshot: TileDiscoveryLogSnapshot? = nil,
        tileDiscoveryLogError: TileDiscoveryLogError? = nil,
        onResetTileDiscoveryLog: (() -> Void)? = nil,
        sessionGoalChecklistSnapshot: SessionGoalChecklistSnapshot? = nil,
        sessionGoalChecklistError: SessionGoalChecklistError? = nil,
        onResetSessionGoalChecklist: (() -> Void)? = nil,
        scoreTargetAlertSnapshot: ScoreTargetAlertSnapshot? = nil,
        scoreTargetAlertError: ScoreTargetAlertError? = nil,
        onDismissScoreTargetAlert: (() -> Void)? = nil,
        onSelectScoreTarget: ((Int) -> Void)? = nil,
        onResetScoreTargetAlert: (() -> Void)? = nil,
        comboBonusBannerSnapshot: ComboBonusBannerSnapshot? = nil,
        comboBonusBannerError: ComboBonusBannerError? = nil,
        onDismissComboBonusBanner: (() -> Void)? = nil,
        onResetComboBonusBanner: (() -> Void)? = nil,
        dailyStreakFreezeSnapshot: DailyStreakFreezeSnapshot? = nil,
        dailyStreakFreezeError: DailyStreakFreezeError? = nil,
        dailyStreakFreezeCurrentDateKey: String? = nil,
        onUseDailyStreakFreeze: (() -> Void)? = nil,
        onResetDailyStreakFreeze: (() -> Void)? = nil,
        tileThemeFavoritesSnapshot: TileThemeFavoritesSnapshot? = nil,
        tileThemeFavoritesError: TileThemeFavoritesError? = nil,
        onSelectFavoriteTileTheme: ((String) -> Void)? = nil,
        onResetTileThemeFavorites: (() -> Void)? = nil,
        milestoneAudioCuePreferencesSnapshot: MilestoneAudioCuePreferencesSnapshot? = nil,
        milestoneAudioCuePreferencesError: MilestoneAudioCuePreferencesError? = nil,
        onToggleMilestoneAudioCueEnabled: (() -> Void)? = nil,
        onSelectMilestoneAudioCueStyle: ((MilestoneAudioCueStyle) -> Void)? = nil,
        onSelectMilestoneAudioCueMinimumTile: ((Int) -> Void)? = nil,
        onResetMilestoneAudioCuePreferences: (() -> Void)? = nil,
        boardRotationHintSnapshot: BoardRotationHintSnapshot? = nil,
        boardRotationHintError: BoardRotationHintError? = nil,
        onDismissBoardRotationHint: (() -> Void)? = nil,
        onToggleBoardRotationHintEnabled: (() -> Void)? = nil,
        onSelectBoardRotationHintDirection: ((BoardRotationDirection) -> Void)? = nil,
        onResetBoardRotationHint: (() -> Void)? = nil,
        sessionTimerModeSnapshot: SessionTimerModeSnapshot? = nil,
        sessionTimerModeError: SessionTimerModeError? = nil,
        onSelectSessionTimerStyle: ((SessionTimerStyle) -> Void)? = nil,
        onSelectSessionTimerCountdownMinutes: ((Int) -> Void)? = nil,
        onToggleSessionTimerShowSeconds: (() -> Void)? = nil,
        onResetSessionTimerMode: (() -> Void)? = nil,
        quickRestartGuardSnapshot: QuickRestartGuardSnapshot? = nil,
        quickRestartGuardError: QuickRestartGuardError? = nil,
        onToggleQuickRestartGuardEnabled: (() -> Void)? = nil,
        onSelectQuickRestartGuardThreshold: ((Int) -> Void)? = nil,
        onResetQuickRestartGuard: (() -> Void)? = nil,
        mergeChainGoalSnapshot: MergeChainGoalSnapshot? = nil,
        mergeChainGoalError: MergeChainGoalError? = nil,
        onToggleMergeChainGoalEnabled: (() -> Void)? = nil,
        onSelectMergeChainGoalTarget: ((Int) -> Void)? = nil,
        onResetMergeChainGoal: (() -> Void)? = nil,
        boardContrastPresetSnapshot: BoardContrastPresetSnapshot? = nil,
        boardContrastPresetError: BoardContrastPresetError? = nil,
        onSelectBoardContrastLevel: ((BoardContrastLevel) -> Void)? = nil,
        onToggleBoardContrastBoldLabels: (() -> Void)? = nil,
        onToggleBoardContrastOutlineEmptyCells: (() -> Void)? = nil,
        onResetBoardContrastPreset: (() -> Void)? = nil,
        touchTargetSizePreferenceSnapshot: TouchTargetSizePreferenceSnapshot? = nil,
        touchTargetSizePreferenceError: TouchTargetSizePreferenceError? = nil,
        onSelectTouchTargetSizeOption: ((TouchTargetSizeOption) -> Void)? = nil,
        onToggleTouchTargetExpandMargins: (() -> Void)? = nil,
        onResetTouchTargetSizePreference: (() -> Void)? = nil,
        scorePopupStyleSnapshot: ScorePopupStyleSnapshot? = nil,
        scorePopupStyleError: ScorePopupStyleError? = nil,
        onSelectScorePopupStyle: ((ScorePopupStyleOption) -> Void)? = nil,
        onSelectScorePopupMinimumPoints: ((Int) -> Void)? = nil,
        onToggleScorePopupPlusSign: (() -> Void)? = nil,
        onResetScorePopupStyle: (() -> Void)? = nil,
        autoSaveIntervalPreferenceSnapshot: AutoSaveIntervalPreferenceSnapshot? = nil,
        autoSaveIntervalPreferenceError: AutoSaveIntervalPreferenceError? = nil,
        onSelectAutoSaveInterval: ((AutoSaveIntervalOption) -> Void)? = nil,
        onToggleAutoSaveOnBackground: (() -> Void)? = nil,
        onResetAutoSaveIntervalPreference: (() -> Void)? = nil,
        keyboardShortcutHintBannerSnapshot: KeyboardShortcutHintBannerSnapshot? = nil,
        keyboardShortcutHintBannerError: KeyboardShortcutHintBannerError? = nil,
        onSelectKeyboardShortcutHintLayout: ((KeyboardShortcutHintLayout) -> Void)? = nil,
        onDismissKeyboardShortcutHintBanner: (() -> Void)? = nil,
        onShowKeyboardShortcutHintBanner: (() -> Void)? = nil,
        onResetKeyboardShortcutHintBanner: (() -> Void)? = nil,
        idleReminderBannerSnapshot: IdleReminderBannerSnapshot? = nil,
        idleReminderBannerError: IdleReminderBannerError? = nil,
        onToggleIdleReminderBannerEnabled: (() -> Void)? = nil,
        onSelectIdleReminderBannerDelay: ((Int) -> Void)? = nil,
        onResetIdleReminderBanner: (() -> Void)? = nil,
        tileSpawnAnimationPresetSnapshot: TileSpawnAnimationPresetSnapshot? = nil,
        tileSpawnAnimationPresetError: TileSpawnAnimationPresetError? = nil,
        onSelectTileSpawnAnimationStyle: ((TileSpawnAnimationStyle) -> Void)? = nil,
        onSelectTileSpawnAnimationDuration: ((Int) -> Void)? = nil,
        onToggleTileSpawnAnimationReduceMotion: (() -> Void)? = nil,
        onResetTileSpawnAnimationPreset: (() -> Void)? = nil,
        undoConfirmGuardSnapshot: UndoConfirmGuardSnapshot? = nil,
        undoConfirmGuardError: UndoConfirmGuardError? = nil,
        onToggleUndoConfirmGuardEnabled: (() -> Void)? = nil,
        onSelectUndoConfirmGuardThreshold: ((Int) -> Void)? = nil,
        onToggleUndoConfirmGuardFirstUndo: (() -> Void)? = nil,
        onResetUndoConfirmGuard: (() -> Void)? = nil,
        gridLineOpacityPresetSnapshot: GridLineOpacityPresetSnapshot? = nil,
        gridLineOpacityPresetError: GridLineOpacityPresetError? = nil,
        onSelectGridLineOpacityLevel: ((GridLineOpacityLevel) -> Void)? = nil,
        onToggleGridLineCornerGuideDots: (() -> Void)? = nil,
        onToggleGridLineThickerOuterBorder: (() -> Void)? = nil,
        onResetGridLineOpacityPreset: (() -> Void)? = nil,
        movePreviewHighlightSnapshot: MovePreviewHighlightSnapshot? = nil,
        movePreviewHighlightError: MovePreviewHighlightError? = nil,
        onSelectMovePreviewIntensity: ((MovePreviewIntensity) -> Void)? = nil,
        onToggleMovePreviewMergeTargets: (() -> Void)? = nil,
        onToggleMovePreviewEmptyDestinations: (() -> Void)? = nil,
        onResetMovePreviewHighlight: (() -> Void)? = nil,
        cornerBadgeStyleSnapshot: CornerBadgeStyleSnapshot? = nil,
        cornerBadgeStyleError: CornerBadgeStyleError? = nil,
        onSelectCornerBadgeVariant: ((CornerBadgeVariant) -> Void)? = nil,
        onToggleCornerBadgeMultiplierText: (() -> Void)? = nil,
        onToggleCornerBadgePulseOnNewBest: (() -> Void)? = nil,
        onResetCornerBadgeStyle: (() -> Void)? = nil,
        hapticPatternPresetSnapshot: HapticPatternPresetSnapshot? = nil,
        hapticPatternPresetError: HapticPatternPresetError? = nil,
        onSelectHapticPatternProfile: ((HapticPatternProfile) -> Void)? = nil,
        onToggleHapticPatternMerge: (() -> Void)? = nil,
        onToggleHapticPatternBoundaryBump: (() -> Void)? = nil,
        onResetHapticPatternPreset: (() -> Void)? = nil,
        highScoreBannerStyleSnapshot: HighScoreBannerStyleSnapshot? = nil,
        highScoreBannerStyleError: HighScoreBannerStyleError? = nil,
        onSelectHighScoreBannerVariant: ((HighScoreBannerVariant) -> Void)? = nil,
        onToggleHighScoreBannerDeltaPoints: (() -> Void)? = nil,
        onSelectHighScoreBannerAutoDismissSeconds: ((Int) -> Void)? = nil,
        onResetHighScoreBannerStyle: (() -> Void)? = nil,
        gestureDeadzonePresetSnapshot: GestureDeadzonePresetSnapshot? = nil,
        gestureDeadzonePresetError: GestureDeadzonePresetError? = nil,
        onSelectGestureDeadzoneDistance: ((Int) -> Void)? = nil,
        onToggleGestureDeadzoneDirectionalLock: (() -> Void)? = nil,
        onToggleGestureDeadzoneIgnoreEdgeSwipes: (() -> Void)? = nil,
        onResetGestureDeadzonePreset: (() -> Void)? = nil,
        comboGlowStyleSnapshot: ComboGlowStyleSnapshot? = nil,
        comboGlowStyleError: ComboGlowStyleError? = nil,
        onSelectComboGlowMode: ((ComboGlowMode) -> Void)? = nil,
        onSelectComboGlowMinimumComboCount: ((Int) -> Void)? = nil,
        onToggleComboGlowPulseWithSound: (() -> Void)? = nil,
        onResetComboGlowStyle: (() -> Void)? = nil,
        pauseOverlayStyleSnapshot: PauseOverlayStyleSnapshot? = nil,
        pauseOverlayStyleError: PauseOverlayStyleError? = nil,
        onSelectPauseOverlayBackdrop: ((PauseOverlayBackdrop) -> Void)? = nil,
        onTogglePauseOverlayHideBoardTiles: (() -> Void)? = nil,
        onTogglePauseOverlayShowSessionSummary: (() -> Void)? = nil,
        onResetPauseOverlayStyle: (() -> Void)? = nil,
        moveHistoryDensitySnapshot: MoveHistoryDensitySnapshot? = nil,
        moveHistoryDensityError: MoveHistoryDensityError? = nil,
        onSelectMoveHistoryLayoutMode: ((MoveHistoryLayoutMode) -> Void)? = nil,
        onSelectMoveHistoryMaxEntries: ((Int) -> Void)? = nil,
        onToggleMoveHistoryDirectionArrows: (() -> Void)? = nil,
        onResetMoveHistoryDensity: (() -> Void)? = nil,
        tileShadowDepthSnapshot: TileShadowDepthSnapshot? = nil,
        tileShadowDepthError: TileShadowDepthError? = nil,
        onSelectTileShadowLevel: ((TileShadowLevel) -> Void)? = nil,
        onToggleTileShadowBoostHighValueTiles: (() -> Void)? = nil,
        onToggleTileShadowSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileShadowDepth: (() -> Void)? = nil,
        boardPaddingPresetSnapshot: BoardPaddingPresetSnapshot? = nil,
        boardPaddingPresetError: BoardPaddingPresetError? = nil,
        onSelectBoardPaddingOption: ((BoardPaddingOption) -> Void)? = nil,
        onToggleBoardPaddingCenterVertically: (() -> Void)? = nil,
        onToggleBoardPaddingCompactInLandscape: (() -> Void)? = nil,
        onResetBoardPaddingPreset: (() -> Void)? = nil,
        tileCornerRadiusPresetSnapshot: TileCornerRadiusPresetSnapshot? = nil,
        tileCornerRadiusPresetError: TileCornerRadiusPresetError? = nil,
        onSelectTileCornerRadiusOption: ((TileCornerRadiusOption) -> Void)? = nil,
        onToggleTileCornerRadiusScaleWithTileSize: (() -> Void)? = nil,
        onToggleTileCornerRadiusMatchBoardCorner: (() -> Void)? = nil,
        onResetTileCornerRadiusPreset: (() -> Void)? = nil,
        boardBackgroundTexturePresetSnapshot: BoardBackgroundTexturePresetSnapshot? = nil,
        boardBackgroundTexturePresetError: BoardBackgroundTexturePresetError? = nil,
        onSelectBoardBackgroundTexture: ((BoardBackgroundTexture) -> Void)? = nil,
        onToggleBoardBackgroundHighContrastSoftening: (() -> Void)? = nil,
        onToggleBoardBackgroundMatchSystemAppearance: (() -> Void)? = nil,
        onResetBoardBackgroundTexturePreset: (() -> Void)? = nil,
        moveSoundPitchPresetSnapshot: MoveSoundPitchPresetSnapshot? = nil,
        moveSoundPitchPresetError: MoveSoundPitchPresetError? = nil,
        onSelectMoveSoundPitchScale: ((MoveSoundPitchScale) -> Void)? = nil,
        onToggleMoveSoundPitchScaleWithCombo: (() -> Void)? = nil,
        onToggleMoveSoundPitchRespectSilentMode: (() -> Void)? = nil,
        onResetMoveSoundPitchPreset: (() -> Void)? = nil,
        tileFontWeightPresetSnapshot: TileFontWeightPresetSnapshot? = nil,
        tileFontWeightPresetError: TileFontWeightPresetError? = nil,
        onSelectTileFontWeight: ((TileFontWeightOption) -> Void)? = nil,
        onToggleTileFontWeightAutoShrinkLargeValues: (() -> Void)? = nil,
        onToggleTileFontWeightTabularDigits: (() -> Void)? = nil,
        onResetTileFontWeightPreset: (() -> Void)? = nil,
        swipeTrailStylePresetSnapshot: SwipeTrailStylePresetSnapshot? = nil,
        swipeTrailStylePresetError: SwipeTrailStylePresetError? = nil,
        onSelectSwipeTrailStyle: ((SwipeTrailStyleOption) -> Void)? = nil,
        onToggleSwipeTrailScaleWithVelocity: (() -> Void)? = nil,
        onToggleSwipeTrailFadeOnRelease: (() -> Void)? = nil,
        onResetSwipeTrailStylePreset: (() -> Void)? = nil,
        boardGlowFramePresetSnapshot: BoardGlowFramePresetSnapshot? = nil,
        boardGlowFramePresetError: BoardGlowFramePresetError? = nil,
        onSelectBoardGlowFrameStyle: ((BoardGlowFrameOption) -> Void)? = nil,
        onToggleBoardGlowFramePulseOnCombo: (() -> Void)? = nil,
        onToggleBoardGlowFrameDimInLowPowerMode: (() -> Void)? = nil,
        onResetBoardGlowFramePreset: (() -> Void)? = nil,
        tilePopEffectPresetSnapshot: TilePopEffectPresetSnapshot? = nil,
        tilePopEffectPresetError: TilePopEffectPresetError? = nil,
        onSelectTilePopEffect: ((TilePopEffectOption) -> Void)? = nil,
        onToggleTilePopEffectScaleWithCombo: (() -> Void)? = nil,
        onToggleTilePopEffectRespectReduceMotion: (() -> Void)? = nil,
        onResetTilePopEffectPreset: (() -> Void)? = nil,
        victoryConfettiPresetSnapshot: VictoryConfettiPresetSnapshot? = nil,
        victoryConfettiPresetError: VictoryConfettiPresetError? = nil,
        onSelectVictoryConfettiStyle: ((VictoryConfettiOption) -> Void)? = nil,
        onToggleVictoryConfettiReduceInLowPowerMode: (() -> Void)? = nil,
        onToggleVictoryConfettiRespectReduceMotion: (() -> Void)? = nil,
        onResetVictoryConfettiPreset: (() -> Void)? = nil,
        boardGridStylePresetSnapshot: BoardGridStylePresetSnapshot? = nil,
        boardGridStylePresetError: BoardGridStylePresetError? = nil,
        onSelectBoardGridStyle: ((BoardGridStyleOption) -> Void)? = nil,
        onToggleBoardGridScaleWithBoardSize: (() -> Void)? = nil,
        onToggleBoardGridBoostContrastInDarkMode: (() -> Void)? = nil,
        onResetBoardGridStylePreset: (() -> Void)? = nil,
        scoreMilestoneAlertPresetSnapshot: ScoreMilestoneAlertPresetSnapshot? = nil,
        scoreMilestoneAlertPresetError: ScoreMilestoneAlertPresetError? = nil,
        onSelectScoreMilestoneAlertStyle: ((ScoreMilestoneAlertOption) -> Void)? = nil,
        onToggleScoreMilestoneAlertRespectDoNotDisturb: (() -> Void)? = nil,
        onToggleScoreMilestoneAlertBoostHighContrast: (() -> Void)? = nil,
        onResetScoreMilestoneAlertPreset: (() -> Void)? = nil,
        turnHintDelayPresetSnapshot: TurnHintDelayPresetSnapshot? = nil,
        turnHintDelayPresetError: TurnHintDelayPresetError? = nil,
        onSelectTurnHintDelayPreset: ((TurnHintDelayOption) -> Void)? = nil,
        onToggleTurnHintDelayShortenForBeginners: (() -> Void)? = nil,
        onToggleTurnHintDelayPauseWhenIdleOverLimit: (() -> Void)? = nil,
        onResetTurnHintDelayPreset: (() -> Void)? = nil,
        tileLabelFormatPresetSnapshot: TileLabelFormatPresetSnapshot? = nil,
        tileLabelFormatPresetError: TileLabelFormatPresetError? = nil,
        onSelectTileLabelFormat: ((TileLabelFormatOption) -> Void)? = nil,
        onToggleTileLabelFormatUppercaseSuffix: (() -> Void)? = nil,
        onToggleTileLabelFormatShowBasePrefix: (() -> Void)? = nil,
        onResetTileLabelFormatPreset: (() -> Void)? = nil,
        mergeStreakBannerPresetSnapshot: MergeStreakBannerPresetSnapshot? = nil,
        mergeStreakBannerPresetError: MergeStreakBannerPresetError? = nil,
        onSelectMergeStreakBannerStyle: ((MergeStreakBannerOption) -> Void)? = nil,
        onToggleMergeStreakBannerShowMultiplierBadge: (() -> Void)? = nil,
        onToggleMergeStreakBannerKeepVisibleDuringCombo: (() -> Void)? = nil,
        onResetMergeStreakBannerPreset: (() -> Void)? = nil,
        gameOverSummaryStylePresetSnapshot: GameOverSummaryStylePresetSnapshot? = nil,
        gameOverSummaryStylePresetError: GameOverSummaryStylePresetError? = nil,
        onSelectGameOverSummaryStyle: ((GameOverSummaryStyleOption) -> Void)? = nil,
        onToggleGameOverSummaryBoostHighContrast: (() -> Void)? = nil,
        onToggleGameOverSummaryIncludeShareBadge: (() -> Void)? = nil,
        onResetGameOverSummaryStylePreset: (() -> Void)? = nil,
        tileShimmerEffectPresetSnapshot: TileShimmerEffectPresetSnapshot? = nil,
        tileShimmerEffectPresetError: TileShimmerEffectPresetError? = nil,
        onSelectTileShimmerEffectStyle: ((TileShimmerEffectOption) -> Void)? = nil,
        onToggleTileShimmerPauseForReduceMotion: (() -> Void)? = nil,
        onToggleTileShimmerHighlightMergedOnly: (() -> Void)? = nil,
        onResetTileShimmerEffectPreset: (() -> Void)? = nil,
        boardBorderStylePresetSnapshot: BoardBorderStylePresetSnapshot? = nil,
        boardBorderStylePresetError: BoardBorderStylePresetError? = nil,
        onSelectBoardBorderStyle: ((BoardBorderStyleOption) -> Void)? = nil,
        onToggleBoardBorderAdaptToHighContrast: (() -> Void)? = nil,
        onToggleBoardBorderMatchBoardThemeTint: (() -> Void)? = nil,
        onResetBoardBorderStylePreset: (() -> Void)? = nil,
        tileElevationShadowPresetSnapshot: TileElevationShadowPresetSnapshot? = nil,
        tileElevationShadowPresetError: TileElevationShadowPresetError? = nil,
        onSelectTileElevationShadowDepth: ((TileElevationShadowOption) -> Void)? = nil,
        onToggleTileElevationShadowFlattenInDarkMode: (() -> Void)? = nil,
        onToggleTileElevationShadowEmphasizeHighValueTiles: (() -> Void)? = nil,
        onResetTileElevationShadowPreset: (() -> Void)? = nil,
        scoreBadgeLayoutPresetSnapshot: ScoreBadgeLayoutPresetSnapshot? = nil,
        scoreBadgeLayoutPresetError: ScoreBadgeLayoutPresetError? = nil,
        onSelectScoreBadgeLayout: ((ScoreBadgeLayoutOption) -> Void)? = nil,
        onToggleScoreBadgeShowBestDelta: (() -> Void)? = nil,
        onToggleScoreBadgeAlignNumbersTrailing: (() -> Void)? = nil,
        onResetScoreBadgeLayoutPreset: (() -> Void)? = nil,
        undoButtonPlacementPresetSnapshot: UndoButtonPlacementPresetSnapshot? = nil,
        undoButtonPlacementPresetError: UndoButtonPlacementPresetError? = nil,
        onSelectUndoButtonPlacement: ((UndoButtonPlacementOption) -> Void)? = nil,
        onToggleUndoButtonShowRemainingCountBadge: (() -> Void)? = nil,
        onToggleUndoButtonConfirmInBottomBar: (() -> Void)? = nil,
        onResetUndoButtonPlacementPreset: (() -> Void)? = nil,
        moveCounterStylePresetSnapshot: MoveCounterStylePresetSnapshot? = nil,
        moveCounterStylePresetError: MoveCounterStylePresetError? = nil,
        onSelectMoveCounterStyle: ((MoveCounterStyleOption) -> Void)? = nil,
        onToggleMoveCounterShowMovesPerMinute: (() -> Void)? = nil,
        onToggleMoveCounterHighlightLowMoves: (() -> Void)? = nil,
        onResetMoveCounterStylePreset: (() -> Void)? = nil,
        boardPaddingDensityPresetSnapshot: BoardPaddingDensityPresetSnapshot? = nil,
        boardPaddingDensityPresetError: BoardPaddingDensityPresetError? = nil,
        onSelectBoardPaddingDensity: ((BoardPaddingDensityOption) -> Void)? = nil,
        onToggleBoardPaddingCompactOnSmallScreens: (() -> Void)? = nil,
        onToggleBoardPaddingMirrorInnerSpacing: (() -> Void)? = nil,
        onResetBoardPaddingDensityPreset: (() -> Void)? = nil,
        boardThemeAccentPresetSnapshot: BoardThemeAccentPresetSnapshot? = nil,
        boardThemeAccentPresetError: BoardThemeAccentPresetError? = nil,
        onSelectBoardThemeAccent: ((BoardThemeAccentOption) -> Void)? = nil,
        onToggleBoardThemeSyncButtonsWithAccent: (() -> Void)? = nil,
        onToggleBoardThemeBoostContrastInDarkMode: (() -> Void)? = nil,
        onResetBoardThemeAccentPreset: (() -> Void)? = nil,
        boardBackdropBlurPresetSnapshot: BoardBackdropBlurPresetSnapshot? = nil,
        boardBackdropBlurPresetError: BoardBackdropBlurPresetError? = nil,
        onSelectBoardBackdropBlurStyle: ((BoardBackdropBlurOption) -> Void)? = nil,
        onToggleBoardBackdropBlurRespectReduceTransparency: (() -> Void)? = nil,
        onToggleBoardBackdropBlurTintWithThemeColor: (() -> Void)? = nil,
        onResetBoardBackdropBlurPreset: (() -> Void)? = nil,
        boardGridGapPresetSnapshot: BoardGridGapPresetSnapshot? = nil,
        boardGridGapPresetError: BoardGridGapPresetError? = nil,
        onSelectBoardGridGap: ((BoardGridGapOption) -> Void)? = nil,
        onToggleBoardGridGapScaleForLargeBoards: (() -> Void)? = nil,
        onToggleBoardGridGapMatchOuterPadding: (() -> Void)? = nil,
        onResetBoardGridGapPreset: (() -> Void)? = nil,
        tileSwipeTrailPresetSnapshot: TileSwipeTrailPresetSnapshot? = nil,
        tileSwipeTrailPresetError: TileSwipeTrailPresetError? = nil,
        onSelectTileSwipeTrailStyle: ((TileSwipeTrailOption) -> Void)? = nil,
        onToggleTileSwipeTrailRespectReduceMotion: (() -> Void)? = nil,
        onToggleTileSwipeTrailFadeOnMerge: (() -> Void)? = nil,
        onResetTileSwipeTrailPreset: (() -> Void)? = nil,
        tileMergePulsePresetSnapshot: TileMergePulsePresetSnapshot? = nil,
        tileMergePulsePresetError: TileMergePulsePresetError? = nil,
        onSelectTileMergePulseStyle: ((TileMergePulseOption) -> Void)? = nil,
        onToggleTileMergePulseRespectReduceMotion: (() -> Void)? = nil,
        onToggleTileMergePulseEmphasizeHighValueMerges: (() -> Void)? = nil,
        onResetTileMergePulsePreset: (() -> Void)? = nil,
        boardCornerStylePresetSnapshot: BoardCornerStylePresetSnapshot? = nil,
        boardCornerStylePresetError: BoardCornerStylePresetError? = nil,
        onSelectBoardCornerStyle: ((BoardCornerStyleOption) -> Void)? = nil,
        onToggleBoardCornerContinuousCurve: (() -> Void)? = nil,
        onToggleBoardCornerSyncWithTileCorners: (() -> Void)? = nil,
        onResetBoardCornerStylePreset: (() -> Void)? = nil,
        boardDropShadowPresetSnapshot: BoardDropShadowPresetSnapshot? = nil,
        boardDropShadowPresetError: BoardDropShadowPresetError? = nil,
        onSelectBoardDropShadowDepth: ((BoardDropShadowOption) -> Void)? = nil,
        onToggleBoardDropShadowSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardDropShadowTintWithBoardTheme: (() -> Void)? = nil,
        onResetBoardDropShadowPreset: (() -> Void)? = nil,
        boardInnerHighlightPresetSnapshot: BoardInnerHighlightPresetSnapshot? = nil,
        boardInnerHighlightPresetError: BoardInnerHighlightPresetError? = nil,
        onSelectBoardInnerHighlightStyle: ((BoardInnerHighlightOption) -> Void)? = nil,
        onToggleBoardInnerHighlightSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardInnerHighlightTopEdgeOnly: (() -> Void)? = nil,
        onResetBoardInnerHighlightPreset: (() -> Void)? = nil,
        tileLabelWeightPresetSnapshot: TileLabelWeightPresetSnapshot? = nil,
        tileLabelWeightPresetError: TileLabelWeightPresetError? = nil,
        onSelectTileLabelWeight: ((TileLabelWeightOption) -> Void)? = nil,
        onToggleTileLabelWeightRespectLegibilitySetting: (() -> Void)? = nil,
        onToggleTileLabelWeightLightenHighValueTiles: (() -> Void)? = nil,
        onResetTileLabelWeightPreset: (() -> Void)? = nil,
        boardSurfaceTexturePresetSnapshot: BoardSurfaceTexturePresetSnapshot? = nil,
        boardSurfaceTexturePresetError: BoardSurfaceTexturePresetError? = nil,
        onSelectBoardSurfaceTexture: ((BoardSurfaceTextureOption) -> Void)? = nil,
        onToggleBoardSurfaceTextureReduceInLowPowerMode: (() -> Void)? = nil,
        onToggleBoardSurfaceTextureSubtleInDarkMode: (() -> Void)? = nil,
        onResetBoardSurfaceTexturePreset: (() -> Void)? = nil,
        boardFrameThicknessPresetSnapshot: BoardFrameThicknessPresetSnapshot? = nil,
        boardFrameThicknessPresetError: BoardFrameThicknessPresetError? = nil,
        onSelectBoardFrameThickness: ((BoardFrameThicknessOption) -> Void)? = nil,
        onToggleBoardFrameThicknessAdaptForCompactWidth: (() -> Void)? = nil,
        onToggleBoardFrameThicknessHighContrastStroke: (() -> Void)? = nil,
        onResetBoardFrameThicknessPreset: (() -> Void)? = nil,
        boardCornerAccentPresetSnapshot: BoardCornerAccentPresetSnapshot? = nil,
        boardCornerAccentPresetError: BoardCornerAccentPresetError? = nil,
        onSelectBoardCornerAccentStyle: ((BoardCornerAccentStyle) -> Void)? = nil,
        onToggleBoardCornerAccentTintWithTheme: (() -> Void)? = nil,
        onToggleBoardCornerAccentEmphasizeOnHighScore: (() -> Void)? = nil,
        onResetBoardCornerAccentPreset: (() -> Void)? = nil,
        tileBorderGlowPresetSnapshot: TileBorderGlowPresetSnapshot? = nil,
        tileBorderGlowPresetError: TileBorderGlowPresetError? = nil,
        onSelectTileBorderGlowLevel: ((TileBorderGlowLevel) -> Void)? = nil,
        onToggleTileBorderGlowOnlyHighValueTiles: (() -> Void)? = nil,
        onToggleTileBorderGlowPulseOnMerge: (() -> Void)? = nil,
        onResetTileBorderGlowPreset: (() -> Void)? = nil,
        tileInnerBevelPresetSnapshot: TileInnerBevelPresetSnapshot? = nil,
        tileInnerBevelPresetError: TileInnerBevelPresetError? = nil,
        onSelectTileInnerBevelDepth: ((TileInnerBevelDepth) -> Void)? = nil,
        onToggleTileInnerBevelFlipInDarkMode: (() -> Void)? = nil,
        onToggleTileInnerBevelSoftenLowValueTiles: (() -> Void)? = nil,
        onResetTileInnerBevelPreset: (() -> Void)? = nil,
        boardBackdropPatternPresetSnapshot: BoardBackdropPatternPresetSnapshot? = nil,
        boardBackdropPatternPresetError: BoardBackdropPatternPresetError? = nil,
        onSelectBoardBackdropPattern: ((BoardBackdropPatternStyle) -> Void)? = nil,
        onToggleBoardBackdropPatternHideInLowPowerMode: (() -> Void)? = nil,
        onToggleBoardBackdropPatternDimBehindTiles: (() -> Void)? = nil,
        onResetBoardBackdropPatternPreset: (() -> Void)? = nil,
        tileCornerGlossPresetSnapshot: TileCornerGlossPresetSnapshot? = nil,
        tileCornerGlossPresetError: TileCornerGlossPresetError? = nil,
        onSelectTileCornerGlossStyle: ((TileCornerGlossStyle) -> Void)? = nil,
        onToggleTileCornerGlossReduceInDarkMode: (() -> Void)? = nil,
        onToggleTileCornerGlossHighlightTopCornerOnly: (() -> Void)? = nil,
        onResetTileCornerGlossPreset: (() -> Void)? = nil,
        boardOuterRimPresetSnapshot: BoardOuterRimPresetSnapshot? = nil,
        boardOuterRimPresetError: BoardOuterRimPresetError? = nil,
        onSelectBoardOuterRimStyle: ((BoardOuterRimStyle) -> Void)? = nil,
        onToggleBoardOuterRimScaleForCompactWidth: (() -> Void)? = nil,
        onToggleBoardOuterRimAccentuateInFocusMode: (() -> Void)? = nil,
        onResetBoardOuterRimPreset: (() -> Void)? = nil,
        tileEdgeHighlightPresetSnapshot: TileEdgeHighlightPresetSnapshot? = nil,
        tileEdgeHighlightPresetError: TileEdgeHighlightPresetError? = nil,
        onSelectTileEdgeHighlightStyle: ((TileEdgeHighlightStyle) -> Void)? = nil,
        onToggleTileEdgeHighlightDimInDarkMode: (() -> Void)? = nil,
        onToggleTileEdgeHighlightTopAndLeadingOnly: (() -> Void)? = nil,
        onResetTileEdgeHighlightPreset: (() -> Void)? = nil,
        boardTintOverlayPresetSnapshot: BoardTintOverlayPresetSnapshot? = nil,
        boardTintOverlayPresetError: BoardTintOverlayPresetError? = nil,
        onSelectBoardTintOverlayStrength: ((BoardTintOverlayStrength) -> Void)? = nil,
        onToggleBoardTintOverlayFollowSystemAppearance: (() -> Void)? = nil,
        onToggleBoardTintOverlayPauseWhenGameOver: (() -> Void)? = nil,
        onResetBoardTintOverlayPreset: (() -> Void)? = nil,
        tileNumberOutlinePresetSnapshot: TileNumberOutlinePresetSnapshot? = nil,
        tileNumberOutlinePresetError: TileNumberOutlinePresetError? = nil,
        onSelectTileNumberOutlineWidth: ((TileNumberOutlineWidth) -> Void)? = nil,
        onToggleTileNumberOutlineHighContrastOnly: (() -> Void)? = nil,
        onToggleTileNumberOutlineDarkModeBoost: (() -> Void)? = nil,
        onResetTileNumberOutlinePreset: (() -> Void)? = nil,
        boardInnerBevelPresetSnapshot: BoardInnerBevelPresetSnapshot? = nil,
        boardInnerBevelPresetError: BoardInnerBevelPresetError? = nil,
        onSelectBoardInnerBevelDepth: ((BoardInnerBevelDepth) -> Void)? = nil,
        onToggleBoardInnerBevelSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardInnerBevelMatchBoardCornerRadius: (() -> Void)? = nil,
        onResetBoardInnerBevelPreset: (() -> Void)? = nil,
        tileGlossAnglePresetSnapshot: TileGlossAnglePresetSnapshot? = nil,
        tileGlossAnglePresetError: TileGlossAnglePresetError? = nil,
        onSelectTileGlossAngle: ((TileGlossAngleOption) -> Void)? = nil,
        onToggleTileGlossAngleSoftInDarkMode: (() -> Void)? = nil,
        onToggleTileGlossAngleHighTilesOnly: (() -> Void)? = nil,
        onResetTileGlossAnglePreset: (() -> Void)? = nil,
        boardCornerGlowPresetSnapshot: BoardCornerGlowPresetSnapshot? = nil,
        boardCornerGlowPresetError: BoardCornerGlowPresetError? = nil,
        onSelectBoardCornerGlowIntensity: ((BoardCornerGlowIntensity) -> Void)? = nil,
        onToggleBoardCornerGlowPulseOnNewBest: (() -> Void)? = nil,
        onToggleBoardCornerGlowDisableInLowPowerMode: (() -> Void)? = nil,
        onResetBoardCornerGlowPreset: (() -> Void)? = nil,
        tileCornerShadePresetSnapshot: TileCornerShadePresetSnapshot? = nil,
        tileCornerShadePresetError: TileCornerShadePresetError? = nil,
        onSelectTileCornerShadeStrength: ((TileCornerShadeStrength) -> Void)? = nil,
        onToggleTileCornerShadeBottomCornersOnly: (() -> Void)? = nil,
        onToggleTileCornerShadeReduceInDarkMode: (() -> Void)? = nil,
        onResetTileCornerShadePreset: (() -> Void)? = nil,
        boardFrameGlowPresetSnapshot: BoardFrameGlowPresetSnapshot? = nil,
        boardFrameGlowPresetError: BoardFrameGlowPresetError? = nil,
        onSelectBoardFrameGlowLevel: ((BoardFrameGlowLevel) -> Void)? = nil,
        onToggleBoardFrameGlowTintWithTheme: (() -> Void)? = nil,
        onToggleBoardFrameGlowSuppressInFocusMode: (() -> Void)? = nil,
        onResetBoardFrameGlowPreset: (() -> Void)? = nil,
        tileDropShadowPresetSnapshot: TileDropShadowPresetSnapshot? = nil,
        tileDropShadowPresetError: TileDropShadowPresetError? = nil,
        onSelectTileDropShadowDepth: ((TileDropShadowDepth) -> Void)? = nil,
        onToggleTileDropShadowReduceInDarkMode: (() -> Void)? = nil,
        onToggleTileDropShadowHighTilesOnly: (() -> Void)? = nil,
        onResetTileDropShadowPreset: (() -> Void)? = nil,
        boardOuterGlowPresetSnapshot: BoardOuterGlowPresetSnapshot? = nil,
        boardOuterGlowPresetError: BoardOuterGlowPresetError? = nil,
        onSelectBoardOuterGlowIntensity: ((BoardOuterGlowIntensity) -> Void)? = nil,
        onToggleBoardOuterGlowPulseOnCombo: (() -> Void)? = nil,
        onToggleBoardOuterGlowDimInLowPowerMode: (() -> Void)? = nil,
        onResetBoardOuterGlowPreset: (() -> Void)? = nil,
        tileCornerHighlightPresetSnapshot: TileCornerHighlightPresetSnapshot? = nil,
        tileCornerHighlightPresetError: TileCornerHighlightPresetError? = nil,
        onSelectTileCornerHighlightStyle: ((TileCornerHighlightStyle) -> Void)? = nil,
        onToggleTileCornerHighlightTopLeadingOnly: (() -> Void)? = nil,
        onToggleTileCornerHighlightSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileCornerHighlightPreset: (() -> Void)? = nil,
        tileCornerBorderPresetSnapshot: TileCornerBorderPresetSnapshot? = nil,
        tileCornerBorderPresetError: TileCornerBorderPresetError? = nil,
        onSelectTileCornerBorderStyle: ((TileCornerBorderStyle) -> Void)? = nil,
        onToggleTileCornerBorderHighTilesOnly: (() -> Void)? = nil,
        onToggleTileCornerBorderMuteInDarkMode: (() -> Void)? = nil,
        onResetTileCornerBorderPreset: (() -> Void)? = nil,
        boardEdgeGlowPresetSnapshot: BoardEdgeGlowPresetSnapshot? = nil,
        boardEdgeGlowPresetError: BoardEdgeGlowPresetError? = nil,
        onSelectBoardEdgeGlowLevel: ((BoardEdgeGlowLevel) -> Void)? = nil,
        onToggleBoardEdgeGlowPulseOnBestScore: (() -> Void)? = nil,
        onToggleBoardEdgeGlowDimInLowPowerMode: (() -> Void)? = nil,
        onResetBoardEdgeGlowPreset: (() -> Void)? = nil,
        tileRimLightPresetSnapshot: TileRimLightPresetSnapshot? = nil,
        tileRimLightPresetError: TileRimLightPresetError? = nil,
        onSelectTileRimLightIntensity: ((TileRimLightIntensity) -> Void)? = nil,
        onToggleTileRimLightTopEdgeFocus: (() -> Void)? = nil,
        onToggleTileRimLightDimInLowPowerMode: (() -> Void)? = nil,
        onResetTileRimLightPreset: (() -> Void)? = nil,
        boardShadowDepthPresetSnapshot: BoardShadowDepthPresetSnapshot? = nil,
        boardShadowDepthPresetError: BoardShadowDepthPresetError? = nil,
        onSelectBoardShadowDepth: ((BoardShadowDepthOption) -> Void)? = nil,
        onToggleBoardShadowDepthSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardShadowDepthFlattenInLowPowerMode: (() -> Void)? = nil,
        onResetBoardShadowDepthPreset: (() -> Void)? = nil,
        tileSpecularSheenPresetSnapshot: TileSpecularSheenPresetSnapshot? = nil,
        tileSpecularSheenPresetError: TileSpecularSheenPresetError? = nil,
        onSelectTileSpecularSheenStyle: ((TileSpecularSheenStyle) -> Void)? = nil,
        onToggleTileSpecularSheenFollowTileValue: (() -> Void)? = nil,
        onToggleTileSpecularSheenSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileSpecularSheenPreset: (() -> Void)? = nil,
        boardMatteFinishPresetSnapshot: BoardMatteFinishPresetSnapshot? = nil,
        boardMatteFinishPresetError: BoardMatteFinishPresetError? = nil,
        onSelectBoardMatteFinishLevel: ((BoardMatteFinishLevel) -> Void)? = nil,
        onToggleBoardMatteFinishWarmInDarkMode: (() -> Void)? = nil,
        onToggleBoardMatteFinishReduceInLowPowerMode: (() -> Void)? = nil,
        onResetBoardMatteFinishPreset: (() -> Void)? = nil,
        tileInnerShadowPresetSnapshot: TileInnerShadowPresetSnapshot? = nil,
        tileInnerShadowPresetError: TileInnerShadowPresetError? = nil,
        onSelectTileInnerShadowDepth: ((TileInnerShadowDepth) -> Void)? = nil,
        onToggleTileInnerShadowBottomEdgeOnly: (() -> Void)? = nil,
        onToggleTileInnerShadowSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileInnerShadowPreset: (() -> Void)? = nil,
        boardCornerBevelPresetSnapshot: BoardCornerBevelPresetSnapshot? = nil,
        boardCornerBevelPresetError: BoardCornerBevelPresetError? = nil,
        onSelectBoardCornerBevelStyle: ((BoardCornerBevelStyle) -> Void)? = nil,
        onToggleBoardCornerBevelMatchBoardTheme: (() -> Void)? = nil,
        onToggleBoardCornerBevelSoftenInDarkMode: (() -> Void)? = nil,
        onResetBoardCornerBevelPreset: (() -> Void)? = nil,
        boardSurfaceGrainPresetSnapshot: BoardSurfaceGrainPresetSnapshot? = nil,
        boardSurfaceGrainPresetError: BoardSurfaceGrainPresetError? = nil,
        onSelectBoardSurfaceGrainStyle: ((BoardSurfaceGrainStyle) -> Void)? = nil,
        onToggleBoardSurfaceGrainMatchBoardTheme: (() -> Void)? = nil,
        onToggleBoardSurfaceGrainSoftenInDarkMode: (() -> Void)? = nil,
        onResetBoardSurfaceGrainPreset: (() -> Void)? = nil,
        tileDropBouncePresetSnapshot: TileDropBouncePresetSnapshot? = nil,
        tileDropBouncePresetError: TileDropBouncePresetError? = nil,
        onSelectTileDropBounceStyle: ((TileDropBounceStyle) -> Void)? = nil,
        onToggleTileDropBounceScaleWithTileValue: (() -> Void)? = nil,
        onToggleTileDropBounceReduceInLowPowerMode: (() -> Void)? = nil,
        onResetTileDropBouncePreset: (() -> Void)? = nil,
        tileBevelEdgePresetSnapshot: TileBevelEdgePresetSnapshot? = nil,
        tileBevelEdgePresetError: TileBevelEdgePresetError? = nil,
        onSelectTileBevelEdgeStyle: ((TileBevelEdgeStyle) -> Void)? = nil,
        onToggleTileBevelEdgeHighlightTopEdge: (() -> Void)? = nil,
        onToggleTileBevelEdgeSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileBevelEdgePreset: (() -> Void)? = nil,
        boardAmbientGlowPresetSnapshot: BoardAmbientGlowPresetSnapshot? = nil,
        boardAmbientGlowPresetError: BoardAmbientGlowPresetError? = nil,
        onSelectBoardAmbientGlowStyle: ((BoardAmbientGlowStyle) -> Void)? = nil,
        onToggleBoardAmbientGlowFollowScoreTier: (() -> Void)? = nil,
        onToggleBoardAmbientGlowSoftenInDarkMode: (() -> Void)? = nil,
        onResetBoardAmbientGlowPreset: (() -> Void)? = nil,
        tileHighlightRingPresetSnapshot: TileHighlightRingPresetSnapshot? = nil,
        tileHighlightRingPresetError: TileHighlightRingPresetError? = nil,
        onSelectTileHighlightRingStyle: ((TileHighlightRingStyle) -> Void)? = nil,
        onToggleTileHighlightRingEmphasizeHighTiles: (() -> Void)? = nil,
        onToggleTileHighlightRingSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileHighlightRingPreset: (() -> Void)? = nil,
        boardEdgeTrimPresetSnapshot: BoardEdgeTrimPresetSnapshot? = nil,
        boardEdgeTrimPresetError: BoardEdgeTrimPresetError? = nil,
        onSelectBoardEdgeTrimStyle: ((BoardEdgeTrimStyle) -> Void)? = nil,
        onToggleBoardEdgeTrimMatchBoardTheme: (() -> Void)? = nil,
        onToggleBoardEdgeTrimDimInLowPowerMode: (() -> Void)? = nil,
        onResetBoardEdgeTrimPreset: (() -> Void)? = nil,
        boardPanelTintPresetSnapshot: BoardPanelTintPresetSnapshot? = nil,
        boardPanelTintPresetError: BoardPanelTintPresetError? = nil,
        onSelectBoardPanelTintStyle: ((BoardPanelTintStyle) -> Void)? = nil,
        onToggleBoardPanelTintMatchBoardTheme: (() -> Void)? = nil,
        onToggleBoardPanelTintSoftenInDarkMode: (() -> Void)? = nil,
        onResetBoardPanelTintPreset: (() -> Void)? = nil,
        tileAccentFramePresetSnapshot: TileAccentFramePresetSnapshot? = nil,
        tileAccentFramePresetError: TileAccentFramePresetError? = nil,
        onSelectTileAccentFrameStyle: ((TileAccentFrameStyle) -> Void)? = nil,
        onToggleTileAccentFrameEmphasizeHighTiles: (() -> Void)? = nil,
        onToggleTileAccentFrameSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileAccentFramePreset: (() -> Void)? = nil,
        boardDepthRimPresetSnapshot: BoardDepthRimPresetSnapshot? = nil,
        boardDepthRimPresetError: BoardDepthRimPresetError? = nil,
        onSelectBoardDepthRimStyle: ((BoardDepthRimStyle) -> Void)? = nil,
        onToggleBoardDepthRimFollowScoreTier: (() -> Void)? = nil,
        onToggleBoardDepthRimDimInLowPowerMode: (() -> Void)? = nil,
        onResetBoardDepthRimPreset: (() -> Void)? = nil,
        boardVignetteEdgePresetSnapshot: BoardVignetteEdgePresetSnapshot? = nil,
        boardVignetteEdgePresetError: BoardVignetteEdgePresetError? = nil,
        onSelectBoardVignetteEdgeStyle: ((BoardVignetteEdgeStyle) -> Void)? = nil,
        onToggleBoardVignetteEdgeMatchBoardTheme: (() -> Void)? = nil,
        onToggleBoardVignetteEdgeSoftenInDarkMode: (() -> Void)? = nil,
        onResetBoardVignetteEdgePreset: (() -> Void)? = nil,
        tileFrostTintPresetSnapshot: TileFrostTintPresetSnapshot? = nil,
        tileFrostTintPresetError: TileFrostTintPresetError? = nil,
        onSelectTileFrostTintStyle: ((TileFrostTintStyle) -> Void)? = nil,
        onToggleTileFrostTintEmphasizeHighTiles: (() -> Void)? = nil,
        onToggleTileFrostTintSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileFrostTintPreset: (() -> Void)? = nil,
        boardInlayLinePresetSnapshot: BoardInlayLinePresetSnapshot? = nil,
        boardInlayLinePresetError: BoardInlayLinePresetError? = nil,
        onSelectBoardInlayLineStyle: ((BoardInlayLineStyle) -> Void)? = nil,
        onToggleBoardInlayLineFollowScoreTier: (() -> Void)? = nil,
        onToggleBoardInlayLineDimInLowPowerMode: (() -> Void)? = nil,
        onResetBoardInlayLinePreset: (() -> Void)? = nil,
        tileOuterGlowPresetSnapshot: TileOuterGlowPresetSnapshot? = nil,
        tileOuterGlowPresetError: TileOuterGlowPresetError? = nil,
        onSelectTileOuterGlowStyle: ((TileOuterGlowStyle) -> Void)? = nil,
        onToggleTileOuterGlowEmphasizeHighTiles: (() -> Void)? = nil,
        onToggleTileOuterGlowSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileOuterGlowPreset: (() -> Void)? = nil,
        boardOuterShadowPresetSnapshot: BoardOuterShadowPresetSnapshot? = nil,
        boardOuterShadowPresetError: BoardOuterShadowPresetError? = nil,
        onSelectBoardOuterShadowStyle: ((BoardOuterShadowStyle) -> Void)? = nil,
        onToggleBoardOuterShadowLiftOnActiveMove: (() -> Void)? = nil,
        onToggleBoardOuterShadowSoftenInDarkMode: (() -> Void)? = nil,
        onResetBoardOuterShadowPreset: (() -> Void)? = nil,
        tileSatinSheenPresetSnapshot: TileSatinSheenPresetSnapshot? = nil,
        tileSatinSheenPresetError: TileSatinSheenPresetError? = nil,
        onSelectTileSatinSheenStyle: ((TileSatinSheenStyle) -> Void)? = nil,
        onToggleTileSatinSheenBoostOnHighTiles: (() -> Void)? = nil,
        onToggleTileSatinSheenMuteInReducedMotion: (() -> Void)? = nil,
        onResetTileSatinSheenPreset: (() -> Void)? = nil,
        boardInnerFramePresetSnapshot: BoardInnerFramePresetSnapshot? = nil,
        boardInnerFramePresetError: BoardInnerFramePresetError? = nil,
        onSelectBoardInnerFrameStyle: ((BoardInnerFrameStyle) -> Void)? = nil,
        onToggleBoardInnerFrameEmphasizeOnHighScore: (() -> Void)? = nil,
        onToggleBoardInnerFrameDimWhenPaused: (() -> Void)? = nil,
        onResetBoardInnerFramePreset: (() -> Void)? = nil,
        tileInnerGlowPresetSnapshot: TileInnerGlowPresetSnapshot? = nil,
        tileInnerGlowPresetError: TileInnerGlowPresetError? = nil,
        onSelectTileInnerGlowStyle: ((TileInnerGlowStyle) -> Void)? = nil,
        onToggleTileInnerGlowBoostOnMergeChain: (() -> Void)? = nil,
        onToggleTileInnerGlowSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileInnerGlowPreset: (() -> Void)? = nil,
        boardSurfaceSheenPresetSnapshot: BoardSurfaceSheenPresetSnapshot? = nil,
        boardSurfaceSheenPresetError: BoardSurfaceSheenPresetError? = nil,
        onSelectBoardSurfaceSheenStyle: ((BoardSurfaceSheenStyle) -> Void)? = nil,
        onToggleBoardSurfaceSheenShiftWithTheme: (() -> Void)? = nil,
        onToggleBoardSurfaceSheenDimInLowPowerMode: (() -> Void)? = nil,
        onResetBoardSurfaceSheenPreset: (() -> Void)? = nil,
        tileMatteFinishPresetSnapshot: TileMatteFinishPresetSnapshot? = nil,
        tileMatteFinishPresetError: TileMatteFinishPresetError? = nil,
        onSelectTileMatteFinishStyle: ((TileMatteFinishStyle) -> Void)? = nil,
        onToggleTileMatteFinishEnhanceLowTiles: (() -> Void)? = nil,
        onToggleTileMatteFinishReduceWhenPaused: (() -> Void)? = nil,
        onResetTileMatteFinishPreset: (() -> Void)? = nil,
        boardRimGlowPresetSnapshot: BoardRimGlowPresetSnapshot? = nil,
        boardRimGlowPresetError: BoardRimGlowPresetError? = nil,
        onSelectBoardRimGlowStyle: ((BoardRimGlowStyle) -> Void)? = nil,
        onToggleBoardRimGlowPulseOnHighScore: (() -> Void)? = nil,
        onToggleBoardRimGlowDimInLowPowerMode: (() -> Void)? = nil,
        onResetBoardRimGlowPreset: (() -> Void)? = nil,
        tileEdgeGlintPresetSnapshot: TileEdgeGlintPresetSnapshot? = nil,
        tileEdgeGlintPresetError: TileEdgeGlintPresetError? = nil,
        onSelectTileEdgeGlintStyle: ((TileEdgeGlintStyle) -> Void)? = nil,
        onToggleTileEdgeGlintBoostOnHighTiles: (() -> Void)? = nil,
        onToggleTileEdgeGlintMuteInReducedMotion: (() -> Void)? = nil,
        onResetTileEdgeGlintPreset: (() -> Void)? = nil,
        boardOuterBevelPresetSnapshot: BoardOuterBevelPresetSnapshot? = nil,
        boardOuterBevelPresetError: BoardOuterBevelPresetError? = nil,
        onSelectBoardOuterBevelStyle: ((BoardOuterBevelStyle) -> Void)? = nil,
        onToggleBoardOuterBevelEmphasizeInFocusMode: (() -> Void)? = nil,
        onToggleBoardOuterBevelSoftenInDarkMode: (() -> Void)? = nil,
        onResetBoardOuterBevelPreset: (() -> Void)? = nil,
        tileCornerTintPresetSnapshot: TileCornerTintPresetSnapshot? = nil,
        tileCornerTintPresetError: TileCornerTintPresetError? = nil,
        onSelectTileCornerTintStyle: ((TileCornerTintStyle) -> Void)? = nil,
        onToggleTileCornerTintAccentHighTiles: (() -> Void)? = nil,
        onToggleTileCornerTintSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileCornerTintPreset: (() -> Void)? = nil,
        boardSoftBorderPresetSnapshot: BoardSoftBorderPresetSnapshot? = nil,
        boardSoftBorderPresetError: BoardSoftBorderPresetError? = nil,
        onSelectBoardSoftBorderStyle: ((BoardSoftBorderStyle) -> Void)? = nil,
        onToggleBoardSoftBorderHighlightActiveBoard: (() -> Void)? = nil,
        onToggleBoardSoftBorderDimWhenPaused: (() -> Void)? = nil,
        onResetBoardSoftBorderPreset: (() -> Void)? = nil,
        tileFaceGrainPresetSnapshot: TileFaceGrainPresetSnapshot? = nil,
        tileFaceGrainPresetError: TileFaceGrainPresetError? = nil,
        onSelectTileFaceGrainStyle: ((TileFaceGrainStyle) -> Void)? = nil,
        onToggleTileFaceGrainDeepenOnWarmTheme: (() -> Void)? = nil,
        onToggleTileFaceGrainReduceInLowPowerMode: (() -> Void)? = nil,
        onResetTileFaceGrainPreset: (() -> Void)? = nil,
        boardEdgeShadowPresetSnapshot: BoardEdgeShadowPresetSnapshot? = nil,
        boardEdgeShadowPresetError: BoardEdgeShadowPresetError? = nil,
        onSelectBoardEdgeShadowStyle: ((BoardEdgeShadowStyle) -> Void)? = nil,
        onToggleBoardEdgeShadowExpandOnMove: (() -> Void)? = nil,
        onToggleBoardEdgeShadowSoftenInDarkMode: (() -> Void)? = nil,
        onResetBoardEdgeShadowPreset: (() -> Void)? = nil,
        tileSubtleRimPresetSnapshot: TileSubtleRimPresetSnapshot? = nil,
        tileSubtleRimPresetError: TileSubtleRimPresetError? = nil,
        onSelectTileSubtleRimStyle: ((TileSubtleRimStyle) -> Void)? = nil,
        onToggleTileSubtleRimBrightenHighTiles: (() -> Void)? = nil,
        onToggleTileSubtleRimMuteWhenPaused: (() -> Void)? = nil,
        onResetTileSubtleRimPreset: (() -> Void)? = nil,
        boardAccentGlowPresetSnapshot: BoardAccentGlowPresetSnapshot? = nil,
        boardAccentGlowPresetError: BoardAccentGlowPresetError? = nil,
        onSelectBoardAccentGlowStyle: ((BoardAccentGlowStyle) -> Void)? = nil,
        onToggleBoardAccentGlowReactToNewBest: (() -> Void)? = nil,
        onToggleBoardAccentGlowDimInLowPowerMode: (() -> Void)? = nil,
        onResetBoardAccentGlowPreset: (() -> Void)? = nil,
        boardMatBorderPresetSnapshot: BoardMatBorderPresetSnapshot? = nil,
        boardMatBorderPresetError: BoardMatBorderPresetError? = nil,
        onSelectBoardMatBorderStyle: ((BoardMatBorderStyle) -> Void)? = nil,
        onToggleBoardMatBorderExpandOnLargeBoard: (() -> Void)? = nil,
        onToggleBoardMatBorderMuteInDarkMode: (() -> Void)? = nil,
        onResetBoardMatBorderPreset: (() -> Void)? = nil,
        tileEdgeFadePresetSnapshot: TileEdgeFadePresetSnapshot? = nil,
        tileEdgeFadePresetError: TileEdgeFadePresetError? = nil,
        onSelectTileEdgeFadeStyle: ((TileEdgeFadeStyle) -> Void)? = nil,
        onToggleTileEdgeFadeSoftenLowTiles: (() -> Void)? = nil,
        onToggleTileEdgeFadeReduceWhenPaused: (() -> Void)? = nil,
        onResetTileEdgeFadePreset: (() -> Void)? = nil,
        boardInsetGlowPresetSnapshot: BoardInsetGlowPresetSnapshot? = nil,
        boardInsetGlowPresetError: BoardInsetGlowPresetError? = nil,
        onSelectBoardInsetGlowStyle: ((BoardInsetGlowStyle) -> Void)? = nil,
        onToggleBoardInsetGlowBoostOnStreak: (() -> Void)? = nil,
        onToggleBoardInsetGlowDimInLowPowerMode: (() -> Void)? = nil,
        onResetBoardInsetGlowPreset: (() -> Void)? = nil,
        tileSurfaceHaloPresetSnapshot: TileSurfaceHaloPresetSnapshot? = nil,
        tileSurfaceHaloPresetError: TileSurfaceHaloPresetError? = nil,
        onSelectTileSurfaceHaloStyle: ((TileSurfaceHaloStyle) -> Void)? = nil,
        onToggleTileSurfaceHaloAmplifyOnMerge: (() -> Void)? = nil,
        onToggleTileSurfaceHaloSoftenInReducedMotion: (() -> Void)? = nil,
        onResetTileSurfaceHaloPreset: (() -> Void)? = nil,
        tileSoftGlowPresetSnapshot: TileSoftGlowPresetSnapshot? = nil,
        tileSoftGlowPresetError: TileSoftGlowPresetError? = nil,
        onSelectTileSoftGlowStyle: ((TileSoftGlowStyle) -> Void)? = nil,
        onToggleTileSoftGlowBoostOnHighTile: (() -> Void)? = nil,
        onToggleTileSoftGlowSoftenInNightMode: (() -> Void)? = nil,
        onResetTileSoftGlowPreset: (() -> Void)? = nil,
        tileTopSheenPresetSnapshot: TileTopSheenPresetSnapshot? = nil,
        tileTopSheenPresetError: TileTopSheenPresetError? = nil,
        onSelectTileTopSheenStyle: ((TileTopSheenStyle) -> Void)? = nil,
        onToggleTileTopSheenTiltWithDeviceAngle: (() -> Void)? = nil,
        onToggleTileTopSheenSoftenInDarkMode: (() -> Void)? = nil,
        onResetTileTopSheenPreset: (() -> Void)? = nil,
        boardEdgeSheenPresetSnapshot: BoardEdgeSheenPresetSnapshot? = nil,
        boardEdgeSheenPresetError: BoardEdgeSheenPresetError? = nil,
        onSelectBoardEdgeSheenStyle: ((BoardEdgeSheenStyle) -> Void)? = nil,
        onToggleBoardEdgeSheenSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardEdgeSheenBoostOnCombo: (() -> Void)? = nil,
        onResetBoardEdgeSheenPreset: (() -> Void)? = nil,
        tileInnerTintPresetSnapshot: TileInnerTintPresetSnapshot? = nil,
        tileInnerTintPresetError: TileInnerTintPresetError? = nil,
        onSelectTileInnerTintStyle: ((TileInnerTintStyle) -> Void)? = nil,
        onToggleTileInnerTintBoostOnMerge: (() -> Void)? = nil,
        onToggleTileInnerTintSoftenInLightMode: (() -> Void)? = nil,
        onResetTileInnerTintPreset: (() -> Void)? = nil,
        boardOuterTintPresetSnapshot: BoardOuterTintPresetSnapshot? = nil,
        boardOuterTintPresetError: BoardOuterTintPresetError? = nil,
        onSelectBoardOuterTintStyle: ((BoardOuterTintStyle) -> Void)? = nil,
        onToggleBoardOuterTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardOuterTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardOuterTintPreset: (() -> Void)? = nil,
        tileFaceTintPresetSnapshot: TileFaceTintPresetSnapshot? = nil,
        tileFaceTintPresetError: TileFaceTintPresetError? = nil,
        onSelectTileFaceTintStyle: ((TileFaceTintStyle) -> Void)? = nil,
        onToggleTileFaceTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTileFaceTintMatchAccentColor: (() -> Void)? = nil,
        onResetTileFaceTintPreset: (() -> Void)? = nil,
        boardSubtleTintPresetSnapshot: BoardSubtleTintPresetSnapshot? = nil,
        boardSubtleTintPresetError: BoardSubtleTintPresetError? = nil,
        onSelectBoardSubtleTintStyle: ((BoardSubtleTintStyle) -> Void)? = nil,
        onToggleBoardSubtleTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardSubtleTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardSubtleTintPreset: (() -> Void)? = nil,
        tileEdgeTintPresetSnapshot: TileEdgeTintPresetSnapshot? = nil,
        tileEdgeTintPresetError: TileEdgeTintPresetError? = nil,
        onSelectTileEdgeTintStyle: ((TileEdgeTintStyle) -> Void)? = nil,
        onToggleTileEdgeTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTileEdgeTintMatchAccentColor: (() -> Void)? = nil,
        onResetTileEdgeTintPreset: (() -> Void)? = nil,
        boardEdgeTintPresetSnapshot: BoardEdgeTintPresetSnapshot? = nil,
        boardEdgeTintPresetError: BoardEdgeTintPresetError? = nil,
        onSelectBoardEdgeTintStyle: ((BoardEdgeTintStyle) -> Void)? = nil,
        onToggleBoardEdgeTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardEdgeTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardEdgeTintPreset: (() -> Void)? = nil,
        boardTopTintPresetSnapshot: BoardTopTintPresetSnapshot? = nil,
        boardTopTintPresetError: BoardTopTintPresetError? = nil,
        onSelectBoardTopTintStyle: ((BoardTopTintStyle) -> Void)? = nil,
        onToggleBoardTopTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardTopTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardTopTintPreset: (() -> Void)? = nil,
        tileTopTintPresetSnapshot: TileTopTintPresetSnapshot? = nil,
        tileTopTintPresetError: TileTopTintPresetError? = nil,
        onSelectTileTopTintStyle: ((TileTopTintStyle) -> Void)? = nil,
        onToggleTileTopTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTileTopTintMatchAccentColor: (() -> Void)? = nil,
        onResetTileTopTintPreset: (() -> Void)? = nil,
        boardBottomTintPresetSnapshot: BoardBottomTintPresetSnapshot? = nil,
        boardBottomTintPresetError: BoardBottomTintPresetError? = nil,
        onSelectBoardBottomTintStyle: ((BoardBottomTintStyle) -> Void)? = nil,
        onToggleBoardBottomTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardBottomTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardBottomTintPreset: (() -> Void)? = nil,
        tileBottomTintPresetSnapshot: TileBottomTintPresetSnapshot? = nil,
        tileBottomTintPresetError: TileBottomTintPresetError? = nil,
        onSelectTileBottomTintStyle: ((TileBottomTintStyle) -> Void)? = nil,
        onToggleTileBottomTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTileBottomTintMatchAccentColor: (() -> Void)? = nil,
        onResetTileBottomTintPreset: (() -> Void)? = nil,
        boardLeftTintPresetSnapshot: BoardLeftTintPresetSnapshot? = nil,
        boardLeftTintPresetError: BoardLeftTintPresetError? = nil,
        onSelectBoardLeftTintStyle: ((BoardLeftTintStyle) -> Void)? = nil,
        onToggleBoardLeftTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardLeftTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardLeftTintPreset: (() -> Void)? = nil,
        boardRightTintPresetSnapshot: BoardRightTintPresetSnapshot? = nil,
        boardRightTintPresetError: BoardRightTintPresetError? = nil,
        onSelectBoardRightTintStyle: ((BoardRightTintStyle) -> Void)? = nil,
        onToggleBoardRightTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardRightTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardRightTintPreset: (() -> Void)? = nil,
        tileRightTintPresetSnapshot: TileRightTintPresetSnapshot? = nil,
        tileRightTintPresetError: TileRightTintPresetError? = nil,
        onSelectTileRightTintStyle: ((TileRightTintStyle) -> Void)? = nil,
        onToggleTileRightTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTileRightTintMatchAccentColor: (() -> Void)? = nil,
        onResetTileRightTintPreset: (() -> Void)? = nil,
        tileLeftTintPresetSnapshot: TileLeftTintPresetSnapshot? = nil,
        tileLeftTintPresetError: TileLeftTintPresetError? = nil,
        onSelectTileLeftTintStyle: ((TileLeftTintStyle) -> Void)? = nil,
        onToggleTileLeftTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTileLeftTintMatchAccentColor: (() -> Void)? = nil,
        onResetTileLeftTintPreset: (() -> Void)? = nil,
        boardCenterTintPresetSnapshot: BoardCenterTintPresetSnapshot? = nil,
        boardCenterTintPresetError: BoardCenterTintPresetError? = nil,
        onSelectBoardCenterTintStyle: ((BoardCenterTintStyle) -> Void)? = nil,
        onToggleBoardCenterTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardCenterTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardCenterTintPreset: (() -> Void)? = nil,
        tileCenterTintPresetSnapshot: TileCenterTintPresetSnapshot? = nil,
        tileCenterTintPresetError: TileCenterTintPresetError? = nil,
        onSelectTileCenterTintStyle: ((TileCenterTintStyle) -> Void)? = nil,
        onToggleTileCenterTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTileCenterTintMatchAccentColor: (() -> Void)? = nil,
        onResetTileCenterTintPreset: (() -> Void)? = nil,
        boardInnerTintPresetSnapshot: BoardInnerTintPresetSnapshot? = nil,
        boardInnerTintPresetError: BoardInnerTintPresetError? = nil,
        onSelectBoardInnerTintStyle: ((BoardInnerTintStyle) -> Void)? = nil,
        onToggleBoardInnerTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardInnerTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardInnerTintPreset: (() -> Void)? = nil,
        boardBackTintPresetSnapshot: BoardBackTintPresetSnapshot? = nil,
        boardBackTintPresetError: BoardBackTintPresetError? = nil,
        onSelectBoardBackTintStyle: ((BoardBackTintStyle) -> Void)? = nil,
        onToggleBoardBackTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardBackTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardBackTintPreset: (() -> Void)? = nil,
        tileBackTintPresetSnapshot: TileBackTintPresetSnapshot? = nil,
        tileBackTintPresetError: TileBackTintPresetError? = nil,
        onSelectTileBackTintStyle: ((TileBackTintStyle) -> Void)? = nil,
        onToggleTileBackTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTileBackTintMatchAccentColor: (() -> Void)? = nil,
        onResetTileBackTintPreset: (() -> Void)? = nil,
        boardBaseTintPresetSnapshot: BoardBaseTintPresetSnapshot? = nil,
        boardBaseTintPresetError: BoardBaseTintPresetError? = nil,
        onSelectBoardBaseTintStyle: ((BoardBaseTintStyle) -> Void)? = nil,
        onToggleBoardBaseTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardBaseTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardBaseTintPreset: (() -> Void)? = nil,
        tileBaseTintPresetSnapshot: TileBaseTintPresetSnapshot? = nil,
        tileBaseTintPresetError: TileBaseTintPresetError? = nil,
        onSelectTileBaseTintStyle: ((TileBaseTintStyle) -> Void)? = nil,
        onToggleTileBaseTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTileBaseTintMatchAccentColor: (() -> Void)? = nil,
        onResetTileBaseTintPreset: (() -> Void)? = nil,
        boardSurfaceTintPresetSnapshot: BoardSurfaceTintPresetSnapshot? = nil,
        boardSurfaceTintPresetError: BoardSurfaceTintPresetError? = nil,
        onSelectBoardSurfaceTintStyle: ((BoardSurfaceTintStyle) -> Void)? = nil,
        onToggleBoardSurfaceTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoardSurfaceTintMatchAccentColor: (() -> Void)? = nil,
        onResetBoardSurfaceTintPreset: (() -> Void)? = nil,
        tileSurfaceTintPresetSnapshot: TileSurfaceTintPresetSnapshot? = nil,
        tileSurfaceTintPresetError: TileSurfaceTintPresetError? = nil,
        onSelectTileSurfaceTintStyle: ((TileSurfaceTintStyle) -> Void)? = nil,
        onToggleTileSurfaceTintSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTileSurfaceTintMatchAccentColor: (() -> Void)? = nil,
        onResetTileSurfaceTintPreset: (() -> Void)? = nil,
        statisticsSnapshot: GameStatisticsSnapshot? = nil,
        recentGames: [GameHistoryEntry]? = nil,
        selectedHistoryFilter: GameHistoryFilter = .all,
        selectedHistoryBoardSizeFilter: GameHistoryBoardSizeFilter = .all,
        selectedHistorySortOrder: GameHistorySortOrder = .newest,
        onSelectHistoryFilter: ((GameHistoryFilter) -> Void)? = nil,
        onSelectHistoryBoardSizeFilter: ((GameHistoryBoardSizeFilter) -> Void)? = nil,
        onSelectHistorySortOrder: ((GameHistorySortOrder) -> Void)? = nil,
        onResetHistoryFilters: (() -> Void)? = nil,
        lastSharedHistorySummaryText: String? = nil,
        onShareHistorySummary: ((String) -> Void)? = nil
    ) {
        self.state = state
        self.palette = palette
        self.onUndo = onUndo
        self.onReset = onReset
        self.onSelectSize = onSelectSize
        self.onHint = onHint
        self.dailyDateIdentifier = dailyDateIdentifier
        self.onShareResult = onShareResult
        self.onContinueEndless = onContinueEndless
        self.achievementSnapshot = achievementSnapshot
        self.milestoneSnapshot = milestoneSnapshot
        self.milestoneUnlockNotice = milestoneUnlockNotice
        self.onDismissMilestoneNotice = onDismissMilestoneNotice
        self.milestoneStoreError = milestoneStoreError
        self.onResetMilestones = onResetMilestones
        self.dailyPlayGoalSnapshot = dailyPlayGoalSnapshot
        self.dailyPlayGoalStoreError = dailyPlayGoalStoreError
        self.onResetDailyPlayGoal = onResetDailyPlayGoal
        self.coinWalletSnapshot = coinWalletSnapshot
        self.coinWalletError = coinWalletError
        self.onResetCoinWallet = onResetCoinWallet
        self.hintQuotaSnapshot = hintQuotaSnapshot
        self.hintQuotaCountdownSeconds = max(0, hintQuotaCountdownSeconds)
        self.hintQuotaError = hintQuotaError
        self.onResetHintQuota = onResetHintQuota
        self.powerUpSnapshot = powerUpSnapshot
        self.powerUpErrorMessage = powerUpErrorMessage
        self.onSelectPowerUp = onSelectPowerUp
        self.onResetPowerUps = onResetPowerUps
        self.weeklyLeaderboardSnapshot = weeklyLeaderboardSnapshot
        self.weeklyLeaderboardStoreError = weeklyLeaderboardStoreError
        self.onResetWeeklyLeaderboard = onResetWeeklyLeaderboard
        self.loginStreakSnapshot = loginStreakSnapshot
        self.loginStreakError = loginStreakError
        self.onClaimLoginStreak = onClaimLoginStreak
        self.onResetLoginStreak = onResetLoginStreak
        self.weeklyQuestSnapshot = weeklyQuestSnapshot
        self.weeklyQuestError = weeklyQuestError
        self.onClaimWeeklyQuest = onClaimWeeklyQuest
        self.onResetWeeklyQuests = onResetWeeklyQuests
        self.boardSkinSnapshot = boardSkinSnapshot
        self.boardSkinError = boardSkinError
        self.onSelectBoardSkin = onSelectBoardSkin
        self.onResetBoardSkins = onResetBoardSkins
        self.soundHapticsProfileSnapshot = soundHapticsProfileSnapshot
        self.soundHapticsProfileError = soundHapticsProfileError
        self.onSelectFeedbackPreset = onSelectFeedbackPreset
        self.onToggleFeedbackMute = onToggleFeedbackMute
        self.onResetSoundHapticsProfile = onResetSoundHapticsProfile
        self.moveUndoQuotaSnapshot = moveUndoQuotaSnapshot
        self.moveUndoQuotaError = moveUndoQuotaError
        self.onResetMoveUndoQuota = onResetMoveUndoQuota
        self.comboStreakSnapshot = comboStreakSnapshot
        self.comboStreakError = comboStreakError
        self.onResetComboStreak = onResetComboStreak
        self.playtimeSessionSnapshot = playtimeSessionSnapshot
        self.playtimeSessionError = playtimeSessionError
        self.onResetPlaytimeSession = onResetPlaytimeSession
        self.tilePaletteAccessibilitySnapshot = tilePaletteAccessibilitySnapshot
        self.tilePaletteAccessibilityError = tilePaletteAccessibilityError
        self.boardSnapshotGallerySnapshot = boardSnapshotGallerySnapshot
        self.boardSnapshotGalleryError = boardSnapshotGalleryError
        self.onResetBoardSnapshotGallery = onResetBoardSnapshotGallery
        self.tileLabelContrastPreference = tileLabelContrastPreference
        self.tileLabelContrastError = tileLabelContrastError
        self.dailyStreakShieldSnapshot = dailyStreakShieldSnapshot
        self.dailyStreakShieldError = dailyStreakShieldError
        self.onUseDailyStreakShield = onUseDailyStreakShield
        self.onResetDailyStreakShield = onResetDailyStreakShield
        self.moveReplayTimelineSnapshot = moveReplayTimelineSnapshot
        self.moveReplayTimelineError = moveReplayTimelineError
        self.onStepReplayBackward = onStepReplayBackward
        self.onToggleReplayPlayback = onToggleReplayPlayback
        self.onStepReplayForward = onStepReplayForward
        self.onResetMoveReplayTimeline = onResetMoveReplayTimeline
        self.gameOverInsightSnapshot = gameOverInsightSnapshot
        self.gameOverInsightError = gameOverInsightError
        self.onResetGameOverInsights = onResetGameOverInsights
        self.swipeSensitivitySnapshot = swipeSensitivitySnapshot
        self.swipeSensitivityError = swipeSensitivityError
        self.onSelectSwipeSensitivityPreset = onSelectSwipeSensitivityPreset
        self.onToggleSwipeDiagonalTolerance = onToggleSwipeDiagonalTolerance
        self.onResetSwipeSensitivity = onResetSwipeSensitivity
        self.onSelectTilePaletteMode = onSelectTilePaletteMode
        self.onToggleBoldTileLabels = onToggleBoldTileLabels
        self.onToggleReducedMotion = onToggleReducedTileMotion
        self.onResetTilePaletteAccessibility = onResetTilePaletteAccessibility
        self.quickPauseSnapshot = quickPauseSnapshot
        self.quickPauseError = quickPauseError
        self.onResumeGame = onResumeGame
        self.onResetQuickPause = onResetQuickPause
        self.tutorialOnboardingSnapshot = tutorialOnboardingSnapshot
        self.tutorialOnboardingError = tutorialOnboardingError
        self.onSkipTutorial = onSkipTutorial
        self.onRestartTutorial = onRestartTutorial
        self.sessionBookmarkSnapshot = sessionBookmarkSnapshot
        self.sessionBookmarkError = sessionBookmarkError
        self.onRemoveSessionBookmark = onRemoveSessionBookmark
        self.onResetSessionBookmarks = onResetSessionBookmarks
        self.movePaceSnapshot = movePaceSnapshot
        self.movePaceError = movePaceError
        self.onResetMovePace = onResetMovePace
        self.focusModeSnapshot = focusModeSnapshot
        self.focusModeError = focusModeError
        self.onSelectFocusModePreset = onSelectFocusModePreset
        self.onResetFocusMode = onResetFocusMode
        self.personalBestArchiveSnapshot = personalBestArchiveSnapshot
        self.personalBestArchiveError = personalBestArchiveError
        self.onResetPersonalBestArchive = onResetPersonalBestArchive
        self.warmupDrillSnapshot = warmupDrillSnapshot
        self.warmupDrillError = warmupDrillError
        self.onResetWarmupDrill = onResetWarmupDrill
        self.cornerAnchorSnapshot = cornerAnchorSnapshot
        self.cornerAnchorError = cornerAnchorError
        self.onSelectCornerAnchor = onSelectCornerAnchor
        self.onResetCornerAnchor = onResetCornerAnchor
        self.mergeEfficiencySnapshot = mergeEfficiencySnapshot
        self.mergeEfficiencyError = mergeEfficiencyError
        self.onResetMergeEfficiency = onResetMergeEfficiency
        self.tileGoalTargetSnapshot = tileGoalTargetSnapshot
        self.tileGoalTargetError = tileGoalTargetError
        self.onSelectTileGoalTarget = onSelectTileGoalTarget
        self.onResetTileGoalTarget = onResetTileGoalTarget
        self.restReminderSnapshot = restReminderSnapshot
        self.restReminderError = restReminderError
        self.onAcknowledgeRestReminderBreak = onAcknowledgeRestReminderBreak
        self.onResetRestReminder = onResetRestReminder
        self.boardPresetFavoritesSnapshot = boardPresetFavoritesSnapshot
        self.boardPresetFavoritesError = boardPresetFavoritesError
        self.onSelectBoardPresetFavorite = onSelectBoardPresetFavorite
        self.onResetBoardPresetFavorites = onResetBoardPresetFavorites
        self.endlessScoreGoalSnapshot = endlessScoreGoalSnapshot
        self.endlessScoreGoalError = endlessScoreGoalError
        self.onSelectEndlessScoreGoalTarget = onSelectEndlessScoreGoalTarget
        self.onResetEndlessScoreGoal = onResetEndlessScoreGoal
        self.undoStreakSnapshot = undoStreakSnapshot
        self.undoStreakError = undoStreakError
        self.onResetUndoStreak = onResetUndoStreak
        self.milestoneCelebrationSnapshot = milestoneCelebrationSnapshot
        self.milestoneCelebrationError = milestoneCelebrationError
        self.onDismissMilestoneCelebration = onDismissMilestoneCelebration
        self.onResetMilestoneCelebration = onResetMilestoneCelebration
        self.tileDiscoveryLogSnapshot = tileDiscoveryLogSnapshot
        self.tileDiscoveryLogError = tileDiscoveryLogError
        self.onResetTileDiscoveryLog = onResetTileDiscoveryLog
        self.sessionGoalChecklistSnapshot = sessionGoalChecklistSnapshot
        self.sessionGoalChecklistError = sessionGoalChecklistError
        self.onResetSessionGoalChecklist = onResetSessionGoalChecklist
        self.scoreTargetAlertSnapshot = scoreTargetAlertSnapshot
        self.scoreTargetAlertError = scoreTargetAlertError
        self.onDismissScoreTargetAlert = onDismissScoreTargetAlert
        self.onSelectScoreTarget = onSelectScoreTarget
        self.onResetScoreTargetAlert = onResetScoreTargetAlert
        self.comboBonusBannerSnapshot = comboBonusBannerSnapshot
        self.comboBonusBannerError = comboBonusBannerError
        self.onDismissComboBonusBanner = onDismissComboBonusBanner
        self.onResetComboBonusBanner = onResetComboBonusBanner
        self.dailyStreakFreezeSnapshot = dailyStreakFreezeSnapshot
        self.dailyStreakFreezeError = dailyStreakFreezeError
        self.dailyStreakFreezeCurrentDateKey = dailyStreakFreezeCurrentDateKey
        self.onUseDailyStreakFreeze = onUseDailyStreakFreeze
        self.onResetDailyStreakFreeze = onResetDailyStreakFreeze
        self.tileThemeFavoritesSnapshot = tileThemeFavoritesSnapshot
        self.tileThemeFavoritesError = tileThemeFavoritesError
        self.onSelectFavoriteTileTheme = onSelectFavoriteTileTheme
        self.onResetTileThemeFavorites = onResetTileThemeFavorites
        self.milestoneAudioCuePreferencesSnapshot = milestoneAudioCuePreferencesSnapshot
        self.milestoneAudioCuePreferencesError = milestoneAudioCuePreferencesError
        self.onToggleMilestoneAudioCueEnabled = onToggleMilestoneAudioCueEnabled
        self.onSelectMilestoneAudioCueStyle = onSelectMilestoneAudioCueStyle
        self.onSelectMilestoneAudioCueMinimumTile = onSelectMilestoneAudioCueMinimumTile
        self.onResetMilestoneAudioCuePreferences = onResetMilestoneAudioCuePreferences
        self.boardRotationHintSnapshot = boardRotationHintSnapshot
        self.boardRotationHintError = boardRotationHintError
        self.onDismissBoardRotationHint = onDismissBoardRotationHint
        self.onToggleBoardRotationHintEnabled = onToggleBoardRotationHintEnabled
        self.onSelectBoardRotationHintDirection = onSelectBoardRotationHintDirection
        self.onResetBoardRotationHint = onResetBoardRotationHint
        self.sessionTimerModeSnapshot = sessionTimerModeSnapshot
        self.sessionTimerModeError = sessionTimerModeError
        self.onSelectSessionTimerStyle = onSelectSessionTimerStyle
        self.onSelectSessionTimerCountdownMinutes = onSelectSessionTimerCountdownMinutes
        self.onToggleSessionTimerShowSeconds = onToggleSessionTimerShowSeconds
        self.onResetSessionTimerMode = onResetSessionTimerMode
        self.quickRestartGuardSnapshot = quickRestartGuardSnapshot
        self.quickRestartGuardError = quickRestartGuardError
        self.onToggleQuickRestartGuardEnabled = onToggleQuickRestartGuardEnabled
        self.onSelectQuickRestartGuardThreshold = onSelectQuickRestartGuardThreshold
        self.onResetQuickRestartGuard = onResetQuickRestartGuard
        self.mergeChainGoalSnapshot = mergeChainGoalSnapshot
        self.mergeChainGoalError = mergeChainGoalError
        self.onToggleMergeChainGoalEnabled = onToggleMergeChainGoalEnabled
        self.onSelectMergeChainGoalTarget = onSelectMergeChainGoalTarget
        self.onResetMergeChainGoal = onResetMergeChainGoal
        self.boardContrastPresetSnapshot = boardContrastPresetSnapshot
        self.boardContrastPresetError = boardContrastPresetError
        self.onSelectBoardContrastLevel = onSelectBoardContrastLevel
        self.onToggleBoardContrastBoldLabels = onToggleBoardContrastBoldLabels
        self.onToggleBoardContrastOutlineEmptyCells = onToggleBoardContrastOutlineEmptyCells
        self.onResetBoardContrastPreset = onResetBoardContrastPreset
        self.touchTargetSizePreferenceSnapshot = touchTargetSizePreferenceSnapshot
        self.touchTargetSizePreferenceError = touchTargetSizePreferenceError
        self.onSelectTouchTargetSizeOption = onSelectTouchTargetSizeOption
        self.onToggleTouchTargetExpandMargins = onToggleTouchTargetExpandMargins
        self.onResetTouchTargetSizePreference = onResetTouchTargetSizePreference
        self.scorePopupStyleSnapshot = scorePopupStyleSnapshot
        self.scorePopupStyleError = scorePopupStyleError
        self.onSelectScorePopupStyle = onSelectScorePopupStyle
        self.onSelectScorePopupMinimumPoints = onSelectScorePopupMinimumPoints
        self.onToggleScorePopupPlusSign = onToggleScorePopupPlusSign
        self.onResetScorePopupStyle = onResetScorePopupStyle
        self.autoSaveIntervalPreferenceSnapshot = autoSaveIntervalPreferenceSnapshot
        self.autoSaveIntervalPreferenceError = autoSaveIntervalPreferenceError
        self.onSelectAutoSaveInterval = onSelectAutoSaveInterval
        self.onToggleAutoSaveOnBackground = onToggleAutoSaveOnBackground
        self.onResetAutoSaveIntervalPreference = onResetAutoSaveIntervalPreference
        self.keyboardShortcutHintBannerSnapshot = keyboardShortcutHintBannerSnapshot
        self.keyboardShortcutHintBannerError = keyboardShortcutHintBannerError
        self.onSelectKeyboardShortcutHintLayout = onSelectKeyboardShortcutHintLayout
        self.onDismissKeyboardShortcutHintBanner = onDismissKeyboardShortcutHintBanner
        self.onShowKeyboardShortcutHintBanner = onShowKeyboardShortcutHintBanner
        self.onResetKeyboardShortcutHintBanner = onResetKeyboardShortcutHintBanner
        self.idleReminderBannerSnapshot = idleReminderBannerSnapshot
        self.idleReminderBannerError = idleReminderBannerError
        self.onToggleIdleReminderBannerEnabled = onToggleIdleReminderBannerEnabled
        self.onSelectIdleReminderBannerDelay = onSelectIdleReminderBannerDelay
        self.onResetIdleReminderBanner = onResetIdleReminderBanner
        self.tileSpawnAnimationPresetSnapshot = tileSpawnAnimationPresetSnapshot
        self.tileSpawnAnimationPresetError = tileSpawnAnimationPresetError
        self.onSelectTileSpawnAnimationStyle = onSelectTileSpawnAnimationStyle
        self.onSelectTileSpawnAnimationDuration = onSelectTileSpawnAnimationDuration
        self.onToggleTileSpawnAnimationReduceMotion = onToggleTileSpawnAnimationReduceMotion
        self.onResetTileSpawnAnimationPreset = onResetTileSpawnAnimationPreset
        self.undoConfirmGuardSnapshot = undoConfirmGuardSnapshot
        self.undoConfirmGuardError = undoConfirmGuardError
        self.onToggleUndoConfirmGuardEnabled = onToggleUndoConfirmGuardEnabled
        self.onSelectUndoConfirmGuardThreshold = onSelectUndoConfirmGuardThreshold
        self.onToggleUndoConfirmGuardFirstUndo = onToggleUndoConfirmGuardFirstUndo
        self.onResetUndoConfirmGuard = onResetUndoConfirmGuard
        self.gridLineOpacityPresetSnapshot = gridLineOpacityPresetSnapshot
        self.gridLineOpacityPresetError = gridLineOpacityPresetError
        self.onSelectGridLineOpacityLevel = onSelectGridLineOpacityLevel
        self.onToggleGridLineCornerGuideDots = onToggleGridLineCornerGuideDots
        self.onToggleGridLineThickerOuterBorder = onToggleGridLineThickerOuterBorder
        self.onResetGridLineOpacityPreset = onResetGridLineOpacityPreset
        self.movePreviewHighlightSnapshot = movePreviewHighlightSnapshot
        self.movePreviewHighlightError = movePreviewHighlightError
        self.onSelectMovePreviewIntensity = onSelectMovePreviewIntensity
        self.onToggleMovePreviewMergeTargets = onToggleMovePreviewMergeTargets
        self.onToggleMovePreviewEmptyDestinations = onToggleMovePreviewEmptyDestinations
        self.onResetMovePreviewHighlight = onResetMovePreviewHighlight
        self.cornerBadgeStyleSnapshot = cornerBadgeStyleSnapshot
        self.cornerBadgeStyleError = cornerBadgeStyleError
        self.onSelectCornerBadgeVariant = onSelectCornerBadgeVariant
        self.onToggleCornerBadgeMultiplierText = onToggleCornerBadgeMultiplierText
        self.onToggleCornerBadgePulseOnNewBest = onToggleCornerBadgePulseOnNewBest
        self.onResetCornerBadgeStyle = onResetCornerBadgeStyle
        self.hapticPatternPresetSnapshot = hapticPatternPresetSnapshot
        self.hapticPatternPresetError = hapticPatternPresetError
        self.onSelectHapticPatternProfile = onSelectHapticPatternProfile
        self.onToggleHapticPatternMerge = onToggleHapticPatternMerge
        self.onToggleHapticPatternBoundaryBump = onToggleHapticPatternBoundaryBump
        self.onResetHapticPatternPreset = onResetHapticPatternPreset
        self.highScoreBannerStyleSnapshot = highScoreBannerStyleSnapshot
        self.highScoreBannerStyleError = highScoreBannerStyleError
        self.onSelectHighScoreBannerVariant = onSelectHighScoreBannerVariant
        self.onToggleHighScoreBannerDeltaPoints = onToggleHighScoreBannerDeltaPoints
        self.onSelectHighScoreBannerAutoDismissSeconds = onSelectHighScoreBannerAutoDismissSeconds
        self.onResetHighScoreBannerStyle = onResetHighScoreBannerStyle
        self.gestureDeadzonePresetSnapshot = gestureDeadzonePresetSnapshot
        self.gestureDeadzonePresetError = gestureDeadzonePresetError
        self.onSelectGestureDeadzoneDistance = onSelectGestureDeadzoneDistance
        self.onToggleGestureDeadzoneDirectionalLock = onToggleGestureDeadzoneDirectionalLock
        self.onToggleGestureDeadzoneIgnoreEdgeSwipes = onToggleGestureDeadzoneIgnoreEdgeSwipes
        self.onResetGestureDeadzonePreset = onResetGestureDeadzonePreset
        self.comboGlowStyleSnapshot = comboGlowStyleSnapshot
        self.comboGlowStyleError = comboGlowStyleError
        self.onSelectComboGlowMode = onSelectComboGlowMode
        self.onSelectComboGlowMinimumComboCount = onSelectComboGlowMinimumComboCount
        self.onToggleComboGlowPulseWithSound = onToggleComboGlowPulseWithSound
        self.onResetComboGlowStyle = onResetComboGlowStyle
        self.pauseOverlayStyleSnapshot = pauseOverlayStyleSnapshot
        self.pauseOverlayStyleError = pauseOverlayStyleError
        self.onSelectPauseOverlayBackdrop = onSelectPauseOverlayBackdrop
        self.onTogglePauseOverlayHideBoardTiles = onTogglePauseOverlayHideBoardTiles
        self.onTogglePauseOverlayShowSessionSummary = onTogglePauseOverlayShowSessionSummary
        self.onResetPauseOverlayStyle = onResetPauseOverlayStyle
        self.moveHistoryDensitySnapshot = moveHistoryDensitySnapshot
        self.moveHistoryDensityError = moveHistoryDensityError
        self.onSelectMoveHistoryLayoutMode = onSelectMoveHistoryLayoutMode
        self.onSelectMoveHistoryMaxEntries = onSelectMoveHistoryMaxEntries
        self.onToggleMoveHistoryDirectionArrows = onToggleMoveHistoryDirectionArrows
        self.onResetMoveHistoryDensity = onResetMoveHistoryDensity
        self.tileShadowDepthSnapshot = tileShadowDepthSnapshot
        self.tileShadowDepthError = tileShadowDepthError
        self.onSelectTileShadowLevel = onSelectTileShadowLevel
        self.onToggleTileShadowBoostHighValueTiles = onToggleTileShadowBoostHighValueTiles
        self.onToggleTileShadowSoftenInDarkMode = onToggleTileShadowSoftenInDarkMode
        self.onResetTileShadowDepth = onResetTileShadowDepth
        self.boardPaddingPresetSnapshot = boardPaddingPresetSnapshot
        self.boardPaddingPresetError = boardPaddingPresetError
        self.onSelectBoardPaddingOption = onSelectBoardPaddingOption
        self.onToggleBoardPaddingCenterVertically = onToggleBoardPaddingCenterVertically
        self.onToggleBoardPaddingCompactInLandscape = onToggleBoardPaddingCompactInLandscape
        self.onResetBoardPaddingPreset = onResetBoardPaddingPreset
        self.tileCornerRadiusPresetSnapshot = tileCornerRadiusPresetSnapshot
        self.tileCornerRadiusPresetError = tileCornerRadiusPresetError
        self.onSelectTileCornerRadiusOption = onSelectTileCornerRadiusOption
        self.onToggleTileCornerRadiusScaleWithTileSize = onToggleTileCornerRadiusScaleWithTileSize
        self.onToggleTileCornerRadiusMatchBoardCorner = onToggleTileCornerRadiusMatchBoardCorner
        self.onResetTileCornerRadiusPreset = onResetTileCornerRadiusPreset
        self.boardBackgroundTexturePresetSnapshot = boardBackgroundTexturePresetSnapshot
        self.boardBackgroundTexturePresetError = boardBackgroundTexturePresetError
        self.onSelectBoardBackgroundTexture = onSelectBoardBackgroundTexture
        self.onToggleBoardBackgroundHighContrastSoftening = onToggleBoardBackgroundHighContrastSoftening
        self.onToggleBoardBackgroundMatchSystemAppearance = onToggleBoardBackgroundMatchSystemAppearance
        self.onResetBoardBackgroundTexturePreset = onResetBoardBackgroundTexturePreset
        self.moveSoundPitchPresetSnapshot = moveSoundPitchPresetSnapshot
        self.moveSoundPitchPresetError = moveSoundPitchPresetError
        self.onSelectMoveSoundPitchScale = onSelectMoveSoundPitchScale
        self.onToggleMoveSoundPitchScaleWithCombo = onToggleMoveSoundPitchScaleWithCombo
        self.onToggleMoveSoundPitchRespectSilentMode = onToggleMoveSoundPitchRespectSilentMode
        self.onResetMoveSoundPitchPreset = onResetMoveSoundPitchPreset
        self.tileFontWeightPresetSnapshot = tileFontWeightPresetSnapshot
        self.tileFontWeightPresetError = tileFontWeightPresetError
        self.onSelectTileFontWeight = onSelectTileFontWeight
        self.onToggleTileFontWeightAutoShrinkLargeValues = onToggleTileFontWeightAutoShrinkLargeValues
        self.onToggleTileFontWeightTabularDigits = onToggleTileFontWeightTabularDigits
        self.onResetTileFontWeightPreset = onResetTileFontWeightPreset
        self.swipeTrailStylePresetSnapshot = swipeTrailStylePresetSnapshot
        self.swipeTrailStylePresetError = swipeTrailStylePresetError
        self.onSelectSwipeTrailStyle = onSelectSwipeTrailStyle
        self.onToggleSwipeTrailScaleWithVelocity = onToggleSwipeTrailScaleWithVelocity
        self.onToggleSwipeTrailFadeOnRelease = onToggleSwipeTrailFadeOnRelease
        self.onResetSwipeTrailStylePreset = onResetSwipeTrailStylePreset
        self.boardGlowFramePresetSnapshot = boardGlowFramePresetSnapshot
        self.boardGlowFramePresetError = boardGlowFramePresetError
        self.onSelectBoardGlowFrameStyle = onSelectBoardGlowFrameStyle
        self.onToggleBoardGlowFramePulseOnCombo = onToggleBoardGlowFramePulseOnCombo
        self.onToggleBoardGlowFrameDimInLowPowerMode = onToggleBoardGlowFrameDimInLowPowerMode
        self.onResetBoardGlowFramePreset = onResetBoardGlowFramePreset
        self.tilePopEffectPresetSnapshot = tilePopEffectPresetSnapshot
        self.tilePopEffectPresetError = tilePopEffectPresetError
        self.onSelectTilePopEffect = onSelectTilePopEffect
        self.onToggleTilePopEffectScaleWithCombo = onToggleTilePopEffectScaleWithCombo
        self.onToggleTilePopEffectRespectReduceMotion = onToggleTilePopEffectRespectReduceMotion
        self.onResetTilePopEffectPreset = onResetTilePopEffectPreset
        self.victoryConfettiPresetSnapshot = victoryConfettiPresetSnapshot
        self.victoryConfettiPresetError = victoryConfettiPresetError
        self.onSelectVictoryConfettiStyle = onSelectVictoryConfettiStyle
        self.onToggleVictoryConfettiReduceInLowPowerMode = onToggleVictoryConfettiReduceInLowPowerMode
        self.onToggleVictoryConfettiRespectReduceMotion = onToggleVictoryConfettiRespectReduceMotion
        self.onResetVictoryConfettiPreset = onResetVictoryConfettiPreset
        self.boardGridStylePresetSnapshot = boardGridStylePresetSnapshot
        self.boardGridStylePresetError = boardGridStylePresetError
        self.onSelectBoardGridStyle = onSelectBoardGridStyle
        self.onToggleBoardGridScaleWithBoardSize = onToggleBoardGridScaleWithBoardSize
        self.onToggleBoardGridBoostContrastInDarkMode = onToggleBoardGridBoostContrastInDarkMode
        self.onResetBoardGridStylePreset = onResetBoardGridStylePreset
        self.scoreMilestoneAlertPresetSnapshot = scoreMilestoneAlertPresetSnapshot
        self.scoreMilestoneAlertPresetError = scoreMilestoneAlertPresetError
        self.onSelectScoreMilestoneAlertStyle = onSelectScoreMilestoneAlertStyle
        self.onToggleScoreMilestoneAlertRespectDoNotDisturb = onToggleScoreMilestoneAlertRespectDoNotDisturb
        self.onToggleScoreMilestoneAlertBoostHighContrast = onToggleScoreMilestoneAlertBoostHighContrast
        self.onResetScoreMilestoneAlertPreset = onResetScoreMilestoneAlertPreset
        self.turnHintDelayPresetSnapshot = turnHintDelayPresetSnapshot
        self.turnHintDelayPresetError = turnHintDelayPresetError
        self.onSelectTurnHintDelayPreset = onSelectTurnHintDelayPreset
        self.onToggleTurnHintDelayShortenForBeginners = onToggleTurnHintDelayShortenForBeginners
        self.onToggleTurnHintDelayPauseWhenIdleOverLimit = onToggleTurnHintDelayPauseWhenIdleOverLimit
        self.onResetTurnHintDelayPreset = onResetTurnHintDelayPreset
        self.tileLabelFormatPresetSnapshot = tileLabelFormatPresetSnapshot
        self.tileLabelFormatPresetError = tileLabelFormatPresetError
        self.onSelectTileLabelFormat = onSelectTileLabelFormat
        self.onToggleTileLabelFormatUppercaseSuffix = onToggleTileLabelFormatUppercaseSuffix
        self.onToggleTileLabelFormatShowBasePrefix = onToggleTileLabelFormatShowBasePrefix
        self.onResetTileLabelFormatPreset = onResetTileLabelFormatPreset
        self.mergeStreakBannerPresetSnapshot = mergeStreakBannerPresetSnapshot
        self.mergeStreakBannerPresetError = mergeStreakBannerPresetError
        self.onSelectMergeStreakBannerStyle = onSelectMergeStreakBannerStyle
        self.onToggleMergeStreakBannerShowMultiplierBadge = onToggleMergeStreakBannerShowMultiplierBadge
        self.onToggleMergeStreakBannerKeepVisibleDuringCombo = onToggleMergeStreakBannerKeepVisibleDuringCombo
        self.onResetMergeStreakBannerPreset = onResetMergeStreakBannerPreset
        self.gameOverSummaryStylePresetSnapshot = gameOverSummaryStylePresetSnapshot
        self.gameOverSummaryStylePresetError = gameOverSummaryStylePresetError
        self.onSelectGameOverSummaryStyle = onSelectGameOverSummaryStyle
        self.onToggleGameOverSummaryBoostHighContrast = onToggleGameOverSummaryBoostHighContrast
        self.onToggleGameOverSummaryIncludeShareBadge = onToggleGameOverSummaryIncludeShareBadge
        self.onResetGameOverSummaryStylePreset = onResetGameOverSummaryStylePreset
        self.tileShimmerEffectPresetSnapshot = tileShimmerEffectPresetSnapshot
        self.tileShimmerEffectPresetError = tileShimmerEffectPresetError
        self.onSelectTileShimmerEffectStyle = onSelectTileShimmerEffectStyle
        self.onToggleTileShimmerPauseForReduceMotion = onToggleTileShimmerPauseForReduceMotion
        self.onToggleTileShimmerHighlightMergedOnly = onToggleTileShimmerHighlightMergedOnly
        self.onResetTileShimmerEffectPreset = onResetTileShimmerEffectPreset
        self.boardBorderStylePresetSnapshot = boardBorderStylePresetSnapshot
        self.boardBorderStylePresetError = boardBorderStylePresetError
        self.onSelectBoardBorderStyle = onSelectBoardBorderStyle
        self.onToggleBoardBorderAdaptToHighContrast = onToggleBoardBorderAdaptToHighContrast
        self.onToggleBoardBorderMatchBoardThemeTint = onToggleBoardBorderMatchBoardThemeTint
        self.onResetBoardBorderStylePreset = onResetBoardBorderStylePreset
        self.tileElevationShadowPresetSnapshot = tileElevationShadowPresetSnapshot
        self.tileElevationShadowPresetError = tileElevationShadowPresetError
        self.onSelectTileElevationShadowDepth = onSelectTileElevationShadowDepth
        self.onToggleTileElevationShadowFlattenInDarkMode = onToggleTileElevationShadowFlattenInDarkMode
        self.onToggleTileElevationShadowEmphasizeHighValueTiles = onToggleTileElevationShadowEmphasizeHighValueTiles
        self.onResetTileElevationShadowPreset = onResetTileElevationShadowPreset
        self.scoreBadgeLayoutPresetSnapshot = scoreBadgeLayoutPresetSnapshot
        self.scoreBadgeLayoutPresetError = scoreBadgeLayoutPresetError
        self.onSelectScoreBadgeLayout = onSelectScoreBadgeLayout
        self.onToggleScoreBadgeShowBestDelta = onToggleScoreBadgeShowBestDelta
        self.onToggleScoreBadgeAlignNumbersTrailing = onToggleScoreBadgeAlignNumbersTrailing
        self.onResetScoreBadgeLayoutPreset = onResetScoreBadgeLayoutPreset
        self.undoButtonPlacementPresetSnapshot = undoButtonPlacementPresetSnapshot
        self.undoButtonPlacementPresetError = undoButtonPlacementPresetError
        self.onSelectUndoButtonPlacement = onSelectUndoButtonPlacement
        self.onToggleUndoButtonShowRemainingCountBadge = onToggleUndoButtonShowRemainingCountBadge
        self.onToggleUndoButtonConfirmInBottomBar = onToggleUndoButtonConfirmInBottomBar
        self.onResetUndoButtonPlacementPreset = onResetUndoButtonPlacementPreset
        self.moveCounterStylePresetSnapshot = moveCounterStylePresetSnapshot
        self.moveCounterStylePresetError = moveCounterStylePresetError
        self.onSelectMoveCounterStyle = onSelectMoveCounterStyle
        self.onToggleMoveCounterShowMovesPerMinute = onToggleMoveCounterShowMovesPerMinute
        self.onToggleMoveCounterHighlightLowMoves = onToggleMoveCounterHighlightLowMoves
        self.onResetMoveCounterStylePreset = onResetMoveCounterStylePreset
        self.boardPaddingDensityPresetSnapshot = boardPaddingDensityPresetSnapshot
        self.boardPaddingDensityPresetError = boardPaddingDensityPresetError
        self.onSelectBoardPaddingDensity = onSelectBoardPaddingDensity
        self.onToggleBoardPaddingCompactOnSmallScreens = onToggleBoardPaddingCompactOnSmallScreens
        self.onToggleBoardPaddingMirrorInnerSpacing = onToggleBoardPaddingMirrorInnerSpacing
        self.onResetBoardPaddingDensityPreset = onResetBoardPaddingDensityPreset
        self.boardThemeAccentPresetSnapshot = boardThemeAccentPresetSnapshot
        self.boardThemeAccentPresetError = boardThemeAccentPresetError
        self.onSelectBoardThemeAccent = onSelectBoardThemeAccent
        self.onToggleBoardThemeSyncButtonsWithAccent = onToggleBoardThemeSyncButtonsWithAccent
        self.onToggleBoardThemeBoostContrastInDarkMode = onToggleBoardThemeBoostContrastInDarkMode
        self.onResetBoardThemeAccentPreset = onResetBoardThemeAccentPreset
        self.boardBackdropBlurPresetSnapshot = boardBackdropBlurPresetSnapshot
        self.boardBackdropBlurPresetError = boardBackdropBlurPresetError
        self.onSelectBoardBackdropBlurStyle = onSelectBoardBackdropBlurStyle
        self.onToggleBoardBackdropBlurRespectReduceTransparency = onToggleBoardBackdropBlurRespectReduceTransparency
        self.onToggleBoardBackdropBlurTintWithThemeColor = onToggleBoardBackdropBlurTintWithThemeColor
        self.onResetBoardBackdropBlurPreset = onResetBoardBackdropBlurPreset
        self.boardGridGapPresetSnapshot = boardGridGapPresetSnapshot
        self.boardGridGapPresetError = boardGridGapPresetError
        self.onSelectBoardGridGap = onSelectBoardGridGap
        self.onToggleBoardGridGapScaleForLargeBoards = onToggleBoardGridGapScaleForLargeBoards
        self.onToggleBoardGridGapMatchOuterPadding = onToggleBoardGridGapMatchOuterPadding
        self.onResetBoardGridGapPreset = onResetBoardGridGapPreset
        self.tileSwipeTrailPresetSnapshot = tileSwipeTrailPresetSnapshot
        self.tileSwipeTrailPresetError = tileSwipeTrailPresetError
        self.onSelectTileSwipeTrailStyle = onSelectTileSwipeTrailStyle
        self.onToggleTileSwipeTrailRespectReduceMotion = onToggleTileSwipeTrailRespectReduceMotion
        self.onToggleTileSwipeTrailFadeOnMerge = onToggleTileSwipeTrailFadeOnMerge
        self.onResetTileSwipeTrailPreset = onResetTileSwipeTrailPreset
        self.tileMergePulsePresetSnapshot = tileMergePulsePresetSnapshot
        self.tileMergePulsePresetError = tileMergePulsePresetError
        self.onSelectTileMergePulseStyle = onSelectTileMergePulseStyle
        self.onToggleTileMergePulseRespectReduceMotion = onToggleTileMergePulseRespectReduceMotion
        self.onToggleTileMergePulseEmphasizeHighValueMerges = onToggleTileMergePulseEmphasizeHighValueMerges
        self.onResetTileMergePulsePreset = onResetTileMergePulsePreset
        self.boardCornerStylePresetSnapshot = boardCornerStylePresetSnapshot
        self.boardCornerStylePresetError = boardCornerStylePresetError
        self.onSelectBoardCornerStyle = onSelectBoardCornerStyle
        self.onToggleBoardCornerContinuousCurve = onToggleBoardCornerContinuousCurve
        self.onToggleBoardCornerSyncWithTileCorners = onToggleBoardCornerSyncWithTileCorners
        self.onResetBoardCornerStylePreset = onResetBoardCornerStylePreset
        self.boardDropShadowPresetSnapshot = boardDropShadowPresetSnapshot
        self.boardDropShadowPresetError = boardDropShadowPresetError
        self.onSelectBoardDropShadowDepth = onSelectBoardDropShadowDepth
        self.onToggleBoardDropShadowSoftenInDarkMode = onToggleBoardDropShadowSoftenInDarkMode
        self.onToggleBoardDropShadowTintWithBoardTheme = onToggleBoardDropShadowTintWithBoardTheme
        self.onResetBoardDropShadowPreset = onResetBoardDropShadowPreset
        self.boardInnerHighlightPresetSnapshot = boardInnerHighlightPresetSnapshot
        self.boardInnerHighlightPresetError = boardInnerHighlightPresetError
        self.onSelectBoardInnerHighlightStyle = onSelectBoardInnerHighlightStyle
        self.onToggleBoardInnerHighlightSoftenInDarkMode = onToggleBoardInnerHighlightSoftenInDarkMode
        self.onToggleBoardInnerHighlightTopEdgeOnly = onToggleBoardInnerHighlightTopEdgeOnly
        self.onResetBoardInnerHighlightPreset = onResetBoardInnerHighlightPreset
        self.tileLabelWeightPresetSnapshot = tileLabelWeightPresetSnapshot
        self.tileLabelWeightPresetError = tileLabelWeightPresetError
        self.onSelectTileLabelWeight = onSelectTileLabelWeight
        self.onToggleTileLabelWeightRespectLegibilitySetting = onToggleTileLabelWeightRespectLegibilitySetting
        self.onToggleTileLabelWeightLightenHighValueTiles = onToggleTileLabelWeightLightenHighValueTiles
        self.onResetTileLabelWeightPreset = onResetTileLabelWeightPreset
        self.boardSurfaceTexturePresetSnapshot = boardSurfaceTexturePresetSnapshot
        self.boardSurfaceTexturePresetError = boardSurfaceTexturePresetError
        self.onSelectBoardSurfaceTexture = onSelectBoardSurfaceTexture
        self.onToggleBoardSurfaceTextureReduceInLowPowerMode = onToggleBoardSurfaceTextureReduceInLowPowerMode
        self.onToggleBoardSurfaceTextureSubtleInDarkMode = onToggleBoardSurfaceTextureSubtleInDarkMode
        self.onResetBoardSurfaceTexturePreset = onResetBoardSurfaceTexturePreset
        self.boardFrameThicknessPresetSnapshot = boardFrameThicknessPresetSnapshot
        self.boardFrameThicknessPresetError = boardFrameThicknessPresetError
        self.onSelectBoardFrameThickness = onSelectBoardFrameThickness
        self.onToggleBoardFrameThicknessAdaptForCompactWidth = onToggleBoardFrameThicknessAdaptForCompactWidth
        self.onToggleBoardFrameThicknessHighContrastStroke = onToggleBoardFrameThicknessHighContrastStroke
        self.onResetBoardFrameThicknessPreset = onResetBoardFrameThicknessPreset
        self.boardCornerAccentPresetSnapshot = boardCornerAccentPresetSnapshot
        self.boardCornerAccentPresetError = boardCornerAccentPresetError
        self.onSelectBoardCornerAccentStyle = onSelectBoardCornerAccentStyle
        self.onToggleBoardCornerAccentTintWithTheme = onToggleBoardCornerAccentTintWithTheme
        self.onToggleBoardCornerAccentEmphasizeOnHighScore = onToggleBoardCornerAccentEmphasizeOnHighScore
        self.onResetBoardCornerAccentPreset = onResetBoardCornerAccentPreset
        self.tileBorderGlowPresetSnapshot = tileBorderGlowPresetSnapshot
        self.tileBorderGlowPresetError = tileBorderGlowPresetError
        self.onSelectTileBorderGlowLevel = onSelectTileBorderGlowLevel
        self.onToggleTileBorderGlowOnlyHighValueTiles = onToggleTileBorderGlowOnlyHighValueTiles
        self.onToggleTileBorderGlowPulseOnMerge = onToggleTileBorderGlowPulseOnMerge
        self.onResetTileBorderGlowPreset = onResetTileBorderGlowPreset
        self.tileInnerBevelPresetSnapshot = tileInnerBevelPresetSnapshot
        self.tileInnerBevelPresetError = tileInnerBevelPresetError
        self.onSelectTileInnerBevelDepth = onSelectTileInnerBevelDepth
        self.onToggleTileInnerBevelFlipInDarkMode = onToggleTileInnerBevelFlipInDarkMode
        self.onToggleTileInnerBevelSoftenLowValueTiles = onToggleTileInnerBevelSoftenLowValueTiles
        self.onResetTileInnerBevelPreset = onResetTileInnerBevelPreset
        self.boardBackdropPatternPresetSnapshot = boardBackdropPatternPresetSnapshot
        self.boardBackdropPatternPresetError = boardBackdropPatternPresetError
        self.onSelectBoardBackdropPattern = onSelectBoardBackdropPattern
        self.onToggleBoardBackdropPatternHideInLowPowerMode = onToggleBoardBackdropPatternHideInLowPowerMode
        self.onToggleBoardBackdropPatternDimBehindTiles = onToggleBoardBackdropPatternDimBehindTiles
        self.onResetBoardBackdropPatternPreset = onResetBoardBackdropPatternPreset
        self.tileCornerGlossPresetSnapshot = tileCornerGlossPresetSnapshot
        self.tileCornerGlossPresetError = tileCornerGlossPresetError
        self.onSelectTileCornerGlossStyle = onSelectTileCornerGlossStyle
        self.onToggleTileCornerGlossReduceInDarkMode = onToggleTileCornerGlossReduceInDarkMode
        self.onToggleTileCornerGlossHighlightTopCornerOnly = onToggleTileCornerGlossHighlightTopCornerOnly
        self.onResetTileCornerGlossPreset = onResetTileCornerGlossPreset
        self.boardOuterRimPresetSnapshot = boardOuterRimPresetSnapshot
        self.boardOuterRimPresetError = boardOuterRimPresetError
        self.onSelectBoardOuterRimStyle = onSelectBoardOuterRimStyle
        self.onToggleBoardOuterRimScaleForCompactWidth = onToggleBoardOuterRimScaleForCompactWidth
        self.onToggleBoardOuterRimAccentuateInFocusMode = onToggleBoardOuterRimAccentuateInFocusMode
        self.onResetBoardOuterRimPreset = onResetBoardOuterRimPreset
        self.tileEdgeHighlightPresetSnapshot = tileEdgeHighlightPresetSnapshot
        self.tileEdgeHighlightPresetError = tileEdgeHighlightPresetError
        self.onSelectTileEdgeHighlightStyle = onSelectTileEdgeHighlightStyle
        self.onToggleTileEdgeHighlightDimInDarkMode = onToggleTileEdgeHighlightDimInDarkMode
        self.onToggleTileEdgeHighlightTopAndLeadingOnly = onToggleTileEdgeHighlightTopAndLeadingOnly
        self.onResetTileEdgeHighlightPreset = onResetTileEdgeHighlightPreset
        self.boardTintOverlayPresetSnapshot = boardTintOverlayPresetSnapshot
        self.boardTintOverlayPresetError = boardTintOverlayPresetError
        self.onSelectBoardTintOverlayStrength = onSelectBoardTintOverlayStrength
        self.onToggleBoardTintOverlayFollowSystemAppearance = onToggleBoardTintOverlayFollowSystemAppearance
        self.onToggleBoardTintOverlayPauseWhenGameOver = onToggleBoardTintOverlayPauseWhenGameOver
        self.onResetBoardTintOverlayPreset = onResetBoardTintOverlayPreset
        self.tileNumberOutlinePresetSnapshot = tileNumberOutlinePresetSnapshot
        self.tileNumberOutlinePresetError = tileNumberOutlinePresetError
        self.onSelectTileNumberOutlineWidth = onSelectTileNumberOutlineWidth
        self.onToggleTileNumberOutlineHighContrastOnly = onToggleTileNumberOutlineHighContrastOnly
        self.onToggleTileNumberOutlineDarkModeBoost = onToggleTileNumberOutlineDarkModeBoost
        self.onResetTileNumberOutlinePreset = onResetTileNumberOutlinePreset
        self.boardInnerBevelPresetSnapshot = boardInnerBevelPresetSnapshot
        self.boardInnerBevelPresetError = boardInnerBevelPresetError
        self.onSelectBoardInnerBevelDepth = onSelectBoardInnerBevelDepth
        self.onToggleBoardInnerBevelSoftenInDarkMode = onToggleBoardInnerBevelSoftenInDarkMode
        self.onToggleBoardInnerBevelMatchBoardCornerRadius = onToggleBoardInnerBevelMatchBoardCornerRadius
        self.onResetBoardInnerBevelPreset = onResetBoardInnerBevelPreset
        self.tileGlossAnglePresetSnapshot = tileGlossAnglePresetSnapshot
        self.tileGlossAnglePresetError = tileGlossAnglePresetError
        self.onSelectTileGlossAngle = onSelectTileGlossAngle
        self.onToggleTileGlossAngleSoftInDarkMode = onToggleTileGlossAngleSoftInDarkMode
        self.onToggleTileGlossAngleHighTilesOnly = onToggleTileGlossAngleHighTilesOnly
        self.onResetTileGlossAnglePreset = onResetTileGlossAnglePreset
        self.boardCornerGlowPresetSnapshot = boardCornerGlowPresetSnapshot
        self.boardCornerGlowPresetError = boardCornerGlowPresetError
        self.onSelectBoardCornerGlowIntensity = onSelectBoardCornerGlowIntensity
        self.onToggleBoardCornerGlowPulseOnNewBest = onToggleBoardCornerGlowPulseOnNewBest
        self.onToggleBoardCornerGlowDisableInLowPowerMode = onToggleBoardCornerGlowDisableInLowPowerMode
        self.onResetBoardCornerGlowPreset = onResetBoardCornerGlowPreset
        self.tileCornerShadePresetSnapshot = tileCornerShadePresetSnapshot
        self.tileCornerShadePresetError = tileCornerShadePresetError
        self.onSelectTileCornerShadeStrength = onSelectTileCornerShadeStrength
        self.onToggleTileCornerShadeBottomCornersOnly = onToggleTileCornerShadeBottomCornersOnly
        self.onToggleTileCornerShadeReduceInDarkMode = onToggleTileCornerShadeReduceInDarkMode
        self.onResetTileCornerShadePreset = onResetTileCornerShadePreset
        self.boardFrameGlowPresetSnapshot = boardFrameGlowPresetSnapshot
        self.boardFrameGlowPresetError = boardFrameGlowPresetError
        self.onSelectBoardFrameGlowLevel = onSelectBoardFrameGlowLevel
        self.onToggleBoardFrameGlowTintWithTheme = onToggleBoardFrameGlowTintWithTheme
        self.onToggleBoardFrameGlowSuppressInFocusMode = onToggleBoardFrameGlowSuppressInFocusMode
        self.onResetBoardFrameGlowPreset = onResetBoardFrameGlowPreset
        self.tileDropShadowPresetSnapshot = tileDropShadowPresetSnapshot
        self.tileDropShadowPresetError = tileDropShadowPresetError
        self.onSelectTileDropShadowDepth = onSelectTileDropShadowDepth
        self.onToggleTileDropShadowReduceInDarkMode = onToggleTileDropShadowReduceInDarkMode
        self.onToggleTileDropShadowHighTilesOnly = onToggleTileDropShadowHighTilesOnly
        self.onResetTileDropShadowPreset = onResetTileDropShadowPreset
        self.boardOuterGlowPresetSnapshot = boardOuterGlowPresetSnapshot
        self.boardOuterGlowPresetError = boardOuterGlowPresetError
        self.onSelectBoardOuterGlowIntensity = onSelectBoardOuterGlowIntensity
        self.onToggleBoardOuterGlowPulseOnCombo = onToggleBoardOuterGlowPulseOnCombo
        self.onToggleBoardOuterGlowDimInLowPowerMode = onToggleBoardOuterGlowDimInLowPowerMode
        self.onResetBoardOuterGlowPreset = onResetBoardOuterGlowPreset
        self.tileCornerHighlightPresetSnapshot = tileCornerHighlightPresetSnapshot
        self.tileCornerHighlightPresetError = tileCornerHighlightPresetError
        self.onSelectTileCornerHighlightStyle = onSelectTileCornerHighlightStyle
        self.onToggleTileCornerHighlightTopLeadingOnly = onToggleTileCornerHighlightTopLeadingOnly
        self.onToggleTileCornerHighlightSoftenInDarkMode = onToggleTileCornerHighlightSoftenInDarkMode
        self.onResetTileCornerHighlightPreset = onResetTileCornerHighlightPreset
        self.tileCornerBorderPresetSnapshot = tileCornerBorderPresetSnapshot
        self.tileCornerBorderPresetError = tileCornerBorderPresetError
        self.onSelectTileCornerBorderStyle = onSelectTileCornerBorderStyle
        self.onToggleTileCornerBorderHighTilesOnly = onToggleTileCornerBorderHighTilesOnly
        self.onToggleTileCornerBorderMuteInDarkMode = onToggleTileCornerBorderMuteInDarkMode
        self.onResetTileCornerBorderPreset = onResetTileCornerBorderPreset
        self.boardEdgeGlowPresetSnapshot = boardEdgeGlowPresetSnapshot
        self.boardEdgeGlowPresetError = boardEdgeGlowPresetError
        self.onSelectBoardEdgeGlowLevel = onSelectBoardEdgeGlowLevel
        self.onToggleBoardEdgeGlowPulseOnBestScore = onToggleBoardEdgeGlowPulseOnBestScore
        self.onToggleBoardEdgeGlowDimInLowPowerMode = onToggleBoardEdgeGlowDimInLowPowerMode
        self.onResetBoardEdgeGlowPreset = onResetBoardEdgeGlowPreset
        self.tileRimLightPresetSnapshot = tileRimLightPresetSnapshot
        self.tileRimLightPresetError = tileRimLightPresetError
        self.onSelectTileRimLightIntensity = onSelectTileRimLightIntensity
        self.onToggleTileRimLightTopEdgeFocus = onToggleTileRimLightTopEdgeFocus
        self.onToggleTileRimLightDimInLowPowerMode = onToggleTileRimLightDimInLowPowerMode
        self.onResetTileRimLightPreset = onResetTileRimLightPreset
        self.boardShadowDepthPresetSnapshot = boardShadowDepthPresetSnapshot
        self.boardShadowDepthPresetError = boardShadowDepthPresetError
        self.onSelectBoardShadowDepth = onSelectBoardShadowDepth
        self.onToggleBoardShadowDepthSoftenInDarkMode = onToggleBoardShadowDepthSoftenInDarkMode
        self.onToggleBoardShadowDepthFlattenInLowPowerMode = onToggleBoardShadowDepthFlattenInLowPowerMode
        self.onResetBoardShadowDepthPreset = onResetBoardShadowDepthPreset
        self.tileSpecularSheenPresetSnapshot = tileSpecularSheenPresetSnapshot
        self.tileSpecularSheenPresetError = tileSpecularSheenPresetError
        self.onSelectTileSpecularSheenStyle = onSelectTileSpecularSheenStyle
        self.onToggleTileSpecularSheenFollowTileValue = onToggleTileSpecularSheenFollowTileValue
        self.onToggleTileSpecularSheenSoftenInDarkMode = onToggleTileSpecularSheenSoftenInDarkMode
        self.onResetTileSpecularSheenPreset = onResetTileSpecularSheenPreset
        self.boardMatteFinishPresetSnapshot = boardMatteFinishPresetSnapshot
        self.boardMatteFinishPresetError = boardMatteFinishPresetError
        self.onSelectBoardMatteFinishLevel = onSelectBoardMatteFinishLevel
        self.onToggleBoardMatteFinishWarmInDarkMode = onToggleBoardMatteFinishWarmInDarkMode
        self.onToggleBoardMatteFinishReduceInLowPowerMode = onToggleBoardMatteFinishReduceInLowPowerMode
        self.onResetBoardMatteFinishPreset = onResetBoardMatteFinishPreset
        self.tileInnerShadowPresetSnapshot = tileInnerShadowPresetSnapshot
        self.tileInnerShadowPresetError = tileInnerShadowPresetError
        self.onSelectTileInnerShadowDepth = onSelectTileInnerShadowDepth
        self.onToggleTileInnerShadowBottomEdgeOnly = onToggleTileInnerShadowBottomEdgeOnly
        self.onToggleTileInnerShadowSoftenInDarkMode = onToggleTileInnerShadowSoftenInDarkMode
        self.onResetTileInnerShadowPreset = onResetTileInnerShadowPreset
        self.boardCornerBevelPresetSnapshot = boardCornerBevelPresetSnapshot
        self.boardCornerBevelPresetError = boardCornerBevelPresetError
        self.onSelectBoardCornerBevelStyle = onSelectBoardCornerBevelStyle
        self.onToggleBoardCornerBevelMatchBoardTheme = onToggleBoardCornerBevelMatchBoardTheme
        self.onToggleBoardCornerBevelSoftenInDarkMode = onToggleBoardCornerBevelSoftenInDarkMode
        self.onResetBoardCornerBevelPreset = onResetBoardCornerBevelPreset
        self.boardSurfaceGrainPresetSnapshot = boardSurfaceGrainPresetSnapshot
        self.boardSurfaceGrainPresetError = boardSurfaceGrainPresetError
        self.onSelectBoardSurfaceGrainStyle = onSelectBoardSurfaceGrainStyle
        self.onToggleBoardSurfaceGrainMatchBoardTheme = onToggleBoardSurfaceGrainMatchBoardTheme
        self.onToggleBoardSurfaceGrainSoftenInDarkMode = onToggleBoardSurfaceGrainSoftenInDarkMode
        self.onResetBoardSurfaceGrainPreset = onResetBoardSurfaceGrainPreset
        self.tileDropBouncePresetSnapshot = tileDropBouncePresetSnapshot
        self.tileDropBouncePresetError = tileDropBouncePresetError
        self.onSelectTileDropBounceStyle = onSelectTileDropBounceStyle
        self.onToggleTileDropBounceScaleWithTileValue = onToggleTileDropBounceScaleWithTileValue
        self.onToggleTileDropBounceReduceInLowPowerMode = onToggleTileDropBounceReduceInLowPowerMode
        self.onResetTileDropBouncePreset = onResetTileDropBouncePreset
        self.tileBevelEdgePresetSnapshot = tileBevelEdgePresetSnapshot
        self.tileBevelEdgePresetError = tileBevelEdgePresetError
        self.onSelectTileBevelEdgeStyle = onSelectTileBevelEdgeStyle
        self.onToggleTileBevelEdgeHighlightTopEdge = onToggleTileBevelEdgeHighlightTopEdge
        self.onToggleTileBevelEdgeSoftenInDarkMode = onToggleTileBevelEdgeSoftenInDarkMode
        self.onResetTileBevelEdgePreset = onResetTileBevelEdgePreset
        self.boardAmbientGlowPresetSnapshot = boardAmbientGlowPresetSnapshot
        self.boardAmbientGlowPresetError = boardAmbientGlowPresetError
        self.onSelectBoardAmbientGlowStyle = onSelectBoardAmbientGlowStyle
        self.onToggleBoardAmbientGlowFollowScoreTier = onToggleBoardAmbientGlowFollowScoreTier
        self.onToggleBoardAmbientGlowSoftenInDarkMode = onToggleBoardAmbientGlowSoftenInDarkMode
        self.onResetBoardAmbientGlowPreset = onResetBoardAmbientGlowPreset
        self.tileHighlightRingPresetSnapshot = tileHighlightRingPresetSnapshot
        self.tileHighlightRingPresetError = tileHighlightRingPresetError
        self.onSelectTileHighlightRingStyle = onSelectTileHighlightRingStyle
        self.onToggleTileHighlightRingEmphasizeHighTiles = onToggleTileHighlightRingEmphasizeHighTiles
        self.onToggleTileHighlightRingSoftenInDarkMode = onToggleTileHighlightRingSoftenInDarkMode
        self.onResetTileHighlightRingPreset = onResetTileHighlightRingPreset
        self.boardEdgeTrimPresetSnapshot = boardEdgeTrimPresetSnapshot
        self.boardEdgeTrimPresetError = boardEdgeTrimPresetError
        self.onSelectBoardEdgeTrimStyle = onSelectBoardEdgeTrimStyle
        self.onToggleBoardEdgeTrimMatchBoardTheme = onToggleBoardEdgeTrimMatchBoardTheme
        self.onToggleBoardEdgeTrimDimInLowPowerMode = onToggleBoardEdgeTrimDimInLowPowerMode
        self.onResetBoardEdgeTrimPreset = onResetBoardEdgeTrimPreset
        self.boardPanelTintPresetSnapshot = boardPanelTintPresetSnapshot
        self.boardPanelTintPresetError = boardPanelTintPresetError
        self.onSelectBoardPanelTintStyle = onSelectBoardPanelTintStyle
        self.onToggleBoardPanelTintMatchBoardTheme = onToggleBoardPanelTintMatchBoardTheme
        self.onToggleBoardPanelTintSoftenInDarkMode = onToggleBoardPanelTintSoftenInDarkMode
        self.onResetBoardPanelTintPreset = onResetBoardPanelTintPreset
        self.tileAccentFramePresetSnapshot = tileAccentFramePresetSnapshot
        self.tileAccentFramePresetError = tileAccentFramePresetError
        self.onSelectTileAccentFrameStyle = onSelectTileAccentFrameStyle
        self.onToggleTileAccentFrameEmphasizeHighTiles = onToggleTileAccentFrameEmphasizeHighTiles
        self.onToggleTileAccentFrameSoftenInDarkMode = onToggleTileAccentFrameSoftenInDarkMode
        self.onResetTileAccentFramePreset = onResetTileAccentFramePreset
        self.boardDepthRimPresetSnapshot = boardDepthRimPresetSnapshot
        self.boardDepthRimPresetError = boardDepthRimPresetError
        self.onSelectBoardDepthRimStyle = onSelectBoardDepthRimStyle
        self.onToggleBoardDepthRimFollowScoreTier = onToggleBoardDepthRimFollowScoreTier
        self.onToggleBoardDepthRimDimInLowPowerMode = onToggleBoardDepthRimDimInLowPowerMode
        self.onResetBoardDepthRimPreset = onResetBoardDepthRimPreset
        self.boardVignetteEdgePresetSnapshot = boardVignetteEdgePresetSnapshot
        self.boardVignetteEdgePresetError = boardVignetteEdgePresetError
        self.onSelectBoardVignetteEdgeStyle = onSelectBoardVignetteEdgeStyle
        self.onToggleBoardVignetteEdgeMatchBoardTheme = onToggleBoardVignetteEdgeMatchBoardTheme
        self.onToggleBoardVignetteEdgeSoftenInDarkMode = onToggleBoardVignetteEdgeSoftenInDarkMode
        self.onResetBoardVignetteEdgePreset = onResetBoardVignetteEdgePreset
        self.tileFrostTintPresetSnapshot = tileFrostTintPresetSnapshot
        self.tileFrostTintPresetError = tileFrostTintPresetError
        self.onSelectTileFrostTintStyle = onSelectTileFrostTintStyle
        self.onToggleTileFrostTintEmphasizeHighTiles = onToggleTileFrostTintEmphasizeHighTiles
        self.onToggleTileFrostTintSoftenInDarkMode = onToggleTileFrostTintSoftenInDarkMode
        self.onResetTileFrostTintPreset = onResetTileFrostTintPreset
        self.boardInlayLinePresetSnapshot = boardInlayLinePresetSnapshot
        self.boardInlayLinePresetError = boardInlayLinePresetError
        self.onSelectBoardInlayLineStyle = onSelectBoardInlayLineStyle
        self.onToggleBoardInlayLineFollowScoreTier = onToggleBoardInlayLineFollowScoreTier
        self.onToggleBoardInlayLineDimInLowPowerMode = onToggleBoardInlayLineDimInLowPowerMode
        self.onResetBoardInlayLinePreset = onResetBoardInlayLinePreset
        self.tileOuterGlowPresetSnapshot = tileOuterGlowPresetSnapshot
        self.tileOuterGlowPresetError = tileOuterGlowPresetError
        self.onSelectTileOuterGlowStyle = onSelectTileOuterGlowStyle
        self.onToggleTileOuterGlowEmphasizeHighTiles = onToggleTileOuterGlowEmphasizeHighTiles
        self.onToggleTileOuterGlowSoftenInDarkMode = onToggleTileOuterGlowSoftenInDarkMode
        self.onResetTileOuterGlowPreset = onResetTileOuterGlowPreset
        self.boardOuterShadowPresetSnapshot = boardOuterShadowPresetSnapshot
        self.boardOuterShadowPresetError = boardOuterShadowPresetError
        self.onSelectBoardOuterShadowStyle = onSelectBoardOuterShadowStyle
        self.onToggleBoardOuterShadowLiftOnActiveMove = onToggleBoardOuterShadowLiftOnActiveMove
        self.onToggleBoardOuterShadowSoftenInDarkMode = onToggleBoardOuterShadowSoftenInDarkMode
        self.onResetBoardOuterShadowPreset = onResetBoardOuterShadowPreset
        self.tileSatinSheenPresetSnapshot = tileSatinSheenPresetSnapshot
        self.tileSatinSheenPresetError = tileSatinSheenPresetError
        self.onSelectTileSatinSheenStyle = onSelectTileSatinSheenStyle
        self.onToggleTileSatinSheenBoostOnHighTiles = onToggleTileSatinSheenBoostOnHighTiles
        self.onToggleTileSatinSheenMuteInReducedMotion = onToggleTileSatinSheenMuteInReducedMotion
        self.onResetTileSatinSheenPreset = onResetTileSatinSheenPreset
        self.boardInnerFramePresetSnapshot = boardInnerFramePresetSnapshot
        self.boardInnerFramePresetError = boardInnerFramePresetError
        self.onSelectBoardInnerFrameStyle = onSelectBoardInnerFrameStyle
        self.onToggleBoardInnerFrameEmphasizeOnHighScore = onToggleBoardInnerFrameEmphasizeOnHighScore
        self.onToggleBoardInnerFrameDimWhenPaused = onToggleBoardInnerFrameDimWhenPaused
        self.onResetBoardInnerFramePreset = onResetBoardInnerFramePreset
        self.tileInnerGlowPresetSnapshot = tileInnerGlowPresetSnapshot
        self.tileInnerGlowPresetError = tileInnerGlowPresetError
        self.onSelectTileInnerGlowStyle = onSelectTileInnerGlowStyle
        self.onToggleTileInnerGlowBoostOnMergeChain = onToggleTileInnerGlowBoostOnMergeChain
        self.onToggleTileInnerGlowSoftenInDarkMode = onToggleTileInnerGlowSoftenInDarkMode
        self.onResetTileInnerGlowPreset = onResetTileInnerGlowPreset
        self.boardSurfaceSheenPresetSnapshot = boardSurfaceSheenPresetSnapshot
        self.boardSurfaceSheenPresetError = boardSurfaceSheenPresetError
        self.onSelectBoardSurfaceSheenStyle = onSelectBoardSurfaceSheenStyle
        self.onToggleBoardSurfaceSheenShiftWithTheme = onToggleBoardSurfaceSheenShiftWithTheme
        self.onToggleBoardSurfaceSheenDimInLowPowerMode = onToggleBoardSurfaceSheenDimInLowPowerMode
        self.onResetBoardSurfaceSheenPreset = onResetBoardSurfaceSheenPreset
        self.tileMatteFinishPresetSnapshot = tileMatteFinishPresetSnapshot
        self.tileMatteFinishPresetError = tileMatteFinishPresetError
        self.onSelectTileMatteFinishStyle = onSelectTileMatteFinishStyle
        self.onToggleTileMatteFinishEnhanceLowTiles = onToggleTileMatteFinishEnhanceLowTiles
        self.onToggleTileMatteFinishReduceWhenPaused = onToggleTileMatteFinishReduceWhenPaused
        self.onResetTileMatteFinishPreset = onResetTileMatteFinishPreset
        self.boardRimGlowPresetSnapshot = boardRimGlowPresetSnapshot
        self.boardRimGlowPresetError = boardRimGlowPresetError
        self.onSelectBoardRimGlowStyle = onSelectBoardRimGlowStyle
        self.onToggleBoardRimGlowPulseOnHighScore = onToggleBoardRimGlowPulseOnHighScore
        self.onToggleBoardRimGlowDimInLowPowerMode = onToggleBoardRimGlowDimInLowPowerMode
        self.onResetBoardRimGlowPreset = onResetBoardRimGlowPreset
        self.tileEdgeGlintPresetSnapshot = tileEdgeGlintPresetSnapshot
        self.tileEdgeGlintPresetError = tileEdgeGlintPresetError
        self.onSelectTileEdgeGlintStyle = onSelectTileEdgeGlintStyle
        self.onToggleTileEdgeGlintBoostOnHighTiles = onToggleTileEdgeGlintBoostOnHighTiles
        self.onToggleTileEdgeGlintMuteInReducedMotion = onToggleTileEdgeGlintMuteInReducedMotion
        self.onResetTileEdgeGlintPreset = onResetTileEdgeGlintPreset
        self.boardOuterBevelPresetSnapshot = boardOuterBevelPresetSnapshot
        self.boardOuterBevelPresetError = boardOuterBevelPresetError
        self.onSelectBoardOuterBevelStyle = onSelectBoardOuterBevelStyle
        self.onToggleBoardOuterBevelEmphasizeInFocusMode = onToggleBoardOuterBevelEmphasizeInFocusMode
        self.onToggleBoardOuterBevelSoftenInDarkMode = onToggleBoardOuterBevelSoftenInDarkMode
        self.onResetBoardOuterBevelPreset = onResetBoardOuterBevelPreset
        self.tileCornerTintPresetSnapshot = tileCornerTintPresetSnapshot
        self.tileCornerTintPresetError = tileCornerTintPresetError
        self.onSelectTileCornerTintStyle = onSelectTileCornerTintStyle
        self.onToggleTileCornerTintAccentHighTiles = onToggleTileCornerTintAccentHighTiles
        self.onToggleTileCornerTintSoftenInDarkMode = onToggleTileCornerTintSoftenInDarkMode
        self.onResetTileCornerTintPreset = onResetTileCornerTintPreset
        self.boardSoftBorderPresetSnapshot = boardSoftBorderPresetSnapshot
        self.boardSoftBorderPresetError = boardSoftBorderPresetError
        self.onSelectBoardSoftBorderStyle = onSelectBoardSoftBorderStyle
        self.onToggleBoardSoftBorderHighlightActiveBoard = onToggleBoardSoftBorderHighlightActiveBoard
        self.onToggleBoardSoftBorderDimWhenPaused = onToggleBoardSoftBorderDimWhenPaused
        self.onResetBoardSoftBorderPreset = onResetBoardSoftBorderPreset
        self.tileFaceGrainPresetSnapshot = tileFaceGrainPresetSnapshot
        self.tileFaceGrainPresetError = tileFaceGrainPresetError
        self.onSelectTileFaceGrainStyle = onSelectTileFaceGrainStyle
        self.onToggleTileFaceGrainDeepenOnWarmTheme = onToggleTileFaceGrainDeepenOnWarmTheme
        self.onToggleTileFaceGrainReduceInLowPowerMode = onToggleTileFaceGrainReduceInLowPowerMode
        self.onResetTileFaceGrainPreset = onResetTileFaceGrainPreset
        self.boardEdgeShadowPresetSnapshot = boardEdgeShadowPresetSnapshot
        self.boardEdgeShadowPresetError = boardEdgeShadowPresetError
        self.onSelectBoardEdgeShadowStyle = onSelectBoardEdgeShadowStyle
        self.onToggleBoardEdgeShadowExpandOnMove = onToggleBoardEdgeShadowExpandOnMove
        self.onToggleBoardEdgeShadowSoftenInDarkMode = onToggleBoardEdgeShadowSoftenInDarkMode
        self.onResetBoardEdgeShadowPreset = onResetBoardEdgeShadowPreset
        self.tileSubtleRimPresetSnapshot = tileSubtleRimPresetSnapshot
        self.tileSubtleRimPresetError = tileSubtleRimPresetError
        self.onSelectTileSubtleRimStyle = onSelectTileSubtleRimStyle
        self.onToggleTileSubtleRimBrightenHighTiles = onToggleTileSubtleRimBrightenHighTiles
        self.onToggleTileSubtleRimMuteWhenPaused = onToggleTileSubtleRimMuteWhenPaused
        self.onResetTileSubtleRimPreset = onResetTileSubtleRimPreset
        self.boardAccentGlowPresetSnapshot = boardAccentGlowPresetSnapshot
        self.boardAccentGlowPresetError = boardAccentGlowPresetError
        self.onSelectBoardAccentGlowStyle = onSelectBoardAccentGlowStyle
        self.onToggleBoardAccentGlowReactToNewBest = onToggleBoardAccentGlowReactToNewBest
        self.onToggleBoardAccentGlowDimInLowPowerMode = onToggleBoardAccentGlowDimInLowPowerMode
        self.onResetBoardAccentGlowPreset = onResetBoardAccentGlowPreset
        self.boardMatBorderPresetSnapshot = boardMatBorderPresetSnapshot
        self.boardMatBorderPresetError = boardMatBorderPresetError
        self.onSelectBoardMatBorderStyle = onSelectBoardMatBorderStyle
        self.onToggleBoardMatBorderExpandOnLargeBoard = onToggleBoardMatBorderExpandOnLargeBoard
        self.onToggleBoardMatBorderMuteInDarkMode = onToggleBoardMatBorderMuteInDarkMode
        self.onResetBoardMatBorderPreset = onResetBoardMatBorderPreset
        self.tileEdgeFadePresetSnapshot = tileEdgeFadePresetSnapshot
        self.tileEdgeFadePresetError = tileEdgeFadePresetError
        self.onSelectTileEdgeFadeStyle = onSelectTileEdgeFadeStyle
        self.onToggleTileEdgeFadeSoftenLowTiles = onToggleTileEdgeFadeSoftenLowTiles
        self.onToggleTileEdgeFadeReduceWhenPaused = onToggleTileEdgeFadeReduceWhenPaused
        self.onResetTileEdgeFadePreset = onResetTileEdgeFadePreset
        self.boardInsetGlowPresetSnapshot = boardInsetGlowPresetSnapshot
        self.boardInsetGlowPresetError = boardInsetGlowPresetError
        self.onSelectBoardInsetGlowStyle = onSelectBoardInsetGlowStyle
        self.onToggleBoardInsetGlowBoostOnStreak = onToggleBoardInsetGlowBoostOnStreak
        self.onToggleBoardInsetGlowDimInLowPowerMode = onToggleBoardInsetGlowDimInLowPowerMode
        self.onResetBoardInsetGlowPreset = onResetBoardInsetGlowPreset
        self.tileSurfaceHaloPresetSnapshot = tileSurfaceHaloPresetSnapshot
        self.tileSurfaceHaloPresetError = tileSurfaceHaloPresetError
        self.onSelectTileSurfaceHaloStyle = onSelectTileSurfaceHaloStyle
        self.onToggleTileSurfaceHaloAmplifyOnMerge = onToggleTileSurfaceHaloAmplifyOnMerge
        self.onToggleTileSurfaceHaloSoftenInReducedMotion = onToggleTileSurfaceHaloSoftenInReducedMotion
        self.onResetTileSurfaceHaloPreset = onResetTileSurfaceHaloPreset
        self.tileSoftGlowPresetSnapshot = tileSoftGlowPresetSnapshot
        self.tileSoftGlowPresetError = tileSoftGlowPresetError
        self.onSelectTileSoftGlowStyle = onSelectTileSoftGlowStyle
        self.onToggleTileSoftGlowBoostOnHighTile = onToggleTileSoftGlowBoostOnHighTile
        self.onToggleTileSoftGlowSoftenInNightMode = onToggleTileSoftGlowSoftenInNightMode
        self.onResetTileSoftGlowPreset = onResetTileSoftGlowPreset
        self.tileTopSheenPresetSnapshot = tileTopSheenPresetSnapshot
        self.tileTopSheenPresetError = tileTopSheenPresetError
        self.onSelectTileTopSheenStyle = onSelectTileTopSheenStyle
        self.onToggleTileTopSheenTiltWithDeviceAngle = onToggleTileTopSheenTiltWithDeviceAngle
        self.onToggleTileTopSheenSoftenInDarkMode = onToggleTileTopSheenSoftenInDarkMode
        self.onResetTileTopSheenPreset = onResetTileTopSheenPreset
        self.boardEdgeSheenPresetSnapshot = boardEdgeSheenPresetSnapshot
        self.boardEdgeSheenPresetError = boardEdgeSheenPresetError
        self.onSelectBoardEdgeSheenStyle = onSelectBoardEdgeSheenStyle
        self.onToggleBoardEdgeSheenSoftenInDarkMode = onToggleBoardEdgeSheenSoftenInDarkMode
        self.onToggleBoardEdgeSheenBoostOnCombo = onToggleBoardEdgeSheenBoostOnCombo
        self.onResetBoardEdgeSheenPreset = onResetBoardEdgeSheenPreset
        self.tileInnerTintPresetSnapshot = tileInnerTintPresetSnapshot
        self.tileInnerTintPresetError = tileInnerTintPresetError
        self.onSelectTileInnerTintStyle = onSelectTileInnerTintStyle
        self.onToggleTileInnerTintBoostOnMerge = onToggleTileInnerTintBoostOnMerge
        self.onToggleTileInnerTintSoftenInLightMode = onToggleTileInnerTintSoftenInLightMode
        self.onResetTileInnerTintPreset = onResetTileInnerTintPreset
        self.boardOuterTintPresetSnapshot = boardOuterTintPresetSnapshot
        self.boardOuterTintPresetError = boardOuterTintPresetError
        self.onSelectBoardOuterTintStyle = onSelectBoardOuterTintStyle
        self.onToggleBoardOuterTintSoftenInDarkMode = onToggleBoardOuterTintSoftenInDarkMode
        self.onToggleBoardOuterTintMatchAccentColor = onToggleBoardOuterTintMatchAccentColor
        self.onResetBoardOuterTintPreset = onResetBoardOuterTintPreset
        self.tileFaceTintPresetSnapshot = tileFaceTintPresetSnapshot
        self.tileFaceTintPresetError = tileFaceTintPresetError
        self.onSelectTileFaceTintStyle = onSelectTileFaceTintStyle
        self.onToggleTileFaceTintSoftenInDarkMode = onToggleTileFaceTintSoftenInDarkMode
        self.onToggleTileFaceTintMatchAccentColor = onToggleTileFaceTintMatchAccentColor
        self.onResetTileFaceTintPreset = onResetTileFaceTintPreset
        self.boardSubtleTintPresetSnapshot = boardSubtleTintPresetSnapshot
        self.boardSubtleTintPresetError = boardSubtleTintPresetError
        self.onSelectBoardSubtleTintStyle = onSelectBoardSubtleTintStyle
        self.onToggleBoardSubtleTintSoftenInDarkMode = onToggleBoardSubtleTintSoftenInDarkMode
        self.onToggleBoardSubtleTintMatchAccentColor = onToggleBoardSubtleTintMatchAccentColor
        self.onResetBoardSubtleTintPreset = onResetBoardSubtleTintPreset
        self.tileEdgeTintPresetSnapshot = tileEdgeTintPresetSnapshot
        self.tileEdgeTintPresetError = tileEdgeTintPresetError
        self.onSelectTileEdgeTintStyle = onSelectTileEdgeTintStyle
        self.onToggleTileEdgeTintSoftenInDarkMode = onToggleTileEdgeTintSoftenInDarkMode
        self.onToggleTileEdgeTintMatchAccentColor = onToggleTileEdgeTintMatchAccentColor
        self.onResetTileEdgeTintPreset = onResetTileEdgeTintPreset
        self.boardEdgeTintPresetSnapshot = boardEdgeTintPresetSnapshot
        self.boardEdgeTintPresetError = boardEdgeTintPresetError
        self.onSelectBoardEdgeTintStyle = onSelectBoardEdgeTintStyle
        self.onToggleBoardEdgeTintSoftenInDarkMode = onToggleBoardEdgeTintSoftenInDarkMode
        self.onToggleBoardEdgeTintMatchAccentColor = onToggleBoardEdgeTintMatchAccentColor
        self.onResetBoardEdgeTintPreset = onResetBoardEdgeTintPreset
        self.boardTopTintPresetSnapshot = boardTopTintPresetSnapshot
        self.boardTopTintPresetError = boardTopTintPresetError
        self.onSelectBoardTopTintStyle = onSelectBoardTopTintStyle
        self.onToggleBoardTopTintSoftenInDarkMode = onToggleBoardTopTintSoftenInDarkMode
        self.onToggleBoardTopTintMatchAccentColor = onToggleBoardTopTintMatchAccentColor
        self.onResetBoardTopTintPreset = onResetBoardTopTintPreset
        self.tileTopTintPresetSnapshot = tileTopTintPresetSnapshot
        self.tileTopTintPresetError = tileTopTintPresetError
        self.onSelectTileTopTintStyle = onSelectTileTopTintStyle
        self.onToggleTileTopTintSoftenInDarkMode = onToggleTileTopTintSoftenInDarkMode
        self.onToggleTileTopTintMatchAccentColor = onToggleTileTopTintMatchAccentColor
        self.onResetTileTopTintPreset = onResetTileTopTintPreset
        self.boardBottomTintPresetSnapshot = boardBottomTintPresetSnapshot
        self.boardBottomTintPresetError = boardBottomTintPresetError
        self.onSelectBoardBottomTintStyle = onSelectBoardBottomTintStyle
        self.onToggleBoardBottomTintSoftenInDarkMode = onToggleBoardBottomTintSoftenInDarkMode
        self.onToggleBoardBottomTintMatchAccentColor = onToggleBoardBottomTintMatchAccentColor
        self.onResetBoardBottomTintPreset = onResetBoardBottomTintPreset
        self.tileBottomTintPresetSnapshot = tileBottomTintPresetSnapshot
        self.tileBottomTintPresetError = tileBottomTintPresetError
        self.onSelectTileBottomTintStyle = onSelectTileBottomTintStyle
        self.onToggleTileBottomTintSoftenInDarkMode = onToggleTileBottomTintSoftenInDarkMode
        self.onToggleTileBottomTintMatchAccentColor = onToggleTileBottomTintMatchAccentColor
        self.onResetTileBottomTintPreset = onResetTileBottomTintPreset
        self.boardLeftTintPresetSnapshot = boardLeftTintPresetSnapshot
        self.boardLeftTintPresetError = boardLeftTintPresetError
        self.onSelectBoardLeftTintStyle = onSelectBoardLeftTintStyle
        self.onToggleBoardLeftTintSoftenInDarkMode = onToggleBoardLeftTintSoftenInDarkMode
        self.onToggleBoardLeftTintMatchAccentColor = onToggleBoardLeftTintMatchAccentColor
        self.onResetBoardLeftTintPreset = onResetBoardLeftTintPreset
        self.boardRightTintPresetSnapshot = boardRightTintPresetSnapshot
        self.boardRightTintPresetError = boardRightTintPresetError
        self.onSelectBoardRightTintStyle = onSelectBoardRightTintStyle
        self.onToggleBoardRightTintSoftenInDarkMode = onToggleBoardRightTintSoftenInDarkMode
        self.onToggleBoardRightTintMatchAccentColor = onToggleBoardRightTintMatchAccentColor
        self.onResetBoardRightTintPreset = onResetBoardRightTintPreset
        self.tileRightTintPresetSnapshot = tileRightTintPresetSnapshot
        self.tileRightTintPresetError = tileRightTintPresetError
        self.onSelectTileRightTintStyle = onSelectTileRightTintStyle
        self.onToggleTileRightTintSoftenInDarkMode = onToggleTileRightTintSoftenInDarkMode
        self.onToggleTileRightTintMatchAccentColor = onToggleTileRightTintMatchAccentColor
        self.onResetTileRightTintPreset = onResetTileRightTintPreset
        self.tileLeftTintPresetSnapshot = tileLeftTintPresetSnapshot
        self.tileLeftTintPresetError = tileLeftTintPresetError
        self.onSelectTileLeftTintStyle = onSelectTileLeftTintStyle
        self.onToggleTileLeftTintSoftenInDarkMode = onToggleTileLeftTintSoftenInDarkMode
        self.onToggleTileLeftTintMatchAccentColor = onToggleTileLeftTintMatchAccentColor
        self.onResetTileLeftTintPreset = onResetTileLeftTintPreset
        self.boardCenterTintPresetSnapshot = boardCenterTintPresetSnapshot
        self.boardCenterTintPresetError = boardCenterTintPresetError
        self.onSelectBoardCenterTintStyle = onSelectBoardCenterTintStyle
        self.onToggleBoardCenterTintSoftenInDarkMode = onToggleBoardCenterTintSoftenInDarkMode
        self.onToggleBoardCenterTintMatchAccentColor = onToggleBoardCenterTintMatchAccentColor
        self.onResetBoardCenterTintPreset = onResetBoardCenterTintPreset
        self.tileCenterTintPresetSnapshot = tileCenterTintPresetSnapshot
        self.tileCenterTintPresetError = tileCenterTintPresetError
        self.onSelectTileCenterTintStyle = onSelectTileCenterTintStyle
        self.onToggleTileCenterTintSoftenInDarkMode = onToggleTileCenterTintSoftenInDarkMode
        self.onToggleTileCenterTintMatchAccentColor = onToggleTileCenterTintMatchAccentColor
        self.onResetTileCenterTintPreset = onResetTileCenterTintPreset
        self.boardInnerTintPresetSnapshot = boardInnerTintPresetSnapshot
        self.boardInnerTintPresetError = boardInnerTintPresetError
        self.onSelectBoardInnerTintStyle = onSelectBoardInnerTintStyle
        self.onToggleBoardInnerTintSoftenInDarkMode = onToggleBoardInnerTintSoftenInDarkMode
        self.onToggleBoardInnerTintMatchAccentColor = onToggleBoardInnerTintMatchAccentColor
        self.onResetBoardInnerTintPreset = onResetBoardInnerTintPreset
        self.boardBackTintPresetSnapshot = boardBackTintPresetSnapshot
        self.boardBackTintPresetError = boardBackTintPresetError
        self.onSelectBoardBackTintStyle = onSelectBoardBackTintStyle
        self.onToggleBoardBackTintSoftenInDarkMode = onToggleBoardBackTintSoftenInDarkMode
        self.onToggleBoardBackTintMatchAccentColor = onToggleBoardBackTintMatchAccentColor
        self.onResetBoardBackTintPreset = onResetBoardBackTintPreset
        self.tileBackTintPresetSnapshot = tileBackTintPresetSnapshot
        self.tileBackTintPresetError = tileBackTintPresetError
        self.onSelectTileBackTintStyle = onSelectTileBackTintStyle
        self.onToggleTileBackTintSoftenInDarkMode = onToggleTileBackTintSoftenInDarkMode
        self.onToggleTileBackTintMatchAccentColor = onToggleTileBackTintMatchAccentColor
        self.onResetTileBackTintPreset = onResetTileBackTintPreset
        self.boardBaseTintPresetSnapshot = boardBaseTintPresetSnapshot
        self.boardBaseTintPresetError = boardBaseTintPresetError
        self.onSelectBoardBaseTintStyle = onSelectBoardBaseTintStyle
        self.onToggleBoardBaseTintSoftenInDarkMode = onToggleBoardBaseTintSoftenInDarkMode
        self.onToggleBoardBaseTintMatchAccentColor = onToggleBoardBaseTintMatchAccentColor
        self.onResetBoardBaseTintPreset = onResetBoardBaseTintPreset
        self.tileBaseTintPresetSnapshot = tileBaseTintPresetSnapshot
        self.tileBaseTintPresetError = tileBaseTintPresetError
        self.onSelectTileBaseTintStyle = onSelectTileBaseTintStyle
        self.onToggleTileBaseTintSoftenInDarkMode = onToggleTileBaseTintSoftenInDarkMode
        self.onToggleTileBaseTintMatchAccentColor = onToggleTileBaseTintMatchAccentColor
        self.onResetTileBaseTintPreset = onResetTileBaseTintPreset
        self.boardSurfaceTintPresetSnapshot = boardSurfaceTintPresetSnapshot
        self.boardSurfaceTintPresetError = boardSurfaceTintPresetError
        self.onSelectBoardSurfaceTintStyle = onSelectBoardSurfaceTintStyle
        self.onToggleBoardSurfaceTintSoftenInDarkMode = onToggleBoardSurfaceTintSoftenInDarkMode
        self.onToggleBoardSurfaceTintMatchAccentColor = onToggleBoardSurfaceTintMatchAccentColor
        self.onResetBoardSurfaceTintPreset = onResetBoardSurfaceTintPreset
        self.tileSurfaceTintPresetSnapshot = tileSurfaceTintPresetSnapshot
        self.tileSurfaceTintPresetError = tileSurfaceTintPresetError
        self.onSelectTileSurfaceTintStyle = onSelectTileSurfaceTintStyle
        self.onToggleTileSurfaceTintSoftenInDarkMode = onToggleTileSurfaceTintSoftenInDarkMode
        self.onToggleTileSurfaceTintMatchAccentColor = onToggleTileSurfaceTintMatchAccentColor
        self.onResetTileSurfaceTintPreset = onResetTileSurfaceTintPreset
        self.statisticsSnapshot = statisticsSnapshot
        self.recentGames = recentGames
        self.selectedHistoryFilter = selectedHistoryFilter
        self.selectedHistoryBoardSizeFilter = selectedHistoryBoardSizeFilter
        self.selectedHistorySortOrder = selectedHistorySortOrder
        self.onSelectHistoryFilter = onSelectHistoryFilter
        self.onSelectHistoryBoardSizeFilter = onSelectHistoryBoardSizeFilter
        self.onSelectHistorySortOrder = onSelectHistorySortOrder
        self.onResetHistoryFilters = onResetHistoryFilters
        self.lastSharedHistorySummaryText = lastSharedHistorySummaryText
        self.onShareHistorySummary = onShareHistorySummary
    }

    public var shouldShowStatisticsSummary: Bool {
        statisticsSnapshot != nil
    }

    public var shouldShowAchievementSummary: Bool {
        achievementSnapshot != nil
    }

    public var shouldShowMilestoneSummary: Bool {
        milestoneSnapshot != nil
    }

    public var shouldShowMilestoneUnlockNotice: Bool {
        milestoneUnlockNotice != nil
    }

    public var shouldShowMilestoneStoreError: Bool {
        milestoneStoreError != nil
    }

    public var shouldShowDailyPlayGoal: Bool {
        dailyPlayGoalSnapshot != nil
    }

    public var shouldShowDailyPlayGoalStoreError: Bool {
        dailyPlayGoalStoreError != nil
    }

    public var shouldShowCoinWallet: Bool {
        coinWalletSnapshot != nil
    }

    public var shouldShowCoinWalletError: Bool {
        coinWalletError != nil
    }

    public var shouldShowHintQuota: Bool {
        hintQuotaSnapshot != nil
    }

    public var shouldShowHintQuotaError: Bool {
        hintQuotaError != nil
    }

    public var shouldShowPowerUps: Bool {
        powerUpSnapshot != nil
    }

    public var shouldShowPowerUpError: Bool {
        powerUpErrorMessage != nil
    }

    public var shouldShowWeeklyLeaderboard: Bool {
        weeklyLeaderboardSnapshot != nil
    }

    public var shouldShowWeeklyLeaderboardError: Bool {
        weeklyLeaderboardStoreError != nil
    }

    public var shouldShowLoginStreakCard: Bool {
        loginStreakSnapshot != nil
    }

    public var shouldShowLoginStreakError: Bool {
        loginStreakError != nil
    }

    public var shouldShowWeeklyQuestCard: Bool {
        weeklyQuestSnapshot != nil
    }

    public var shouldShowWeeklyQuestError: Bool {
        weeklyQuestError != nil
    }

    public var shouldShowBoardSkinGalleryCard: Bool {
        boardSkinSnapshot != nil
    }

    public var shouldShowBoardSkinError: Bool {
        boardSkinError != nil
    }

    public var shouldShowSoundHapticsProfileCard: Bool {
        soundHapticsProfileSnapshot != nil
    }

    public var shouldShowSoundHapticsProfileError: Bool {
        soundHapticsProfileError != nil
    }

    public var shouldShowMoveUndoQuotaBadge: Bool {
        moveUndoQuotaSnapshot != nil
    }

    public var shouldShowMoveUndoQuotaError: Bool {
        moveUndoQuotaError != nil
    }

    public var shouldShowComboStreakBadge: Bool {
        comboStreakSnapshot != nil
    }

    public var shouldShowComboStreakError: Bool {
        comboStreakError != nil
    }

    public var shouldShowPlaytimeSummaryCard: Bool {
        playtimeSessionSnapshot != nil
    }

    public var shouldShowPlaytimeSessionError: Bool {
        playtimeSessionError != nil
    }

    public var shouldShowTilePaletteAccessibilityCard: Bool {
        tilePaletteAccessibilitySnapshot != nil
    }

    public var shouldShowTilePaletteAccessibilityError: Bool {
        tilePaletteAccessibilityError != nil
    }

    public var shouldShowBoardSnapshotGalleryCard: Bool {
        boardSnapshotGallerySnapshot != nil || boardSnapshotGalleryError != nil
    }

    public var shouldShowTileLabelContrastBadge: Bool {
        tileLabelContrastPreference != nil || tileLabelContrastError != nil
    }

    public var boardContrastAudit: TileContrastAudit {
        TileLabelContrastAdvisor.audit(
            values: state.board.cells.flatMap { $0 },
            palette: palette,
            accessibilityMode: tilePaletteAccessibilitySnapshot?.paletteMode ?? .standard,
            preference: tileLabelContrastPreference
        )
    }

    public var boardMinimumContrastRatio: Double? {
        boardContrastAudit.minimumRatio
    }

    public var isBoardBelowContrastThreshold: Bool {
        boardContrastAudit.isBelowThreshold
    }

    public var failingBoardContrastTileValues: [Int] {
        boardContrastAudit.failingTileValues
    }

    public var shouldShowDailyStreakShieldCard: Bool {
        dailyStreakShieldSnapshot != nil || dailyStreakShieldError != nil
    }

    public var shouldShowMoveReplayTimelineCard: Bool {
        moveReplayTimelineSnapshot != nil || moveReplayTimelineError != nil
    }

    public var shouldShowGameOverInsightCard: Bool {
        gameOverInsightSnapshot != nil || gameOverInsightError != nil
    }

    public var shouldShowSwipeSensitivityCard: Bool {
        swipeSensitivitySnapshot != nil || swipeSensitivityError != nil
    }

    public var shouldShowQuickPauseCard: Bool {
        quickPauseSnapshot != nil
    }

    public var shouldShowQuickPauseError: Bool {
        quickPauseError != nil
    }

    public var shouldShowTutorialOnboardingCard: Bool {
        tutorialOnboardingSnapshot != nil
    }

    public var shouldShowTutorialOnboardingError: Bool {
        tutorialOnboardingError != nil
    }

    public var activeStoreErrorCount: Int {
        var count = 0
        if milestoneStoreError != nil { count += 1 }
        if dailyPlayGoalStoreError != nil { count += 1 }
        if coinWalletError != nil { count += 1 }
        if hintQuotaError != nil { count += 1 }
        if powerUpErrorMessage != nil { count += 1 }
        if weeklyLeaderboardStoreError != nil { count += 1 }
        if loginStreakError != nil { count += 1 }
        if weeklyQuestError != nil { count += 1 }
        if boardSkinError != nil { count += 1 }
        if soundHapticsProfileError != nil { count += 1 }
        if moveUndoQuotaError != nil { count += 1 }
        if comboStreakError != nil { count += 1 }
        if playtimeSessionError != nil { count += 1 }
        if tilePaletteAccessibilityError != nil { count += 1 }
        if boardSnapshotGalleryError != nil { count += 1 }
        if tileLabelContrastError != nil { count += 1 }
        if dailyStreakShieldError != nil { count += 1 }
        if moveReplayTimelineError != nil { count += 1 }
        if gameOverInsightError != nil { count += 1 }
        if swipeSensitivityError != nil { count += 1 }
        if quickPauseError != nil { count += 1 }
        if tutorialOnboardingError != nil { count += 1 }
        if sessionBookmarkError != nil { count += 1 }
        if movePaceError != nil { count += 1 }
        if focusModeError != nil { count += 1 }
        if personalBestArchiveError != nil { count += 1 }
        if warmupDrillError != nil { count += 1 }
        if cornerAnchorError != nil { count += 1 }
        if mergeEfficiencyError != nil { count += 1 }
        if tileGoalTargetError != nil { count += 1 }
        if restReminderError != nil { count += 1 }
        if boardPresetFavoritesError != nil { count += 1 }
        if endlessScoreGoalError != nil { count += 1 }
        if undoStreakError != nil { count += 1 }
        if milestoneCelebrationError != nil { count += 1 }
        if tileDiscoveryLogError != nil { count += 1 }
        if sessionGoalChecklistError != nil { count += 1 }
        if scoreTargetAlertError != nil { count += 1 }
        if comboBonusBannerError != nil { count += 1 }
        if dailyStreakFreezeError != nil { count += 1 }
        if tileThemeFavoritesError != nil { count += 1 }
        if milestoneAudioCuePreferencesError != nil { count += 1 }
        if boardRotationHintError != nil { count += 1 }
        if sessionTimerModeError != nil { count += 1 }
        if quickRestartGuardError != nil { count += 1 }
        if mergeChainGoalError != nil { count += 1 }
        if boardContrastPresetError != nil { count += 1 }
        if touchTargetSizePreferenceError != nil { count += 1 }
        if scorePopupStyleError != nil { count += 1 }
        if autoSaveIntervalPreferenceError != nil { count += 1 }
        if keyboardShortcutHintBannerError != nil { count += 1 }
        if idleReminderBannerError != nil { count += 1 }
        if tileSpawnAnimationPresetError != nil { count += 1 }
        if undoConfirmGuardError != nil { count += 1 }
        if gridLineOpacityPresetError != nil { count += 1 }
        if movePreviewHighlightError != nil { count += 1 }
        if cornerBadgeStyleError != nil { count += 1 }
        if hapticPatternPresetError != nil { count += 1 }
        if highScoreBannerStyleError != nil { count += 1 }
        if gestureDeadzonePresetError != nil { count += 1 }
        if comboGlowStyleError != nil { count += 1 }
        if pauseOverlayStyleError != nil { count += 1 }
        if moveHistoryDensityError != nil { count += 1 }
        if tileShadowDepthError != nil { count += 1 }
        if boardPaddingPresetError != nil { count += 1 }
        if tileCornerRadiusPresetError != nil { count += 1 }
        if boardBackgroundTexturePresetError != nil { count += 1 }
        if moveSoundPitchPresetError != nil { count += 1 }
        if tileFontWeightPresetError != nil { count += 1 }
        if swipeTrailStylePresetError != nil { count += 1 }
        if boardGlowFramePresetError != nil { count += 1 }
        if tilePopEffectPresetError != nil { count += 1 }
        if victoryConfettiPresetError != nil { count += 1 }
        if boardGridStylePresetError != nil { count += 1 }
        if scoreMilestoneAlertPresetError != nil { count += 1 }
        if turnHintDelayPresetError != nil { count += 1 }
        if tileLabelFormatPresetError != nil { count += 1 }
        if mergeStreakBannerPresetError != nil { count += 1 }
        if gameOverSummaryStylePresetError != nil { count += 1 }
        if tileShimmerEffectPresetError != nil { count += 1 }
        if boardBorderStylePresetError != nil { count += 1 }
        if tileElevationShadowPresetError != nil { count += 1 }
        if scoreBadgeLayoutPresetError != nil { count += 1 }
        if undoButtonPlacementPresetError != nil { count += 1 }
        if moveCounterStylePresetError != nil { count += 1 }
        if boardPaddingDensityPresetError != nil { count += 1 }
        if boardThemeAccentPresetError != nil { count += 1 }
        if boardBackdropBlurPresetError != nil { count += 1 }
        if boardGridGapPresetError != nil { count += 1 }
        if tileSwipeTrailPresetError != nil { count += 1 }
        if tileMergePulsePresetError != nil { count += 1 }
        if boardCornerStylePresetError != nil { count += 1 }
        if boardDropShadowPresetError != nil { count += 1 }
        if boardInnerHighlightPresetError != nil { count += 1 }
        if tileLabelWeightPresetError != nil { count += 1 }
        if boardSurfaceTexturePresetError != nil { count += 1 }
        if boardFrameThicknessPresetError != nil { count += 1 }
        if boardCornerAccentPresetError != nil { count += 1 }
        if tileBorderGlowPresetError != nil { count += 1 }
        if tileInnerBevelPresetError != nil { count += 1 }
        if boardBackdropPatternPresetError != nil { count += 1 }
        if tileCornerGlossPresetError != nil { count += 1 }
        if boardOuterRimPresetError != nil { count += 1 }
        if tileEdgeHighlightPresetError != nil { count += 1 }
        if boardTintOverlayPresetError != nil { count += 1 }
        if tileNumberOutlinePresetError != nil { count += 1 }
        if boardInnerBevelPresetError != nil { count += 1 }
        if tileGlossAnglePresetError != nil { count += 1 }
        if boardCornerGlowPresetError != nil { count += 1 }
        if tileCornerShadePresetError != nil { count += 1 }
        if boardFrameGlowPresetError != nil { count += 1 }
        if tileDropShadowPresetError != nil { count += 1 }
        if boardOuterGlowPresetError != nil { count += 1 }
        if tileCornerHighlightPresetError != nil { count += 1 }
        if tileCornerBorderPresetError != nil { count += 1 }
        if boardEdgeGlowPresetError != nil { count += 1 }
        if tileRimLightPresetError != nil { count += 1 }
        if boardShadowDepthPresetError != nil { count += 1 }
        if tileSpecularSheenPresetError != nil { count += 1 }
        if boardMatteFinishPresetError != nil { count += 1 }
        if tileInnerShadowPresetError != nil { count += 1 }
        if boardCornerBevelPresetError != nil { count += 1 }
        if boardSurfaceGrainPresetError != nil { count += 1 }
        if tileDropBouncePresetError != nil { count += 1 }
        if tileBevelEdgePresetError != nil { count += 1 }
        if boardAmbientGlowPresetError != nil { count += 1 }
        if tileHighlightRingPresetError != nil { count += 1 }
        if boardEdgeTrimPresetError != nil { count += 1 }
        if boardPanelTintPresetError != nil { count += 1 }
        if tileAccentFramePresetError != nil { count += 1 }
        if boardDepthRimPresetError != nil { count += 1 }
        if boardVignetteEdgePresetError != nil { count += 1 }
        if tileFrostTintPresetError != nil { count += 1 }
        if boardInlayLinePresetError != nil { count += 1 }
        if tileOuterGlowPresetError != nil { count += 1 }
        if boardOuterShadowPresetError != nil { count += 1 }
        if tileSatinSheenPresetError != nil { count += 1 }
        if boardInnerFramePresetError != nil { count += 1 }
        if tileInnerGlowPresetError != nil { count += 1 }
        if boardSurfaceSheenPresetError != nil { count += 1 }
        if tileMatteFinishPresetError != nil { count += 1 }
        if boardRimGlowPresetError != nil { count += 1 }
        if tileEdgeGlintPresetError != nil { count += 1 }
        if boardOuterBevelPresetError != nil { count += 1 }
        if tileCornerTintPresetError != nil { count += 1 }
        if boardSoftBorderPresetError != nil { count += 1 }
        if tileFaceGrainPresetError != nil { count += 1 }
        if boardEdgeShadowPresetError != nil { count += 1 }
        if tileSubtleRimPresetError != nil { count += 1 }
        if boardAccentGlowPresetError != nil { count += 1 }
        if boardMatBorderPresetError != nil { count += 1 }
        if tileEdgeFadePresetError != nil { count += 1 }
        if boardInsetGlowPresetError != nil { count += 1 }
        if tileSurfaceHaloPresetError != nil { count += 1 }
        if tileSoftGlowPresetError != nil { count += 1 }
        if tileTopSheenPresetError != nil { count += 1 }
        if boardEdgeSheenPresetError != nil { count += 1 }
        if tileInnerTintPresetError != nil { count += 1 }
        if boardOuterTintPresetError != nil { count += 1 }
        if tileFaceTintPresetError != nil { count += 1 }
        if boardSubtleTintPresetError != nil { count += 1 }
        if tileEdgeTintPresetError != nil { count += 1 }
        if boardEdgeTintPresetError != nil { count += 1 }
        if boardTopTintPresetError != nil { count += 1 }
        if tileTopTintPresetError != nil { count += 1 }
        if boardBottomTintPresetError != nil { count += 1 }
        if tileBottomTintPresetError != nil { count += 1 }
        if boardLeftTintPresetError != nil { count += 1 }
        if boardRightTintPresetError != nil { count += 1 }
        if tileRightTintPresetError != nil { count += 1 }
        if tileLeftTintPresetError != nil { count += 1 }
        if boardCenterTintPresetError != nil { count += 1 }
        if tileCenterTintPresetError != nil { count += 1 }
        if boardInnerTintPresetError != nil { count += 1 }
        if boardBackTintPresetError != nil { count += 1 }
        if tileBackTintPresetError != nil { count += 1 }
        if boardBaseTintPresetError != nil { count += 1 }
        if tileBaseTintPresetError != nil { count += 1 }
        if boardSurfaceTintPresetError != nil { count += 1 }
        if tileSurfaceTintPresetError != nil { count += 1 }
        return count
    }

    public var hasActiveStoreErrors: Bool {
        activeStoreErrorCount > 0
    }

    public var shouldHideScoreInFocusMode: Bool {
        focusModeSnapshot?.hideScoreDuringRun == true && state.isBoardPlaying
    }

    public var shouldHideTimerInFocusMode: Bool {
        focusModeSnapshot?.hideTimerDuringRun == true && state.isBoardPlaying
    }

    public var shouldDimChromeInFocusMode: Bool {
        focusModeSnapshot?.dimBackgroundChrome == true
    }

    public var secondaryChromeOpacity: Double {
        shouldDimChromeInFocusMode ? 0.8 : 1.0
    }

    public var storeErrorRecoverySeverity: StoreErrorRecoverySeverity {
        switch activeStoreErrorCount {
        case 0:
            return .none
        case 1:
            return .single
        default:
            return .multiple
        }
    }

    public var storeErrorRecoverySummary: String? {
        guard activeStoreErrorCount > 0 else { return nil }
        if activeStoreErrorCount == 1 {
            return "1 feature needs attention"
        }
        return "\(activeStoreErrorCount) features need attention"
    }

    public var storeErrorRecoveryHint: String? {
        guard activeStoreErrorCount > 0 else { return nil }
        if activeStoreErrorCount == 1 {
            return "Review the highlighted error banner below to reset or retry."
        }
        return "Review the highlighted error banners below to reset or retry."
    }

    public var shouldShowGameHistory: Bool {
        recentGames != nil
    }

    public var hasActiveHistoryFilters: Bool {
        selectedHistoryFilter != .all || selectedHistoryBoardSizeFilter != .all || selectedHistorySortOrder != .newest
    }

    public var filteredRecentGames: [GameHistoryEntry] {
        selectedHistorySortOrder.sort(
            (recentGames ?? []).filter { entry in
                selectedHistoryFilter.matches(entry) && selectedHistoryBoardSizeFilter.matches(entry)
            }
        )
    }

    public var statusAnnouncementAccessibilityLabel: String {
        state.statusAnnouncement
    }

    public var rootAccessibilitySummary: String {
        "\(state.headerAccessibilityLabel), \(state.boardAccessibilityLabel), \(state.statusAnnouncement)"
    }

    public var boardSummaryAccessibilityLabel: String {
        let summary = state.boardSummary
        let mergeText = summary.hasMergeableMove ? "merge available" : "no merges available"
        return "\(summary.size) by \(summary.size) board, highest tile \(summary.highestTile), \(summary.occupiedCells) of \(summary.totalCells) occupied, \(summary.emptyCells) empty, \(mergeText)"
    }

    public var isBoardEmpty: Bool {
        state.isBoardEmpty
    }

    public var isBoardFull: Bool {
        state.isBoardFull
    }

    public var boardFillRatio: Double {
        state.boardFillRatio
    }

    public var boardOccupiedCells: Int {
        state.boardOccupiedCells
    }

    public var boardEmptyCells: Int {
        state.boardEmptyCells
    }

    public var boardTotalCells: Int {
        state.boardTotalCells
    }

    public var boardHighestTile: Int {
        state.boardHighestTile
    }

    public var boardHasMergeableMove: Bool {
        state.boardHasMergeableMove
    }

    public var boardFillPercentage: Int {
        state.boardFillPercentage
    }

    public var boardAccessibilityDescription: String {
        state.boardAccessibilityDescription
    }

    public var boardSize: Int {
        state.boardSize
    }

    public var boardScore: Int {
        state.boardScore
    }

    public var boardStatus: GameStatus {
        state.boardStatus
    }

    public var isBoardPlaying: Bool {
        state.isBoardPlaying
    }

    public var isBoardWon: Bool {
        state.isBoardWon
    }

    public var isBoardLost: Bool {
        state.isBoardLost
    }

    public var comboSnapshot: MergeComboSnapshot {
        state.comboSnapshot
    }

    public var resultSummary: GameResultSummary {
        state.resultSummary(dailyDateIdentifier: dailyDateIdentifier)
    }

    public var shouldShowResultSummaryCard: Bool {
        state.isBoardFinished
    }

    public var isEndlessMode: Bool {
        state.isEndlessMode
    }

    public var canContinueEndless: Bool {
        state.canContinueEndless
    }

    public func triggerShareResult() {
        onShareResult?(resultSummary.shareText)
    }

    public func triggerContinueEndless() {
        guard state.canContinueEndless else {
            return
        }
        onContinueEndless?()
    }

    public var suggestedMoveDirection: MoveDirection? {
        state.suggestedMoveDirection
    }

    public func mergeScore(for direction: MoveDirection) -> Int {
        state.mergeScore(for: direction)
    }

    public var suggestedMoveMergeScore: Int {
        state.suggestedMoveMergeScore
    }

    public var hasMergeableSuggestedMove: Bool {
        state.hasMergeableSuggestedMove
    }

    public var moveHintAccessibilityLabel: String {
        state.moveHintAccessibilityLabel
    }

    public var moveHintButtonAccessibilityHint: String {
        guard let direction = suggestedMoveDirection else {
            return "No valid move is currently available"
        }
        let score = mergeScore(for: direction)
        if score > 0 {
            return "Applies the suggested \(direction.rawValue) move for +\(score) merge score"
        }
        return "Applies the suggested \(direction.rawValue) move"
    }

    public var isBoardSpaceLow: Bool {
        boardEmptyCells <= 2
    }

    public var emptyCellsBadgeText: String {
        let count = max(0, boardEmptyCells)
        return count == 0 ? "Board full" : "\(count) empty"
    }

    public var mergeablePairCount: Int {
        state.boardSummary.mergeablePairCount
    }

    public var mergeablePairsBadgeText: String {
        state.boardSummary.mergeablePairsBadgeText
    }

    public var boardDangerLevel: BoardDangerLevel {
        state.boardSummary.boardDangerLevel
    }

    public var nextTargetTile: Int {
        state.boardSummary.nextTargetTile
    }

    public var nextTargetBadgeText: String {
        "Next \(nextTargetTile)"
    }

    public var nextTargetProgressRatio: Double {
        min(1.0, max(0.0, state.boardSummary.progressToNextTarget))
    }

    public var nextTargetProgressPercentage: Int {
        Int((nextTargetProgressRatio * 100.0).rounded())
    }

    public var nextTargetProgressAccentColor: Color {
        state.boardSummary.highestTile >= 2048 ? .green : .blue
    }

    public var nextTargetProgressAccessibilityLabel: String {
        "Progress toward \(nextTargetTile) tile, \(nextTargetProgressPercentage) percent"
    }

    public func statusBarLayoutMode(forWidth availableWidth: CGFloat) -> StatusBarLayoutMode {
        availableWidth >= 420 ? .regularSingleRow : .compactTwoRow
    }

    public var statusAnnouncementColor: Color {
        if isBoardWon {
            return .orange
        }
        if isBoardLost {
            return .red
        }
        if isBoardSpaceLow {
            return .orange
        }
        return .secondary
    }

    public var mergePairsBadgeColor: Color {
        if boardDangerLevel == .critical {
            return .red
        }
        return mergeablePairCount > 0 ? .green : .orange
    }

    public var mergePairsBadgeAccessibilityLabel: String {
        let dangerText: String
        switch boardDangerLevel {
        case .safe:
            dangerText = "safe"
        case .caution:
            dangerText = "low space"
        case .critical:
            dangerText = "critical"
        }
        return "\(mergeablePairsBadgeText), board status \(dangerText), next milestone \(nextTargetTile)"
    }

    public var statusSystemImage: String {
        if isBoardWon {
            return "trophy.fill"
        }
        if isBoardLost {
            return "xmark.octagon.fill"
        }
        if isBoardSpaceLow {
            return "exclamationmark.triangle.fill"
        }
        return "info.circle"
    }

    public var hintButtonTitle: String {
        if suggestedMoveDirection != nil && suggestedMoveMergeScore > 0 {
            return "Hint (+\(suggestedMoveMergeScore))"
        }
        return "Hint"
    }

    public func triggerHint() {
        guard suggestedMoveDirection != nil else {
            return
        }
        onHint?()
    }

    public var body: some View {
        VStack(spacing: 16) {
            PuzzleHeaderView(
                currentScore: state.currentScore,
                bestScore: state.bestScore,
                canUndo: state.canUndo,
                selectedSize: state.selectedSize,
                onUndo: onUndo,
                onReset: onReset,
                onSelectSize: onSelectSize,
                isScoreHidden: shouldHideScoreInFocusMode
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(state.headerAccessibilityLabel))

            MergeComboBadgeView(snapshot: state.comboSnapshot, palette: palette)
                .opacity(secondaryChromeOpacity)

            if let summary = storeErrorRecoverySummary, let hint = storeErrorRecoveryHint {
                StoreErrorRecoverySummaryBannerView(
                    summaryText: summary,
                    hintText: hint
                )
            }

            if let milestoneStoreError {
                TileMilestoneStoreErrorBannerView(
                    error: milestoneStoreError,
                    onReset: onResetMilestones
                )
            }

            if let milestoneUnlockNotice {
                TileMilestoneUnlockBannerView(
                    notice: milestoneUnlockNotice,
                    onDismiss: onDismissMilestoneNotice
                )
            }

            if let achievementSnapshot {
                PlayerAchievementSummaryView(snapshot: achievementSnapshot)
            }

            if let milestoneSnapshot {
                TileMilestoneSummaryView(snapshot: milestoneSnapshot)
            }

            if let dailyPlayGoalStoreError {
                DailyPlayGoalStoreErrorBannerView(
                    error: dailyPlayGoalStoreError,
                    onReset: onResetDailyPlayGoal
                )
            }

            if let dailyPlayGoalSnapshot {
                DailyPlayGoalCardView(snapshot: dailyPlayGoalSnapshot)
            }

            if let coinWalletError {
                CoinWalletErrorBannerView(
                    error: coinWalletError,
                    onReset: onResetCoinWallet
                )
            }

            if let coinWalletSnapshot {
                CoinWalletBadgeView(snapshot: coinWalletSnapshot)
            }

            if let hintQuotaError {
                HintQuotaErrorBannerView(
                    error: hintQuotaError,
                    onReset: onResetHintQuota
                )
            }

            if let hintQuotaSnapshot {
                HintQuotaBadgeView(snapshot: hintQuotaSnapshot, countdownSeconds: hintQuotaCountdownSeconds)
            }

            if let powerUpErrorMessage {
                BoardPowerUpErrorBannerView(
                    message: powerUpErrorMessage,
                    onReset: onResetPowerUps
                )
            }

            if let powerUpSnapshot {
                BoardPowerUpBarView(
                    snapshot: powerUpSnapshot,
                    isBoardFinished: state.isBoardFinished,
                    onSelectPowerUp: { onSelectPowerUp?($0) }
                )
            }

            if let weeklyLeaderboardStoreError {
                WeeklyLeaderboardErrorBannerView(
                    error: weeklyLeaderboardStoreError,
                    onReset: onResetWeeklyLeaderboard
                )
            }

            if let weeklyLeaderboardSnapshot {
                WeeklyLeaderboardCardView(snapshot: weeklyLeaderboardSnapshot)
            }

            if let loginStreakError {
                LoginStreakErrorBannerView(
                    error: loginStreakError,
                    onReset: onResetLoginStreak
                )
            }

            if let loginStreakSnapshot {
                LoginStreakCardView(
                    snapshot: loginStreakSnapshot,
                    onClaim: onClaimLoginStreak
                )
            }

            if let weeklyQuestError {
                WeeklyQuestErrorBannerView(
                    error: weeklyQuestError,
                    onReset: onResetWeeklyQuests
                )
            }

            if let weeklyQuestSnapshot {
                WeeklyQuestCardView(
                    snapshot: weeklyQuestSnapshot,
                    onClaim: onClaimWeeklyQuest
                )
            }

            if let boardSkinError {
                BoardSkinUnlockErrorBannerView(
                    error: boardSkinError,
                    onReset: onResetBoardSkins
                )
            }

            if let boardSkinSnapshot {
                BoardSkinGalleryCardView(
                    snapshot: boardSkinSnapshot,
                    onSelect: onSelectBoardSkin
                )
            }

            if let soundHapticsProfileError {
                SoundAndHapticsProfileErrorBannerView(
                    error: soundHapticsProfileError,
                    onReset: onResetSoundHapticsProfile
                )
            }

            if let soundHapticsProfileSnapshot {
                SoundAndHapticsProfileCardView(
                    snapshot: soundHapticsProfileSnapshot,
                    onSelectPreset: onSelectFeedbackPreset,
                    onToggleMute: onToggleFeedbackMute
                )
            }

            if let moveUndoQuotaError {
                MoveUndoQuotaErrorBannerView(
                    error: moveUndoQuotaError,
                    onReset: onResetMoveUndoQuota
                )
            }

            if let moveUndoQuotaSnapshot {
                MoveUndoQuotaBadgeView(snapshot: moveUndoQuotaSnapshot)
            }

            if let comboStreakError {
                ComboStreakErrorBannerView(
                    error: comboStreakError,
                    onReset: onResetComboStreak
                )
            }

            if let comboStreakSnapshot {
                ComboStreakBadgeView(snapshot: comboStreakSnapshot)
            }

            if let playtimeSessionError {
                PlaytimeErrorBannerView(
                    error: playtimeSessionError,
                    onReset: onResetPlaytimeSession
                )
            }

            if let playtimeSessionSnapshot, !shouldHideTimerInFocusMode {
                PlaytimeSummaryCardView(snapshot: playtimeSessionSnapshot)
            }

            if let tilePaletteAccessibilityError {
                TilePaletteAccessibilityErrorBannerView(
                    error: tilePaletteAccessibilityError,
                    onReset: onResetTilePaletteAccessibility
                )
            }

            if let tilePaletteAccessibilitySnapshot {
                TilePaletteAccessibilityCardView(
                    snapshot: tilePaletteAccessibilitySnapshot,
                    onSelectMode: onSelectTilePaletteMode,
                    onToggleBoldLabels: onToggleBoldTileLabels,
                    onToggleReducedMotion: onToggleReducedMotion
                )
            }

            if shouldShowBoardSnapshotGalleryCard {
                BoardSnapshotGalleryCardView(
                    snapshot: boardSnapshotGallerySnapshot ?? BoardSnapshotGallerySnapshot(),
                    error: boardSnapshotGalleryError,
                    onReset: onResetBoardSnapshotGallery
                )
            }

            if shouldShowTileLabelContrastBadge {
                TileLabelContrastBadgeView(
                    preference: tileLabelContrastPreference ?? TileLabelContrastPreference(),
                    error: tileLabelContrastError,
                    measuredMinRatio: boardMinimumContrastRatio,
                    isBelowThreshold: isBoardBelowContrastThreshold,
                    failingTileValues: failingBoardContrastTileValues
                )
            }

            if shouldShowDailyStreakShieldCard {
                DailyStreakShieldCardView(
                    snapshot: dailyStreakShieldSnapshot ?? DailyStreakShieldSnapshot(),
                    error: dailyStreakShieldError,
                    onUseShield: onUseDailyStreakShield,
                    onReset: onResetDailyStreakShield
                )
            }

            if shouldShowMoveReplayTimelineCard {
                MoveReplayTimelineCardView(
                    snapshot: moveReplayTimelineSnapshot ?? MoveReplayTimelineSnapshot(),
                    error: moveReplayTimelineError,
                    onStepBackward: onStepReplayBackward,
                    onTogglePlayback: onToggleReplayPlayback,
                    onStepForward: onStepReplayForward,
                    onReset: onResetMoveReplayTimeline
                )
            }

            if shouldShowGameOverInsightCard {
                GameOverInsightSummaryCardView(
                    snapshot: gameOverInsightSnapshot ?? GameOverInsightSnapshot(),
                    error: gameOverInsightError,
                    onReset: onResetGameOverInsights
                )
            }

            if shouldShowSwipeSensitivityCard {
                SwipeSensitivityCardView(
                    snapshot: swipeSensitivitySnapshot ?? SwipeSensitivitySnapshot(),
                    error: swipeSensitivityError,
                    onSelectPreset: onSelectSwipeSensitivityPreset,
                    onToggleDiagonalTolerance: onToggleSwipeDiagonalTolerance,
                    onReset: onResetSwipeSensitivity
                )
            }

            if let quickPauseError {
                QuickPauseErrorBannerView(
                    error: quickPauseError,
                    onReset: onResetQuickPause
                )
            }

            if let quickPauseSnapshot {
                QuickPauseOverlayCardView(
                    snapshot: quickPauseSnapshot,
                    onResume: onResumeGame
                )
            }

            if let tutorialOnboardingError {
                TutorialOnboardingErrorBannerView(
                    error: tutorialOnboardingError,
                    onRestart: onRestartTutorial
                )
            }

            if let tutorialOnboardingSnapshot {
                TutorialProgressCardView(
                    snapshot: tutorialOnboardingSnapshot,
                    onSkip: onSkipTutorial
                )
            }

            if let sessionBookmarkError {
                SessionBookmarkErrorBannerView(
                    error: sessionBookmarkError,
                    onReset: onResetSessionBookmarks
                )
            }

            if let sessionBookmarkSnapshot {
                SessionBookmarkCardView(
                    snapshot: sessionBookmarkSnapshot,
                    onRemove: onRemoveSessionBookmark
                )
                .opacity(secondaryChromeOpacity)
            }

            if let movePaceError {
                MovePaceErrorBannerView(
                    error: movePaceError,
                    onReset: onResetMovePace
                )
            }

            if let movePaceSnapshot {
                MovePaceCardView(snapshot: movePaceSnapshot)
                    .opacity(secondaryChromeOpacity)
            }

            if let focusModeError {
                FocusModeErrorBannerView(
                    error: focusModeError,
                    onReset: onResetFocusMode
                )
            }

            if let focusModeSnapshot {
                FocusModeCardView(
                    snapshot: focusModeSnapshot,
                    onSelectPreset: onSelectFocusModePreset
                )
            }

            if let personalBestArchiveError {
                PersonalBestArchiveErrorBannerView(
                    error: personalBestArchiveError,
                    onReset: onResetPersonalBestArchive
                )
            }

            if let personalBestArchiveSnapshot {
                PersonalBestArchiveCardView(snapshot: personalBestArchiveSnapshot)
                    .opacity(secondaryChromeOpacity)
            }

            if let warmupDrillError {
                WarmupDrillErrorBannerView(
                    error: warmupDrillError,
                    onReset: onResetWarmupDrill
                )
            }

            if let warmupDrillSnapshot {
                WarmupDrillCardView(snapshot: warmupDrillSnapshot)
                    .opacity(secondaryChromeOpacity)
            }

            if let cornerAnchorError {
                CornerAnchorErrorBannerView(
                    error: cornerAnchorError,
                    onReset: onResetCornerAnchor
                )
            }

            if let cornerAnchorSnapshot {
                CornerAnchorCardView(
                    snapshot: cornerAnchorSnapshot,
                    onSelectCorner: onSelectCornerAnchor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let mergeEfficiencyError {
                MergeEfficiencyErrorBannerView(
                    error: mergeEfficiencyError,
                    onReset: onResetMergeEfficiency
                )
            }

            if let mergeEfficiencySnapshot {
                MergeEfficiencyCardView(snapshot: mergeEfficiencySnapshot)
                    .opacity(secondaryChromeOpacity)
            }

            if let tileGoalTargetError {
                TileGoalTargetErrorBannerView(
                    error: tileGoalTargetError,
                    onReset: onResetTileGoalTarget
                )
            }

            if let tileGoalTargetSnapshot {
                TileGoalTargetCardView(
                    snapshot: tileGoalTargetSnapshot,
                    onSelectTarget: onSelectTileGoalTarget
                )
                .opacity(secondaryChromeOpacity)
            }

            if let restReminderError {
                RestReminderErrorBannerView(
                    error: restReminderError,
                    onReset: onResetRestReminder
                )
            }

            if let restReminderSnapshot {
                RestReminderCardView(
                    snapshot: restReminderSnapshot,
                    onAcknowledgeBreak: onAcknowledgeRestReminderBreak
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardPresetFavoritesError {
                BoardPresetFavoritesErrorBannerView(
                    error: boardPresetFavoritesError,
                    onReset: onResetBoardPresetFavorites
                )
            }

            if let boardPresetFavoritesSnapshot {
                BoardPresetFavoritesCardView(
                    snapshot: boardPresetFavoritesSnapshot,
                    onSelectPreset: onSelectBoardPresetFavorite
                )
                .opacity(secondaryChromeOpacity)
            }

            if let endlessScoreGoalError {
                EndlessScoreGoalErrorBannerView(
                    error: endlessScoreGoalError,
                    onReset: onResetEndlessScoreGoal
                )
            }

            if let endlessScoreGoalSnapshot {
                EndlessScoreGoalCardView(
                    snapshot: endlessScoreGoalSnapshot,
                    onSelectTarget: onSelectEndlessScoreGoalTarget
                )
                .opacity(secondaryChromeOpacity)
            }

            if let undoStreakError {
                UndoStreakErrorBannerView(
                    error: undoStreakError,
                    onReset: onResetUndoStreak
                )
            }

            if let undoStreakSnapshot {
                UndoStreakCardView(snapshot: undoStreakSnapshot)
                    .opacity(secondaryChromeOpacity)
            }

            if let milestoneCelebrationError {
                MilestoneCelebrationErrorBannerView(
                    error: milestoneCelebrationError,
                    onReset: onResetMilestoneCelebration
                )
            }

            if let milestoneCelebrationSnapshot {
                MilestoneCelebrationBannerView(
                    snapshot: milestoneCelebrationSnapshot,
                    onDismiss: onDismissMilestoneCelebration
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileDiscoveryLogError {
                TileDiscoveryLogErrorBannerView(
                    error: tileDiscoveryLogError,
                    onReset: onResetTileDiscoveryLog
                )
            }

            if let tileDiscoveryLogSnapshot {
                TileDiscoveryLogCardView(snapshot: tileDiscoveryLogSnapshot)
                    .opacity(secondaryChromeOpacity)
            }

            if let sessionGoalChecklistError {
                SessionGoalChecklistErrorBannerView(
                    error: sessionGoalChecklistError,
                    onReset: onResetSessionGoalChecklist
                )
            }

            if let sessionGoalChecklistSnapshot {
                SessionGoalChecklistCardView(snapshot: sessionGoalChecklistSnapshot)
                    .opacity(secondaryChromeOpacity)
            }
            if let scoreTargetAlertError {
                ScoreTargetAlertErrorBannerView(
                    error: scoreTargetAlertError,
                    onReset: onResetScoreTargetAlert
                )
            }
            if let scoreTargetAlertSnapshot {
                ScoreTargetAlertCardView(
                    snapshot: scoreTargetAlertSnapshot,
                    currentScore: state.currentScore,
                    onDismiss: onDismissScoreTargetAlert,
                    onSelectTarget: onSelectScoreTarget
                )
                .opacity(secondaryChromeOpacity)
            }
            if let comboBonusBannerError {
                ComboBonusBannerErrorBannerView(
                    error: comboBonusBannerError,
                    onReset: onResetComboBonusBanner
                )
            }
            if let comboBonusBannerSnapshot {
                ComboBonusBannerCardView(
                    snapshot: comboBonusBannerSnapshot,
                    onDismiss: onDismissComboBonusBanner
                )
                .opacity(secondaryChromeOpacity)
            }
            if let dailyStreakFreezeError {
                DailyStreakFreezeErrorBannerView(
                    error: dailyStreakFreezeError,
                    onReset: onResetDailyStreakFreeze
                )
            }
            if let dailyStreakFreezeSnapshot {
                DailyStreakFreezeCardView(
                    snapshot: dailyStreakFreezeSnapshot,
                    currentDateKey: dailyStreakFreezeCurrentDateKey ?? dailyDateIdentifier ?? "",
                    onUseFreeze: onUseDailyStreakFreeze
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileThemeFavoritesError {
                TileThemeFavoritesErrorBannerView(
                    error: tileThemeFavoritesError,
                    onReset: onResetTileThemeFavorites
                )
            }
            if let tileThemeFavoritesSnapshot {
                TileThemeFavoritesCardView(
                    snapshot: tileThemeFavoritesSnapshot,
                    onSelectTheme: onSelectFavoriteTileTheme
                )
                .opacity(secondaryChromeOpacity)
            }
            if let milestoneAudioCuePreferencesError {
                MilestoneAudioCuePreferencesErrorBannerView(
                    error: milestoneAudioCuePreferencesError,
                    onReset: onResetMilestoneAudioCuePreferences
                )
            }
            if let milestoneAudioCuePreferencesSnapshot {
                MilestoneAudioCuePreferencesCardView(
                    snapshot: milestoneAudioCuePreferencesSnapshot,
                    onToggleEnabled: onToggleMilestoneAudioCueEnabled,
                    onSelectStyle: onSelectMilestoneAudioCueStyle,
                    onSelectMinimumTile: onSelectMilestoneAudioCueMinimumTile
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardRotationHintError {
                BoardRotationHintErrorBannerView(
                    error: boardRotationHintError,
                    onReset: onResetBoardRotationHint
                )
            }
            if let boardRotationHintSnapshot {
                BoardRotationHintCardView(
                    snapshot: boardRotationHintSnapshot,
                    onDismiss: onDismissBoardRotationHint,
                    onToggleEnabled: onToggleBoardRotationHintEnabled,
                    onSelectDirection: onSelectBoardRotationHintDirection
                )
                .opacity(secondaryChromeOpacity)
            }
            if let sessionTimerModeError {
                SessionTimerModeErrorBannerView(
                    error: sessionTimerModeError,
                    onReset: onResetSessionTimerMode
                )
            }
            if let sessionTimerModeSnapshot {
                SessionTimerModeCardView(
                    snapshot: sessionTimerModeSnapshot,
                    onSelectStyle: onSelectSessionTimerStyle,
                    onSelectCountdownMinutes: onSelectSessionTimerCountdownMinutes,
                    onToggleShowSeconds: onToggleSessionTimerShowSeconds
                )
                .opacity(secondaryChromeOpacity)
            }
            if let quickRestartGuardError {
                QuickRestartGuardErrorBannerView(
                    error: quickRestartGuardError,
                    onReset: onResetQuickRestartGuard
                )
            }
            if let quickRestartGuardSnapshot {
                QuickRestartGuardCardView(
                    snapshot: quickRestartGuardSnapshot,
                    onToggleEnabled: onToggleQuickRestartGuardEnabled,
                    onSelectThreshold: onSelectQuickRestartGuardThreshold
                )
                .opacity(secondaryChromeOpacity)
            }
            if let mergeChainGoalError {
                MergeChainGoalErrorBannerView(
                    error: mergeChainGoalError,
                    onReset: onResetMergeChainGoal
                )
            }
            if let mergeChainGoalSnapshot {
                MergeChainGoalCardView(
                    snapshot: mergeChainGoalSnapshot,
                    onToggleEnabled: onToggleMergeChainGoalEnabled,
                    onSelectTarget: onSelectMergeChainGoalTarget
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardContrastPresetError {
                BoardContrastPresetErrorBannerView(
                    error: boardContrastPresetError,
                    onReset: onResetBoardContrastPreset
                )
            }
            if let boardContrastPresetSnapshot {
                BoardContrastPresetCardView(
                    snapshot: boardContrastPresetSnapshot,
                    onSelectLevel: onSelectBoardContrastLevel,
                    onToggleBoldLabels: onToggleBoardContrastBoldLabels,
                    onToggleOutlineEmptyCells: onToggleBoardContrastOutlineEmptyCells
                )
                .opacity(secondaryChromeOpacity)
            }
            if let touchTargetSizePreferenceError {
                TouchTargetSizePreferenceErrorBannerView(
                    error: touchTargetSizePreferenceError,
                    onReset: onResetTouchTargetSizePreference
                )
            }
            if let touchTargetSizePreferenceSnapshot {
                TouchTargetSizePreferenceCardView(
                    snapshot: touchTargetSizePreferenceSnapshot,
                    onSelectOption: onSelectTouchTargetSizeOption,
                    onToggleExpandMargins: onToggleTouchTargetExpandMargins
                )
                .opacity(secondaryChromeOpacity)
            }
            if let scorePopupStyleError {
                ScorePopupStyleErrorBannerView(
                    error: scorePopupStyleError,
                    onReset: onResetScorePopupStyle
                )
            }
            if let scorePopupStyleSnapshot {
                ScorePopupStyleCardView(
                    snapshot: scorePopupStyleSnapshot,
                    onSelectStyle: onSelectScorePopupStyle,
                    onSelectMinimumPoints: onSelectScorePopupMinimumPoints,
                    onTogglePlusSign: onToggleScorePopupPlusSign
                )
                .opacity(secondaryChromeOpacity)
            }
            if let autoSaveIntervalPreferenceError {
                AutoSaveIntervalPreferenceErrorBannerView(
                    error: autoSaveIntervalPreferenceError,
                    onReset: onResetAutoSaveIntervalPreference
                )
            }
            if let autoSaveIntervalPreferenceSnapshot {
                AutoSaveIntervalPreferenceCardView(
                    snapshot: autoSaveIntervalPreferenceSnapshot,
                    onSelectInterval: onSelectAutoSaveInterval,
                    onToggleSaveOnBackground: onToggleAutoSaveOnBackground
                )
                .opacity(secondaryChromeOpacity)
            }
            if let keyboardShortcutHintBannerError {
                KeyboardShortcutHintBannerErrorView(
                    error: keyboardShortcutHintBannerError,
                    onReset: onResetKeyboardShortcutHintBanner
                )
            }
            if let keyboardShortcutHintBannerSnapshot {
                KeyboardShortcutHintBannerCardView(
                    snapshot: keyboardShortcutHintBannerSnapshot,
                    onSelectLayout: onSelectKeyboardShortcutHintLayout,
                    onDismiss: onDismissKeyboardShortcutHintBanner,
                    onShow: onShowKeyboardShortcutHintBanner
                )
                .opacity(secondaryChromeOpacity)
            }
            if let idleReminderBannerError {
                IdleReminderBannerErrorView(
                    error: idleReminderBannerError,
                    onReset: onResetIdleReminderBanner
                )
            }
            if let idleReminderBannerSnapshot {
                IdleReminderBannerCardView(
                    snapshot: idleReminderBannerSnapshot,
                    onToggleEnabled: onToggleIdleReminderBannerEnabled,
                    onSelectDelay: onSelectIdleReminderBannerDelay
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileSpawnAnimationPresetError {
                TileSpawnAnimationPresetErrorBannerView(
                    error: tileSpawnAnimationPresetError,
                    onReset: onResetTileSpawnAnimationPreset
                )
            }
            if let tileSpawnAnimationPresetSnapshot {
                TileSpawnAnimationPresetCardView(
                    snapshot: tileSpawnAnimationPresetSnapshot,
                    onSelectStyle: onSelectTileSpawnAnimationStyle,
                    onSelectDuration: onSelectTileSpawnAnimationDuration,
                    onToggleReduceMotion: onToggleTileSpawnAnimationReduceMotion
                )
                .opacity(secondaryChromeOpacity)
            }
            if let undoConfirmGuardError {
                UndoConfirmGuardErrorBannerView(
                    error: undoConfirmGuardError,
                    onReset: onResetUndoConfirmGuard
                )
            }
            if let undoConfirmGuardSnapshot {
                UndoConfirmGuardCardView(
                    snapshot: undoConfirmGuardSnapshot,
                    onToggleEnabled: onToggleUndoConfirmGuardEnabled,
                    onSelectThreshold: onSelectUndoConfirmGuardThreshold,
                    onToggleConfirmFirstUndo: onToggleUndoConfirmGuardFirstUndo
                )
                .opacity(secondaryChromeOpacity)
            }
            if let gridLineOpacityPresetError {
                GridLineOpacityPresetErrorBannerView(
                    error: gridLineOpacityPresetError,
                    onReset: onResetGridLineOpacityPreset
                )
            }
            if let gridLineOpacityPresetSnapshot {
                GridLineOpacityPresetCardView(
                    snapshot: gridLineOpacityPresetSnapshot,
                    onSelectLevel: onSelectGridLineOpacityLevel,
                    onToggleCornerGuideDots: onToggleGridLineCornerGuideDots,
                    onToggleThickerOuterBorder: onToggleGridLineThickerOuterBorder
                )
                .opacity(secondaryChromeOpacity)
            }
            if let movePreviewHighlightError {
                MovePreviewHighlightErrorBannerView(
                    error: movePreviewHighlightError,
                    onReset: onResetMovePreviewHighlight
                )
            }
            if let movePreviewHighlightSnapshot {
                MovePreviewHighlightCardView(
                    snapshot: movePreviewHighlightSnapshot,
                    onSelectIntensity: onSelectMovePreviewIntensity,
                    onToggleMergeTargets: onToggleMovePreviewMergeTargets,
                    onToggleEmptyDestinations: onToggleMovePreviewEmptyDestinations
                )
                .opacity(secondaryChromeOpacity)
            }
            if let cornerBadgeStyleError {
                CornerBadgeStyleErrorBannerView(
                    error: cornerBadgeStyleError,
                    onReset: onResetCornerBadgeStyle
                )
            }
            if let cornerBadgeStyleSnapshot {
                CornerBadgeStyleCardView(
                    snapshot: cornerBadgeStyleSnapshot,
                    onSelectVariant: onSelectCornerBadgeVariant,
                    onToggleMultiplierText: onToggleCornerBadgeMultiplierText,
                    onTogglePulseOnNewBest: onToggleCornerBadgePulseOnNewBest
                )
                .opacity(secondaryChromeOpacity)
            }
            if let hapticPatternPresetError {
                HapticPatternPresetErrorBannerView(
                    error: hapticPatternPresetError,
                    onReset: onResetHapticPatternPreset
                )
            }
            if let hapticPatternPresetSnapshot {
                HapticPatternPresetCardView(
                    snapshot: hapticPatternPresetSnapshot,
                    onSelectProfile: onSelectHapticPatternProfile,
                    onToggleMergeHaptic: onToggleHapticPatternMerge,
                    onToggleBoundaryBumpHaptic: onToggleHapticPatternBoundaryBump
                )
                .opacity(secondaryChromeOpacity)
            }
            if let highScoreBannerStyleError {
                HighScoreBannerStyleErrorBannerView(
                    error: highScoreBannerStyleError,
                    onReset: onResetHighScoreBannerStyle
                )
            }
            if let highScoreBannerStyleSnapshot {
                HighScoreBannerStyleCardView(
                    snapshot: highScoreBannerStyleSnapshot,
                    onSelectVariant: onSelectHighScoreBannerVariant,
                    onToggleDeltaPoints: onToggleHighScoreBannerDeltaPoints,
                    onSelectAutoDismissSeconds: onSelectHighScoreBannerAutoDismissSeconds
                )
                .opacity(secondaryChromeOpacity)
            }
            if let gestureDeadzonePresetError {
                GestureDeadzonePresetErrorBannerView(
                    error: gestureDeadzonePresetError,
                    onReset: onResetGestureDeadzonePreset
                )
            }
            if let gestureDeadzonePresetSnapshot {
                GestureDeadzonePresetCardView(
                    snapshot: gestureDeadzonePresetSnapshot,
                    onSelectDistance: onSelectGestureDeadzoneDistance,
                    onToggleDirectionalLock: onToggleGestureDeadzoneDirectionalLock,
                    onToggleIgnoreEdgeSwipes: onToggleGestureDeadzoneIgnoreEdgeSwipes
                )
                .opacity(secondaryChromeOpacity)
            }
            if let comboGlowStyleError {
                ComboGlowStyleErrorBannerView(
                    error: comboGlowStyleError,
                    onReset: onResetComboGlowStyle
                )
            }
            if let comboGlowStyleSnapshot {
                ComboGlowStyleCardView(
                    snapshot: comboGlowStyleSnapshot,
                    onSelectMode: onSelectComboGlowMode,
                    onSelectMinimumComboCount: onSelectComboGlowMinimumComboCount,
                    onTogglePulseWithSound: onToggleComboGlowPulseWithSound
                )
                .opacity(secondaryChromeOpacity)
            }
            if let pauseOverlayStyleError {
                PauseOverlayStyleErrorBannerView(
                    error: pauseOverlayStyleError,
                    onReset: onResetPauseOverlayStyle
                )
            }
            if let pauseOverlayStyleSnapshot {
                PauseOverlayStyleCardView(
                    snapshot: pauseOverlayStyleSnapshot,
                    onSelectBackdrop: onSelectPauseOverlayBackdrop,
                    onToggleHideBoardTiles: onTogglePauseOverlayHideBoardTiles,
                    onToggleShowSessionSummary: onTogglePauseOverlayShowSessionSummary
                )
                .opacity(secondaryChromeOpacity)
            }
            if let moveHistoryDensityError {
                MoveHistoryDensityErrorBannerView(
                    error: moveHistoryDensityError,
                    onReset: onResetMoveHistoryDensity
                )
            }
            if let moveHistoryDensitySnapshot {
                MoveHistoryDensityCardView(
                    snapshot: moveHistoryDensitySnapshot,
                    onSelectLayoutMode: onSelectMoveHistoryLayoutMode,
                    onSelectMaxEntries: onSelectMoveHistoryMaxEntries,
                    onToggleDirectionArrows: onToggleMoveHistoryDirectionArrows
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileShadowDepthError {
                TileShadowDepthErrorBannerView(
                    error: tileShadowDepthError,
                    onReset: onResetTileShadowDepth
                )
            }
            if let tileShadowDepthSnapshot {
                TileShadowDepthCardView(
                    snapshot: tileShadowDepthSnapshot,
                    onSelectLevel: onSelectTileShadowLevel,
                    onToggleBoostHighValueTiles: onToggleTileShadowBoostHighValueTiles,
                    onToggleSoftenInDarkMode: onToggleTileShadowSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardPaddingPresetError {
                BoardPaddingPresetErrorBannerView(
                    error: boardPaddingPresetError,
                    onReset: onResetBoardPaddingPreset
                )
            }
            if let boardPaddingPresetSnapshot {
                BoardPaddingPresetCardView(
                    snapshot: boardPaddingPresetSnapshot,
                    onSelectOption: onSelectBoardPaddingOption,
                    onToggleCenterVertically: onToggleBoardPaddingCenterVertically,
                    onToggleCompactInLandscape: onToggleBoardPaddingCompactInLandscape
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileCornerRadiusPresetError {
                TileCornerRadiusPresetErrorBannerView(
                    error: tileCornerRadiusPresetError,
                    onReset: onResetTileCornerRadiusPreset
                )
            }
            if let tileCornerRadiusPresetSnapshot {
                TileCornerRadiusPresetCardView(
                    snapshot: tileCornerRadiusPresetSnapshot,
                    onSelectOption: onSelectTileCornerRadiusOption,
                    onToggleScaleWithTileSize: onToggleTileCornerRadiusScaleWithTileSize,
                    onToggleMatchBoardCorner: onToggleTileCornerRadiusMatchBoardCorner
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardBackgroundTexturePresetError {
                BoardBackgroundTexturePresetErrorBannerView(
                    error: boardBackgroundTexturePresetError,
                    onReset: onResetBoardBackgroundTexturePreset
                )
            }
            if let boardBackgroundTexturePresetSnapshot {
                BoardBackgroundTexturePresetCardView(
                    snapshot: boardBackgroundTexturePresetSnapshot,
                    onSelectTexture: onSelectBoardBackgroundTexture,
                    onToggleHighContrastSoftening: onToggleBoardBackgroundHighContrastSoftening,
                    onToggleMatchSystemAppearance: onToggleBoardBackgroundMatchSystemAppearance
                )
                .opacity(secondaryChromeOpacity)
            }
            if let moveSoundPitchPresetError {
                MoveSoundPitchPresetErrorBannerView(
                    error: moveSoundPitchPresetError,
                    onReset: onResetMoveSoundPitchPreset
                )
            }
            if let moveSoundPitchPresetSnapshot {
                MoveSoundPitchPresetCardView(
                    snapshot: moveSoundPitchPresetSnapshot,
                    onSelectScale: onSelectMoveSoundPitchScale,
                    onToggleScaleWithCombo: onToggleMoveSoundPitchScaleWithCombo,
                    onToggleRespectSilentMode: onToggleMoveSoundPitchRespectSilentMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileFontWeightPresetError {
                TileFontWeightPresetErrorBannerView(
                    error: tileFontWeightPresetError,
                    onReset: onResetTileFontWeightPreset
                )
            }
            if let tileFontWeightPresetSnapshot {
                TileFontWeightPresetCardView(
                    snapshot: tileFontWeightPresetSnapshot,
                    onSelectWeight: onSelectTileFontWeight,
                    onToggleAutoShrinkLargeValues: onToggleTileFontWeightAutoShrinkLargeValues,
                    onToggleTabularDigits: onToggleTileFontWeightTabularDigits
                )
                .opacity(secondaryChromeOpacity)
            }
            if let swipeTrailStylePresetError {
                SwipeTrailStylePresetErrorBannerView(
                    error: swipeTrailStylePresetError,
                    onReset: onResetSwipeTrailStylePreset
                )
            }
            if let swipeTrailStylePresetSnapshot {
                SwipeTrailStylePresetCardView(
                    snapshot: swipeTrailStylePresetSnapshot,
                    onSelectStyle: onSelectSwipeTrailStyle,
                    onToggleScaleWithVelocity: onToggleSwipeTrailScaleWithVelocity,
                    onToggleFadeOnRelease: onToggleSwipeTrailFadeOnRelease
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardGlowFramePresetError {
                BoardGlowFramePresetErrorBannerView(
                    error: boardGlowFramePresetError,
                    onReset: onResetBoardGlowFramePreset
                )
            }
            if let boardGlowFramePresetSnapshot {
                BoardGlowFramePresetCardView(
                    snapshot: boardGlowFramePresetSnapshot,
                    onSelectStyle: onSelectBoardGlowFrameStyle,
                    onTogglePulseOnCombo: onToggleBoardGlowFramePulseOnCombo,
                    onToggleDimInLowPowerMode: onToggleBoardGlowFrameDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tilePopEffectPresetError {
                TilePopEffectPresetErrorBannerView(
                    error: tilePopEffectPresetError,
                    onReset: onResetTilePopEffectPreset
                )
            }
            if let tilePopEffectPresetSnapshot {
                TilePopEffectPresetCardView(
                    snapshot: tilePopEffectPresetSnapshot,
                    onSelectEffect: onSelectTilePopEffect,
                    onToggleScaleWithCombo: onToggleTilePopEffectScaleWithCombo,
                    onToggleRespectReduceMotion: onToggleTilePopEffectRespectReduceMotion
                )
                .opacity(secondaryChromeOpacity)
            }
            if let victoryConfettiPresetError {
                VictoryConfettiPresetErrorBannerView(
                    error: victoryConfettiPresetError,
                    onReset: onResetVictoryConfettiPreset
                )
            }
            if let victoryConfettiPresetSnapshot {
                VictoryConfettiPresetCardView(
                    snapshot: victoryConfettiPresetSnapshot,
                    onSelectStyle: onSelectVictoryConfettiStyle,
                    onToggleReduceInLowPowerMode: onToggleVictoryConfettiReduceInLowPowerMode,
                    onToggleRespectReduceMotion: onToggleVictoryConfettiRespectReduceMotion
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardGridStylePresetError {
                BoardGridStylePresetErrorBannerView(
                    error: boardGridStylePresetError,
                    onReset: onResetBoardGridStylePreset
                )
            }
            if let boardGridStylePresetSnapshot {
                BoardGridStylePresetCardView(
                    snapshot: boardGridStylePresetSnapshot,
                    onSelectStyle: onSelectBoardGridStyle,
                    onToggleScaleWithBoardSize: onToggleBoardGridScaleWithBoardSize,
                    onToggleBoostContrastInDarkMode: onToggleBoardGridBoostContrastInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let scoreMilestoneAlertPresetError {
                ScoreMilestoneAlertPresetErrorBannerView(
                    error: scoreMilestoneAlertPresetError,
                    onReset: onResetScoreMilestoneAlertPreset
                )
            }
            if let scoreMilestoneAlertPresetSnapshot {
                ScoreMilestoneAlertPresetCardView(
                    snapshot: scoreMilestoneAlertPresetSnapshot,
                    onSelectStyle: onSelectScoreMilestoneAlertStyle,
                    onToggleRespectDoNotDisturb: onToggleScoreMilestoneAlertRespectDoNotDisturb,
                    onToggleBoostHighContrast: onToggleScoreMilestoneAlertBoostHighContrast
                )
                .opacity(secondaryChromeOpacity)
            }
            if let turnHintDelayPresetError {
                TurnHintDelayPresetErrorBannerView(
                    error: turnHintDelayPresetError,
                    onReset: onResetTurnHintDelayPreset
                )
            }
            if let turnHintDelayPresetSnapshot {
                TurnHintDelayPresetCardView(
                    snapshot: turnHintDelayPresetSnapshot,
                    onSelectPreset: onSelectTurnHintDelayPreset,
                    onToggleShortenForBeginners: onToggleTurnHintDelayShortenForBeginners,
                    onTogglePauseWhenIdleOverLimit: onToggleTurnHintDelayPauseWhenIdleOverLimit
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileLabelFormatPresetError {
                TileLabelFormatPresetErrorBannerView(
                    error: tileLabelFormatPresetError,
                    onReset: onResetTileLabelFormatPreset
                )
            }
            if let tileLabelFormatPresetSnapshot {
                TileLabelFormatPresetCardView(
                    snapshot: tileLabelFormatPresetSnapshot,
                    onSelectFormat: onSelectTileLabelFormat,
                    onToggleUppercaseSuffix: onToggleTileLabelFormatUppercaseSuffix,
                    onToggleShowBasePrefix: onToggleTileLabelFormatShowBasePrefix
                )
                .opacity(secondaryChromeOpacity)
            }
            if let mergeStreakBannerPresetError {
                MergeStreakBannerPresetErrorBannerView(
                    error: mergeStreakBannerPresetError,
                    onReset: onResetMergeStreakBannerPreset
                )
            }
            if let mergeStreakBannerPresetSnapshot {
                MergeStreakBannerPresetCardView(
                    snapshot: mergeStreakBannerPresetSnapshot,
                    onSelectStyle: onSelectMergeStreakBannerStyle,
                    onToggleShowMultiplierBadge: onToggleMergeStreakBannerShowMultiplierBadge,
                    onToggleKeepVisibleDuringCombo: onToggleMergeStreakBannerKeepVisibleDuringCombo
                )
                .opacity(secondaryChromeOpacity)
            }
            if let gameOverSummaryStylePresetError {
                GameOverSummaryStylePresetErrorBannerView(
                    error: gameOverSummaryStylePresetError,
                    onReset: onResetGameOverSummaryStylePreset
                )
            }
            if let gameOverSummaryStylePresetSnapshot {
                GameOverSummaryStylePresetCardView(
                    snapshot: gameOverSummaryStylePresetSnapshot,
                    onSelectStyle: onSelectGameOverSummaryStyle,
                    onToggleBoostHighContrast: onToggleGameOverSummaryBoostHighContrast,
                    onToggleIncludeShareBadge: onToggleGameOverSummaryIncludeShareBadge
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileShimmerEffectPresetError {
                TileShimmerEffectPresetErrorBannerView(
                    error: tileShimmerEffectPresetError,
                    onReset: onResetTileShimmerEffectPreset
                )
            }
            if let tileShimmerEffectPresetSnapshot {
                TileShimmerEffectPresetCardView(
                    snapshot: tileShimmerEffectPresetSnapshot,
                    onSelectStyle: onSelectTileShimmerEffectStyle,
                    onTogglePauseForReduceMotion: onToggleTileShimmerPauseForReduceMotion,
                    onToggleHighlightMergedOnly: onToggleTileShimmerHighlightMergedOnly
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardBorderStylePresetError {
                BoardBorderStylePresetErrorBannerView(
                    error: boardBorderStylePresetError,
                    onReset: onResetBoardBorderStylePreset
                )
            }
            if let boardBorderStylePresetSnapshot {
                BoardBorderStylePresetCardView(
                    snapshot: boardBorderStylePresetSnapshot,
                    onSelectStyle: onSelectBoardBorderStyle,
                    onToggleAdaptToHighContrast: onToggleBoardBorderAdaptToHighContrast,
                    onToggleMatchBoardThemeTint: onToggleBoardBorderMatchBoardThemeTint
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileElevationShadowPresetError {
                TileElevationShadowPresetErrorBannerView(
                    error: tileElevationShadowPresetError,
                    onReset: onResetTileElevationShadowPreset
                )
            }
            if let tileElevationShadowPresetSnapshot {
                TileElevationShadowPresetCardView(
                    snapshot: tileElevationShadowPresetSnapshot,
                    onSelectDepth: onSelectTileElevationShadowDepth,
                    onToggleFlattenInDarkMode: onToggleTileElevationShadowFlattenInDarkMode,
                    onToggleEmphasizeHighValueTiles: onToggleTileElevationShadowEmphasizeHighValueTiles
                )
                .opacity(secondaryChromeOpacity)
            }
            if let scoreBadgeLayoutPresetError {
                ScoreBadgeLayoutPresetErrorBannerView(
                    error: scoreBadgeLayoutPresetError,
                    onReset: onResetScoreBadgeLayoutPreset
                )
            }
            if let scoreBadgeLayoutPresetSnapshot {
                ScoreBadgeLayoutPresetCardView(
                    snapshot: scoreBadgeLayoutPresetSnapshot,
                    onSelectLayout: onSelectScoreBadgeLayout,
                    onToggleShowBestDelta: onToggleScoreBadgeShowBestDelta,
                    onToggleAlignNumbersTrailing: onToggleScoreBadgeAlignNumbersTrailing
                )
                .opacity(secondaryChromeOpacity)
            }
            if let undoButtonPlacementPresetError {
                UndoButtonPlacementPresetErrorBannerView(
                    error: undoButtonPlacementPresetError,
                    onReset: onResetUndoButtonPlacementPreset
                )
            }
            if let undoButtonPlacementPresetSnapshot {
                UndoButtonPlacementPresetCardView(
                    snapshot: undoButtonPlacementPresetSnapshot,
                    onSelectPlacement: onSelectUndoButtonPlacement,
                    onToggleShowRemainingCountBadge: onToggleUndoButtonShowRemainingCountBadge,
                    onToggleConfirmInBottomBar: onToggleUndoButtonConfirmInBottomBar
                )
                .opacity(secondaryChromeOpacity)
            }
            if let moveCounterStylePresetError {
                MoveCounterStylePresetErrorBannerView(
                    error: moveCounterStylePresetError,
                    onReset: onResetMoveCounterStylePreset
                )
            }
            if let moveCounterStylePresetSnapshot {
                MoveCounterStylePresetCardView(
                    snapshot: moveCounterStylePresetSnapshot,
                    onSelectStyle: onSelectMoveCounterStyle,
                    onToggleShowMovesPerMinute: onToggleMoveCounterShowMovesPerMinute,
                    onToggleHighlightLowMoves: onToggleMoveCounterHighlightLowMoves
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardPaddingDensityPresetError {
                BoardPaddingDensityPresetErrorBannerView(
                    error: boardPaddingDensityPresetError,
                    onReset: onResetBoardPaddingDensityPreset
                )
            }
            if let boardPaddingDensityPresetSnapshot {
                BoardPaddingDensityPresetCardView(
                    snapshot: boardPaddingDensityPresetSnapshot,
                    onSelectDensity: onSelectBoardPaddingDensity,
                    onToggleCompactOnSmallScreens: onToggleBoardPaddingCompactOnSmallScreens,
                    onToggleMirrorInnerSpacing: onToggleBoardPaddingMirrorInnerSpacing
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardThemeAccentPresetError {
                BoardThemeAccentPresetErrorBannerView(
                    error: boardThemeAccentPresetError,
                    onReset: onResetBoardThemeAccentPreset
                )
            }
            if let boardThemeAccentPresetSnapshot {
                BoardThemeAccentPresetCardView(
                    snapshot: boardThemeAccentPresetSnapshot,
                    onSelectAccent: onSelectBoardThemeAccent,
                    onToggleSyncButtonsWithAccent: onToggleBoardThemeSyncButtonsWithAccent,
                    onToggleBoostContrastInDarkMode: onToggleBoardThemeBoostContrastInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardBackdropBlurPresetError {
                BoardBackdropBlurPresetErrorBannerView(
                    error: boardBackdropBlurPresetError,
                    onReset: onResetBoardBackdropBlurPreset
                )
            }
            if let boardBackdropBlurPresetSnapshot {
                BoardBackdropBlurPresetCardView(
                    snapshot: boardBackdropBlurPresetSnapshot,
                    onSelectStyle: onSelectBoardBackdropBlurStyle,
                    onToggleRespectReduceTransparency: onToggleBoardBackdropBlurRespectReduceTransparency,
                    onToggleTintWithThemeColor: onToggleBoardBackdropBlurTintWithThemeColor
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardGridGapPresetError {
                BoardGridGapPresetErrorBannerView(
                    error: boardGridGapPresetError,
                    onReset: onResetBoardGridGapPreset
                )
            }
            if let boardGridGapPresetSnapshot {
                BoardGridGapPresetCardView(
                    snapshot: boardGridGapPresetSnapshot,
                    onSelectGap: onSelectBoardGridGap,
                    onToggleScaleForLargeBoards: onToggleBoardGridGapScaleForLargeBoards,
                    onToggleMatchOuterPadding: onToggleBoardGridGapMatchOuterPadding
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileSwipeTrailPresetError {
                TileSwipeTrailPresetErrorBannerView(
                    error: tileSwipeTrailPresetError,
                    onReset: onResetTileSwipeTrailPreset
                )
            }
            if let tileSwipeTrailPresetSnapshot {
                TileSwipeTrailPresetCardView(
                    snapshot: tileSwipeTrailPresetSnapshot,
                    onSelectStyle: onSelectTileSwipeTrailStyle,
                    onToggleRespectReduceMotion: onToggleTileSwipeTrailRespectReduceMotion,
                    onToggleFadeOnMerge: onToggleTileSwipeTrailFadeOnMerge
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileMergePulsePresetError {
                TileMergePulsePresetErrorBannerView(
                    error: tileMergePulsePresetError,
                    onReset: onResetTileMergePulsePreset
                )
            }
            if let tileMergePulsePresetSnapshot {
                TileMergePulsePresetCardView(
                    snapshot: tileMergePulsePresetSnapshot,
                    onSelectStyle: onSelectTileMergePulseStyle,
                    onToggleRespectReduceMotion: onToggleTileMergePulseRespectReduceMotion,
                    onToggleEmphasizeHighValueMerges: onToggleTileMergePulseEmphasizeHighValueMerges
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardCornerStylePresetError {
                BoardCornerStylePresetErrorBannerView(
                    error: boardCornerStylePresetError,
                    onReset: onResetBoardCornerStylePreset
                )
            }
            if let boardCornerStylePresetSnapshot {
                BoardCornerStylePresetCardView(
                    snapshot: boardCornerStylePresetSnapshot,
                    onSelectStyle: onSelectBoardCornerStyle,
                    onToggleContinuousCurve: onToggleBoardCornerContinuousCurve,
                    onToggleSyncWithTileCorners: onToggleBoardCornerSyncWithTileCorners
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardDropShadowPresetError {
                BoardDropShadowPresetErrorBannerView(
                    error: boardDropShadowPresetError,
                    onReset: onResetBoardDropShadowPreset
                )
            }
            if let boardDropShadowPresetSnapshot {
                BoardDropShadowPresetCardView(
                    snapshot: boardDropShadowPresetSnapshot,
                    onSelectDepth: onSelectBoardDropShadowDepth,
                    onToggleSoftenInDarkMode: onToggleBoardDropShadowSoftenInDarkMode,
                    onToggleTintWithBoardTheme: onToggleBoardDropShadowTintWithBoardTheme
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardInnerHighlightPresetError {
                BoardInnerHighlightPresetErrorBannerView(
                    error: boardInnerHighlightPresetError,
                    onReset: onResetBoardInnerHighlightPreset
                )
            }
            if let boardInnerHighlightPresetSnapshot {
                BoardInnerHighlightPresetCardView(
                    snapshot: boardInnerHighlightPresetSnapshot,
                    onSelectStyle: onSelectBoardInnerHighlightStyle,
                    onToggleSoftenInDarkMode: onToggleBoardInnerHighlightSoftenInDarkMode,
                    onToggleTopEdgeOnly: onToggleBoardInnerHighlightTopEdgeOnly
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileLabelWeightPresetError {
                TileLabelWeightPresetErrorBannerView(
                    error: tileLabelWeightPresetError,
                    onReset: onResetTileLabelWeightPreset
                )
            }
            if let tileLabelWeightPresetSnapshot {
                TileLabelWeightPresetCardView(
                    snapshot: tileLabelWeightPresetSnapshot,
                    onSelectWeight: onSelectTileLabelWeight,
                    onToggleRespectLegibilitySetting: onToggleTileLabelWeightRespectLegibilitySetting,
                    onToggleLightenHighValueTiles: onToggleTileLabelWeightLightenHighValueTiles
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardSurfaceTexturePresetError {
                BoardSurfaceTexturePresetErrorBannerView(
                    error: boardSurfaceTexturePresetError,
                    onReset: onResetBoardSurfaceTexturePreset
                )
            }
            if let boardSurfaceTexturePresetSnapshot {
                BoardSurfaceTexturePresetCardView(
                    snapshot: boardSurfaceTexturePresetSnapshot,
                    onSelectTexture: onSelectBoardSurfaceTexture,
                    onToggleReduceInLowPowerMode: onToggleBoardSurfaceTextureReduceInLowPowerMode,
                    onToggleSubtleInDarkMode: onToggleBoardSurfaceTextureSubtleInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardFrameThicknessPresetError {
                BoardFrameThicknessPresetErrorBannerView(
                    error: boardFrameThicknessPresetError,
                    onReset: onResetBoardFrameThicknessPreset
                )
            }
            if let boardFrameThicknessPresetSnapshot {
                BoardFrameThicknessPresetCardView(
                    snapshot: boardFrameThicknessPresetSnapshot,
                    onSelectThickness: onSelectBoardFrameThickness,
                    onToggleAdaptForCompactWidth: onToggleBoardFrameThicknessAdaptForCompactWidth,
                    onToggleHighContrastStroke: onToggleBoardFrameThicknessHighContrastStroke
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardCornerAccentPresetError {
                BoardCornerAccentPresetErrorBannerView(
                    error: boardCornerAccentPresetError,
                    onReset: onResetBoardCornerAccentPreset
                )
            }
            if let boardCornerAccentPresetSnapshot {
                BoardCornerAccentPresetCardView(
                    snapshot: boardCornerAccentPresetSnapshot,
                    onSelectStyle: onSelectBoardCornerAccentStyle,
                    onToggleTintWithTheme: onToggleBoardCornerAccentTintWithTheme,
                    onToggleEmphasizeOnHighScore: onToggleBoardCornerAccentEmphasizeOnHighScore
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileBorderGlowPresetError {
                TileBorderGlowPresetErrorBannerView(
                    error: tileBorderGlowPresetError,
                    onReset: onResetTileBorderGlowPreset
                )
            }
            if let tileBorderGlowPresetSnapshot {
                TileBorderGlowPresetCardView(
                    snapshot: tileBorderGlowPresetSnapshot,
                    onSelectLevel: onSelectTileBorderGlowLevel,
                    onToggleOnlyHighValueTiles: onToggleTileBorderGlowOnlyHighValueTiles,
                    onTogglePulseOnMerge: onToggleTileBorderGlowPulseOnMerge
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileInnerBevelPresetError {
                TileInnerBevelPresetErrorBannerView(
                    error: tileInnerBevelPresetError,
                    onReset: onResetTileInnerBevelPreset
                )
            }
            if let tileInnerBevelPresetSnapshot {
                TileInnerBevelPresetCardView(
                    snapshot: tileInnerBevelPresetSnapshot,
                    onSelectDepth: onSelectTileInnerBevelDepth,
                    onToggleFlipInDarkMode: onToggleTileInnerBevelFlipInDarkMode,
                    onToggleSoftenLowValueTiles: onToggleTileInnerBevelSoftenLowValueTiles
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardBackdropPatternPresetError {
                BoardBackdropPatternPresetErrorBannerView(
                    error: boardBackdropPatternPresetError,
                    onReset: onResetBoardBackdropPatternPreset
                )
            }
            if let boardBackdropPatternPresetSnapshot {
                BoardBackdropPatternPresetCardView(
                    snapshot: boardBackdropPatternPresetSnapshot,
                    onSelectPattern: onSelectBoardBackdropPattern,
                    onToggleHideInLowPowerMode: onToggleBoardBackdropPatternHideInLowPowerMode,
                    onToggleDimBehindTiles: onToggleBoardBackdropPatternDimBehindTiles
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileCornerGlossPresetError {
                TileCornerGlossPresetErrorBannerView(
                    error: tileCornerGlossPresetError,
                    onReset: onResetTileCornerGlossPreset
                )
            }
            if let tileCornerGlossPresetSnapshot {
                TileCornerGlossPresetCardView(
                    snapshot: tileCornerGlossPresetSnapshot,
                    onSelectStyle: onSelectTileCornerGlossStyle,
                    onToggleReduceInDarkMode: onToggleTileCornerGlossReduceInDarkMode,
                    onToggleHighlightTopCornerOnly: onToggleTileCornerGlossHighlightTopCornerOnly
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardOuterRimPresetError {
                BoardOuterRimPresetErrorBannerView(
                    error: boardOuterRimPresetError,
                    onReset: onResetBoardOuterRimPreset
                )
            }
            if let boardOuterRimPresetSnapshot {
                BoardOuterRimPresetCardView(
                    snapshot: boardOuterRimPresetSnapshot,
                    onSelectStyle: onSelectBoardOuterRimStyle,
                    onToggleScaleForCompactWidth: onToggleBoardOuterRimScaleForCompactWidth,
                    onToggleAccentuateInFocusMode: onToggleBoardOuterRimAccentuateInFocusMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileEdgeHighlightPresetError {
                TileEdgeHighlightPresetErrorBannerView(
                    error: tileEdgeHighlightPresetError,
                    onReset: onResetTileEdgeHighlightPreset
                )
            }
            if let tileEdgeHighlightPresetSnapshot {
                TileEdgeHighlightPresetCardView(
                    snapshot: tileEdgeHighlightPresetSnapshot,
                    onSelectStyle: onSelectTileEdgeHighlightStyle,
                    onToggleDimInDarkMode: onToggleTileEdgeHighlightDimInDarkMode,
                    onToggleTopAndLeadingOnly: onToggleTileEdgeHighlightTopAndLeadingOnly
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardTintOverlayPresetError {
                BoardTintOverlayPresetErrorBannerView(
                    error: boardTintOverlayPresetError,
                    onReset: onResetBoardTintOverlayPreset
                )
            }
            if let boardTintOverlayPresetSnapshot {
                BoardTintOverlayPresetCardView(
                    snapshot: boardTintOverlayPresetSnapshot,
                    onSelectStrength: onSelectBoardTintOverlayStrength,
                    onToggleFollowSystemAppearance: onToggleBoardTintOverlayFollowSystemAppearance,
                    onTogglePauseWhenGameOver: onToggleBoardTintOverlayPauseWhenGameOver
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileNumberOutlinePresetError {
                TileNumberOutlinePresetErrorBannerView(
                    error: tileNumberOutlinePresetError,
                    onReset: onResetTileNumberOutlinePreset
                )
            }
            if let tileNumberOutlinePresetSnapshot {
                TileNumberOutlinePresetCardView(
                    snapshot: tileNumberOutlinePresetSnapshot,
                    onSelectWidth: onSelectTileNumberOutlineWidth,
                    onToggleHighContrastOnly: onToggleTileNumberOutlineHighContrastOnly,
                    onToggleDarkModeBoost: onToggleTileNumberOutlineDarkModeBoost
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardInnerBevelPresetError {
                BoardInnerBevelPresetErrorBannerView(
                    error: boardInnerBevelPresetError,
                    onReset: onResetBoardInnerBevelPreset
                )
            }
            if let boardInnerBevelPresetSnapshot {
                BoardInnerBevelPresetCardView(
                    snapshot: boardInnerBevelPresetSnapshot,
                    onSelectDepth: onSelectBoardInnerBevelDepth,
                    onToggleSoftenInDarkMode: onToggleBoardInnerBevelSoftenInDarkMode,
                    onToggleMatchBoardCornerRadius: onToggleBoardInnerBevelMatchBoardCornerRadius
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileGlossAnglePresetError {
                TileGlossAnglePresetErrorBannerView(
                    error: tileGlossAnglePresetError,
                    onReset: onResetTileGlossAnglePreset
                )
            }
            if let tileGlossAnglePresetSnapshot {
                TileGlossAnglePresetCardView(
                    snapshot: tileGlossAnglePresetSnapshot,
                    onSelectAngle: onSelectTileGlossAngle,
                    onToggleSoftInDarkMode: onToggleTileGlossAngleSoftInDarkMode,
                    onToggleHighTilesOnly: onToggleTileGlossAngleHighTilesOnly
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardCornerGlowPresetError {
                BoardCornerGlowPresetErrorBannerView(
                    error: boardCornerGlowPresetError,
                    onReset: onResetBoardCornerGlowPreset
                )
            }
            if let boardCornerGlowPresetSnapshot {
                BoardCornerGlowPresetCardView(
                    snapshot: boardCornerGlowPresetSnapshot,
                    onSelectIntensity: onSelectBoardCornerGlowIntensity,
                    onTogglePulseOnNewBest: onToggleBoardCornerGlowPulseOnNewBest,
                    onToggleDisableInLowPowerMode: onToggleBoardCornerGlowDisableInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileCornerShadePresetError {
                TileCornerShadePresetErrorBannerView(
                    error: tileCornerShadePresetError,
                    onReset: onResetTileCornerShadePreset
                )
            }
            if let tileCornerShadePresetSnapshot {
                TileCornerShadePresetCardView(
                    snapshot: tileCornerShadePresetSnapshot,
                    onSelectStrength: onSelectTileCornerShadeStrength,
                    onToggleBottomCornersOnly: onToggleTileCornerShadeBottomCornersOnly,
                    onToggleReduceInDarkMode: onToggleTileCornerShadeReduceInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardFrameGlowPresetError {
                BoardFrameGlowPresetErrorBannerView(
                    error: boardFrameGlowPresetError,
                    onReset: onResetBoardFrameGlowPreset
                )
            }
            if let boardFrameGlowPresetSnapshot {
                BoardFrameGlowPresetCardView(
                    snapshot: boardFrameGlowPresetSnapshot,
                    onSelectLevel: onSelectBoardFrameGlowLevel,
                    onToggleTintWithTheme: onToggleBoardFrameGlowTintWithTheme,
                    onToggleSuppressInFocusMode: onToggleBoardFrameGlowSuppressInFocusMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileDropShadowPresetError {
                TileDropShadowPresetErrorBannerView(
                    error: tileDropShadowPresetError,
                    onReset: onResetTileDropShadowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileDropShadowPresetSnapshot {
                TileDropShadowPresetCardView(
                    snapshot: tileDropShadowPresetSnapshot,
                    onSelectDepth: onSelectTileDropShadowDepth,
                    onToggleReduceInDarkMode: onToggleTileDropShadowReduceInDarkMode,
                    onToggleHighTilesOnly: onToggleTileDropShadowHighTilesOnly
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardOuterGlowPresetError {
                BoardOuterGlowPresetErrorBannerView(
                    error: boardOuterGlowPresetError,
                    onReset: onResetBoardOuterGlowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardOuterGlowPresetSnapshot {
                BoardOuterGlowPresetCardView(
                    snapshot: boardOuterGlowPresetSnapshot,
                    onSelectIntensity: onSelectBoardOuterGlowIntensity,
                    onTogglePulseOnCombo: onToggleBoardOuterGlowPulseOnCombo,
                    onToggleDimInLowPowerMode: onToggleBoardOuterGlowDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileCornerHighlightPresetError {
                TileCornerHighlightPresetErrorBannerView(
                    error: tileCornerHighlightPresetError,
                    onReset: onResetTileCornerHighlightPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileCornerHighlightPresetSnapshot {
                TileCornerHighlightPresetCardView(
                    snapshot: tileCornerHighlightPresetSnapshot,
                    onSelectStyle: onSelectTileCornerHighlightStyle,
                    onToggleTopLeadingOnly: onToggleTileCornerHighlightTopLeadingOnly,
                    onToggleSoftenInDarkMode: onToggleTileCornerHighlightSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileCornerBorderPresetError {
                TileCornerBorderPresetErrorBannerView(
                    error: tileCornerBorderPresetError,
                    onReset: onResetTileCornerBorderPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileCornerBorderPresetSnapshot {
                TileCornerBorderPresetCardView(
                    snapshot: tileCornerBorderPresetSnapshot,
                    onSelectStyle: onSelectTileCornerBorderStyle,
                    onToggleHighTilesOnly: onToggleTileCornerBorderHighTilesOnly,
                    onToggleMuteInDarkMode: onToggleTileCornerBorderMuteInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardEdgeGlowPresetError {
                BoardEdgeGlowPresetErrorBannerView(
                    error: boardEdgeGlowPresetError,
                    onReset: onResetBoardEdgeGlowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardEdgeGlowPresetSnapshot {
                BoardEdgeGlowPresetCardView(
                    snapshot: boardEdgeGlowPresetSnapshot,
                    onSelectLevel: onSelectBoardEdgeGlowLevel,
                    onTogglePulseOnBestScore: onToggleBoardEdgeGlowPulseOnBestScore,
                    onToggleDimInLowPowerMode: onToggleBoardEdgeGlowDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileRimLightPresetError {
                TileRimLightPresetErrorBannerView(
                    error: tileRimLightPresetError,
                    onReset: onResetTileRimLightPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileRimLightPresetSnapshot {
                TileRimLightPresetCardView(
                    snapshot: tileRimLightPresetSnapshot,
                    onSelectIntensity: onSelectTileRimLightIntensity,
                    onToggleTopEdgeFocus: onToggleTileRimLightTopEdgeFocus,
                    onToggleDimInLowPowerMode: onToggleTileRimLightDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardShadowDepthPresetError {
                BoardShadowDepthPresetErrorBannerView(
                    error: boardShadowDepthPresetError,
                    onReset: onResetBoardShadowDepthPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardShadowDepthPresetSnapshot {
                BoardShadowDepthPresetCardView(
                    snapshot: boardShadowDepthPresetSnapshot,
                    onSelectDepth: onSelectBoardShadowDepth,
                    onToggleSoftenInDarkMode: onToggleBoardShadowDepthSoftenInDarkMode,
                    onToggleFlattenInLowPowerMode: onToggleBoardShadowDepthFlattenInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileSpecularSheenPresetError {
                TileSpecularSheenPresetErrorBannerView(
                    error: tileSpecularSheenPresetError,
                    onReset: onResetTileSpecularSheenPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileSpecularSheenPresetSnapshot {
                TileSpecularSheenPresetCardView(
                    snapshot: tileSpecularSheenPresetSnapshot,
                    onSelectStyle: onSelectTileSpecularSheenStyle,
                    onToggleFollowTileValue: onToggleTileSpecularSheenFollowTileValue,
                    onToggleSoftenInDarkMode: onToggleTileSpecularSheenSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardMatteFinishPresetError {
                BoardMatteFinishPresetErrorBannerView(
                    error: boardMatteFinishPresetError,
                    onReset: onResetBoardMatteFinishPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardMatteFinishPresetSnapshot {
                BoardMatteFinishPresetCardView(
                    snapshot: boardMatteFinishPresetSnapshot,
                    onSelectLevel: onSelectBoardMatteFinishLevel,
                    onToggleWarmInDarkMode: onToggleBoardMatteFinishWarmInDarkMode,
                    onToggleReduceInLowPowerMode: onToggleBoardMatteFinishReduceInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileInnerShadowPresetError {
                TileInnerShadowPresetErrorBannerView(
                    error: tileInnerShadowPresetError,
                    onReset: onResetTileInnerShadowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileInnerShadowPresetSnapshot {
                TileInnerShadowPresetCardView(
                    snapshot: tileInnerShadowPresetSnapshot,
                    onSelectDepth: onSelectTileInnerShadowDepth,
                    onToggleBottomEdgeOnly: onToggleTileInnerShadowBottomEdgeOnly,
                    onToggleSoftenInDarkMode: onToggleTileInnerShadowSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardCornerBevelPresetError {
                BoardCornerBevelPresetErrorBannerView(
                    error: boardCornerBevelPresetError,
                    onReset: onResetBoardCornerBevelPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardCornerBevelPresetSnapshot {
                BoardCornerBevelPresetCardView(
                    snapshot: boardCornerBevelPresetSnapshot,
                    onSelectStyle: onSelectBoardCornerBevelStyle,
                    onToggleMatchBoardTheme: onToggleBoardCornerBevelMatchBoardTheme,
                    onToggleSoftenInDarkMode: onToggleBoardCornerBevelSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardSurfaceGrainPresetError {
                BoardSurfaceGrainPresetErrorBannerView(
                    error: boardSurfaceGrainPresetError,
                    onReset: onResetBoardSurfaceGrainPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardSurfaceGrainPresetSnapshot {
                BoardSurfaceGrainPresetCardView(
                    snapshot: boardSurfaceGrainPresetSnapshot,
                    onSelectStyle: onSelectBoardSurfaceGrainStyle,
                    onToggleMatchBoardTheme: onToggleBoardSurfaceGrainMatchBoardTheme,
                    onToggleSoftenInDarkMode: onToggleBoardSurfaceGrainSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileDropBouncePresetError {
                TileDropBouncePresetErrorBannerView(
                    error: tileDropBouncePresetError,
                    onReset: onResetTileDropBouncePreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileDropBouncePresetSnapshot {
                TileDropBouncePresetCardView(
                    snapshot: tileDropBouncePresetSnapshot,
                    onSelectStyle: onSelectTileDropBounceStyle,
                    onToggleScaleWithTileValue: onToggleTileDropBounceScaleWithTileValue,
                    onToggleReduceInLowPowerMode: onToggleTileDropBounceReduceInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileBevelEdgePresetError {
                TileBevelEdgePresetErrorBannerView(
                    error: tileBevelEdgePresetError,
                    onReset: onResetTileBevelEdgePreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileBevelEdgePresetSnapshot {
                TileBevelEdgePresetCardView(
                    snapshot: tileBevelEdgePresetSnapshot,
                    onSelectStyle: onSelectTileBevelEdgeStyle,
                    onToggleHighlightTopEdge: onToggleTileBevelEdgeHighlightTopEdge,
                    onToggleSoftenInDarkMode: onToggleTileBevelEdgeSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardAmbientGlowPresetError {
                BoardAmbientGlowPresetErrorBannerView(
                    error: boardAmbientGlowPresetError,
                    onReset: onResetBoardAmbientGlowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardAmbientGlowPresetSnapshot {
                BoardAmbientGlowPresetCardView(
                    snapshot: boardAmbientGlowPresetSnapshot,
                    onSelectStyle: onSelectBoardAmbientGlowStyle,
                    onToggleFollowScoreTier: onToggleBoardAmbientGlowFollowScoreTier,
                    onToggleSoftenInDarkMode: onToggleBoardAmbientGlowSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileHighlightRingPresetError {
                TileHighlightRingPresetErrorBannerView(
                    error: tileHighlightRingPresetError,
                    onReset: onResetTileHighlightRingPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileHighlightRingPresetSnapshot {
                TileHighlightRingPresetCardView(
                    snapshot: tileHighlightRingPresetSnapshot,
                    onSelectStyle: onSelectTileHighlightRingStyle,
                    onToggleEmphasizeHighTiles: onToggleTileHighlightRingEmphasizeHighTiles,
                    onToggleSoftenInDarkMode: onToggleTileHighlightRingSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardEdgeTrimPresetError {
                BoardEdgeTrimPresetErrorBannerView(
                    error: boardEdgeTrimPresetError,
                    onReset: onResetBoardEdgeTrimPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardEdgeTrimPresetSnapshot {
                BoardEdgeTrimPresetCardView(
                    snapshot: boardEdgeTrimPresetSnapshot,
                    onSelectStyle: onSelectBoardEdgeTrimStyle,
                    onToggleMatchBoardTheme: onToggleBoardEdgeTrimMatchBoardTheme,
                    onToggleDimInLowPowerMode: onToggleBoardEdgeTrimDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardPanelTintPresetError {
                BoardPanelTintPresetErrorBannerView(
                    error: boardPanelTintPresetError,
                    onReset: onResetBoardPanelTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardPanelTintPresetSnapshot {
                BoardPanelTintPresetCardView(
                    snapshot: boardPanelTintPresetSnapshot,
                    onSelectStyle: onSelectBoardPanelTintStyle,
                    onToggleMatchBoardTheme: onToggleBoardPanelTintMatchBoardTheme,
                    onToggleSoftenInDarkMode: onToggleBoardPanelTintSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileAccentFramePresetError {
                TileAccentFramePresetErrorBannerView(
                    error: tileAccentFramePresetError,
                    onReset: onResetTileAccentFramePreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileAccentFramePresetSnapshot {
                TileAccentFramePresetCardView(
                    snapshot: tileAccentFramePresetSnapshot,
                    onSelectStyle: onSelectTileAccentFrameStyle,
                    onToggleEmphasizeHighTiles: onToggleTileAccentFrameEmphasizeHighTiles,
                    onToggleSoftenInDarkMode: onToggleTileAccentFrameSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardDepthRimPresetError {
                BoardDepthRimPresetErrorBannerView(
                    error: boardDepthRimPresetError,
                    onReset: onResetBoardDepthRimPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardDepthRimPresetSnapshot {
                BoardDepthRimPresetCardView(
                    snapshot: boardDepthRimPresetSnapshot,
                    onSelectStyle: onSelectBoardDepthRimStyle,
                    onToggleFollowScoreTier: onToggleBoardDepthRimFollowScoreTier,
                    onToggleDimInLowPowerMode: onToggleBoardDepthRimDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardVignetteEdgePresetError {
                BoardVignetteEdgePresetErrorBannerView(
                    error: boardVignetteEdgePresetError,
                    onReset: onResetBoardVignetteEdgePreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardVignetteEdgePresetSnapshot {
                BoardVignetteEdgePresetCardView(
                    snapshot: boardVignetteEdgePresetSnapshot,
                    onSelectStyle: onSelectBoardVignetteEdgeStyle,
                    onToggleMatchBoardTheme: onToggleBoardVignetteEdgeMatchBoardTheme,
                    onToggleSoftenInDarkMode: onToggleBoardVignetteEdgeSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileFrostTintPresetError {
                TileFrostTintPresetErrorBannerView(
                    error: tileFrostTintPresetError,
                    onReset: onResetTileFrostTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileFrostTintPresetSnapshot {
                TileFrostTintPresetCardView(
                    snapshot: tileFrostTintPresetSnapshot,
                    onSelectStyle: onSelectTileFrostTintStyle,
                    onToggleEmphasizeHighTiles: onToggleTileFrostTintEmphasizeHighTiles,
                    onToggleSoftenInDarkMode: onToggleTileFrostTintSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardInlayLinePresetError {
                BoardInlayLinePresetErrorBannerView(
                    error: boardInlayLinePresetError,
                    onReset: onResetBoardInlayLinePreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardInlayLinePresetSnapshot {
                BoardInlayLinePresetCardView(
                    snapshot: boardInlayLinePresetSnapshot,
                    onSelectStyle: onSelectBoardInlayLineStyle,
                    onToggleFollowScoreTier: onToggleBoardInlayLineFollowScoreTier,
                    onToggleDimInLowPowerMode: onToggleBoardInlayLineDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileOuterGlowPresetError {
                TileOuterGlowPresetErrorBannerView(
                    error: tileOuterGlowPresetError,
                    onReset: onResetTileOuterGlowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileOuterGlowPresetSnapshot {
                TileOuterGlowPresetCardView(
                    snapshot: tileOuterGlowPresetSnapshot,
                    onSelectStyle: onSelectTileOuterGlowStyle,
                    onToggleEmphasizeHighTiles: onToggleTileOuterGlowEmphasizeHighTiles,
                    onToggleSoftenInDarkMode: onToggleTileOuterGlowSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardOuterShadowPresetError {
                BoardOuterShadowPresetErrorBannerView(
                    error: boardOuterShadowPresetError,
                    onReset: onResetBoardOuterShadowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardOuterShadowPresetSnapshot {
                BoardOuterShadowPresetCardView(
                    snapshot: boardOuterShadowPresetSnapshot,
                    onSelectStyle: onSelectBoardOuterShadowStyle,
                    onToggleLiftOnActiveMove: onToggleBoardOuterShadowLiftOnActiveMove,
                    onToggleSoftenInDarkMode: onToggleBoardOuterShadowSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileSatinSheenPresetError {
                TileSatinSheenPresetErrorBannerView(
                    error: tileSatinSheenPresetError,
                    onReset: onResetTileSatinSheenPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileSatinSheenPresetSnapshot {
                TileSatinSheenPresetCardView(
                    snapshot: tileSatinSheenPresetSnapshot,
                    onSelectStyle: onSelectTileSatinSheenStyle,
                    onToggleBoostOnHighTiles: onToggleTileSatinSheenBoostOnHighTiles,
                    onToggleMuteInReducedMotion: onToggleTileSatinSheenMuteInReducedMotion
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardInnerFramePresetError {
                BoardInnerFramePresetErrorBannerView(
                    error: boardInnerFramePresetError,
                    onReset: onResetBoardInnerFramePreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardInnerFramePresetSnapshot {
                BoardInnerFramePresetCardView(
                    snapshot: boardInnerFramePresetSnapshot,
                    onSelectStyle: onSelectBoardInnerFrameStyle,
                    onToggleEmphasizeOnHighScore: onToggleBoardInnerFrameEmphasizeOnHighScore,
                    onToggleDimWhenPaused: onToggleBoardInnerFrameDimWhenPaused
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileInnerGlowPresetError {
                TileInnerGlowPresetErrorBannerView(
                    error: tileInnerGlowPresetError,
                    onReset: onResetTileInnerGlowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileInnerGlowPresetSnapshot {
                TileInnerGlowPresetCardView(
                    snapshot: tileInnerGlowPresetSnapshot,
                    onSelectStyle: onSelectTileInnerGlowStyle,
                    onToggleBoostOnMergeChain: onToggleTileInnerGlowBoostOnMergeChain,
                    onToggleSoftenInDarkMode: onToggleTileInnerGlowSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardSurfaceSheenPresetError {
                BoardSurfaceSheenPresetErrorBannerView(
                    error: boardSurfaceSheenPresetError,
                    onReset: onResetBoardSurfaceSheenPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardSurfaceSheenPresetSnapshot {
                BoardSurfaceSheenPresetCardView(
                    snapshot: boardSurfaceSheenPresetSnapshot,
                    onSelectStyle: onSelectBoardSurfaceSheenStyle,
                    onToggleShiftWithTheme: onToggleBoardSurfaceSheenShiftWithTheme,
                    onToggleDimInLowPowerMode: onToggleBoardSurfaceSheenDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileMatteFinishPresetError {
                TileMatteFinishPresetErrorBannerView(
                    error: tileMatteFinishPresetError,
                    onReset: onResetTileMatteFinishPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileMatteFinishPresetSnapshot {
                TileMatteFinishPresetCardView(
                    snapshot: tileMatteFinishPresetSnapshot,
                    onSelectStyle: onSelectTileMatteFinishStyle,
                    onToggleEnhanceLowTiles: onToggleTileMatteFinishEnhanceLowTiles,
                    onToggleReduceWhenPaused: onToggleTileMatteFinishReduceWhenPaused
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardRimGlowPresetError {
                BoardRimGlowPresetErrorBannerView(
                    error: boardRimGlowPresetError,
                    onReset: onResetBoardRimGlowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardRimGlowPresetSnapshot {
                BoardRimGlowPresetCardView(
                    snapshot: boardRimGlowPresetSnapshot,
                    onSelectStyle: onSelectBoardRimGlowStyle,
                    onTogglePulseOnHighScore: onToggleBoardRimGlowPulseOnHighScore,
                    onToggleDimInLowPowerMode: onToggleBoardRimGlowDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileEdgeGlintPresetError {
                TileEdgeGlintPresetErrorBannerView(
                    error: tileEdgeGlintPresetError,
                    onReset: onResetTileEdgeGlintPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileEdgeGlintPresetSnapshot {
                TileEdgeGlintPresetCardView(
                    snapshot: tileEdgeGlintPresetSnapshot,
                    onSelectStyle: onSelectTileEdgeGlintStyle,
                    onToggleBoostOnHighTiles: onToggleTileEdgeGlintBoostOnHighTiles,
                    onToggleMuteInReducedMotion: onToggleTileEdgeGlintMuteInReducedMotion
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardOuterBevelPresetError {
                BoardOuterBevelPresetErrorBannerView(
                    error: boardOuterBevelPresetError,
                    onReset: onResetBoardOuterBevelPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardOuterBevelPresetSnapshot {
                BoardOuterBevelPresetCardView(
                    snapshot: boardOuterBevelPresetSnapshot,
                    onSelectStyle: onSelectBoardOuterBevelStyle,
                    onToggleEmphasizeInFocusMode: onToggleBoardOuterBevelEmphasizeInFocusMode,
                    onToggleSoftenInDarkMode: onToggleBoardOuterBevelSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileCornerTintPresetError {
                TileCornerTintPresetErrorBannerView(
                    error: tileCornerTintPresetError,
                    onReset: onResetTileCornerTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileCornerTintPresetSnapshot {
                TileCornerTintPresetCardView(
                    snapshot: tileCornerTintPresetSnapshot,
                    onSelectStyle: onSelectTileCornerTintStyle,
                    onToggleAccentHighTiles: onToggleTileCornerTintAccentHighTiles,
                    onToggleSoftenInDarkMode: onToggleTileCornerTintSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardSoftBorderPresetError {
                BoardSoftBorderPresetErrorBannerView(
                    error: boardSoftBorderPresetError,
                    onReset: onResetBoardSoftBorderPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardSoftBorderPresetSnapshot {
                BoardSoftBorderPresetCardView(
                    snapshot: boardSoftBorderPresetSnapshot,
                    onSelectStyle: onSelectBoardSoftBorderStyle,
                    onToggleHighlightActiveBoard: onToggleBoardSoftBorderHighlightActiveBoard,
                    onToggleDimWhenPaused: onToggleBoardSoftBorderDimWhenPaused
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileFaceGrainPresetError {
                TileFaceGrainPresetErrorBannerView(
                    error: tileFaceGrainPresetError,
                    onReset: onResetTileFaceGrainPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileFaceGrainPresetSnapshot {
                TileFaceGrainPresetCardView(
                    snapshot: tileFaceGrainPresetSnapshot,
                    onSelectStyle: onSelectTileFaceGrainStyle,
                    onToggleDeepenOnWarmTheme: onToggleTileFaceGrainDeepenOnWarmTheme,
                    onToggleReduceInLowPowerMode: onToggleTileFaceGrainReduceInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardEdgeShadowPresetError {
                BoardEdgeShadowPresetErrorBannerView(
                    error: boardEdgeShadowPresetError,
                    onReset: onResetBoardEdgeShadowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardEdgeShadowPresetSnapshot {
                BoardEdgeShadowPresetCardView(
                    snapshot: boardEdgeShadowPresetSnapshot,
                    onSelectStyle: onSelectBoardEdgeShadowStyle,
                    onToggleExpandOnMove: onToggleBoardEdgeShadowExpandOnMove,
                    onToggleSoftenInDarkMode: onToggleBoardEdgeShadowSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileSubtleRimPresetError {
                TileSubtleRimPresetErrorBannerView(
                    error: tileSubtleRimPresetError,
                    onReset: onResetTileSubtleRimPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileSubtleRimPresetSnapshot {
                TileSubtleRimPresetCardView(
                    snapshot: tileSubtleRimPresetSnapshot,
                    onSelectStyle: onSelectTileSubtleRimStyle,
                    onToggleBrightenHighTiles: onToggleTileSubtleRimBrightenHighTiles,
                    onToggleMuteWhenPaused: onToggleTileSubtleRimMuteWhenPaused
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardAccentGlowPresetError {
                BoardAccentGlowPresetErrorBannerView(
                    error: boardAccentGlowPresetError,
                    onReset: onResetBoardAccentGlowPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardAccentGlowPresetSnapshot {
                BoardAccentGlowPresetCardView(
                    snapshot: boardAccentGlowPresetSnapshot,
                    onSelectStyle: onSelectBoardAccentGlowStyle,
                    onToggleReactToNewBest: onToggleBoardAccentGlowReactToNewBest,
                    onToggleDimInLowPowerMode: onToggleBoardAccentGlowDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardMatBorderPresetError {
                BoardMatBorderPresetErrorBannerView(
                    error: boardMatBorderPresetError,
                    onReset: onResetBoardMatBorderPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardMatBorderPresetSnapshot {
                BoardMatBorderPresetCardView(
                    snapshot: boardMatBorderPresetSnapshot,
                    onSelectStyle: onSelectBoardMatBorderStyle,
                    onToggleExpandOnLargeBoard: onToggleBoardMatBorderExpandOnLargeBoard,
                    onToggleMuteInDarkMode: onToggleBoardMatBorderMuteInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileEdgeFadePresetError {
                TileEdgeFadePresetErrorBannerView(
                    error: tileEdgeFadePresetError,
                    onReset: onResetTileEdgeFadePreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let tileEdgeFadePresetSnapshot {
                TileEdgeFadePresetCardView(
                    snapshot: tileEdgeFadePresetSnapshot,
                    onSelectStyle: onSelectTileEdgeFadeStyle,
                    onToggleSoftenLowTiles: onToggleTileEdgeFadeSoftenLowTiles,
                    onToggleReduceWhenPaused: onToggleTileEdgeFadeReduceWhenPaused
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardInsetGlowPresetError {
                BoardInsetGlowPresetErrorBannerView(
                    error: boardInsetGlowPresetError,
                    onReset: onResetBoardInsetGlowPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileSurfaceHaloPresetError {
                TileSurfaceHaloPresetErrorBannerView(
                    error: tileSurfaceHaloPresetError,
                    onReset: onResetTileSurfaceHaloPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileSoftGlowPresetError {
                TileSoftGlowPresetErrorBannerView(
                    error: tileSoftGlowPresetError,
                    onReset: onResetTileSoftGlowPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileTopSheenPresetError {
                TileTopSheenPresetErrorBannerView(
                    error: tileTopSheenPresetError,
                    onReset: onResetTileTopSheenPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardEdgeSheenPresetError {
                BoardEdgeSheenPresetErrorBannerView(
                    error: boardEdgeSheenPresetError,
                    onReset: onResetBoardEdgeSheenPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileInnerTintPresetError {
                TileInnerTintPresetErrorBannerView(
                    error: tileInnerTintPresetError,
                    onReset: onResetTileInnerTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardOuterTintPresetError {
                BoardOuterTintPresetErrorBannerView(
                    error: boardOuterTintPresetError,
                    onReset: onResetBoardOuterTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileFaceTintPresetError {
                TileFaceTintPresetErrorBannerView(
                    error: tileFaceTintPresetError,
                    onReset: onResetTileFaceTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardSubtleTintPresetError {
                BoardSubtleTintPresetErrorBannerView(
                    error: boardSubtleTintPresetError,
                    onReset: onResetBoardSubtleTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileEdgeTintPresetError {
                TileEdgeTintPresetErrorBannerView(
                    error: tileEdgeTintPresetError,
                    onReset: onResetTileEdgeTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardEdgeTintPresetError {
                BoardEdgeTintPresetErrorBannerView(
                    error: boardEdgeTintPresetError,
                    onReset: onResetBoardEdgeTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardTopTintPresetError {
                BoardTopTintPresetErrorBannerView(
                    error: boardTopTintPresetError,
                    onReset: onResetBoardTopTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileTopTintPresetError {
                TileTopTintPresetErrorBannerView(
                    error: tileTopTintPresetError,
                    onReset: onResetTileTopTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardBottomTintPresetError {
                BoardBottomTintPresetErrorBannerView(
                    error: boardBottomTintPresetError,
                    onReset: onResetBoardBottomTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileBottomTintPresetError {
                TileBottomTintPresetErrorBannerView(
                    error: tileBottomTintPresetError,
                    onReset: onResetTileBottomTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardLeftTintPresetError {
                BoardLeftTintPresetErrorBannerView(
                    error: boardLeftTintPresetError,
                    onReset: onResetBoardLeftTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardRightTintPresetError {
                BoardRightTintPresetErrorBannerView(
                    error: boardRightTintPresetError,
                    onReset: onResetBoardRightTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileRightTintPresetError {
                TileRightTintPresetErrorBannerView(
                    error: tileRightTintPresetError,
                    onReset: onResetTileRightTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileLeftTintPresetError {
                TileLeftTintPresetErrorBannerView(
                    error: tileLeftTintPresetError,
                    onReset: onResetTileLeftTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardCenterTintPresetError {
                BoardCenterTintPresetErrorBannerView(
                    error: boardCenterTintPresetError,
                    onReset: onResetBoardCenterTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileCenterTintPresetError {
                TileCenterTintPresetErrorBannerView(
                    error: tileCenterTintPresetError,
                    onReset: onResetTileCenterTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardInnerTintPresetError {
                BoardInnerTintPresetErrorBannerView(
                    error: boardInnerTintPresetError,
                    onReset: onResetBoardInnerTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardBackTintPresetError {
                BoardBackTintPresetErrorBannerView(
                    error: boardBackTintPresetError,
                    onReset: onResetBoardBackTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileBackTintPresetError {
                TileBackTintPresetErrorBannerView(
                    error: tileBackTintPresetError,
                    onReset: onResetTileBackTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardBaseTintPresetError {
                BoardBaseTintPresetErrorBannerView(
                    error: boardBaseTintPresetError,
                    onReset: onResetBoardBaseTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileBaseTintPresetError {
                TileBaseTintPresetErrorBannerView(
                    error: tileBaseTintPresetError,
                    onReset: onResetTileBaseTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardSurfaceTintPresetError {
                BoardSurfaceTintPresetErrorBannerView(
                    error: boardSurfaceTintPresetError,
                    onReset: onResetBoardSurfaceTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileSurfaceTintPresetError {
                TileSurfaceTintPresetErrorBannerView(
                    error: tileSurfaceTintPresetError,
                    onReset: onResetTileSurfaceTintPreset
                )
                .opacity(secondaryChromeOpacity)
            }
            if let boardInsetGlowPresetSnapshot {
                BoardInsetGlowPresetCardView(
                    snapshot: boardInsetGlowPresetSnapshot,
                    onSelectStyle: onSelectBoardInsetGlowStyle,
                    onToggleBoostOnStreak: onToggleBoardInsetGlowBoostOnStreak,
                    onToggleDimInLowPowerMode: onToggleBoardInsetGlowDimInLowPowerMode
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileSurfaceHaloPresetSnapshot {
                TileSurfaceHaloPresetCardView(
                    snapshot: tileSurfaceHaloPresetSnapshot,
                    onSelectStyle: onSelectTileSurfaceHaloStyle,
                    onToggleAmplifyOnMerge: onToggleTileSurfaceHaloAmplifyOnMerge,
                    onToggleSoftenInReducedMotion: onToggleTileSurfaceHaloSoftenInReducedMotion
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileSoftGlowPresetSnapshot {
                TileSoftGlowPresetCardView(
                    snapshot: tileSoftGlowPresetSnapshot,
                    onSelectStyle: onSelectTileSoftGlowStyle,
                    onToggleBoostOnHighTile: onToggleTileSoftGlowBoostOnHighTile,
                    onToggleSoftenInNightMode: onToggleTileSoftGlowSoftenInNightMode
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileTopSheenPresetSnapshot {
                TileTopSheenPresetCardView(
                    snapshot: tileTopSheenPresetSnapshot,
                    onSelectStyle: onSelectTileTopSheenStyle,
                    onToggleTiltWithDeviceAngle: onToggleTileTopSheenTiltWithDeviceAngle,
                    onToggleSoftenInDarkMode: onToggleTileTopSheenSoftenInDarkMode
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardEdgeSheenPresetSnapshot {
                BoardEdgeSheenPresetCardView(
                    snapshot: boardEdgeSheenPresetSnapshot,
                    onSelectStyle: onSelectBoardEdgeSheenStyle,
                    onToggleSoftenInDarkMode: onToggleBoardEdgeSheenSoftenInDarkMode,
                    onToggleBoostOnCombo: onToggleBoardEdgeSheenBoostOnCombo
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileInnerTintPresetSnapshot {
                TileInnerTintPresetCardView(
                    snapshot: tileInnerTintPresetSnapshot,
                    onSelectStyle: onSelectTileInnerTintStyle,
                    onToggleBoostOnMerge: onToggleTileInnerTintBoostOnMerge,
                    onToggleSoftenInLightMode: onToggleTileInnerTintSoftenInLightMode
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardOuterTintPresetSnapshot {
                BoardOuterTintPresetCardView(
                    snapshot: boardOuterTintPresetSnapshot,
                    onSelectStyle: onSelectBoardOuterTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardOuterTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardOuterTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileFaceTintPresetSnapshot {
                TileFaceTintPresetCardView(
                    snapshot: tileFaceTintPresetSnapshot,
                    onSelectStyle: onSelectTileFaceTintStyle,
                    onToggleSoftenInDarkMode: onToggleTileFaceTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleTileFaceTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardSubtleTintPresetSnapshot {
                BoardSubtleTintPresetCardView(
                    snapshot: boardSubtleTintPresetSnapshot,
                    onSelectStyle: onSelectBoardSubtleTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardSubtleTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardSubtleTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileEdgeTintPresetSnapshot {
                TileEdgeTintPresetCardView(
                    snapshot: tileEdgeTintPresetSnapshot,
                    onSelectStyle: onSelectTileEdgeTintStyle,
                    onToggleSoftenInDarkMode: onToggleTileEdgeTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleTileEdgeTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardEdgeTintPresetSnapshot {
                BoardEdgeTintPresetCardView(
                    snapshot: boardEdgeTintPresetSnapshot,
                    onSelectStyle: onSelectBoardEdgeTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardEdgeTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardEdgeTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardTopTintPresetSnapshot {
                BoardTopTintPresetCardView(
                    snapshot: boardTopTintPresetSnapshot,
                    onSelectStyle: onSelectBoardTopTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardTopTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardTopTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileTopTintPresetSnapshot {
                TileTopTintPresetCardView(
                    snapshot: tileTopTintPresetSnapshot,
                    onSelectStyle: onSelectTileTopTintStyle,
                    onToggleSoftenInDarkMode: onToggleTileTopTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleTileTopTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardBottomTintPresetSnapshot {
                BoardBottomTintPresetCardView(
                    snapshot: boardBottomTintPresetSnapshot,
                    onSelectStyle: onSelectBoardBottomTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardBottomTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardBottomTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileBottomTintPresetSnapshot {
                TileBottomTintPresetCardView(
                    snapshot: tileBottomTintPresetSnapshot,
                    onSelectStyle: onSelectTileBottomTintStyle,
                    onToggleSoftenInDarkMode: onToggleTileBottomTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleTileBottomTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardLeftTintPresetSnapshot {
                BoardLeftTintPresetCardView(
                    snapshot: boardLeftTintPresetSnapshot,
                    onSelectStyle: onSelectBoardLeftTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardLeftTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardLeftTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardRightTintPresetSnapshot {
                BoardRightTintPresetCardView(
                    snapshot: boardRightTintPresetSnapshot,
                    onSelectStyle: onSelectBoardRightTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardRightTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardRightTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileRightTintPresetSnapshot {
                TileRightTintPresetCardView(
                    snapshot: tileRightTintPresetSnapshot,
                    onSelectStyle: onSelectTileRightTintStyle,
                    onToggleSoftenInDarkMode: onToggleTileRightTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleTileRightTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileLeftTintPresetSnapshot {
                TileLeftTintPresetCardView(
                    snapshot: tileLeftTintPresetSnapshot,
                    onSelectStyle: onSelectTileLeftTintStyle,
                    onToggleSoftenInDarkMode: onToggleTileLeftTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleTileLeftTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardCenterTintPresetSnapshot {
                BoardCenterTintPresetCardView(
                    snapshot: boardCenterTintPresetSnapshot,
                    onSelectStyle: onSelectBoardCenterTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardCenterTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardCenterTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileCenterTintPresetSnapshot {
                TileCenterTintPresetCardView(
                    snapshot: tileCenterTintPresetSnapshot,
                    onSelectStyle: onSelectTileCenterTintStyle,
                    onToggleSoftenInDarkMode: onToggleTileCenterTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleTileCenterTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardInnerTintPresetSnapshot {
                BoardInnerTintPresetCardView(
                    snapshot: boardInnerTintPresetSnapshot,
                    onSelectStyle: onSelectBoardInnerTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardInnerTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardInnerTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardBackTintPresetSnapshot {
                BoardBackTintPresetCardView(
                    snapshot: boardBackTintPresetSnapshot,
                    onSelectStyle: onSelectBoardBackTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardBackTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardBackTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileBackTintPresetSnapshot {
                TileBackTintPresetCardView(
                    snapshot: tileBackTintPresetSnapshot,
                    onSelectStyle: onSelectTileBackTintStyle,
                    onToggleSoftenInDarkMode: onToggleTileBackTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleTileBackTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardBaseTintPresetSnapshot {
                BoardBaseTintPresetCardView(
                    snapshot: boardBaseTintPresetSnapshot,
                    onSelectStyle: onSelectBoardBaseTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardBaseTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardBaseTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileBaseTintPresetSnapshot {
                TileBaseTintPresetCardView(
                    snapshot: tileBaseTintPresetSnapshot,
                    onSelectStyle: onSelectTileBaseTintStyle,
                    onToggleSoftenInDarkMode: onToggleTileBaseTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleTileBaseTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let boardSurfaceTintPresetSnapshot {
                BoardSurfaceTintPresetCardView(
                    snapshot: boardSurfaceTintPresetSnapshot,
                    onSelectStyle: onSelectBoardSurfaceTintStyle,
                    onToggleSoftenInDarkMode: onToggleBoardSurfaceTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleBoardSurfaceTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let tileSurfaceTintPresetSnapshot {
                TileSurfaceTintPresetCardView(
                    snapshot: tileSurfaceTintPresetSnapshot,
                    onSelectStyle: onSelectTileSurfaceTintStyle,
                    onToggleSoftenInDarkMode: onToggleTileSurfaceTintSoftenInDarkMode,
                    onToggleMatchAccentColor: onToggleTileSurfaceTintMatchAccentColor
                )
                .opacity(secondaryChromeOpacity)
            }

            if let statisticsSnapshot {
                GameStatisticsSummaryView(snapshot: statisticsSnapshot)
                    .opacity(secondaryChromeOpacity)
            }

            if let recentGames {
                GameHistorySummaryView(
                    entries: recentGames,
                    selectedFilter: selectedHistoryFilter,
                    selectedBoardSizeFilter: selectedHistoryBoardSizeFilter,
                    selectedSortOrder: selectedHistorySortOrder,
                    onSelectFilter: onSelectHistoryFilter,
                    onSelectBoardSizeFilter: onSelectHistoryBoardSizeFilter,
                    onSelectSortOrder: onSelectHistorySortOrder,
                    onResetFilters: onResetHistoryFilters,
                    lastSharedSummaryText: lastSharedHistorySummaryText,
                    onShareSummary: onShareHistorySummary
                )
                .opacity(secondaryChromeOpacity)
            }

            PuzzleBoardView(
                board: state.board,
                palette: palette,
                accessibilityMode: tilePaletteAccessibilitySnapshot?.paletteMode ?? .standard,
                contrastPreference: tileLabelContrastPreference,
                swipeSensitivitySnapshot: swipeSensitivitySnapshot,
                onRestart: onReset
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(state.boardAccessibilityLabel))

            if shouldShowResultSummaryCard {
                GameResultSummaryCardView(
                    summary: resultSummary,
                    palette: palette,
                    onContinueEndless: (state.canContinueEndless && onContinueEndless != nil) ? { triggerContinueEndless() } : nil,
                    onShare: onShareResult != nil ? { triggerShareResult() } : nil
                )
            }

            VStack(alignment: .leading, spacing: 6) {
                if statusBarLayoutMode(forWidth: measuredStatusBarWidth) == .regularSingleRow {
                    HStack(spacing: 8) {
                        statusAnnouncementHeader
                        statusBadgePills
                        if onHint != nil {
                            Spacer(minLength: 8)
                            hintCapsuleButton
                        }
                    }
                } else {
                    HStack(spacing: 8) {
                        statusAnnouncementHeader
                        if onHint != nil {
                            Spacer(minLength: 8)
                            hintCapsuleButton
                        }
                    }
                    HStack(spacing: 6) {
                        statusBadgePills
                        Spacer(minLength: 0)
                    }
                }
                HStack(spacing: 6) {
                    ProgressView(value: nextTargetProgressRatio)
                        .accentColor(nextTargetProgressAccentColor)
                        .accessibilityLabel(nextTargetProgressAccessibilityLabel)
                    Text("\(nextTargetProgressPercentage)%")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(nextTargetProgressAccentColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .accessibilityHidden(true)
                }
            }
            .background(
                GeometryReader { proxy in
                    Color.clear
                        .preference(key: StatusBarWidthPreferenceKey.self, value: proxy.size.width)
                }
            )
            .onPreferenceChange(StatusBarWidthPreferenceKey.self) { width in
                if width > 0 && abs(width - measuredStatusBarWidth) > 0.5 {
                    measuredStatusBarWidth = width
                }
            }
        }
        .padding()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(rootAccessibilitySummary)
        .accessibilityValue(boardSummaryAccessibilityLabel)
        .accessibilityHint(moveHintAccessibilityLabel)
    }

    @ViewBuilder
    private var statusAnnouncementHeader: some View {
        Image(systemName: statusSystemImage)
            .font(.footnote)
            .foregroundColor(statusAnnouncementColor)
            .accessibilityHidden(true)
        Text(state.statusAnnouncement)
            .font(.footnote)
            .foregroundColor(.secondary)
            .lineLimit(2)
            .minimumScaleFactor(0.85)
            .accessibilityLabel(statusAnnouncementAccessibilityLabel)
    }

    @ViewBuilder
    private var statusBadgePills: some View {
        Text(emptyCellsBadgeText)
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background((isBoardSpaceLow ? Color.orange : Color.secondary).opacity(0.15))
            .foregroundColor(isBoardSpaceLow ? .orange : .secondary)
            .clipShape(Capsule())
            .accessibilityHidden(true)
        Text(mergeablePairsBadgeText)
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(mergePairsBadgeColor.opacity(0.15))
            .foregroundColor(mergePairsBadgeColor)
            .clipShape(Capsule())
            .accessibilityLabel(mergePairsBadgeAccessibilityLabel)
        Text(nextTargetBadgeText)
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(nextTargetProgressAccentColor.opacity(0.14))
            .foregroundColor(nextTargetProgressAccentColor)
            .clipShape(Capsule())
            .accessibilityHidden(true)
    }

    private var hintCapsuleButton: some View {
        Button(action: { triggerHint() }) {
            Label(hintButtonTitle, systemImage: suggestedMoveDirection != nil ? "lightbulb.fill" : "lightbulb")
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background((suggestedMoveDirection != nil ? Color.accentColor : Color.secondary).opacity(suggestedMoveDirection != nil ? 0.16 : 0.1))
        .foregroundColor(suggestedMoveDirection != nil ? .accentColor : .secondary)
        .clipShape(Capsule())
        .disabled(suggestedMoveDirection == nil)
        .opacity(secondaryChromeOpacity)
        .accessibilityLabel(moveHintAccessibilityLabel)
        .accessibilityHint(moveHintButtonAccessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct StoreErrorRecoverySummaryBannerView: View {
    public let summaryText: String
    public let hintText: String

    public init(summaryText: String, hintText: String) {
        self.summaryText = summaryText
        self.hintText = hintText
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(summaryText)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.primary)
                Text(hintText)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.12))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.orange.opacity(0.35), lineWidth: 1)
        )
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(summaryText))
        .accessibilityHint(Text(hintText))
    }
}
#endif
