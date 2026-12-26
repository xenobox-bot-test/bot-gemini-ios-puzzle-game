#if canImport(Combine) && canImport(SwiftUI)
import Combine
import Foundation
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public final class PuzzleGameViewModel: ObservableObject {
    @Published public private(set) var rootState: PuzzleRootState
    @Published public private(set) var activeDailyDateIdentifier: String?
    @Published public private(set) var lastRestoreError: GamePersistenceError?
    @Published public private(set) var lastSaveError: Error?
    @Published public private(set) var activeBanner: GameStatusBanner?
    @Published public private(set) var dailyBadgeSummary: DailyChallengeBadgeSummary?
    @Published public private(set) var lastSharedResultText: String?
    @Published public private(set) var lastSharedHistorySummaryText: String?
    @Published public private(set) var achievementSnapshot: PlayerAchievementSnapshot
    @Published public private(set) var milestoneSnapshot: TileMilestoneSnapshot?
    @Published public private(set) var milestoneUnlockNotice: TileMilestoneUnlockNotice?
    @Published public private(set) var lastMilestoneStoreError: TileMilestoneStoreError?
    @Published public private(set) var dailyPlayGoalSnapshot: DailyPlayGoalSnapshot?
    @Published public private(set) var lastDailyPlayGoalStoreError: DailyPlayGoalStoreError?
    @Published public private(set) var coinWalletSnapshot: CoinWalletSnapshot?
    @Published public private(set) var lastCoinWalletError: CoinWalletError?
    @Published public private(set) var hintQuotaSnapshot: HintQuotaSnapshot?
    @Published public private(set) var lastHintQuotaError: HintQuotaError?
    @Published public private(set) var powerUpSnapshot: BoardPowerUpInventorySnapshot?
    @Published public private(set) var lastPowerUpStoreError: BoardPowerUpStoreError?
    @Published public private(set) var lastPowerUpUsageError: BoardPowerUpUsageError?
    @Published public private(set) var weeklyLeaderboardSnapshot: WeeklyLeaderboardSnapshot?
    @Published public private(set) var lastWeeklyLeaderboardStoreError: WeeklyLeaderboardStoreError?
    @Published public private(set) var loginStreakSnapshot: LoginStreakRewardSnapshot?
    @Published public private(set) var lastLoginStreakError: LoginStreakRewardError?
    @Published public private(set) var weeklyQuestSnapshot: WeeklyQuestSnapshot?
    @Published public private(set) var lastWeeklyQuestError: WeeklyQuestError?
    @Published public private(set) var boardSkinSnapshot: BoardSkinUnlockSnapshot?
    @Published public private(set) var lastBoardSkinError: BoardSkinUnlockError?
    @Published public private(set) var soundHapticsProfileSnapshot: SoundAndHapticsProfileSnapshot?
    @Published public private(set) var lastSoundHapticsProfileError: SoundAndHapticsProfileError?
    @Published public private(set) var moveUndoQuotaSnapshot: MoveUndoQuotaSnapshot?
    @Published public private(set) var lastMoveUndoQuotaError: MoveUndoQuotaError?
    @Published public private(set) var comboStreakSnapshot: ComboStreakSnapshot?
    @Published public private(set) var lastComboStreakError: ComboStreakError?
    @Published public private(set) var playtimeSessionSnapshot: PlaytimeSessionSnapshot?
    @Published public private(set) var lastPlaytimeSessionError: PlaytimeSessionError?
    @Published public private(set) var tilePaletteAccessibilitySnapshot: TilePaletteAccessibilitySnapshot?
    @Published public private(set) var lastTilePaletteAccessibilityError: TilePaletteAccessibilityError?
    @Published public private(set) var boardSnapshotGallerySnapshot: BoardSnapshotGallerySnapshot?
    @Published public private(set) var lastBoardSnapshotGalleryError: BoardSnapshotGalleryError?
    @Published public private(set) var tileLabelContrastPreference: TileLabelContrastPreference?
    @Published public private(set) var lastTileLabelContrastError: TileLabelContrastError?
    @Published public private(set) var dailyStreakShieldSnapshot: DailyStreakShieldSnapshot?
    @Published public private(set) var lastDailyStreakShieldError: DailyStreakShieldError?
    @Published public private(set) var moveReplayTimelineSnapshot: MoveReplayTimelineSnapshot?
    @Published public private(set) var lastMoveReplayTimelineError: MoveReplayTimelineError?
    @Published public private(set) var gameOverInsightSnapshot: GameOverInsightSnapshot?
    @Published public private(set) var lastGameOverInsightError: GameOverInsightError?
    @Published public private(set) var swipeSensitivitySnapshot: SwipeSensitivitySnapshot?
    @Published public private(set) var lastSwipeSensitivityError: SwipeSensitivityError?
    @Published public private(set) var quickPauseSnapshot: QuickPauseResumeSnapshot?
    @Published public private(set) var lastQuickPauseError: QuickPauseResumeError?
    @Published public private(set) var tutorialOnboardingSnapshot: TutorialOnboardingSnapshot?
    @Published public private(set) var lastTutorialOnboardingError: TutorialOnboardingError?
    @Published public private(set) var sessionBookmarkSnapshot: SessionBookmarkSnapshot?
    @Published public private(set) var lastSessionBookmarkError: SessionBookmarkError?
    @Published public private(set) var movePaceSnapshot: MovePaceSnapshot?
    @Published public private(set) var lastMovePaceError: MovePaceError?
    @Published public private(set) var focusModeSnapshot: FocusModeSnapshot?
    @Published public private(set) var lastFocusModeError: FocusModeError?
    @Published public private(set) var personalBestArchiveSnapshot: PersonalBestArchiveSnapshot?
    @Published public private(set) var lastPersonalBestArchiveError: PersonalBestArchiveError?
    @Published public private(set) var warmupDrillSnapshot: WarmupDrillSnapshot?
    @Published public private(set) var lastWarmupDrillError: WarmupDrillError?
    @Published public private(set) var cornerAnchorSnapshot: CornerAnchorSnapshot?
    @Published public private(set) var lastCornerAnchorError: CornerAnchorError?
    @Published public private(set) var mergeEfficiencySnapshot: MergeEfficiencySnapshot?
    @Published public private(set) var lastMergeEfficiencyError: MergeEfficiencyError?
    @Published public private(set) var tileGoalTargetSnapshot: TileGoalTargetSnapshot?
    @Published public private(set) var lastTileGoalTargetError: TileGoalTargetError?
    @Published public private(set) var restReminderSnapshot: RestReminderSnapshot?
    @Published public private(set) var lastRestReminderError: RestReminderError?
    @Published public private(set) var boardPresetFavoritesSnapshot: BoardPresetFavoritesSnapshot?
    @Published public private(set) var lastBoardPresetFavoritesError: BoardPresetFavoritesError?
    @Published public private(set) var endlessScoreGoalSnapshot: EndlessScoreGoalSnapshot?
    @Published public private(set) var lastEndlessScoreGoalError: EndlessScoreGoalError?
    @Published public private(set) var undoStreakSnapshot: UndoStreakSnapshot?
    @Published public private(set) var lastUndoStreakError: UndoStreakError?
    @Published public private(set) var milestoneCelebrationSnapshot: MilestoneCelebrationSnapshot?
    @Published public private(set) var lastMilestoneCelebrationError: MilestoneCelebrationError?
    @Published public private(set) var tileDiscoveryLogSnapshot: TileDiscoveryLogSnapshot?
    @Published public private(set) var lastTileDiscoveryLogError: TileDiscoveryLogError?
    @Published public private(set) var sessionGoalChecklistSnapshot: SessionGoalChecklistSnapshot?
    @Published public private(set) var lastSessionGoalChecklistError: SessionGoalChecklistError?
    @Published public private(set) var scoreTargetAlertSnapshot: ScoreTargetAlertSnapshot?
    @Published public private(set) var lastScoreTargetAlertError: ScoreTargetAlertError?
    @Published public private(set) var comboBonusBannerSnapshot: ComboBonusBannerSnapshot?
    @Published public private(set) var lastComboBonusBannerError: ComboBonusBannerError?
    @Published public private(set) var dailyStreakFreezeSnapshot: DailyStreakFreezeSnapshot?
    @Published public private(set) var lastDailyStreakFreezeError: DailyStreakFreezeError?
    @Published public private(set) var tileThemeFavoritesSnapshot: TileThemeFavoritesSnapshot?
    @Published public private(set) var lastTileThemeFavoritesError: TileThemeFavoritesError?
    @Published public private(set) var milestoneAudioCuePreferencesSnapshot: MilestoneAudioCuePreferencesSnapshot?
    @Published public private(set) var lastMilestoneAudioCuePreferencesError: MilestoneAudioCuePreferencesError?
    @Published public private(set) var boardRotationHintSnapshot: BoardRotationHintSnapshot?
    @Published public private(set) var lastBoardRotationHintError: BoardRotationHintError?
    @Published public private(set) var sessionTimerModeSnapshot: SessionTimerModeSnapshot?
    @Published public private(set) var lastSessionTimerModeError: SessionTimerModeError?
    @Published public private(set) var quickRestartGuardSnapshot: QuickRestartGuardSnapshot?
    @Published public private(set) var lastQuickRestartGuardError: QuickRestartGuardError?
    @Published public private(set) var mergeChainGoalSnapshot: MergeChainGoalSnapshot?
    @Published public private(set) var lastMergeChainGoalError: MergeChainGoalError?
    @Published public private(set) var boardContrastPresetSnapshot: BoardContrastPresetSnapshot?
    @Published public private(set) var lastBoardContrastPresetError: BoardContrastPresetError?
    @Published public private(set) var touchTargetSizePreferenceSnapshot: TouchTargetSizePreferenceSnapshot?
    @Published public private(set) var lastTouchTargetSizePreferenceError: TouchTargetSizePreferenceError?
    @Published public private(set) var scorePopupStyleSnapshot: ScorePopupStyleSnapshot?
    @Published public private(set) var lastScorePopupStyleError: ScorePopupStyleError?
    @Published public private(set) var autoSaveIntervalPreferenceSnapshot: AutoSaveIntervalPreferenceSnapshot?
    @Published public private(set) var lastAutoSaveIntervalPreferenceError: AutoSaveIntervalPreferenceError?
    @Published public private(set) var keyboardShortcutHintBannerSnapshot: KeyboardShortcutHintBannerSnapshot?
    @Published public private(set) var lastKeyboardShortcutHintBannerError: KeyboardShortcutHintBannerError?
    @Published public private(set) var idleReminderBannerSnapshot: IdleReminderBannerSnapshot?
    @Published public private(set) var lastIdleReminderBannerError: IdleReminderBannerError?
    @Published public private(set) var tileSpawnAnimationPresetSnapshot: TileSpawnAnimationPresetSnapshot?
    @Published public private(set) var lastTileSpawnAnimationPresetError: TileSpawnAnimationPresetError?
    @Published public private(set) var undoConfirmGuardSnapshot: UndoConfirmGuardSnapshot?
    @Published public private(set) var lastUndoConfirmGuardError: UndoConfirmGuardError?
    @Published public private(set) var gridLineOpacityPresetSnapshot: GridLineOpacityPresetSnapshot?
    @Published public private(set) var lastGridLineOpacityPresetError: GridLineOpacityPresetError?
    @Published public private(set) var movePreviewHighlightSnapshot: MovePreviewHighlightSnapshot?
    @Published public private(set) var lastMovePreviewHighlightError: MovePreviewHighlightError?
    @Published public private(set) var cornerBadgeStyleSnapshot: CornerBadgeStyleSnapshot?
    @Published public private(set) var lastCornerBadgeStyleError: CornerBadgeStyleError?
    @Published public private(set) var hapticPatternPresetSnapshot: HapticPatternPresetSnapshot?
    @Published public private(set) var lastHapticPatternPresetError: HapticPatternPresetError?
    @Published public private(set) var highScoreBannerStyleSnapshot: HighScoreBannerStyleSnapshot?
    @Published public private(set) var lastHighScoreBannerStyleError: HighScoreBannerStyleError?
    @Published public private(set) var gestureDeadzonePresetSnapshot: GestureDeadzonePresetSnapshot?
    @Published public private(set) var lastGestureDeadzonePresetError: GestureDeadzonePresetError?
    @Published public private(set) var comboGlowStyleSnapshot: ComboGlowStyleSnapshot?
    @Published public private(set) var lastComboGlowStyleError: ComboGlowStyleError?
    @Published public private(set) var pauseOverlayStyleSnapshot: PauseOverlayStyleSnapshot?
    @Published public private(set) var lastPauseOverlayStyleError: PauseOverlayStyleError?
    @Published public private(set) var moveHistoryDensitySnapshot: MoveHistoryDensitySnapshot?
    @Published public private(set) var lastMoveHistoryDensityError: MoveHistoryDensityError?
    @Published public private(set) var tileShadowDepthSnapshot: TileShadowDepthSnapshot?
    @Published public private(set) var lastTileShadowDepthError: TileShadowDepthError?
    @Published public private(set) var boardPaddingPresetSnapshot: BoardPaddingPresetSnapshot?
    @Published public private(set) var lastBoardPaddingPresetError: BoardPaddingPresetError?
    @Published public private(set) var tileCornerRadiusPresetSnapshot: TileCornerRadiusPresetSnapshot?
    @Published public private(set) var lastTileCornerRadiusPresetError: TileCornerRadiusPresetError?
    @Published public private(set) var boardBackgroundTexturePresetSnapshot: BoardBackgroundTexturePresetSnapshot?
    @Published public private(set) var lastBoardBackgroundTexturePresetError: BoardBackgroundTexturePresetError?
    @Published public private(set) var moveSoundPitchPresetSnapshot: MoveSoundPitchPresetSnapshot?
    @Published public private(set) var lastMoveSoundPitchPresetError: MoveSoundPitchPresetError?
    @Published public private(set) var tileFontWeightPresetSnapshot: TileFontWeightPresetSnapshot?
    @Published public private(set) var lastTileFontWeightPresetError: TileFontWeightPresetError?
    @Published public private(set) var swipeTrailStylePresetSnapshot: SwipeTrailStylePresetSnapshot?
    @Published public private(set) var lastSwipeTrailStylePresetError: SwipeTrailStylePresetError?
    @Published public private(set) var boardGlowFramePresetSnapshot: BoardGlowFramePresetSnapshot?
    @Published public private(set) var lastBoardGlowFramePresetError: BoardGlowFramePresetError?
    @Published public private(set) var tilePopEffectPresetSnapshot: TilePopEffectPresetSnapshot?
    @Published public private(set) var lastTilePopEffectPresetError: TilePopEffectPresetError?
    @Published public private(set) var victoryConfettiPresetSnapshot: VictoryConfettiPresetSnapshot?
    @Published public private(set) var lastVictoryConfettiPresetError: VictoryConfettiPresetError?
    @Published public private(set) var boardGridStylePresetSnapshot: BoardGridStylePresetSnapshot?
    @Published public private(set) var lastBoardGridStylePresetError: BoardGridStylePresetError?
    @Published public private(set) var scoreMilestoneAlertPresetSnapshot: ScoreMilestoneAlertPresetSnapshot?
    @Published public private(set) var lastScoreMilestoneAlertPresetError: ScoreMilestoneAlertPresetError?
    @Published public private(set) var turnHintDelayPresetSnapshot: TurnHintDelayPresetSnapshot?
    @Published public private(set) var lastTurnHintDelayPresetError: TurnHintDelayPresetError?
    @Published public private(set) var tileLabelFormatPresetSnapshot: TileLabelFormatPresetSnapshot?
    @Published public private(set) var lastTileLabelFormatPresetError: TileLabelFormatPresetError?
    @Published public private(set) var mergeStreakBannerPresetSnapshot: MergeStreakBannerPresetSnapshot?
    @Published public private(set) var lastMergeStreakBannerPresetError: MergeStreakBannerPresetError?
    @Published public private(set) var gameOverSummaryStylePresetSnapshot: GameOverSummaryStylePresetSnapshot?
    @Published public private(set) var lastGameOverSummaryStylePresetError: GameOverSummaryStylePresetError?
    @Published public private(set) var tileShimmerEffectPresetSnapshot: TileShimmerEffectPresetSnapshot?
    @Published public private(set) var lastTileShimmerEffectPresetError: TileShimmerEffectPresetError?
    @Published public private(set) var boardBorderStylePresetSnapshot: BoardBorderStylePresetSnapshot?
    @Published public private(set) var lastBoardBorderStylePresetError: BoardBorderStylePresetError?
    @Published public private(set) var tileElevationShadowPresetSnapshot: TileElevationShadowPresetSnapshot?
    @Published public private(set) var lastTileElevationShadowPresetError: TileElevationShadowPresetError?
    @Published public private(set) var scoreBadgeLayoutPresetSnapshot: ScoreBadgeLayoutPresetSnapshot?
    @Published public private(set) var lastScoreBadgeLayoutPresetError: ScoreBadgeLayoutPresetError?
    @Published public private(set) var undoButtonPlacementPresetSnapshot: UndoButtonPlacementPresetSnapshot?
    @Published public private(set) var lastUndoButtonPlacementPresetError: UndoButtonPlacementPresetError?
    @Published public private(set) var moveCounterStylePresetSnapshot: MoveCounterStylePresetSnapshot?
    @Published public private(set) var lastMoveCounterStylePresetError: MoveCounterStylePresetError?
    @Published public private(set) var boardPaddingDensityPresetSnapshot: BoardPaddingDensityPresetSnapshot?
    @Published public private(set) var lastBoardPaddingDensityPresetError: BoardPaddingDensityPresetError?
    @Published public private(set) var boardThemeAccentPresetSnapshot: BoardThemeAccentPresetSnapshot?
    @Published public private(set) var lastBoardThemeAccentPresetError: BoardThemeAccentPresetError?
    @Published public private(set) var boardBackdropBlurPresetSnapshot: BoardBackdropBlurPresetSnapshot?
    @Published public private(set) var lastBoardBackdropBlurPresetError: BoardBackdropBlurPresetError?
    @Published public private(set) var boardGridGapPresetSnapshot: BoardGridGapPresetSnapshot?
    @Published public private(set) var lastBoardGridGapPresetError: BoardGridGapPresetError?
    @Published public private(set) var tileSwipeTrailPresetSnapshot: TileSwipeTrailPresetSnapshot?
    @Published public private(set) var lastTileSwipeTrailPresetError: TileSwipeTrailPresetError?
    @Published public private(set) var tileMergePulsePresetSnapshot: TileMergePulsePresetSnapshot?
    @Published public private(set) var lastTileMergePulsePresetError: TileMergePulsePresetError?
    @Published public private(set) var boardCornerStylePresetSnapshot: BoardCornerStylePresetSnapshot?
    @Published public private(set) var lastBoardCornerStylePresetError: BoardCornerStylePresetError?
    @Published public private(set) var boardDropShadowPresetSnapshot: BoardDropShadowPresetSnapshot?
    @Published public private(set) var lastBoardDropShadowPresetError: BoardDropShadowPresetError?
    @Published public private(set) var boardInnerHighlightPresetSnapshot: BoardInnerHighlightPresetSnapshot?
    @Published public private(set) var lastBoardInnerHighlightPresetError: BoardInnerHighlightPresetError?
    @Published public private(set) var tileLabelWeightPresetSnapshot: TileLabelWeightPresetSnapshot?
    @Published public private(set) var lastTileLabelWeightPresetError: TileLabelWeightPresetError?
    @Published public private(set) var boardSurfaceTexturePresetSnapshot: BoardSurfaceTexturePresetSnapshot?
    @Published public private(set) var lastBoardSurfaceTexturePresetError: BoardSurfaceTexturePresetError?
    @Published public private(set) var boardFrameThicknessPresetSnapshot: BoardFrameThicknessPresetSnapshot?
    @Published public private(set) var lastBoardFrameThicknessPresetError: BoardFrameThicknessPresetError?
    @Published public private(set) var boardCornerAccentPresetSnapshot: BoardCornerAccentPresetSnapshot?
    @Published public private(set) var lastBoardCornerAccentPresetError: BoardCornerAccentPresetError?
    @Published public private(set) var tileBorderGlowPresetSnapshot: TileBorderGlowPresetSnapshot?
    @Published public private(set) var lastTileBorderGlowPresetError: TileBorderGlowPresetError?
    @Published public private(set) var tileInnerBevelPresetSnapshot: TileInnerBevelPresetSnapshot?
    @Published public private(set) var lastTileInnerBevelPresetError: TileInnerBevelPresetError?
    @Published public private(set) var boardBackdropPatternPresetSnapshot: BoardBackdropPatternPresetSnapshot?
    @Published public private(set) var lastBoardBackdropPatternPresetError: BoardBackdropPatternPresetError?
    @Published public private(set) var tileCornerGlossPresetSnapshot: TileCornerGlossPresetSnapshot?
    @Published public private(set) var lastTileCornerGlossPresetError: TileCornerGlossPresetError?
    @Published public private(set) var boardOuterRimPresetSnapshot: BoardOuterRimPresetSnapshot?
    @Published public private(set) var lastBoardOuterRimPresetError: BoardOuterRimPresetError?
    @Published public private(set) var tileEdgeHighlightPresetSnapshot: TileEdgeHighlightPresetSnapshot?
    @Published public private(set) var lastTileEdgeHighlightPresetError: TileEdgeHighlightPresetError?
    @Published public private(set) var boardTintOverlayPresetSnapshot: BoardTintOverlayPresetSnapshot?
    @Published public private(set) var lastBoardTintOverlayPresetError: BoardTintOverlayPresetError?
    @Published public private(set) var tileNumberOutlinePresetSnapshot: TileNumberOutlinePresetSnapshot?
    @Published public private(set) var lastTileNumberOutlinePresetError: TileNumberOutlinePresetError?
    @Published public private(set) var boardInnerBevelPresetSnapshot: BoardInnerBevelPresetSnapshot?
    @Published public private(set) var lastBoardInnerBevelPresetError: BoardInnerBevelPresetError?
    @Published public private(set) var tileGlossAnglePresetSnapshot: TileGlossAnglePresetSnapshot?
    @Published public private(set) var lastTileGlossAnglePresetError: TileGlossAnglePresetError?
    @Published public private(set) var boardCornerGlowPresetSnapshot: BoardCornerGlowPresetSnapshot?
    @Published public private(set) var lastBoardCornerGlowPresetError: BoardCornerGlowPresetError?
    @Published public private(set) var tileCornerShadePresetSnapshot: TileCornerShadePresetSnapshot?
    @Published public private(set) var lastTileCornerShadePresetError: TileCornerShadePresetError?
    @Published public private(set) var boardFrameGlowPresetSnapshot: BoardFrameGlowPresetSnapshot?
    @Published public private(set) var lastBoardFrameGlowPresetError: BoardFrameGlowPresetError?
    @Published public private(set) var tileDropShadowPresetSnapshot: TileDropShadowPresetSnapshot?
    @Published public private(set) var lastTileDropShadowPresetError: TileDropShadowPresetError?
    @Published public private(set) var boardOuterGlowPresetSnapshot: BoardOuterGlowPresetSnapshot?
    @Published public private(set) var lastBoardOuterGlowPresetError: BoardOuterGlowPresetError?
    @Published public private(set) var tileCornerHighlightPresetSnapshot: TileCornerHighlightPresetSnapshot?
    @Published public private(set) var lastTileCornerHighlightPresetError: TileCornerHighlightPresetError?
    @Published public private(set) var tileCornerBorderPresetSnapshot: TileCornerBorderPresetSnapshot?
    @Published public private(set) var lastTileCornerBorderPresetError: TileCornerBorderPresetError?
    @Published public private(set) var boardEdgeGlowPresetSnapshot: BoardEdgeGlowPresetSnapshot?
    @Published public private(set) var lastBoardEdgeGlowPresetError: BoardEdgeGlowPresetError?
    @Published public private(set) var tileRimLightPresetSnapshot: TileRimLightPresetSnapshot?
    @Published public private(set) var lastTileRimLightPresetError: TileRimLightPresetError?
    @Published public private(set) var boardShadowDepthPresetSnapshot: BoardShadowDepthPresetSnapshot?
    @Published public private(set) var lastBoardShadowDepthPresetError: BoardShadowDepthPresetError?
    @Published public private(set) var tileSpecularSheenPresetSnapshot: TileSpecularSheenPresetSnapshot?
    @Published public private(set) var lastTileSpecularSheenPresetError: TileSpecularSheenPresetError?
    @Published public private(set) var boardMatteFinishPresetSnapshot: BoardMatteFinishPresetSnapshot?
    @Published public private(set) var lastBoardMatteFinishPresetError: BoardMatteFinishPresetError?
    @Published public private(set) var tileInnerShadowPresetSnapshot: TileInnerShadowPresetSnapshot?
    @Published public private(set) var lastTileInnerShadowPresetError: TileInnerShadowPresetError?
    @Published public private(set) var boardCornerBevelPresetSnapshot: BoardCornerBevelPresetSnapshot?
    @Published public private(set) var lastBoardCornerBevelPresetError: BoardCornerBevelPresetError?
    @Published public private(set) var boardSurfaceGrainPresetSnapshot: BoardSurfaceGrainPresetSnapshot?
    @Published public private(set) var lastBoardSurfaceGrainPresetError: BoardSurfaceGrainPresetError?
    @Published public private(set) var tileDropBouncePresetSnapshot: TileDropBouncePresetSnapshot?
    @Published public private(set) var lastTileDropBouncePresetError: TileDropBouncePresetError?
    @Published public private(set) var tileBevelEdgePresetSnapshot: TileBevelEdgePresetSnapshot?
    @Published public private(set) var lastTileBevelEdgePresetError: TileBevelEdgePresetError?
    @Published public private(set) var boardAmbientGlowPresetSnapshot: BoardAmbientGlowPresetSnapshot?
    @Published public private(set) var lastBoardAmbientGlowPresetError: BoardAmbientGlowPresetError?
    @Published public private(set) var tileHighlightRingPresetSnapshot: TileHighlightRingPresetSnapshot?
    @Published public private(set) var lastTileHighlightRingPresetError: TileHighlightRingPresetError?
    @Published public private(set) var boardEdgeTrimPresetSnapshot: BoardEdgeTrimPresetSnapshot?
    @Published public private(set) var lastBoardEdgeTrimPresetError: BoardEdgeTrimPresetError?
    @Published public private(set) var boardPanelTintPresetSnapshot: BoardPanelTintPresetSnapshot?
    @Published public private(set) var lastBoardPanelTintPresetError: BoardPanelTintPresetError?
    @Published public private(set) var tileAccentFramePresetSnapshot: TileAccentFramePresetSnapshot?
    @Published public private(set) var lastTileAccentFramePresetError: TileAccentFramePresetError?
    @Published public private(set) var boardDepthRimPresetSnapshot: BoardDepthRimPresetSnapshot?
    @Published public private(set) var lastBoardDepthRimPresetError: BoardDepthRimPresetError?
    @Published public private(set) var boardVignetteEdgePresetSnapshot: BoardVignetteEdgePresetSnapshot?
    @Published public private(set) var lastBoardVignetteEdgePresetError: BoardVignetteEdgePresetError?
    @Published public private(set) var tileFrostTintPresetSnapshot: TileFrostTintPresetSnapshot?
    @Published public private(set) var lastTileFrostTintPresetError: TileFrostTintPresetError?
    @Published public private(set) var boardInlayLinePresetSnapshot: BoardInlayLinePresetSnapshot?
    @Published public private(set) var lastBoardInlayLinePresetError: BoardInlayLinePresetError?
    @Published public private(set) var tileOuterGlowPresetSnapshot: TileOuterGlowPresetSnapshot?
    @Published public private(set) var lastTileOuterGlowPresetError: TileOuterGlowPresetError?
    @Published public private(set) var boardOuterShadowPresetSnapshot: BoardOuterShadowPresetSnapshot?
    @Published public private(set) var lastBoardOuterShadowPresetError: BoardOuterShadowPresetError?
    @Published public private(set) var tileSatinSheenPresetSnapshot: TileSatinSheenPresetSnapshot?
    @Published public private(set) var lastTileSatinSheenPresetError: TileSatinSheenPresetError?
    @Published public private(set) var boardInnerFramePresetSnapshot: BoardInnerFramePresetSnapshot?
    @Published public private(set) var lastBoardInnerFramePresetError: BoardInnerFramePresetError?
    @Published public private(set) var tileInnerGlowPresetSnapshot: TileInnerGlowPresetSnapshot?
    @Published public private(set) var lastTileInnerGlowPresetError: TileInnerGlowPresetError?
    @Published public private(set) var boardSurfaceSheenPresetSnapshot: BoardSurfaceSheenPresetSnapshot?
    @Published public private(set) var lastBoardSurfaceSheenPresetError: BoardSurfaceSheenPresetError?
    @Published public private(set) var tileMatteFinishPresetSnapshot: TileMatteFinishPresetSnapshot?
    @Published public private(set) var lastTileMatteFinishPresetError: TileMatteFinishPresetError?
    @Published public private(set) var boardRimGlowPresetSnapshot: BoardRimGlowPresetSnapshot?
    @Published public private(set) var lastBoardRimGlowPresetError: BoardRimGlowPresetError?
    @Published public private(set) var tileEdgeGlintPresetSnapshot: TileEdgeGlintPresetSnapshot?
    @Published public private(set) var lastTileEdgeGlintPresetError: TileEdgeGlintPresetError?
    @Published public private(set) var boardOuterBevelPresetSnapshot: BoardOuterBevelPresetSnapshot?
    @Published public private(set) var lastBoardOuterBevelPresetError: BoardOuterBevelPresetError?
    @Published public private(set) var tileCornerTintPresetSnapshot: TileCornerTintPresetSnapshot?
    @Published public private(set) var lastTileCornerTintPresetError: TileCornerTintPresetError?
    @Published public private(set) var boardSoftBorderPresetSnapshot: BoardSoftBorderPresetSnapshot?
    @Published public private(set) var lastBoardSoftBorderPresetError: BoardSoftBorderPresetError?
    @Published public private(set) var tileFaceGrainPresetSnapshot: TileFaceGrainPresetSnapshot?
    @Published public private(set) var lastTileFaceGrainPresetError: TileFaceGrainPresetError?
    @Published public private(set) var boardEdgeShadowPresetSnapshot: BoardEdgeShadowPresetSnapshot?
    @Published public private(set) var lastBoardEdgeShadowPresetError: BoardEdgeShadowPresetError?
    @Published public private(set) var tileSubtleRimPresetSnapshot: TileSubtleRimPresetSnapshot?
    @Published public private(set) var lastTileSubtleRimPresetError: TileSubtleRimPresetError?
    @Published public private(set) var boardAccentGlowPresetSnapshot: BoardAccentGlowPresetSnapshot?
    @Published public private(set) var lastBoardAccentGlowPresetError: BoardAccentGlowPresetError?
    @Published public private(set) var boardMatBorderPresetSnapshot: BoardMatBorderPresetSnapshot?
    @Published public private(set) var lastBoardMatBorderPresetError: BoardMatBorderPresetError?
    @Published public private(set) var tileEdgeFadePresetSnapshot: TileEdgeFadePresetSnapshot?
    @Published public private(set) var lastTileEdgeFadePresetError: TileEdgeFadePresetError?
    @Published public private(set) var boardInsetGlowPresetSnapshot: BoardInsetGlowPresetSnapshot?
    @Published public private(set) var lastBoardInsetGlowPresetError: BoardInsetGlowPresetError?
    @Published public private(set) var tileSurfaceHaloPresetSnapshot: TileSurfaceHaloPresetSnapshot?
    @Published public private(set) var lastTileSurfaceHaloPresetError: TileSurfaceHaloPresetError?
    @Published public private(set) var tileSoftGlowPresetSnapshot: TileSoftGlowPresetSnapshot?
    @Published public private(set) var lastTileSoftGlowPresetError: TileSoftGlowPresetError?
    @Published public private(set) var tileTopSheenPresetSnapshot: TileTopSheenPresetSnapshot?
    @Published public private(set) var lastTileTopSheenPresetError: TileTopSheenPresetError?
    @Published public private(set) var boardEdgeSheenPresetSnapshot: BoardEdgeSheenPresetSnapshot?
    @Published public private(set) var lastBoardEdgeSheenPresetError: BoardEdgeSheenPresetError?
    @Published public private(set) var tileInnerTintPresetSnapshot: TileInnerTintPresetSnapshot?
    @Published public private(set) var lastTileInnerTintPresetError: TileInnerTintPresetError?
    @Published public private(set) var boardOuterTintPresetSnapshot: BoardOuterTintPresetSnapshot?
    @Published public private(set) var lastBoardOuterTintPresetError: BoardOuterTintPresetError?
    @Published public private(set) var tileFaceTintPresetSnapshot: TileFaceTintPresetSnapshot?
    @Published public private(set) var lastTileFaceTintPresetError: TileFaceTintPresetError?
    @Published public private(set) var boardSubtleTintPresetSnapshot: BoardSubtleTintPresetSnapshot?
    @Published public private(set) var lastBoardSubtleTintPresetError: BoardSubtleTintPresetError?
    @Published public private(set) var tileEdgeTintPresetSnapshot: TileEdgeTintPresetSnapshot?
    @Published public private(set) var lastTileEdgeTintPresetError: TileEdgeTintPresetError?
    @Published public private(set) var boardEdgeTintPresetSnapshot: BoardEdgeTintPresetSnapshot?
    @Published public private(set) var lastBoardEdgeTintPresetError: BoardEdgeTintPresetError?
    @Published public private(set) var boardTopTintPresetSnapshot: BoardTopTintPresetSnapshot?
    @Published public private(set) var lastBoardTopTintPresetError: BoardTopTintPresetError?
    @Published public private(set) var tileTopTintPresetSnapshot: TileTopTintPresetSnapshot?
    @Published public private(set) var lastTileTopTintPresetError: TileTopTintPresetError?
    @Published public private(set) var boardBottomTintPresetSnapshot: BoardBottomTintPresetSnapshot?
    @Published public private(set) var lastBoardBottomTintPresetError: BoardBottomTintPresetError?
    @Published public private(set) var tileBottomTintPresetSnapshot: TileBottomTintPresetSnapshot?
    @Published public private(set) var lastTileBottomTintPresetError: TileBottomTintPresetError?
    @Published public private(set) var boardLeftTintPresetSnapshot: BoardLeftTintPresetSnapshot?
    @Published public private(set) var lastBoardLeftTintPresetError: BoardLeftTintPresetError?
    @Published public private(set) var boardRightTintPresetSnapshot: BoardRightTintPresetSnapshot?
    @Published public private(set) var lastBoardRightTintPresetError: BoardRightTintPresetError?
    @Published public private(set) var tileRightTintPresetSnapshot: TileRightTintPresetSnapshot?
    @Published public private(set) var lastTileRightTintPresetError: TileRightTintPresetError?
    @Published public private(set) var tileLeftTintPresetSnapshot: TileLeftTintPresetSnapshot?
    @Published public private(set) var lastTileLeftTintPresetError: TileLeftTintPresetError?
    @Published public private(set) var boardCenterTintPresetSnapshot: BoardCenterTintPresetSnapshot?
    @Published public private(set) var lastBoardCenterTintPresetError: BoardCenterTintPresetError?
    @Published public private(set) var tileCenterTintPresetSnapshot: TileCenterTintPresetSnapshot?
    @Published public private(set) var lastTileCenterTintPresetError: TileCenterTintPresetError?
    @Published public private(set) var boardInnerTintPresetSnapshot: BoardInnerTintPresetSnapshot?
    @Published public private(set) var lastBoardInnerTintPresetError: BoardInnerTintPresetError?
    @Published public private(set) var boardBackTintPresetSnapshot: BoardBackTintPresetSnapshot?
    @Published public private(set) var lastBoardBackTintPresetError: BoardBackTintPresetError?
    @Published public private(set) var tileBackTintPresetSnapshot: TileBackTintPresetSnapshot?
    @Published public private(set) var lastTileBackTintPresetError: TileBackTintPresetError?
    @Published public private(set) var boardBaseTintPresetSnapshot: BoardBaseTintPresetSnapshot?
    @Published public private(set) var lastBoardBaseTintPresetError: BoardBaseTintPresetError?
    @Published public private(set) var tileBaseTintPresetSnapshot: TileBaseTintPresetSnapshot?
    @Published public private(set) var lastTileBaseTintPresetError: TileBaseTintPresetError?
    @Published public private(set) var boardSurfaceTintPresetSnapshot: BoardSurfaceTintPresetSnapshot?
    @Published public private(set) var lastBoardSurfaceTintPresetError: BoardSurfaceTintPresetError?
    @Published public private(set) var tileSurfaceTintPresetSnapshot: TileSurfaceTintPresetSnapshot?
    @Published public private(set) var lastTileSurfaceTintPresetError: TileSurfaceTintPresetError?
    @Published public private(set) var recentlyUnlockedAchievements: [PlayerAchievementID]
    @Published public private(set) var statisticsSnapshot: GameStatisticsSnapshot
    @Published public private(set) var selectedHistoryFilter: GameHistoryFilter = .all
    @Published public private(set) var selectedHistoryBoardSizeFilter: GameHistoryBoardSizeFilter = .all
    @Published public private(set) var selectedHistorySortOrder: GameHistorySortOrder = .newest
    @Published public var isSettingsPresented: Bool

    public let dispatcher: PuzzleGameActionDispatcher
    public let dailyStatsController: DailyChallengeStatsController?
    public let tileMilestoneController: TileMilestoneController?
    public let dailyPlayGoalController: DailyPlayGoalController?
    public let coinWalletController: CoinWalletController?
    public let hintQuotaController: HintQuotaController?
    public let powerUpController: BoardPowerUpController?
    public let weeklyLeaderboardController: WeeklyLeaderboardController?
    public let loginStreakController: LoginStreakRewardController?
    public let weeklyQuestController: WeeklyQuestController?
    public let boardSkinController: BoardSkinUnlockController?
    public let soundHapticsProfileController: SoundAndHapticsProfileController?
    public let moveUndoQuotaController: MoveUndoQuotaController?
    public let comboStreakController: ComboStreakController?
    public let playtimeSessionController: PlaytimeSessionController?
    public let tilePaletteAccessibilityController: TilePaletteAccessibilityController?
    public let boardSnapshotGalleryController: BoardSnapshotGalleryController?
    public let tileLabelContrastController: TileLabelContrastController?
    public let dailyStreakShieldController: DailyStreakShieldController?
    public let moveReplayTimelineController: MoveReplayTimelineController?
    public let gameOverInsightController: GameOverInsightController?
    public let swipeSensitivityController: SwipeSensitivityController?
    public let quickPauseController: QuickPauseResumeController?
    public let tutorialOnboardingController: TutorialOnboardingController?
    public let sessionBookmarkController: SessionBookmarkController?
    public let movePaceController: MovePaceController?
    public let focusModeController: FocusModeController?
    public let personalBestArchiveController: PersonalBestArchiveController?
    public let warmupDrillController: WarmupDrillController?
    public let cornerAnchorController: CornerAnchorController?
    public let mergeEfficiencyController: MergeEfficiencyController?
    public let tileGoalTargetController: TileGoalTargetController?
    public let restReminderController: RestReminderController?
    public let boardPresetFavoritesController: BoardPresetFavoritesController?
    public let endlessScoreGoalController: EndlessScoreGoalController?
    public let undoStreakController: UndoStreakController?
    public let milestoneCelebrationController: MilestoneCelebrationController?
    public let tileDiscoveryLogController: TileDiscoveryLogController?
    public let sessionGoalChecklistController: SessionGoalChecklistController?
    public let scoreTargetAlertController: ScoreTargetAlertController?
    public let comboBonusBannerController: ComboBonusBannerController?
    public let dailyStreakFreezeController: DailyStreakFreezeController?
    public let tileThemeFavoritesController: TileThemeFavoritesController?
    public let milestoneAudioCuePreferencesController: MilestoneAudioCuePreferencesController?
    public let boardRotationHintController: BoardRotationHintController?
    public let sessionTimerModeController: SessionTimerModeController?
    public let quickRestartGuardController: QuickRestartGuardController?
    public let mergeChainGoalController: MergeChainGoalController?
    public let boardContrastPresetController: BoardContrastPresetController?
    public let touchTargetSizePreferenceController: TouchTargetSizePreferenceController?
    public let scorePopupStyleController: ScorePopupStyleController?
    public let autoSaveIntervalPreferenceController: AutoSaveIntervalPreferenceController?
    public let keyboardShortcutHintBannerController: KeyboardShortcutHintBannerController?
    public let idleReminderBannerController: IdleReminderBannerController?
    public let tileSpawnAnimationPresetController: TileSpawnAnimationPresetController?
    public let undoConfirmGuardController: UndoConfirmGuardController?
    public let gridLineOpacityPresetController: GridLineOpacityPresetController?
    public let movePreviewHighlightController: MovePreviewHighlightController?
    public let cornerBadgeStyleController: CornerBadgeStyleController?
    public let hapticPatternPresetController: HapticPatternPresetController?
    public let highScoreBannerStyleController: HighScoreBannerStyleController?
    public let gestureDeadzonePresetController: GestureDeadzonePresetController?
    public let comboGlowStyleController: ComboGlowStyleController?
    public let pauseOverlayStyleController: PauseOverlayStyleController?
    public let moveHistoryDensityController: MoveHistoryDensityController?
    public let tileShadowDepthController: TileShadowDepthController?
    public let boardPaddingPresetController: BoardPaddingPresetController?
    public let tileCornerRadiusPresetController: TileCornerRadiusPresetController?
    public let boardBackgroundTexturePresetController: BoardBackgroundTexturePresetController?
    public let moveSoundPitchPresetController: MoveSoundPitchPresetController?
    public let tileFontWeightPresetController: TileFontWeightPresetController?
    public let swipeTrailStylePresetController: SwipeTrailStylePresetController?
    public let boardGlowFramePresetController: BoardGlowFramePresetController?
    public let tilePopEffectPresetController: TilePopEffectPresetController?
    public let victoryConfettiPresetController: VictoryConfettiPresetController?
    public let boardGridStylePresetController: BoardGridStylePresetController?
    public let scoreMilestoneAlertPresetController: ScoreMilestoneAlertPresetController?
    public let turnHintDelayPresetController: TurnHintDelayPresetController?
    public let tileLabelFormatPresetController: TileLabelFormatPresetController?
    public let mergeStreakBannerPresetController: MergeStreakBannerPresetController?
    public let gameOverSummaryStylePresetController: GameOverSummaryStylePresetController?
    public let tileShimmerEffectPresetController: TileShimmerEffectPresetController?
    public let boardBorderStylePresetController: BoardBorderStylePresetController?
    public let tileElevationShadowPresetController: TileElevationShadowPresetController?
    public let scoreBadgeLayoutPresetController: ScoreBadgeLayoutPresetController?
    public let undoButtonPlacementPresetController: UndoButtonPlacementPresetController?
    public let moveCounterStylePresetController: MoveCounterStylePresetController?
    public let boardPaddingDensityPresetController: BoardPaddingDensityPresetController?
    public let boardThemeAccentPresetController: BoardThemeAccentPresetController?
    public let boardBackdropBlurPresetController: BoardBackdropBlurPresetController?
    public let boardGridGapPresetController: BoardGridGapPresetController?
    public let tileSwipeTrailPresetController: TileSwipeTrailPresetController?
    public let tileMergePulsePresetController: TileMergePulsePresetController?
    public let boardCornerStylePresetController: BoardCornerStylePresetController?
    public let boardDropShadowPresetController: BoardDropShadowPresetController?
    public let boardInnerHighlightPresetController: BoardInnerHighlightPresetController?
    public let tileLabelWeightPresetController: TileLabelWeightPresetController?
    public let boardSurfaceTexturePresetController: BoardSurfaceTexturePresetController?
    public let boardFrameThicknessPresetController: BoardFrameThicknessPresetController?
    public let boardCornerAccentPresetController: BoardCornerAccentPresetController?
    public let tileBorderGlowPresetController: TileBorderGlowPresetController?
    public let tileInnerBevelPresetController: TileInnerBevelPresetController?
    public let boardBackdropPatternPresetController: BoardBackdropPatternPresetController?
    public let tileCornerGlossPresetController: TileCornerGlossPresetController?
    public let boardOuterRimPresetController: BoardOuterRimPresetController?
    public let tileEdgeHighlightPresetController: TileEdgeHighlightPresetController?
    public let boardTintOverlayPresetController: BoardTintOverlayPresetController?
    public let tileNumberOutlinePresetController: TileNumberOutlinePresetController?
    public let boardInnerBevelPresetController: BoardInnerBevelPresetController?
    public let tileGlossAnglePresetController: TileGlossAnglePresetController?
    public let boardCornerGlowPresetController: BoardCornerGlowPresetController?
    public let tileCornerShadePresetController: TileCornerShadePresetController?
    public let boardFrameGlowPresetController: BoardFrameGlowPresetController?
    public let tileDropShadowPresetController: TileDropShadowPresetController?
    public let boardOuterGlowPresetController: BoardOuterGlowPresetController?
    public let tileCornerHighlightPresetController: TileCornerHighlightPresetController?
    public let tileCornerBorderPresetController: TileCornerBorderPresetController?
    public let boardEdgeGlowPresetController: BoardEdgeGlowPresetController?
    public let tileRimLightPresetController: TileRimLightPresetController?
    public let boardShadowDepthPresetController: BoardShadowDepthPresetController?
    public let tileSpecularSheenPresetController: TileSpecularSheenPresetController?
    public let boardMatteFinishPresetController: BoardMatteFinishPresetController?
    public let tileInnerShadowPresetController: TileInnerShadowPresetController?
    public let boardCornerBevelPresetController: BoardCornerBevelPresetController?
    public let boardSurfaceGrainPresetController: BoardSurfaceGrainPresetController?
    public let tileDropBouncePresetController: TileDropBouncePresetController?
    public let tileBevelEdgePresetController: TileBevelEdgePresetController?
    public let boardAmbientGlowPresetController: BoardAmbientGlowPresetController?
    public let tileHighlightRingPresetController: TileHighlightRingPresetController?
    public let boardEdgeTrimPresetController: BoardEdgeTrimPresetController?
    public let boardPanelTintPresetController: BoardPanelTintPresetController?
    public let tileAccentFramePresetController: TileAccentFramePresetController?
    public let boardDepthRimPresetController: BoardDepthRimPresetController?
    public let boardVignetteEdgePresetController: BoardVignetteEdgePresetController?
    public let tileFrostTintPresetController: TileFrostTintPresetController?
    public let boardInlayLinePresetController: BoardInlayLinePresetController?
    public let tileOuterGlowPresetController: TileOuterGlowPresetController?
    public let boardOuterShadowPresetController: BoardOuterShadowPresetController?
    public let tileSatinSheenPresetController: TileSatinSheenPresetController?
    public let boardInnerFramePresetController: BoardInnerFramePresetController?
    public let tileInnerGlowPresetController: TileInnerGlowPresetController?
    public let boardSurfaceSheenPresetController: BoardSurfaceSheenPresetController?
    public let tileMatteFinishPresetController: TileMatteFinishPresetController?
    public let boardRimGlowPresetController: BoardRimGlowPresetController?
    public let tileEdgeGlintPresetController: TileEdgeGlintPresetController?
    public let boardOuterBevelPresetController: BoardOuterBevelPresetController?
    public let tileCornerTintPresetController: TileCornerTintPresetController?
    public let boardSoftBorderPresetController: BoardSoftBorderPresetController?
    public let tileFaceGrainPresetController: TileFaceGrainPresetController?
    public let boardEdgeShadowPresetController: BoardEdgeShadowPresetController?
    public let tileSubtleRimPresetController: TileSubtleRimPresetController?
    public let boardAccentGlowPresetController: BoardAccentGlowPresetController?
    public let boardMatBorderPresetController: BoardMatBorderPresetController?
    public let tileEdgeFadePresetController: TileEdgeFadePresetController?
    public let boardInsetGlowPresetController: BoardInsetGlowPresetController?
    public let tileSurfaceHaloPresetController: TileSurfaceHaloPresetController?
    public let tileSoftGlowPresetController: TileSoftGlowPresetController?
    public let tileTopSheenPresetController: TileTopSheenPresetController?
    public let boardEdgeSheenPresetController: BoardEdgeSheenPresetController?
    public let tileInnerTintPresetController: TileInnerTintPresetController?
    public let boardOuterTintPresetController: BoardOuterTintPresetController?
    public let tileFaceTintPresetController: TileFaceTintPresetController?
    public let boardSubtleTintPresetController: BoardSubtleTintPresetController?
    public let tileEdgeTintPresetController: TileEdgeTintPresetController?
    public let boardEdgeTintPresetController: BoardEdgeTintPresetController?
    public let boardTopTintPresetController: BoardTopTintPresetController?
    public let tileTopTintPresetController: TileTopTintPresetController?
    public let boardBottomTintPresetController: BoardBottomTintPresetController?
    public let tileBottomTintPresetController: TileBottomTintPresetController?
    public let boardLeftTintPresetController: BoardLeftTintPresetController?
    public let boardRightTintPresetController: BoardRightTintPresetController?
    public let tileRightTintPresetController: TileRightTintPresetController?
    public let tileLeftTintPresetController: TileLeftTintPresetController?
    public let boardCenterTintPresetController: BoardCenterTintPresetController?
    public let tileCenterTintPresetController: TileCenterTintPresetController?
    public let boardInnerTintPresetController: BoardInnerTintPresetController?
    public let boardBackTintPresetController: BoardBackTintPresetController?
    public let tileBackTintPresetController: TileBackTintPresetController?
    public let boardBaseTintPresetController: BoardBaseTintPresetController?
    public let tileBaseTintPresetController: TileBaseTintPresetController?
    public let boardSurfaceTintPresetController: BoardSurfaceTintPresetController?
    public let tileSurfaceTintPresetController: TileSurfaceTintPresetController?
    private var hasRecordedCurrentGameInLeaderboard: Bool = false
    private var lastMoveEventTimestamp: Date?
    static let utcDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    private var hasCountedCurrentGameInWeeklyQuest: Bool = false
    private var hasCountedCurrentGameInDailyGoal: Bool = false
    private var hasRewardedCurrentGameCoins: Bool = false

    public var isDailyChallengeActive: Bool {
        activeDailyDateIdentifier != nil
    }

    public var dailyChallengeButtonTitle: String {
        isDailyChallengeActive ? "Retry Daily" : "Daily Challenge"
    }

    public var currentBoardSummary: GameBoardSummary {
        rootState.boardSummary
    }

    public var isBoardEmpty: Bool {
        rootState.isBoardEmpty
    }

    public var isBoardFull: Bool {
        rootState.isBoardFull
    }

    public var boardFillRatio: Double {
        rootState.boardFillRatio
    }

    public var boardOccupiedCells: Int {
        rootState.boardOccupiedCells
    }

    public var boardEmptyCells: Int {
        rootState.boardEmptyCells
    }

    public var boardTotalCells: Int {
        rootState.boardTotalCells
    }

    public var boardHighestTile: Int {
        rootState.boardHighestTile
    }

    public var boardHasMergeableMove: Bool {
        rootState.boardHasMergeableMove
    }

    public var boardFillPercentage: Int {
        rootState.boardFillPercentage
    }

    public var boardAccessibilityDescription: String {
        rootState.boardAccessibilityDescription
    }

    public var boardSize: Int {
        rootState.boardSize
    }

    public var boardScore: Int {
        rootState.boardScore
    }

    public var boardStatus: GameStatus {
        rootState.boardStatus
    }

    public var isBoardPlaying: Bool {
        rootState.isBoardPlaying
    }

    public var isBoardWon: Bool {
        rootState.isBoardWon
    }

    public var isBoardLost: Bool {
        rootState.isBoardLost
    }

    public var comboSnapshot: MergeComboSnapshot {
        rootState.comboSnapshot
    }

    public var currentResultSummary: GameResultSummary {
        rootState.resultSummary(dailyDateIdentifier: activeDailyDateIdentifier)
    }

    public var isEndlessMode: Bool {
        rootState.isEndlessMode
    }

    public var canContinueEndless: Bool {
        rootState.canContinueEndless
    }

    public var suggestedMoveDirection: MoveDirection? {
        dispatcher.coordinator.suggestedMoveDirection
    }

    public func mergeScore(for direction: MoveDirection) -> Int {
        dispatcher.coordinator.mergeScore(for: direction)
    }

    public var suggestedMoveMergeScore: Int {
        rootState.suggestedMoveMergeScore
    }

    public var hasMergeableSuggestedMove: Bool {
        rootState.hasMergeableSuggestedMove
    }

    public var moveHintAccessibilityLabel: String {
        rootState.moveHintAccessibilityLabel
    }

    public init(
        coordinator: PuzzleGameCoordinator,
        isSettingsPresented: Bool = false,
        dailyStatsController: DailyChallengeStatsController? = nil,
        tileMilestoneController: TileMilestoneController? = nil,
        dailyPlayGoalController: DailyPlayGoalController? = nil,
        coinWalletController: CoinWalletController? = nil,
        hintQuotaController: HintQuotaController? = nil,
        powerUpController: BoardPowerUpController? = nil,
        weeklyLeaderboardController: WeeklyLeaderboardController? = nil,
        loginStreakController: LoginStreakRewardController? = nil,
        weeklyQuestController: WeeklyQuestController? = nil,
        boardSkinController: BoardSkinUnlockController? = nil,
        soundHapticsProfileController: SoundAndHapticsProfileController? = nil,
        moveUndoQuotaController: MoveUndoQuotaController? = nil,
        comboStreakController: ComboStreakController? = nil,
        playtimeSessionController: PlaytimeSessionController? = nil,
        tilePaletteAccessibilityController: TilePaletteAccessibilityController? = nil,
        boardSnapshotGalleryController: BoardSnapshotGalleryController? = nil,
        tileLabelContrastController: TileLabelContrastController? = nil,
        dailyStreakShieldController: DailyStreakShieldController? = nil,
        moveReplayTimelineController: MoveReplayTimelineController? = nil,
        gameOverInsightController: GameOverInsightController? = nil,
        swipeSensitivityController: SwipeSensitivityController? = nil,
        quickPauseController: QuickPauseResumeController? = nil,
        tutorialOnboardingController: TutorialOnboardingController? = nil,
        sessionBookmarkController: SessionBookmarkController? = nil,
        movePaceController: MovePaceController? = nil,
        focusModeController: FocusModeController? = nil,
        personalBestArchiveController: PersonalBestArchiveController? = nil,
        warmupDrillController: WarmupDrillController? = nil,
        cornerAnchorController: CornerAnchorController? = nil,
        mergeEfficiencyController: MergeEfficiencyController? = nil,
        tileGoalTargetController: TileGoalTargetController? = nil,
        restReminderController: RestReminderController? = nil,
        boardPresetFavoritesController: BoardPresetFavoritesController? = nil,
        endlessScoreGoalController: EndlessScoreGoalController? = nil,
        undoStreakController: UndoStreakController? = nil,
        milestoneCelebrationController: MilestoneCelebrationController? = nil,
        tileDiscoveryLogController: TileDiscoveryLogController? = nil,
        sessionGoalChecklistController: SessionGoalChecklistController? = nil,
        scoreTargetAlertController: ScoreTargetAlertController? = nil,
        comboBonusBannerController: ComboBonusBannerController? = nil,
        dailyStreakFreezeController: DailyStreakFreezeController? = nil,
        tileThemeFavoritesController: TileThemeFavoritesController? = nil,
        milestoneAudioCuePreferencesController: MilestoneAudioCuePreferencesController? = nil,
        boardRotationHintController: BoardRotationHintController? = nil,
        sessionTimerModeController: SessionTimerModeController? = nil,
        quickRestartGuardController: QuickRestartGuardController? = nil,
        mergeChainGoalController: MergeChainGoalController? = nil,
        boardContrastPresetController: BoardContrastPresetController? = nil,
        touchTargetSizePreferenceController: TouchTargetSizePreferenceController? = nil,
        scorePopupStyleController: ScorePopupStyleController? = nil,
        autoSaveIntervalPreferenceController: AutoSaveIntervalPreferenceController? = nil,
        keyboardShortcutHintBannerController: KeyboardShortcutHintBannerController? = nil,
        idleReminderBannerController: IdleReminderBannerController? = nil,
        tileSpawnAnimationPresetController: TileSpawnAnimationPresetController? = nil,
        undoConfirmGuardController: UndoConfirmGuardController? = nil,
        gridLineOpacityPresetController: GridLineOpacityPresetController? = nil,
        movePreviewHighlightController: MovePreviewHighlightController? = nil,
        cornerBadgeStyleController: CornerBadgeStyleController? = nil,
        hapticPatternPresetController: HapticPatternPresetController? = nil,
        highScoreBannerStyleController: HighScoreBannerStyleController? = nil,
        gestureDeadzonePresetController: GestureDeadzonePresetController? = nil,
        comboGlowStyleController: ComboGlowStyleController? = nil,
        pauseOverlayStyleController: PauseOverlayStyleController? = nil,
        moveHistoryDensityController: MoveHistoryDensityController? = nil,
        tileShadowDepthController: TileShadowDepthController? = nil,
        boardPaddingPresetController: BoardPaddingPresetController? = nil,
        tileCornerRadiusPresetController: TileCornerRadiusPresetController? = nil,
        boardBackgroundTexturePresetController: BoardBackgroundTexturePresetController? = nil,
        moveSoundPitchPresetController: MoveSoundPitchPresetController? = nil,
        tileFontWeightPresetController: TileFontWeightPresetController? = nil,
        swipeTrailStylePresetController: SwipeTrailStylePresetController? = nil,
        boardGlowFramePresetController: BoardGlowFramePresetController? = nil,
        tilePopEffectPresetController: TilePopEffectPresetController? = nil,
        victoryConfettiPresetController: VictoryConfettiPresetController? = nil,
        boardGridStylePresetController: BoardGridStylePresetController? = nil,
        scoreMilestoneAlertPresetController: ScoreMilestoneAlertPresetController? = nil,
        turnHintDelayPresetController: TurnHintDelayPresetController? = nil,
        tileLabelFormatPresetController: TileLabelFormatPresetController? = nil,
        mergeStreakBannerPresetController: MergeStreakBannerPresetController? = nil,
        gameOverSummaryStylePresetController: GameOverSummaryStylePresetController? = nil,
        tileShimmerEffectPresetController: TileShimmerEffectPresetController? = nil,
        boardBorderStylePresetController: BoardBorderStylePresetController? = nil,
        tileElevationShadowPresetController: TileElevationShadowPresetController? = nil,
        scoreBadgeLayoutPresetController: ScoreBadgeLayoutPresetController? = nil,
        undoButtonPlacementPresetController: UndoButtonPlacementPresetController? = nil,
        moveCounterStylePresetController: MoveCounterStylePresetController? = nil,
        boardPaddingDensityPresetController: BoardPaddingDensityPresetController? = nil,
        boardThemeAccentPresetController: BoardThemeAccentPresetController? = nil,
        boardBackdropBlurPresetController: BoardBackdropBlurPresetController? = nil,
        boardGridGapPresetController: BoardGridGapPresetController? = nil,
        tileSwipeTrailPresetController: TileSwipeTrailPresetController? = nil,
        tileMergePulsePresetController: TileMergePulsePresetController? = nil,
        boardCornerStylePresetController: BoardCornerStylePresetController? = nil,
        boardDropShadowPresetController: BoardDropShadowPresetController? = nil,
        boardInnerHighlightPresetController: BoardInnerHighlightPresetController? = nil,
        tileLabelWeightPresetController: TileLabelWeightPresetController? = nil,
        boardSurfaceTexturePresetController: BoardSurfaceTexturePresetController? = nil,
        boardFrameThicknessPresetController: BoardFrameThicknessPresetController? = nil,
        boardCornerAccentPresetController: BoardCornerAccentPresetController? = nil,
        tileBorderGlowPresetController: TileBorderGlowPresetController? = nil,
        tileInnerBevelPresetController: TileInnerBevelPresetController? = nil,
        boardBackdropPatternPresetController: BoardBackdropPatternPresetController? = nil,
        tileCornerGlossPresetController: TileCornerGlossPresetController? = nil,
        boardOuterRimPresetController: BoardOuterRimPresetController? = nil,
        tileEdgeHighlightPresetController: TileEdgeHighlightPresetController? = nil,
        boardTintOverlayPresetController: BoardTintOverlayPresetController? = nil,
        tileNumberOutlinePresetController: TileNumberOutlinePresetController? = nil,
        boardInnerBevelPresetController: BoardInnerBevelPresetController? = nil,
        tileGlossAnglePresetController: TileGlossAnglePresetController? = nil,
        boardCornerGlowPresetController: BoardCornerGlowPresetController? = nil,
        tileCornerShadePresetController: TileCornerShadePresetController? = nil,
        boardFrameGlowPresetController: BoardFrameGlowPresetController? = nil,
        tileDropShadowPresetController: TileDropShadowPresetController? = nil,
        boardOuterGlowPresetController: BoardOuterGlowPresetController? = nil,
        tileCornerHighlightPresetController: TileCornerHighlightPresetController? = nil,
        tileCornerBorderPresetController: TileCornerBorderPresetController? = nil,
        boardEdgeGlowPresetController: BoardEdgeGlowPresetController? = nil,
        tileRimLightPresetController: TileRimLightPresetController? = nil,
        boardShadowDepthPresetController: BoardShadowDepthPresetController? = nil,
        tileSpecularSheenPresetController: TileSpecularSheenPresetController? = nil,
        boardMatteFinishPresetController: BoardMatteFinishPresetController? = nil,
        tileInnerShadowPresetController: TileInnerShadowPresetController? = nil,
        boardCornerBevelPresetController: BoardCornerBevelPresetController? = nil,
        boardSurfaceGrainPresetController: BoardSurfaceGrainPresetController? = nil,
        tileDropBouncePresetController: TileDropBouncePresetController? = nil,
        tileBevelEdgePresetController: TileBevelEdgePresetController? = nil,
        boardAmbientGlowPresetController: BoardAmbientGlowPresetController? = nil,
        tileHighlightRingPresetController: TileHighlightRingPresetController? = nil,
        boardEdgeTrimPresetController: BoardEdgeTrimPresetController? = nil,
        boardPanelTintPresetController: BoardPanelTintPresetController? = nil,
        tileAccentFramePresetController: TileAccentFramePresetController? = nil,
        boardDepthRimPresetController: BoardDepthRimPresetController? = nil,
        boardVignetteEdgePresetController: BoardVignetteEdgePresetController? = nil,
        tileFrostTintPresetController: TileFrostTintPresetController? = nil,
        boardInlayLinePresetController: BoardInlayLinePresetController? = nil,
        tileOuterGlowPresetController: TileOuterGlowPresetController? = nil,
        boardOuterShadowPresetController: BoardOuterShadowPresetController? = nil,
        tileSatinSheenPresetController: TileSatinSheenPresetController? = nil,
        boardInnerFramePresetController: BoardInnerFramePresetController? = nil,
        tileInnerGlowPresetController: TileInnerGlowPresetController? = nil,
        boardSurfaceSheenPresetController: BoardSurfaceSheenPresetController? = nil,
        tileMatteFinishPresetController: TileMatteFinishPresetController? = nil,
        boardRimGlowPresetController: BoardRimGlowPresetController? = nil,
        tileEdgeGlintPresetController: TileEdgeGlintPresetController? = nil,
        boardOuterBevelPresetController: BoardOuterBevelPresetController? = nil,
        tileCornerTintPresetController: TileCornerTintPresetController? = nil,
        boardSoftBorderPresetController: BoardSoftBorderPresetController? = nil,
        tileFaceGrainPresetController: TileFaceGrainPresetController? = nil,
        boardEdgeShadowPresetController: BoardEdgeShadowPresetController? = nil,
        tileSubtleRimPresetController: TileSubtleRimPresetController? = nil,
        boardAccentGlowPresetController: BoardAccentGlowPresetController? = nil,
        boardMatBorderPresetController: BoardMatBorderPresetController? = nil,
        tileEdgeFadePresetController: TileEdgeFadePresetController? = nil,
        boardInsetGlowPresetController: BoardInsetGlowPresetController? = nil,
        tileSurfaceHaloPresetController: TileSurfaceHaloPresetController? = nil,
        tileSoftGlowPresetController: TileSoftGlowPresetController? = nil,
        tileTopSheenPresetController: TileTopSheenPresetController? = nil,
        boardEdgeSheenPresetController: BoardEdgeSheenPresetController? = nil,
        tileInnerTintPresetController: TileInnerTintPresetController? = nil,
        boardOuterTintPresetController: BoardOuterTintPresetController? = nil,
        tileFaceTintPresetController: TileFaceTintPresetController? = nil,
        boardSubtleTintPresetController: BoardSubtleTintPresetController? = nil,
        tileEdgeTintPresetController: TileEdgeTintPresetController? = nil,
        boardEdgeTintPresetController: BoardEdgeTintPresetController? = nil,
        boardTopTintPresetController: BoardTopTintPresetController? = nil,
        tileTopTintPresetController: TileTopTintPresetController? = nil,
        boardBottomTintPresetController: BoardBottomTintPresetController? = nil,
        tileBottomTintPresetController: TileBottomTintPresetController? = nil,
        boardLeftTintPresetController: BoardLeftTintPresetController? = nil,
        boardRightTintPresetController: BoardRightTintPresetController? = nil,
        tileRightTintPresetController: TileRightTintPresetController? = nil,
        tileLeftTintPresetController: TileLeftTintPresetController? = nil,
        boardCenterTintPresetController: BoardCenterTintPresetController? = nil,
        tileCenterTintPresetController: TileCenterTintPresetController? = nil,
        boardInnerTintPresetController: BoardInnerTintPresetController? = nil,
        boardBackTintPresetController: BoardBackTintPresetController? = nil,
        tileBackTintPresetController: TileBackTintPresetController? = nil,
        boardBaseTintPresetController: BoardBaseTintPresetController? = nil,
        tileBaseTintPresetController: TileBaseTintPresetController? = nil,
        boardSurfaceTintPresetController: BoardSurfaceTintPresetController? = nil,
        tileSurfaceTintPresetController: TileSurfaceTintPresetController? = nil
    ) {
        self.dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)
        self.dailyStatsController = dailyStatsController ?? coordinator.dailyStatsController
        self.tileMilestoneController = tileMilestoneController
        self.milestoneSnapshot = tileMilestoneController?.snapshot
        self.milestoneUnlockNotice = tileMilestoneController?.latestUnlockNotice
        self.lastMilestoneStoreError = tileMilestoneController?.lastStoreError
        self.dailyPlayGoalController = dailyPlayGoalController
        self.dailyPlayGoalSnapshot = dailyPlayGoalController?.snapshot
        self.lastDailyPlayGoalStoreError = dailyPlayGoalController?.lastStoreError
        self.coinWalletController = coinWalletController
        self.coinWalletSnapshot = coinWalletController?.snapshot
        self.lastCoinWalletError = coinWalletController?.lastError
        self.hintQuotaController = hintQuotaController
        self.hintQuotaSnapshot = hintQuotaController?.snapshot
        self.lastHintQuotaError = hintQuotaController?.lastError
        self.powerUpController = powerUpController
        self.powerUpSnapshot = powerUpController?.snapshot
        self.lastPowerUpStoreError = powerUpController?.lastStoreError
        self.lastPowerUpUsageError = powerUpController?.lastUsageError
        self.hasCountedCurrentGameInDailyGoal = coordinator.currentRootState.isBoardFinished
        self.weeklyLeaderboardController = weeklyLeaderboardController
        self.weeklyLeaderboardSnapshot = weeklyLeaderboardController?.snapshot
        self.lastWeeklyLeaderboardStoreError = weeklyLeaderboardController?.lastStoreError
        self.loginStreakController = loginStreakController
        self.loginStreakSnapshot = loginStreakController?.snapshot
        self.lastLoginStreakError = loginStreakController?.lastError
        self.weeklyQuestController = weeklyQuestController
        self.weeklyQuestSnapshot = weeklyQuestController?.snapshot
        self.lastWeeklyQuestError = weeklyQuestController?.lastError
        self.boardSkinController = boardSkinController
        self.boardSkinSnapshot = boardSkinController?.snapshot
        self.lastBoardSkinError = boardSkinController?.lastError
        self.soundHapticsProfileController = soundHapticsProfileController
        self.soundHapticsProfileSnapshot = soundHapticsProfileController?.snapshot
        self.lastSoundHapticsProfileError = soundHapticsProfileController?.lastError
        self.moveUndoQuotaController = moveUndoQuotaController
        self.moveUndoQuotaSnapshot = moveUndoQuotaController?.snapshot
        self.lastMoveUndoQuotaError = moveUndoQuotaController?.lastError
        self.comboStreakController = comboStreakController
        self.comboStreakSnapshot = comboStreakController?.snapshot
        self.lastComboStreakError = comboStreakController?.lastError
        self.playtimeSessionController = playtimeSessionController
        self.playtimeSessionSnapshot = playtimeSessionController?.snapshot
        self.lastPlaytimeSessionError = playtimeSessionController?.lastError
        self.tilePaletteAccessibilityController = tilePaletteAccessibilityController
        self.tilePaletteAccessibilitySnapshot = tilePaletteAccessibilityController?.snapshot
        self.lastTilePaletteAccessibilityError = tilePaletteAccessibilityController?.lastError
        self.boardSnapshotGalleryController = boardSnapshotGalleryController
        self.boardSnapshotGallerySnapshot = boardSnapshotGalleryController?.snapshot
        self.lastBoardSnapshotGalleryError = boardSnapshotGalleryController?.lastError
        self.tileLabelContrastController = tileLabelContrastController
        self.tileLabelContrastPreference = tileLabelContrastController?.preference
        self.lastTileLabelContrastError = tileLabelContrastController?.lastError
        self.dailyStreakShieldController = dailyStreakShieldController
        self.dailyStreakShieldSnapshot = dailyStreakShieldController?.snapshot
        self.lastDailyStreakShieldError = dailyStreakShieldController?.lastError
        self.moveReplayTimelineController = moveReplayTimelineController
        self.moveReplayTimelineSnapshot = moveReplayTimelineController?.snapshot
        self.lastMoveReplayTimelineError = moveReplayTimelineController?.lastError
        self.gameOverInsightController = gameOverInsightController
        self.gameOverInsightSnapshot = gameOverInsightController?.snapshot
        self.lastGameOverInsightError = gameOverInsightController?.lastError
        self.swipeSensitivityController = swipeSensitivityController
        self.swipeSensitivitySnapshot = swipeSensitivityController?.snapshot
        self.lastSwipeSensitivityError = swipeSensitivityController?.lastError
        self.quickPauseController = quickPauseController
        self.quickPauseSnapshot = quickPauseController?.snapshot
        self.lastQuickPauseError = quickPauseController?.lastError
        self.tutorialOnboardingController = tutorialOnboardingController
        self.tutorialOnboardingSnapshot = tutorialOnboardingController?.snapshot
        self.lastTutorialOnboardingError = tutorialOnboardingController?.lastError
        self.sessionBookmarkController = sessionBookmarkController
        self.sessionBookmarkSnapshot = sessionBookmarkController?.snapshot
        self.lastSessionBookmarkError = sessionBookmarkController?.lastError
        self.movePaceController = movePaceController
        self.movePaceSnapshot = movePaceController?.snapshot
        self.lastMovePaceError = movePaceController?.lastError
        self.focusModeController = focusModeController
        self.focusModeSnapshot = focusModeController?.snapshot
        self.lastFocusModeError = focusModeController?.lastError
        self.personalBestArchiveController = personalBestArchiveController
        self.personalBestArchiveSnapshot = personalBestArchiveController?.snapshot
        self.lastPersonalBestArchiveError = personalBestArchiveController?.lastError
        self.warmupDrillController = warmupDrillController
        self.warmupDrillSnapshot = warmupDrillController?.snapshot
        self.lastWarmupDrillError = warmupDrillController?.lastError
        self.cornerAnchorController = cornerAnchorController
        self.cornerAnchorSnapshot = cornerAnchorController?.snapshot
        self.lastCornerAnchorError = cornerAnchorController?.lastError
        self.mergeEfficiencyController = mergeEfficiencyController
        self.mergeEfficiencySnapshot = mergeEfficiencyController?.snapshot
        self.lastMergeEfficiencyError = mergeEfficiencyController?.lastError
        self.tileGoalTargetController = tileGoalTargetController
        self.tileGoalTargetSnapshot = tileGoalTargetController?.snapshot
        self.lastTileGoalTargetError = tileGoalTargetController?.lastError
        self.restReminderController = restReminderController
        self.restReminderSnapshot = restReminderController?.snapshot
        self.lastRestReminderError = restReminderController?.lastError
        self.boardPresetFavoritesController = boardPresetFavoritesController
        self.boardPresetFavoritesSnapshot = boardPresetFavoritesController?.snapshot
        self.lastBoardPresetFavoritesError = boardPresetFavoritesController?.lastError
        self.endlessScoreGoalController = endlessScoreGoalController
        self.endlessScoreGoalSnapshot = endlessScoreGoalController?.snapshot
        self.lastEndlessScoreGoalError = endlessScoreGoalController?.lastError
        self.undoStreakController = undoStreakController
        self.undoStreakSnapshot = undoStreakController?.snapshot
        self.lastUndoStreakError = undoStreakController?.lastError
        self.milestoneCelebrationController = milestoneCelebrationController
        self.milestoneCelebrationSnapshot = milestoneCelebrationController?.snapshot
        self.lastMilestoneCelebrationError = milestoneCelebrationController?.lastError
        self.tileDiscoveryLogController = tileDiscoveryLogController
        self.tileDiscoveryLogSnapshot = tileDiscoveryLogController?.snapshot
        self.lastTileDiscoveryLogError = tileDiscoveryLogController?.lastError
        self.sessionGoalChecklistController = sessionGoalChecklistController
        self.sessionGoalChecklistSnapshot = sessionGoalChecklistController?.snapshot
        self.lastSessionGoalChecklistError = sessionGoalChecklistController?.lastError
        self.scoreTargetAlertController = scoreTargetAlertController
        self.scoreTargetAlertSnapshot = scoreTargetAlertController?.snapshot
        self.lastScoreTargetAlertError = scoreTargetAlertController?.lastError
        self.comboBonusBannerController = comboBonusBannerController
        self.comboBonusBannerSnapshot = comboBonusBannerController?.snapshot
        self.lastComboBonusBannerError = comboBonusBannerController?.lastError
        self.dailyStreakFreezeController = dailyStreakFreezeController
        self.dailyStreakFreezeSnapshot = dailyStreakFreezeController?.snapshot
        self.lastDailyStreakFreezeError = dailyStreakFreezeController?.lastError
        self.tileThemeFavoritesController = tileThemeFavoritesController
        self.tileThemeFavoritesSnapshot = tileThemeFavoritesController?.snapshot
        self.lastTileThemeFavoritesError = tileThemeFavoritesController?.lastError
        self.milestoneAudioCuePreferencesController = milestoneAudioCuePreferencesController
        self.milestoneAudioCuePreferencesSnapshot = milestoneAudioCuePreferencesController?.snapshot
        self.lastMilestoneAudioCuePreferencesError = milestoneAudioCuePreferencesController?.lastError
        self.boardRotationHintController = boardRotationHintController
        self.boardRotationHintSnapshot = boardRotationHintController?.snapshot
        self.lastBoardRotationHintError = boardRotationHintController?.lastError
        self.sessionTimerModeController = sessionTimerModeController
        self.sessionTimerModeSnapshot = sessionTimerModeController?.snapshot
        self.lastSessionTimerModeError = sessionTimerModeController?.lastError
        self.quickRestartGuardController = quickRestartGuardController
        self.quickRestartGuardSnapshot = quickRestartGuardController?.snapshot
        self.lastQuickRestartGuardError = quickRestartGuardController?.lastError
        self.mergeChainGoalController = mergeChainGoalController
        self.mergeChainGoalSnapshot = mergeChainGoalController?.snapshot
        self.lastMergeChainGoalError = mergeChainGoalController?.lastError
        self.boardContrastPresetController = boardContrastPresetController
        self.boardContrastPresetSnapshot = boardContrastPresetController?.snapshot
        self.lastBoardContrastPresetError = boardContrastPresetController?.lastError
        self.touchTargetSizePreferenceController = touchTargetSizePreferenceController
        self.touchTargetSizePreferenceSnapshot = touchTargetSizePreferenceController?.snapshot
        self.lastTouchTargetSizePreferenceError = touchTargetSizePreferenceController?.lastError
        self.scorePopupStyleController = scorePopupStyleController
        self.scorePopupStyleSnapshot = scorePopupStyleController?.snapshot
        self.lastScorePopupStyleError = scorePopupStyleController?.lastError
        self.autoSaveIntervalPreferenceController = autoSaveIntervalPreferenceController
        self.autoSaveIntervalPreferenceSnapshot = autoSaveIntervalPreferenceController?.snapshot
        self.lastAutoSaveIntervalPreferenceError = autoSaveIntervalPreferenceController?.lastError
        self.keyboardShortcutHintBannerController = keyboardShortcutHintBannerController
        self.keyboardShortcutHintBannerSnapshot = keyboardShortcutHintBannerController?.snapshot
        self.lastKeyboardShortcutHintBannerError = keyboardShortcutHintBannerController?.lastError
        self.idleReminderBannerController = idleReminderBannerController
        self.idleReminderBannerSnapshot = idleReminderBannerController?.snapshot
        self.lastIdleReminderBannerError = idleReminderBannerController?.lastError
        self.tileSpawnAnimationPresetController = tileSpawnAnimationPresetController
        self.tileSpawnAnimationPresetSnapshot = tileSpawnAnimationPresetController?.snapshot
        self.lastTileSpawnAnimationPresetError = tileSpawnAnimationPresetController?.lastError
        self.undoConfirmGuardController = undoConfirmGuardController
        self.undoConfirmGuardSnapshot = undoConfirmGuardController?.snapshot
        self.lastUndoConfirmGuardError = undoConfirmGuardController?.lastError
        self.gridLineOpacityPresetController = gridLineOpacityPresetController
        self.gridLineOpacityPresetSnapshot = gridLineOpacityPresetController?.snapshot
        self.lastGridLineOpacityPresetError = gridLineOpacityPresetController?.lastError
        self.movePreviewHighlightController = movePreviewHighlightController
        self.movePreviewHighlightSnapshot = movePreviewHighlightController?.snapshot
        self.lastMovePreviewHighlightError = movePreviewHighlightController?.lastError
        self.cornerBadgeStyleController = cornerBadgeStyleController
        self.cornerBadgeStyleSnapshot = cornerBadgeStyleController?.snapshot
        self.lastCornerBadgeStyleError = cornerBadgeStyleController?.lastError
        self.hapticPatternPresetController = hapticPatternPresetController
        self.hapticPatternPresetSnapshot = hapticPatternPresetController?.snapshot
        self.lastHapticPatternPresetError = hapticPatternPresetController?.lastError
        self.highScoreBannerStyleController = highScoreBannerStyleController
        self.highScoreBannerStyleSnapshot = highScoreBannerStyleController?.snapshot
        self.lastHighScoreBannerStyleError = highScoreBannerStyleController?.lastError
        self.gestureDeadzonePresetController = gestureDeadzonePresetController
        self.gestureDeadzonePresetSnapshot = gestureDeadzonePresetController?.snapshot
        self.lastGestureDeadzonePresetError = gestureDeadzonePresetController?.lastError
        self.comboGlowStyleController = comboGlowStyleController
        self.comboGlowStyleSnapshot = comboGlowStyleController?.snapshot
        self.lastComboGlowStyleError = comboGlowStyleController?.lastError
        self.pauseOverlayStyleController = pauseOverlayStyleController
        self.pauseOverlayStyleSnapshot = pauseOverlayStyleController?.snapshot
        self.lastPauseOverlayStyleError = pauseOverlayStyleController?.lastError
        self.moveHistoryDensityController = moveHistoryDensityController
        self.moveHistoryDensitySnapshot = moveHistoryDensityController?.snapshot
        self.lastMoveHistoryDensityError = moveHistoryDensityController?.lastError
        self.tileShadowDepthController = tileShadowDepthController
        self.tileShadowDepthSnapshot = tileShadowDepthController?.snapshot
        self.lastTileShadowDepthError = tileShadowDepthController?.lastError
        self.boardPaddingPresetController = boardPaddingPresetController
        self.boardPaddingPresetSnapshot = boardPaddingPresetController?.snapshot
        self.lastBoardPaddingPresetError = boardPaddingPresetController?.lastError
        self.tileCornerRadiusPresetController = tileCornerRadiusPresetController
        self.tileCornerRadiusPresetSnapshot = tileCornerRadiusPresetController?.snapshot
        self.lastTileCornerRadiusPresetError = tileCornerRadiusPresetController?.lastError
        self.boardBackgroundTexturePresetController = boardBackgroundTexturePresetController
        self.boardBackgroundTexturePresetSnapshot = boardBackgroundTexturePresetController?.snapshot
        self.lastBoardBackgroundTexturePresetError = boardBackgroundTexturePresetController?.lastError
        self.moveSoundPitchPresetController = moveSoundPitchPresetController
        self.moveSoundPitchPresetSnapshot = moveSoundPitchPresetController?.snapshot
        self.lastMoveSoundPitchPresetError = moveSoundPitchPresetController?.lastError
        self.tileFontWeightPresetController = tileFontWeightPresetController
        self.tileFontWeightPresetSnapshot = tileFontWeightPresetController?.snapshot
        self.lastTileFontWeightPresetError = tileFontWeightPresetController?.lastError
        self.swipeTrailStylePresetController = swipeTrailStylePresetController
        self.swipeTrailStylePresetSnapshot = swipeTrailStylePresetController?.snapshot
        self.lastSwipeTrailStylePresetError = swipeTrailStylePresetController?.lastError
        self.boardGlowFramePresetController = boardGlowFramePresetController
        self.boardGlowFramePresetSnapshot = boardGlowFramePresetController?.snapshot
        self.lastBoardGlowFramePresetError = boardGlowFramePresetController?.lastError
        self.tilePopEffectPresetController = tilePopEffectPresetController
        self.tilePopEffectPresetSnapshot = tilePopEffectPresetController?.snapshot
        self.lastTilePopEffectPresetError = tilePopEffectPresetController?.lastError
        self.victoryConfettiPresetController = victoryConfettiPresetController
        self.victoryConfettiPresetSnapshot = victoryConfettiPresetController?.snapshot
        self.lastVictoryConfettiPresetError = victoryConfettiPresetController?.lastError
        self.boardGridStylePresetController = boardGridStylePresetController
        self.boardGridStylePresetSnapshot = boardGridStylePresetController?.snapshot
        self.lastBoardGridStylePresetError = boardGridStylePresetController?.lastError
        self.scoreMilestoneAlertPresetController = scoreMilestoneAlertPresetController
        self.scoreMilestoneAlertPresetSnapshot = scoreMilestoneAlertPresetController?.snapshot
        self.lastScoreMilestoneAlertPresetError = scoreMilestoneAlertPresetController?.lastError
        self.turnHintDelayPresetController = turnHintDelayPresetController
        self.turnHintDelayPresetSnapshot = turnHintDelayPresetController?.snapshot
        self.lastTurnHintDelayPresetError = turnHintDelayPresetController?.lastError
        self.tileLabelFormatPresetController = tileLabelFormatPresetController
        self.tileLabelFormatPresetSnapshot = tileLabelFormatPresetController?.snapshot
        self.lastTileLabelFormatPresetError = tileLabelFormatPresetController?.lastError
        self.mergeStreakBannerPresetController = mergeStreakBannerPresetController
        self.mergeStreakBannerPresetSnapshot = mergeStreakBannerPresetController?.snapshot
        self.lastMergeStreakBannerPresetError = mergeStreakBannerPresetController?.lastError
        self.gameOverSummaryStylePresetController = gameOverSummaryStylePresetController
        self.gameOverSummaryStylePresetSnapshot = gameOverSummaryStylePresetController?.snapshot
        self.lastGameOverSummaryStylePresetError = gameOverSummaryStylePresetController?.lastError
        self.tileShimmerEffectPresetController = tileShimmerEffectPresetController
        self.tileShimmerEffectPresetSnapshot = tileShimmerEffectPresetController?.snapshot
        self.lastTileShimmerEffectPresetError = tileShimmerEffectPresetController?.lastError
        self.boardBorderStylePresetController = boardBorderStylePresetController
        self.boardBorderStylePresetSnapshot = boardBorderStylePresetController?.snapshot
        self.lastBoardBorderStylePresetError = boardBorderStylePresetController?.lastError
        self.tileElevationShadowPresetController = tileElevationShadowPresetController
        self.tileElevationShadowPresetSnapshot = tileElevationShadowPresetController?.snapshot
        self.lastTileElevationShadowPresetError = tileElevationShadowPresetController?.lastError
        self.scoreBadgeLayoutPresetController = scoreBadgeLayoutPresetController
        self.scoreBadgeLayoutPresetSnapshot = scoreBadgeLayoutPresetController?.snapshot
        self.lastScoreBadgeLayoutPresetError = scoreBadgeLayoutPresetController?.lastError
        self.undoButtonPlacementPresetController = undoButtonPlacementPresetController
        self.undoButtonPlacementPresetSnapshot = undoButtonPlacementPresetController?.snapshot
        self.lastUndoButtonPlacementPresetError = undoButtonPlacementPresetController?.lastError
        self.moveCounterStylePresetController = moveCounterStylePresetController
        self.moveCounterStylePresetSnapshot = moveCounterStylePresetController?.snapshot
        self.lastMoveCounterStylePresetError = moveCounterStylePresetController?.lastError
        self.boardPaddingDensityPresetController = boardPaddingDensityPresetController
        self.boardPaddingDensityPresetSnapshot = boardPaddingDensityPresetController?.snapshot
        self.lastBoardPaddingDensityPresetError = boardPaddingDensityPresetController?.lastError
        self.boardThemeAccentPresetController = boardThemeAccentPresetController
        self.boardThemeAccentPresetSnapshot = boardThemeAccentPresetController?.snapshot
        self.lastBoardThemeAccentPresetError = boardThemeAccentPresetController?.lastError
        self.boardBackdropBlurPresetController = boardBackdropBlurPresetController
        self.boardBackdropBlurPresetSnapshot = boardBackdropBlurPresetController?.snapshot
        self.lastBoardBackdropBlurPresetError = boardBackdropBlurPresetController?.lastError
        self.boardGridGapPresetController = boardGridGapPresetController
        self.boardGridGapPresetSnapshot = boardGridGapPresetController?.snapshot
        self.lastBoardGridGapPresetError = boardGridGapPresetController?.lastError
        self.tileSwipeTrailPresetController = tileSwipeTrailPresetController
        self.tileSwipeTrailPresetSnapshot = tileSwipeTrailPresetController?.snapshot
        self.lastTileSwipeTrailPresetError = tileSwipeTrailPresetController?.lastError
        self.tileMergePulsePresetController = tileMergePulsePresetController
        self.tileMergePulsePresetSnapshot = tileMergePulsePresetController?.snapshot
        self.lastTileMergePulsePresetError = tileMergePulsePresetController?.lastError
        self.boardCornerStylePresetController = boardCornerStylePresetController
        self.boardCornerStylePresetSnapshot = boardCornerStylePresetController?.snapshot
        self.lastBoardCornerStylePresetError = boardCornerStylePresetController?.lastError
        self.boardDropShadowPresetController = boardDropShadowPresetController
        self.boardDropShadowPresetSnapshot = boardDropShadowPresetController?.snapshot
        self.lastBoardDropShadowPresetError = boardDropShadowPresetController?.lastError
        self.boardInnerHighlightPresetController = boardInnerHighlightPresetController
        self.boardInnerHighlightPresetSnapshot = boardInnerHighlightPresetController?.snapshot
        self.lastBoardInnerHighlightPresetError = boardInnerHighlightPresetController?.lastError
        self.tileLabelWeightPresetController = tileLabelWeightPresetController
        self.tileLabelWeightPresetSnapshot = tileLabelWeightPresetController?.snapshot
        self.lastTileLabelWeightPresetError = tileLabelWeightPresetController?.lastError
        self.boardSurfaceTexturePresetController = boardSurfaceTexturePresetController
        self.boardSurfaceTexturePresetSnapshot = boardSurfaceTexturePresetController?.snapshot
        self.lastBoardSurfaceTexturePresetError = boardSurfaceTexturePresetController?.lastError
        self.boardFrameThicknessPresetController = boardFrameThicknessPresetController
        self.boardFrameThicknessPresetSnapshot = boardFrameThicknessPresetController?.snapshot
        self.lastBoardFrameThicknessPresetError = boardFrameThicknessPresetController?.lastError
        self.boardCornerAccentPresetController = boardCornerAccentPresetController
        self.boardCornerAccentPresetSnapshot = boardCornerAccentPresetController?.snapshot
        self.lastBoardCornerAccentPresetError = boardCornerAccentPresetController?.lastError
        self.tileBorderGlowPresetController = tileBorderGlowPresetController
        self.tileBorderGlowPresetSnapshot = tileBorderGlowPresetController?.snapshot
        self.lastTileBorderGlowPresetError = tileBorderGlowPresetController?.lastError
        self.tileInnerBevelPresetController = tileInnerBevelPresetController
        self.tileInnerBevelPresetSnapshot = tileInnerBevelPresetController?.snapshot
        self.lastTileInnerBevelPresetError = tileInnerBevelPresetController?.lastError
        self.boardBackdropPatternPresetController = boardBackdropPatternPresetController
        self.boardBackdropPatternPresetSnapshot = boardBackdropPatternPresetController?.snapshot
        self.lastBoardBackdropPatternPresetError = boardBackdropPatternPresetController?.lastError
        self.tileCornerGlossPresetController = tileCornerGlossPresetController
        self.tileCornerGlossPresetSnapshot = tileCornerGlossPresetController?.snapshot
        self.lastTileCornerGlossPresetError = tileCornerGlossPresetController?.lastError
        self.boardOuterRimPresetController = boardOuterRimPresetController
        self.boardOuterRimPresetSnapshot = boardOuterRimPresetController?.snapshot
        self.lastBoardOuterRimPresetError = boardOuterRimPresetController?.lastError
        self.tileEdgeHighlightPresetController = tileEdgeHighlightPresetController
        self.tileEdgeHighlightPresetSnapshot = tileEdgeHighlightPresetController?.snapshot
        self.lastTileEdgeHighlightPresetError = tileEdgeHighlightPresetController?.lastError
        self.boardTintOverlayPresetController = boardTintOverlayPresetController
        self.boardTintOverlayPresetSnapshot = boardTintOverlayPresetController?.snapshot
        self.lastBoardTintOverlayPresetError = boardTintOverlayPresetController?.lastError
        self.tileNumberOutlinePresetController = tileNumberOutlinePresetController
        self.tileNumberOutlinePresetSnapshot = tileNumberOutlinePresetController?.snapshot
        self.lastTileNumberOutlinePresetError = tileNumberOutlinePresetController?.lastError
        self.boardInnerBevelPresetController = boardInnerBevelPresetController
        self.boardInnerBevelPresetSnapshot = boardInnerBevelPresetController?.snapshot
        self.lastBoardInnerBevelPresetError = boardInnerBevelPresetController?.lastError
        self.tileGlossAnglePresetController = tileGlossAnglePresetController
        self.tileGlossAnglePresetSnapshot = tileGlossAnglePresetController?.snapshot
        self.lastTileGlossAnglePresetError = tileGlossAnglePresetController?.lastError
        self.boardCornerGlowPresetController = boardCornerGlowPresetController
        self.boardCornerGlowPresetSnapshot = boardCornerGlowPresetController?.snapshot
        self.lastBoardCornerGlowPresetError = boardCornerGlowPresetController?.lastError
        self.tileCornerShadePresetController = tileCornerShadePresetController
        self.tileCornerShadePresetSnapshot = tileCornerShadePresetController?.snapshot
        self.lastTileCornerShadePresetError = tileCornerShadePresetController?.lastError
        self.boardFrameGlowPresetController = boardFrameGlowPresetController
        self.boardFrameGlowPresetSnapshot = boardFrameGlowPresetController?.snapshot
        self.lastBoardFrameGlowPresetError = boardFrameGlowPresetController?.lastError
        self.tileDropShadowPresetController = tileDropShadowPresetController
        self.tileDropShadowPresetSnapshot = tileDropShadowPresetController?.snapshot
        self.lastTileDropShadowPresetError = tileDropShadowPresetController?.lastError
        self.boardOuterGlowPresetController = boardOuterGlowPresetController
        self.boardOuterGlowPresetSnapshot = boardOuterGlowPresetController?.snapshot
        self.lastBoardOuterGlowPresetError = boardOuterGlowPresetController?.lastError
        self.tileCornerHighlightPresetController = tileCornerHighlightPresetController
        self.tileCornerHighlightPresetSnapshot = tileCornerHighlightPresetController?.snapshot
        self.lastTileCornerHighlightPresetError = tileCornerHighlightPresetController?.lastError
        self.tileCornerBorderPresetController = tileCornerBorderPresetController
        self.tileCornerBorderPresetSnapshot = tileCornerBorderPresetController?.snapshot
        self.lastTileCornerBorderPresetError = tileCornerBorderPresetController?.lastError
        self.boardEdgeGlowPresetController = boardEdgeGlowPresetController
        self.boardEdgeGlowPresetSnapshot = boardEdgeGlowPresetController?.snapshot
        self.lastBoardEdgeGlowPresetError = boardEdgeGlowPresetController?.lastError
        self.tileRimLightPresetController = tileRimLightPresetController
        self.tileRimLightPresetSnapshot = tileRimLightPresetController?.snapshot
        self.lastTileRimLightPresetError = tileRimLightPresetController?.lastError
        self.boardShadowDepthPresetController = boardShadowDepthPresetController
        self.boardShadowDepthPresetSnapshot = boardShadowDepthPresetController?.snapshot
        self.lastBoardShadowDepthPresetError = boardShadowDepthPresetController?.lastError
        self.tileSpecularSheenPresetController = tileSpecularSheenPresetController
        self.tileSpecularSheenPresetSnapshot = tileSpecularSheenPresetController?.snapshot
        self.lastTileSpecularSheenPresetError = tileSpecularSheenPresetController?.lastError
        self.boardMatteFinishPresetController = boardMatteFinishPresetController
        self.boardMatteFinishPresetSnapshot = boardMatteFinishPresetController?.snapshot
        self.lastBoardMatteFinishPresetError = boardMatteFinishPresetController?.lastError
        self.tileInnerShadowPresetController = tileInnerShadowPresetController
        self.tileInnerShadowPresetSnapshot = tileInnerShadowPresetController?.snapshot
        self.lastTileInnerShadowPresetError = tileInnerShadowPresetController?.lastError
        self.boardCornerBevelPresetController = boardCornerBevelPresetController
        self.boardCornerBevelPresetSnapshot = boardCornerBevelPresetController?.snapshot
        self.lastBoardCornerBevelPresetError = boardCornerBevelPresetController?.lastError
        self.boardSurfaceGrainPresetController = boardSurfaceGrainPresetController
        self.boardSurfaceGrainPresetSnapshot = boardSurfaceGrainPresetController?.snapshot
        self.lastBoardSurfaceGrainPresetError = boardSurfaceGrainPresetController?.lastError
        self.tileDropBouncePresetController = tileDropBouncePresetController
        self.tileDropBouncePresetSnapshot = tileDropBouncePresetController?.snapshot
        self.lastTileDropBouncePresetError = tileDropBouncePresetController?.lastError
        self.tileBevelEdgePresetController = tileBevelEdgePresetController
        self.tileBevelEdgePresetSnapshot = tileBevelEdgePresetController?.snapshot
        self.lastTileBevelEdgePresetError = tileBevelEdgePresetController?.lastError
        self.boardAmbientGlowPresetController = boardAmbientGlowPresetController
        self.boardAmbientGlowPresetSnapshot = boardAmbientGlowPresetController?.snapshot
        self.lastBoardAmbientGlowPresetError = boardAmbientGlowPresetController?.lastError
        self.tileHighlightRingPresetController = tileHighlightRingPresetController
        self.tileHighlightRingPresetSnapshot = tileHighlightRingPresetController?.snapshot
        self.lastTileHighlightRingPresetError = tileHighlightRingPresetController?.lastError
        self.boardEdgeTrimPresetController = boardEdgeTrimPresetController
        self.boardEdgeTrimPresetSnapshot = boardEdgeTrimPresetController?.snapshot
        self.lastBoardEdgeTrimPresetError = boardEdgeTrimPresetController?.lastError
        self.boardPanelTintPresetController = boardPanelTintPresetController
        self.boardPanelTintPresetSnapshot = boardPanelTintPresetController?.snapshot
        self.lastBoardPanelTintPresetError = boardPanelTintPresetController?.lastError
        self.tileAccentFramePresetController = tileAccentFramePresetController
        self.tileAccentFramePresetSnapshot = tileAccentFramePresetController?.snapshot
        self.lastTileAccentFramePresetError = tileAccentFramePresetController?.lastError
        self.boardDepthRimPresetController = boardDepthRimPresetController
        self.boardDepthRimPresetSnapshot = boardDepthRimPresetController?.snapshot
        self.lastBoardDepthRimPresetError = boardDepthRimPresetController?.lastError
        self.boardVignetteEdgePresetController = boardVignetteEdgePresetController
        self.boardVignetteEdgePresetSnapshot = boardVignetteEdgePresetController?.snapshot
        self.lastBoardVignetteEdgePresetError = boardVignetteEdgePresetController?.lastError
        self.tileFrostTintPresetController = tileFrostTintPresetController
        self.tileFrostTintPresetSnapshot = tileFrostTintPresetController?.snapshot
        self.lastTileFrostTintPresetError = tileFrostTintPresetController?.lastError
        self.boardInlayLinePresetController = boardInlayLinePresetController
        self.boardInlayLinePresetSnapshot = boardInlayLinePresetController?.snapshot
        self.lastBoardInlayLinePresetError = boardInlayLinePresetController?.lastError
        self.tileOuterGlowPresetController = tileOuterGlowPresetController
        self.tileOuterGlowPresetSnapshot = tileOuterGlowPresetController?.snapshot
        self.lastTileOuterGlowPresetError = tileOuterGlowPresetController?.lastError
        self.boardOuterShadowPresetController = boardOuterShadowPresetController
        self.boardOuterShadowPresetSnapshot = boardOuterShadowPresetController?.snapshot
        self.lastBoardOuterShadowPresetError = boardOuterShadowPresetController?.lastError
        self.tileSatinSheenPresetController = tileSatinSheenPresetController
        self.tileSatinSheenPresetSnapshot = tileSatinSheenPresetController?.snapshot
        self.lastTileSatinSheenPresetError = tileSatinSheenPresetController?.lastError
        self.boardInnerFramePresetController = boardInnerFramePresetController
        self.boardInnerFramePresetSnapshot = boardInnerFramePresetController?.snapshot
        self.lastBoardInnerFramePresetError = boardInnerFramePresetController?.lastError
        self.tileInnerGlowPresetController = tileInnerGlowPresetController
        self.tileInnerGlowPresetSnapshot = tileInnerGlowPresetController?.snapshot
        self.lastTileInnerGlowPresetError = tileInnerGlowPresetController?.lastError
        self.boardSurfaceSheenPresetController = boardSurfaceSheenPresetController
        self.boardSurfaceSheenPresetSnapshot = boardSurfaceSheenPresetController?.snapshot
        self.lastBoardSurfaceSheenPresetError = boardSurfaceSheenPresetController?.lastError
        self.tileMatteFinishPresetController = tileMatteFinishPresetController
        self.tileMatteFinishPresetSnapshot = tileMatteFinishPresetController?.snapshot
        self.lastTileMatteFinishPresetError = tileMatteFinishPresetController?.lastError
        self.boardRimGlowPresetController = boardRimGlowPresetController
        self.boardRimGlowPresetSnapshot = boardRimGlowPresetController?.snapshot
        self.lastBoardRimGlowPresetError = boardRimGlowPresetController?.lastError
        self.tileEdgeGlintPresetController = tileEdgeGlintPresetController
        self.tileEdgeGlintPresetSnapshot = tileEdgeGlintPresetController?.snapshot
        self.lastTileEdgeGlintPresetError = tileEdgeGlintPresetController?.lastError
        self.boardOuterBevelPresetController = boardOuterBevelPresetController
        self.boardOuterBevelPresetSnapshot = boardOuterBevelPresetController?.snapshot
        self.lastBoardOuterBevelPresetError = boardOuterBevelPresetController?.lastError
        self.tileCornerTintPresetController = tileCornerTintPresetController
        self.tileCornerTintPresetSnapshot = tileCornerTintPresetController?.snapshot
        self.lastTileCornerTintPresetError = tileCornerTintPresetController?.lastError
        self.boardSoftBorderPresetController = boardSoftBorderPresetController
        self.boardSoftBorderPresetSnapshot = boardSoftBorderPresetController?.snapshot
        self.lastBoardSoftBorderPresetError = boardSoftBorderPresetController?.lastError
        self.tileFaceGrainPresetController = tileFaceGrainPresetController
        self.tileFaceGrainPresetSnapshot = tileFaceGrainPresetController?.snapshot
        self.lastTileFaceGrainPresetError = tileFaceGrainPresetController?.lastError
        self.boardEdgeShadowPresetController = boardEdgeShadowPresetController
        self.boardEdgeShadowPresetSnapshot = boardEdgeShadowPresetController?.snapshot
        self.lastBoardEdgeShadowPresetError = boardEdgeShadowPresetController?.lastError
        self.tileSubtleRimPresetController = tileSubtleRimPresetController
        self.tileSubtleRimPresetSnapshot = tileSubtleRimPresetController?.snapshot
        self.lastTileSubtleRimPresetError = tileSubtleRimPresetController?.lastError
        self.boardAccentGlowPresetController = boardAccentGlowPresetController
        self.boardAccentGlowPresetSnapshot = boardAccentGlowPresetController?.snapshot
        self.lastBoardAccentGlowPresetError = boardAccentGlowPresetController?.lastError
        self.boardMatBorderPresetController = boardMatBorderPresetController
        self.boardMatBorderPresetSnapshot = boardMatBorderPresetController?.snapshot
        self.lastBoardMatBorderPresetError = boardMatBorderPresetController?.lastError
        self.tileEdgeFadePresetController = tileEdgeFadePresetController
        self.tileEdgeFadePresetSnapshot = tileEdgeFadePresetController?.snapshot
        self.lastTileEdgeFadePresetError = tileEdgeFadePresetController?.lastError
        self.boardInsetGlowPresetController = boardInsetGlowPresetController
        self.boardInsetGlowPresetSnapshot = boardInsetGlowPresetController?.snapshot
        self.lastBoardInsetGlowPresetError = boardInsetGlowPresetController?.lastError
        self.tileSurfaceHaloPresetController = tileSurfaceHaloPresetController
        self.tileSurfaceHaloPresetSnapshot = tileSurfaceHaloPresetController?.snapshot
        self.lastTileSurfaceHaloPresetError = tileSurfaceHaloPresetController?.lastError
        self.tileSoftGlowPresetController = tileSoftGlowPresetController
        self.tileSoftGlowPresetSnapshot = tileSoftGlowPresetController?.snapshot
        self.lastTileSoftGlowPresetError = tileSoftGlowPresetController?.lastError
        self.tileTopSheenPresetController = tileTopSheenPresetController
        self.tileTopSheenPresetSnapshot = tileTopSheenPresetController?.snapshot
        self.lastTileTopSheenPresetError = tileTopSheenPresetController?.lastError
        self.boardEdgeSheenPresetController = boardEdgeSheenPresetController
        self.boardEdgeSheenPresetSnapshot = boardEdgeSheenPresetController?.snapshot
        self.lastBoardEdgeSheenPresetError = boardEdgeSheenPresetController?.lastError
        self.tileInnerTintPresetController = tileInnerTintPresetController
        self.tileInnerTintPresetSnapshot = tileInnerTintPresetController?.snapshot
        self.lastTileInnerTintPresetError = tileInnerTintPresetController?.lastError
        self.boardOuterTintPresetController = boardOuterTintPresetController
        self.boardOuterTintPresetSnapshot = boardOuterTintPresetController?.snapshot
        self.lastBoardOuterTintPresetError = boardOuterTintPresetController?.lastError
        self.tileFaceTintPresetController = tileFaceTintPresetController
        self.tileFaceTintPresetSnapshot = tileFaceTintPresetController?.snapshot
        self.lastTileFaceTintPresetError = tileFaceTintPresetController?.lastError
        self.boardSubtleTintPresetController = boardSubtleTintPresetController
        self.boardSubtleTintPresetSnapshot = boardSubtleTintPresetController?.snapshot
        self.lastBoardSubtleTintPresetError = boardSubtleTintPresetController?.lastError
        self.tileEdgeTintPresetController = tileEdgeTintPresetController
        self.tileEdgeTintPresetSnapshot = tileEdgeTintPresetController?.snapshot
        self.lastTileEdgeTintPresetError = tileEdgeTintPresetController?.lastError
        self.boardEdgeTintPresetController = boardEdgeTintPresetController
        self.boardEdgeTintPresetSnapshot = boardEdgeTintPresetController?.snapshot
        self.lastBoardEdgeTintPresetError = boardEdgeTintPresetController?.lastError
        self.boardTopTintPresetController = boardTopTintPresetController
        self.boardTopTintPresetSnapshot = boardTopTintPresetController?.snapshot
        self.lastBoardTopTintPresetError = boardTopTintPresetController?.lastError
        self.tileTopTintPresetController = tileTopTintPresetController
        self.tileTopTintPresetSnapshot = tileTopTintPresetController?.snapshot
        self.lastTileTopTintPresetError = tileTopTintPresetController?.lastError
        self.boardBottomTintPresetController = boardBottomTintPresetController
        self.boardBottomTintPresetSnapshot = boardBottomTintPresetController?.snapshot
        self.lastBoardBottomTintPresetError = boardBottomTintPresetController?.lastError
        self.tileBottomTintPresetController = tileBottomTintPresetController
        self.tileBottomTintPresetSnapshot = tileBottomTintPresetController?.snapshot
        self.lastTileBottomTintPresetError = tileBottomTintPresetController?.lastError
        self.boardLeftTintPresetController = boardLeftTintPresetController
        self.boardLeftTintPresetSnapshot = boardLeftTintPresetController?.snapshot
        self.lastBoardLeftTintPresetError = boardLeftTintPresetController?.lastError
        self.boardRightTintPresetController = boardRightTintPresetController
        self.boardRightTintPresetSnapshot = boardRightTintPresetController?.snapshot
        self.lastBoardRightTintPresetError = boardRightTintPresetController?.lastError
        self.tileRightTintPresetController = tileRightTintPresetController
        self.tileRightTintPresetSnapshot = tileRightTintPresetController?.snapshot
        self.lastTileRightTintPresetError = tileRightTintPresetController?.lastError
        self.tileLeftTintPresetController = tileLeftTintPresetController
        self.tileLeftTintPresetSnapshot = tileLeftTintPresetController?.snapshot
        self.lastTileLeftTintPresetError = tileLeftTintPresetController?.lastError
        self.boardCenterTintPresetController = boardCenterTintPresetController
        self.boardCenterTintPresetSnapshot = boardCenterTintPresetController?.snapshot
        self.lastBoardCenterTintPresetError = boardCenterTintPresetController?.lastError
        self.tileCenterTintPresetController = tileCenterTintPresetController
        self.tileCenterTintPresetSnapshot = tileCenterTintPresetController?.snapshot
        self.lastTileCenterTintPresetError = tileCenterTintPresetController?.lastError
        self.boardInnerTintPresetController = boardInnerTintPresetController
        self.boardInnerTintPresetSnapshot = boardInnerTintPresetController?.snapshot
        self.lastBoardInnerTintPresetError = boardInnerTintPresetController?.lastError
        self.boardBackTintPresetController = boardBackTintPresetController
        self.boardBackTintPresetSnapshot = boardBackTintPresetController?.snapshot
        self.lastBoardBackTintPresetError = boardBackTintPresetController?.lastError
        self.tileBackTintPresetController = tileBackTintPresetController
        self.tileBackTintPresetSnapshot = tileBackTintPresetController?.snapshot
        self.lastTileBackTintPresetError = tileBackTintPresetController?.lastError
        self.boardBaseTintPresetController = boardBaseTintPresetController
        self.boardBaseTintPresetSnapshot = boardBaseTintPresetController?.snapshot
        self.lastBoardBaseTintPresetError = boardBaseTintPresetController?.lastError
        self.tileBaseTintPresetController = tileBaseTintPresetController
        self.tileBaseTintPresetSnapshot = tileBaseTintPresetController?.snapshot
        self.lastTileBaseTintPresetError = tileBaseTintPresetController?.lastError
        self.boardSurfaceTintPresetController = boardSurfaceTintPresetController
        self.boardSurfaceTintPresetSnapshot = boardSurfaceTintPresetController?.snapshot
        self.lastBoardSurfaceTintPresetError = boardSurfaceTintPresetController?.lastError
        self.tileSurfaceTintPresetController = tileSurfaceTintPresetController
        self.tileSurfaceTintPresetSnapshot = tileSurfaceTintPresetController?.snapshot
        self.lastTileSurfaceTintPresetError = tileSurfaceTintPresetController?.lastError
        self.hasCountedCurrentGameInWeeklyQuest = coordinator.currentRootState.isBoardFinished
        self.hasRewardedCurrentGameCoins = coordinator.currentRootState.isBoardFinished
        self.hasRecordedCurrentGameInLeaderboard = coordinator.currentRootState.isBoardFinished
        self.rootState = coordinator.currentRootState
        self.activeDailyDateIdentifier = coordinator.activeDailyDateIdentifier
        self.lastRestoreError = coordinator.lastRestoreError
        self.lastSaveError = coordinator.lastSaveError
        self.activeBanner = dispatcher.activeBanner
        self.achievementSnapshot = coordinator.achievementSnapshot
        self.recentlyUnlockedAchievements = coordinator.recentlyUnlockedAchievements
        self.statisticsSnapshot = coordinator.statisticsSnapshot
        self.isSettingsPresented = isSettingsPresented
        self.dailyBadgeSummary = Self.computeDailyBadgeSummary(
            controller: self.dailyStatsController,
            seed: coordinator.activeDailySeed
        )
    }

    public func send(_ action: PuzzleGameAction) {
        if quickPauseController?.snapshot.isPaused == true {
            switch action {
            case .move, .undo, .swipe, .applySuggestedMove:
                return
            default:
                break
            }
        }
        let previousBoard = rootState.board
        let previousScore = rootState.currentScore
        let previousMerges = rootState.comboSnapshot.totalMerges
        let previousWasFinished = rootState.isBoardFinished
        let previousSuggestedDirection = dispatcher.coordinator.suggestedMoveDirection
        rootState = dispatcher.dispatch(action)
        activeDailyDateIdentifier = dispatcher.coordinator.activeDailyDateIdentifier
        lastRestoreError = dispatcher.coordinator.lastRestoreError
        lastSaveError = dispatcher.coordinator.lastSaveError
        activeBanner = dispatcher.activeBanner
        achievementSnapshot = dispatcher.coordinator.achievementSnapshot
        recentlyUnlockedAchievements = dispatcher.coordinator.recentlyUnlockedAchievements
        let previousRecentGames = statisticsSnapshot.recentGames
        statisticsSnapshot = dispatcher.coordinator.statisticsSnapshot
        if statisticsSnapshot.recentGames != previousRecentGames {
            lastSharedHistorySummaryText = nil
        }
        switch action {
        case .startNewGame, .startDailyChallenge, .selectBoardSize:
            lastSharedResultText = nil
            tileMilestoneController?.dismissUnlockNotice()
            hasCountedCurrentGameInDailyGoal = false
            hasRewardedCurrentGameCoins = false
            hasRecordedCurrentGameInLeaderboard = false
            hasCountedCurrentGameInWeeklyQuest = false
            moveUndoQuotaController?.refillForNewGame()
            moveUndoQuotaSnapshot = moveUndoQuotaController?.snapshot
            lastMoveUndoQuotaError = moveUndoQuotaController?.lastError
            comboStreakController?.clearCurrentCombo()
            comboStreakSnapshot = comboStreakController?.snapshot
            lastComboStreakError = comboStreakController?.lastError
            moveReplayTimelineController?.reset()
            moveReplayTimelineSnapshot = moveReplayTimelineController?.snapshot
            lastMoveReplayTimelineError = moveReplayTimelineController?.lastError
            if let sessionGoalChecklistController, sessionGoalChecklistController.lastError == nil {
                sessionGoalChecklistController.reset()
                sessionGoalChecklistSnapshot = sessionGoalChecklistController.snapshot
                lastSessionGoalChecklistError = sessionGoalChecklistController.lastError
            }
            if let scoreTargetAlertController, scoreTargetAlertController.lastError == nil {
                _ = scoreTargetAlertController.resetForNewSession()
                scoreTargetAlertSnapshot = scoreTargetAlertController.snapshot
                lastScoreTargetAlertError = scoreTargetAlertController.lastError
            }
            if let comboBonusBannerController, comboBonusBannerController.lastError == nil {
                _ = comboBonusBannerController.clearActiveCombo()
                comboBonusBannerSnapshot = comboBonusBannerController.snapshot
                lastComboBonusBannerError = comboBonusBannerController.lastError
            }
            if quickPauseController?.snapshot.isPaused == true {
                _ = quickPauseController?.resume()
                quickPauseSnapshot = quickPauseController?.snapshot
                lastQuickPauseError = quickPauseController?.lastError
            }
        case .continuePlayingEndless:
            if rootState.isBoardPlaying {
                lastSharedResultText = nil
            }
        case .undo:
            if rootState.isBoardPlaying {
                lastSharedResultText = nil
            }
            if let undoStreakController, rootState.board != previousBoard {
                _ = undoStreakController.recordUndoUsed()
                undoStreakSnapshot = undoStreakController.snapshot
                lastUndoStreakError = undoStreakController.lastError
            }
        default:
            break
        }
        if let tileMilestoneController {
            _ = tileMilestoneController.evaluate(
                board: rootState.board,
                boardSize: rootState.selectedSize
            )
            milestoneSnapshot = tileMilestoneController.snapshot
            milestoneUnlockNotice = tileMilestoneController.latestUnlockNotice
            lastMilestoneStoreError = tileMilestoneController.lastStoreError
        }
        if let dailyPlayGoalController {
            if case .move = action {
                let scoreDelta = max(0, rootState.currentScore - previousScore)
                let mergesDelta = max(0, rootState.comboSnapshot.totalMerges - previousMerges)
                let shouldCountGame = !previousWasFinished && rootState.isBoardFinished && !hasCountedCurrentGameInDailyGoal
                let gamesDelta = shouldCountGame ? 1 : 0
                if shouldCountGame {
                    hasCountedCurrentGameInDailyGoal = true
                }
                if scoreDelta > 0 || mergesDelta > 0 || gamesDelta > 0 {
                    _ = dailyPlayGoalController.recordProgress(
                        gamesDelta: gamesDelta,
                        scoreDelta: scoreDelta,
                        mergesDelta: mergesDelta
                    )
                }
            }
            dailyPlayGoalSnapshot = dailyPlayGoalController.snapshot
            lastDailyPlayGoalStoreError = dailyPlayGoalController.lastStoreError
        }
        if let coinWalletController {
            if case .move = action {
                let scoreDelta = max(0, rootState.currentScore - previousScore)
                if scoreDelta > 0 {
                    let earned = max(1, scoreDelta / 10)
                    _ = coinWalletController.earn(earned, kind: .gameReward)
                }
                let shouldRewardFinish = !previousWasFinished && rootState.isBoardFinished && !hasRewardedCurrentGameCoins
                if shouldRewardFinish {
                    hasRewardedCurrentGameCoins = true
                    _ = coinWalletController.earn(25, kind: .milestoneBonus)
                }
            }
            coinWalletSnapshot = coinWalletController.snapshot
            lastCoinWalletError = coinWalletController.lastError
        }
        if let weeklyLeaderboardController {
            if case .move = action {
                let shouldRecord = !previousWasFinished && rootState.isBoardFinished && !hasRecordedCurrentGameInLeaderboard && rootState.currentScore > 0
                if shouldRecord {
                    hasRecordedCurrentGameInLeaderboard = true
                    _ = weeklyLeaderboardController.recordGame(
                        score: rootState.currentScore,
                        highestTile: rootState.board.highestTile(),
                        boardSize: rootState.selectedSize
                    )
                }
            }
            weeklyLeaderboardSnapshot = weeklyLeaderboardController.snapshot
            lastWeeklyLeaderboardStoreError = weeklyLeaderboardController.lastStoreError
        }
        let isGameplayMoveAction: Bool
        switch action {
        case .move, .swipe, .applySuggestedMove:
            isGameplayMoveAction = true
        default:
            isGameplayMoveAction = false
        }
        if isGameplayMoveAction && rootState.board != previousBoard {
            let now = Date()
            let scoreDelta = max(0, rootState.currentScore - previousScore)
            let highestTile = rootState.board.highestTile()
            let boardSize = rootState.board.size
            if let tileGoalTargetController, highestTile > 0 {
                _ = tileGoalTargetController.recordReachedTile(highestTile)
                tileGoalTargetSnapshot = tileGoalTargetController.snapshot
                lastTileGoalTargetError = tileGoalTargetController.lastError
            }
            if let cornerAnchorController, highestTile > 0, boardSize > 0 {
                let cells = rootState.board.cells
                let cornerValue: Int
                switch cornerAnchorController.snapshot.preferredCorner {
                case .topLeft:
                    cornerValue = cells[0][0]
                case .topRight:
                    cornerValue = cells[0][boardSize - 1]
                case .bottomLeft:
                    cornerValue = cells[boardSize - 1][0]
                case .bottomRight:
                    cornerValue = cells[boardSize - 1][boardSize - 1]
                }
                _ = cornerAnchorController.recordCheck(isHighestTileAnchored: cornerValue == highestTile)
                cornerAnchorSnapshot = cornerAnchorController.snapshot
                lastCornerAnchorError = cornerAnchorController.lastError
            }
            if let mergeEfficiencyController {
                _ = mergeEfficiencyController.recordRun(moves: 1, scoreGained: scoreDelta)
                mergeEfficiencySnapshot = mergeEfficiencyController.snapshot
                lastMergeEfficiencyError = mergeEfficiencyController.lastError
            }
            let shouldTrackMoveElapsed = movePaceController != nil || restReminderController?.snapshot.isEnabled == true
            let moveElapsedSeconds: Double
            if shouldTrackMoveElapsed {
                if let previousTimestamp = lastMoveEventTimestamp {
                    moveElapsedSeconds = min(15.0, max(0.5, now.timeIntervalSince(previousTimestamp)))
                } else {
                    moveElapsedSeconds = 1.0
                }
                lastMoveEventTimestamp = now
            } else {
                moveElapsedSeconds = 0
            }
            if let movePaceController {
                _ = movePaceController.recordSession(moves: 1, durationSeconds: moveElapsedSeconds)
                movePaceSnapshot = movePaceController.snapshot
                lastMovePaceError = movePaceController.lastError
            }
            if let restReminderController, restReminderController.snapshot.isEnabled {
                _ = restReminderController.recordPlayDuration(moveElapsedSeconds)
                restReminderSnapshot = restReminderController.snapshot
                lastRestReminderError = restReminderController.lastError
            }
            if let endlessScoreGoalController, rootState.isEndlessMode && rootState.currentScore > 0 {
                _ = endlessScoreGoalController.recordEndlessScore(rootState.currentScore)
                endlessScoreGoalSnapshot = endlessScoreGoalController.snapshot
                lastEndlessScoreGoalError = endlessScoreGoalController.lastError
            }
            if let undoStreakController {
                _ = undoStreakController.recordCleanMove()
                undoStreakSnapshot = undoStreakController.snapshot
                lastUndoStreakError = undoStreakController.lastError
            }
            if let milestoneCelebrationController, [64, 128, 256, 512, 1024, 2048, 4096].contains(highestTile) {
                _ = milestoneCelebrationController.triggerIfNew(milestone: highestTile)
                milestoneCelebrationSnapshot = milestoneCelebrationController.snapshot
                lastMilestoneCelebrationError = milestoneCelebrationController.lastError
            }
            if let tileDiscoveryLogController {
                _ = tileDiscoveryLogController.recordBoardValues(rootState.board.cells.flatMap { $0 })
                tileDiscoveryLogSnapshot = tileDiscoveryLogController.snapshot
                lastTileDiscoveryLogError = tileDiscoveryLogController.lastError
            }
            if let sessionGoalChecklistController, sessionGoalChecklistController.lastError != .corruptedData {
                if scoreDelta > 0 {
                    _ = sessionGoalChecklistController.markCompleted(.makeFirstMerge)
                }
                if highestTile >= 64 {
                    _ = sessionGoalChecklistController.markCompleted(.reachTile64)
                }
                if (undoStreakSnapshot?.currentNoUndoMoves ?? 0) >= 5 {
                    _ = sessionGoalChecklistController.markCompleted(.completeCleanStreak5)
                }
                sessionGoalChecklistSnapshot = sessionGoalChecklistController.snapshot
                lastSessionGoalChecklistError = sessionGoalChecklistController.lastError
            }
            if let scoreTargetAlertController, scoreTargetAlertController.lastError != .corruptedData {
                _ = scoreTargetAlertController.evaluateScore(rootState.currentScore)
                scoreTargetAlertSnapshot = scoreTargetAlertController.snapshot
                lastScoreTargetAlertError = scoreTargetAlertController.lastError
            }
            if let comboBonusBannerController, comboBonusBannerController.lastError != .corruptedData {
                let currentCombo = rootState.comboSnapshot.currentCombo
                if currentCombo >= ComboBonusBannerSnapshot.minimumComboForBanner {
                    _ = comboBonusBannerController.recordCombo(count: currentCombo, bonusPoints: currentCombo * 10)
                } else {
                    _ = comboBonusBannerController.clearActiveCombo()
                }
                comboBonusBannerSnapshot = comboBonusBannerController.snapshot
                lastComboBonusBannerError = comboBonusBannerController.lastError
            }
            if let personalBestArchiveController,
               !previousWasFinished && rootState.isBoardFinished && rootState.currentScore > 0 {
                _ = personalBestArchiveController.recordRun(
                    boardSize: boardSize,
                    score: rootState.currentScore,
                    highestTile: highestTile,
                    achievedAt: now
                )
                personalBestArchiveSnapshot = personalBestArchiveController.snapshot
                lastPersonalBestArchiveError = personalBestArchiveController.lastError
            }
            if let warmupDrillController {
                let dateKey = Self.utcDayFormatter.string(from: now)
                let mergesDelta = max(0, rootState.comboSnapshot.totalMerges - previousMerges)
                if mergesDelta > 0 {
                    _ = warmupDrillController.completeStep(.mergeCombo, dateIdentifier: dateKey)
                }
                if cornerAnchorSnapshot?.anchoredCount ?? 0 > 0 {
                    _ = warmupDrillController.completeStep(.cleanCorner, dateIdentifier: dateKey)
                }
                if rootState.currentScore >= 8 {
                    _ = warmupDrillController.completeStep(.scoreSprint, dateIdentifier: dateKey)
                }
                warmupDrillSnapshot = warmupDrillController.snapshot
                lastWarmupDrillError = warmupDrillController.lastError
            }
        }
        if let moveReplayTimelineController, rootState.board != previousBoard {
            let scoreDelta = max(0, rootState.currentScore - previousScore)
            let recordedDirection: MoveDirection?
            switch action {
            case .move(let direction):
                recordedDirection = direction
            case .applySuggestedMove:
                recordedDirection = previousSuggestedDirection
            case .undo:
                moveReplayTimelineController.popLast()
                recordedDirection = nil
            case .swipe(let vector):
                let mapper = SwipeGestureMapper()
                if let sensitivity = swipeSensitivitySnapshot {
                    recordedDirection = mapper.direction(for: vector, sensitivity: sensitivity)
                } else {
                    recordedDirection = mapper.direction(for: vector)
                }
            default:
                recordedDirection = nil
            }
            if let recordedDirection {
                moveReplayTimelineController.append(
                    direction: recordedDirection,
                    scoreAfter: rootState.currentScore,
                    scoreDelta: scoreDelta,
                    highestTile: rootState.board.highestTile(),
                    cells: rootState.board.cells
                )
            }
            moveReplayTimelineSnapshot = moveReplayTimelineController.snapshot
            lastMoveReplayTimelineError = moveReplayTimelineController.lastError
        }
        if let boardSnapshotGalleryController {
            if case .move = action {
                let shouldSaveSnapshot = !previousWasFinished && rootState.isBoardFinished && rootState.currentScore > 0
                if shouldSaveSnapshot {
                    let now = Date()
                    let dateKey = Self.utcDayFormatter.string(from: now)
                    boardSnapshotGalleryController.record(
                        BoardSnapshotRecord(
                            dateKey: dateKey,
                            boardSize: rootState.board.size,
                            score: rootState.currentScore,
                            highestTile: rootState.board.highestTile(),
                            moveCount: rootState.comboSnapshot.totalMerges,
                            savedAt: now
                        )
                    )
                }
            }
            boardSnapshotGallerySnapshot = boardSnapshotGalleryController.snapshot
            lastBoardSnapshotGalleryError = boardSnapshotGalleryController.lastError
        }
        if let gameOverInsightController {
            if case .move = action {
                let shouldRecordInsight = !previousWasFinished && rootState.isBoardFinished && rootState.currentScore > 0
                if shouldRecordInsight {
                    gameOverInsightController.record(
                        score: rootState.currentScore,
                        highestTile: rootState.board.highestTile(),
                        totalMerges: rootState.comboSnapshot.totalMerges
                    )
                }
            }
            gameOverInsightSnapshot = gameOverInsightController.snapshot
            lastGameOverInsightError = gameOverInsightController.lastError
        }
        if let weeklyQuestController {
            if case .move = action {
                let scoreDelta = max(0, rootState.currentScore - previousScore)
                if scoreDelta > 0 {
                    weeklyQuestController.record(metric: .scoreTotal, delta: scoreDelta)
                }
                let mergeDelta = max(0, rootState.comboSnapshot.totalMerges - previousMerges)
                if mergeDelta > 0 {
                    weeklyQuestController.record(metric: .mergeCount, delta: mergeDelta)
                }
                let shouldCountCompletion = !previousWasFinished && rootState.isBoardFinished && !hasCountedCurrentGameInWeeklyQuest
                if shouldCountCompletion {
                    hasCountedCurrentGameInWeeklyQuest = true
                    weeklyQuestController.record(metric: .gamesCompleted, delta: 1)
                }
            }
            weeklyQuestSnapshot = weeklyQuestController.snapshot
            lastWeeklyQuestError = weeklyQuestController.lastError
        }
        if let comboStreakController {
            if case .move = action {
                _ = comboStreakController.recordCombo(rootState.comboSnapshot.currentCombo)
            }
            comboStreakSnapshot = comboStreakController.snapshot
            lastComboStreakError = comboStreakController.lastError
        }
        if let tutorialOnboardingController, !tutorialOnboardingController.snapshot.isSkipped {
            var updatedTutorial = false
            switch action {
            case .move:
                if rootState.board != previousBoard,
                   !tutorialOnboardingController.snapshot.completedSteps.contains(.swipeBasics) {
                    _ = tutorialOnboardingController.completeStep(.swipeBasics)
                    updatedTutorial = true
                }
                if rootState.comboSnapshot.totalMerges > previousMerges,
                   !tutorialOnboardingController.snapshot.completedSteps.contains(.mergeMatchingTiles) {
                    _ = tutorialOnboardingController.completeStep(.mergeMatchingTiles)
                    updatedTutorial = true
                }
            case .undo:
                if !tutorialOnboardingController.snapshot.completedSteps.contains(.useUndoOnce) {
                    _ = tutorialOnboardingController.completeStep(.useUndoOnce)
                    updatedTutorial = true
                }
            default:
                break
            }
            if updatedTutorial {
                tutorialOnboardingSnapshot = tutorialOnboardingController.snapshot
                lastTutorialOnboardingError = tutorialOnboardingController.lastError
            }
        }
        refreshDailyBadgeSummary()
    }

    public func dismissMilestoneUnlockNotice() {
        tileMilestoneController?.dismissUnlockNotice()
        milestoneUnlockNotice = tileMilestoneController?.latestUnlockNotice
    }

    public func resetTileMilestones() {
        tileMilestoneController?.resetAll()
        milestoneSnapshot = tileMilestoneController?.snapshot
        milestoneUnlockNotice = tileMilestoneController?.latestUnlockNotice
        lastMilestoneStoreError = tileMilestoneController?.lastStoreError
    }

    public func resetDailyPlayGoal() {
        dailyPlayGoalController?.reset()
        hasCountedCurrentGameInDailyGoal = rootState.isBoardFinished
        dailyPlayGoalSnapshot = dailyPlayGoalController?.snapshot
        lastDailyPlayGoalStoreError = dailyPlayGoalController?.lastStoreError
    }

    public func resetCoinWallet() {
        coinWalletController?.reset()
        hasRewardedCurrentGameCoins = rootState.isBoardFinished
        coinWalletSnapshot = coinWalletController?.snapshot
        lastCoinWalletError = coinWalletController?.lastError
    }

    @discardableResult
    public func consumeHint(at date: Date = Date()) -> Bool {
        if quickPauseController?.snapshot.isPaused == true {
            return false
        }
        guard let hintQuotaController else {
            return true
        }
        let consumed = hintQuotaController.consumeHint(at: date)
        hintQuotaSnapshot = hintQuotaController.snapshot
        lastHintQuotaError = hintQuotaController.lastError
        return consumed
    }

    public func grantBonusHints(_ amount: Int, at date: Date = Date()) {
        guard let hintQuotaController else {
            return
        }
        hintQuotaController.grantBonusHints(amount, at: date)
        hintQuotaSnapshot = hintQuotaController.snapshot
        lastHintQuotaError = hintQuotaController.lastError
    }

    public func refreshHintQuota(at date: Date = Date()) {
        guard let hintQuotaController else {
            return
        }
        hintQuotaController.refresh(at: date)
        hintQuotaSnapshot = hintQuotaController.snapshot
        lastHintQuotaError = hintQuotaController.lastError
    }

    public func hintQuotaCountdownSeconds(at date: Date = Date()) -> Int {
        guard let hintQuotaController else {
            return 0
        }
        return hintQuotaController.snapshot.secondsUntilNextHint(
            at: date,
            config: hintQuotaController.config
        )
    }

    public func resetHintQuota(at date: Date = Date()) {
        hintQuotaController?.reset(at: date)
        hintQuotaSnapshot = hintQuotaController?.snapshot
        lastHintQuotaError = hintQuotaController?.lastError
    }

    @discardableResult
    public func usePowerUp(_ type: BoardPowerUpType) -> Bool {
        if quickPauseController?.snapshot.isPaused == true {
            return false
        }
        guard let powerUpController else {
            return false
        }
        let used = powerUpController.consume(type, isBoardFinished: rootState.isBoardFinished)
        powerUpSnapshot = powerUpController.snapshot
        lastPowerUpStoreError = powerUpController.lastStoreError
        lastPowerUpUsageError = powerUpController.lastUsageError
        return used
    }

    public func grantPowerUp(_ type: BoardPowerUpType, amount: Int = 1) {
        guard let powerUpController else {
            return
        }
        powerUpController.grant(type, amount: amount)
        powerUpSnapshot = powerUpController.snapshot
        lastPowerUpStoreError = powerUpController.lastStoreError
        lastPowerUpUsageError = powerUpController.lastUsageError
    }

    public func dismissPowerUpUsageError() {
        powerUpController?.dismissUsageError()
        lastPowerUpUsageError = powerUpController?.lastUsageError
    }

    public func resetPowerUps() {
        powerUpController?.reset()
        powerUpSnapshot = powerUpController?.snapshot
        lastPowerUpStoreError = powerUpController?.lastStoreError
        lastPowerUpUsageError = powerUpController?.lastUsageError
    }

    public func resetWeeklyLeaderboard(referenceDate: Date = Date()) {
        weeklyLeaderboardController?.resetAll(referenceDate: referenceDate)
        hasRecordedCurrentGameInLeaderboard = rootState.isBoardFinished
        weeklyLeaderboardSnapshot = weeklyLeaderboardController?.snapshot
        lastWeeklyLeaderboardStoreError = weeklyLeaderboardController?.lastStoreError
    }

    @discardableResult
    public func claimLoginStreakReward(on date: Date = Date()) -> LoginStreakRewardTier? {
        guard let loginStreakController else {
            return nil
        }
        let tier = loginStreakController.claimDailyReward(on: date)
        if let tier {
            if tier.coinAmount > 0, let coinWalletController {
                _ = coinWalletController.earn(tier.coinAmount, kind: .dailyBonus, at: date)
                coinWalletSnapshot = coinWalletController.snapshot
                lastCoinWalletError = coinWalletController.lastError
            }
            if tier.bonusHintCount > 0, let hintQuotaController {
                hintQuotaController.grantBonusHints(tier.bonusHintCount, at: date)
                hintQuotaSnapshot = hintQuotaController.snapshot
                lastHintQuotaError = hintQuotaController.lastError
            }
            if let tutorialOnboardingController,
               !tutorialOnboardingController.snapshot.isSkipped,
               !tutorialOnboardingController.snapshot.completedSteps.contains(.claimDailyReward) {
                _ = tutorialOnboardingController.completeStep(.claimDailyReward)
                tutorialOnboardingSnapshot = tutorialOnboardingController.snapshot
                lastTutorialOnboardingError = tutorialOnboardingController.lastError
            }
        }
        loginStreakSnapshot = loginStreakController.snapshot
        lastLoginStreakError = loginStreakController.lastError
        return tier
    }

    public func resetLoginStreak() {
        loginStreakController?.reset()
        loginStreakSnapshot = loginStreakController?.snapshot
        lastLoginStreakError = loginStreakController?.lastError
    }

    @discardableResult
    public func claimWeeklyQuestReward(questID: String, on date: Date = Date()) -> Int? {
        guard let weeklyQuestController else {
            return nil
        }
        let rewardCoins = weeklyQuestController.claim(questID: questID, on: date)
        if let rewardCoins, rewardCoins > 0, let coinWalletController {
            _ = coinWalletController.earn(rewardCoins, kind: .dailyBonus, at: date)
            coinWalletSnapshot = coinWalletController.snapshot
            lastCoinWalletError = coinWalletController.lastError
        }
        weeklyQuestSnapshot = weeklyQuestController.snapshot
        lastWeeklyQuestError = weeklyQuestController.lastError
        return rewardCoins
    }

    public func resetWeeklyQuests(referenceDate: Date = Date()) {
        weeklyQuestController?.reset(referenceDate: referenceDate)
        hasCountedCurrentGameInWeeklyQuest = rootState.isBoardFinished
        weeklyQuestSnapshot = weeklyQuestController?.snapshot
        lastWeeklyQuestError = weeklyQuestController?.lastError
    }

    @discardableResult
    public func unlockBoardSkin(_ skin: BoardSkinID, at date: Date = Date()) -> Bool {
        guard let boardSkinController else {
            return false
        }
        if boardSkinController.snapshot.isUnlocked(skin) {
            _ = boardSkinController.unlockSkin(skin)
            boardSkinSnapshot = boardSkinController.snapshot
            lastBoardSkinError = boardSkinController.lastError
            return false
        }
        if skin.unlockCostCoins > 0, let coinWalletController {
            let paid = coinWalletController.spend(skin.unlockCostCoins, kind: .adjustment, at: date)
            coinWalletSnapshot = coinWalletController.snapshot
            lastCoinWalletError = coinWalletController.lastError
            guard paid else {
                return false
            }
        }
        let unlocked = boardSkinController.unlockSkin(skin)
        boardSkinSnapshot = boardSkinController.snapshot
        lastBoardSkinError = boardSkinController.lastError
        return unlocked
    }

    @discardableResult
    public func selectBoardSkin(_ skin: BoardSkinID) -> Bool {
        guard let boardSkinController else {
            return false
        }
        let selected = boardSkinController.selectSkin(skin)
        boardSkinSnapshot = boardSkinController.snapshot
        lastBoardSkinError = boardSkinController.lastError
        return selected
    }

    public func resetBoardSkins() {
        boardSkinController?.reset()
        boardSkinSnapshot = boardSkinController?.snapshot
        lastBoardSkinError = boardSkinController?.lastError
    }

    public func selectFeedbackPreset(_ preset: FeedbackProfilePreset) {
        soundHapticsProfileController?.selectPreset(preset)
        soundHapticsProfileSnapshot = soundHapticsProfileController?.snapshot
        lastSoundHapticsProfileError = soundHapticsProfileController?.lastError
    }

    public func toggleFeedbackMute() {
        guard let soundHapticsProfileController else {
            return
        }
        soundHapticsProfileController.setMasterMuted(!soundHapticsProfileController.snapshot.masterMuted)
        soundHapticsProfileSnapshot = soundHapticsProfileController.snapshot
        lastSoundHapticsProfileError = soundHapticsProfileController.lastError
    }

    @discardableResult
    public func updateFeedbackSfxVolume(_ volume: Double) -> Bool {
        guard let soundHapticsProfileController else {
            return false
        }
        let updated = soundHapticsProfileController.updateSfxVolume(volume)
        soundHapticsProfileSnapshot = soundHapticsProfileController.snapshot
        lastSoundHapticsProfileError = soundHapticsProfileController.lastError
        return updated
    }

    public func resetSoundAndHapticsProfile(to preset: FeedbackProfilePreset = .classic) {
        soundHapticsProfileController?.reset(to: preset)
        soundHapticsProfileSnapshot = soundHapticsProfileController?.snapshot
        lastSoundHapticsProfileError = soundHapticsProfileController?.lastError
    }

    @discardableResult
    public func consumeUndoCharge() -> Bool {
        guard let moveUndoQuotaController else {
            return true
        }
        let consumed = moveUndoQuotaController.consumeUndo()
        moveUndoQuotaSnapshot = moveUndoQuotaController.snapshot
        lastMoveUndoQuotaError = moveUndoQuotaController.lastError
        return consumed
    }

    public func grantBonusUndoCharges(_ count: Int) {
        guard let moveUndoQuotaController else {
            return
        }
        moveUndoQuotaController.grantBonusCharges(count)
        moveUndoQuotaSnapshot = moveUndoQuotaController.snapshot
        lastMoveUndoQuotaError = moveUndoQuotaController.lastError
    }

    public func resetMoveUndoQuota() {
        moveUndoQuotaController?.reset()
        moveUndoQuotaSnapshot = moveUndoQuotaController?.snapshot
        lastMoveUndoQuotaError = moveUndoQuotaController?.lastError
    }

    @discardableResult
    public func recordComboStreak(_ comboCount: Int) -> Bool {
        guard let comboStreakController else {
            return false
        }
        let recorded = comboStreakController.recordCombo(comboCount)
        comboStreakSnapshot = comboStreakController.snapshot
        lastComboStreakError = comboStreakController.lastError
        return recorded
    }

    public func resetComboStreak() {
        comboStreakController?.reset()
        comboStreakSnapshot = comboStreakController?.snapshot
        lastComboStreakError = comboStreakController?.lastError
    }

    public func startPlaytimeSession(at date: Date = Date()) {
        playtimeSessionController?.startSession(at: date)
        playtimeSessionSnapshot = playtimeSessionController?.snapshot
        lastPlaytimeSessionError = playtimeSessionController?.lastError
    }

    @discardableResult
    public func endPlaytimeSession(at date: Date = Date()) -> Int? {
        guard let playtimeSessionController else {
            return nil
        }
        let elapsed = playtimeSessionController.endSession(at: date)
        playtimeSessionSnapshot = playtimeSessionController.snapshot
        lastPlaytimeSessionError = playtimeSessionController.lastError
        return elapsed
    }

    public func resetPlaytimeSession(referenceDate: Date = Date()) {
        playtimeSessionController?.reset(referenceDate: referenceDate)
        playtimeSessionSnapshot = playtimeSessionController?.snapshot
        lastPlaytimeSessionError = playtimeSessionController?.lastError
    }

    public func selectTilePaletteMode(_ mode: TilePaletteMode) {
        tilePaletteAccessibilityController?.selectPaletteMode(mode)
        tilePaletteAccessibilitySnapshot = tilePaletteAccessibilityController?.snapshot
        lastTilePaletteAccessibilityError = tilePaletteAccessibilityController?.lastError
    }

    public func toggleBoldTileLabels() {
        guard let tilePaletteAccessibilityController else {
            return
        }
        tilePaletteAccessibilityController.setUsesBoldLabels(!tilePaletteAccessibilityController.snapshot.usesBoldLabels)
        tilePaletteAccessibilitySnapshot = tilePaletteAccessibilityController.snapshot
        lastTilePaletteAccessibilityError = tilePaletteAccessibilityController.lastError
    }

    public func toggleReducedTileMotion() {
        guard let tilePaletteAccessibilityController else {
            return
        }
        tilePaletteAccessibilityController.setReducesMotion(!tilePaletteAccessibilityController.snapshot.reducesMotion)
        tilePaletteAccessibilitySnapshot = tilePaletteAccessibilityController.snapshot
        lastTilePaletteAccessibilityError = tilePaletteAccessibilityController.lastError
    }

    public func resetTilePaletteAccessibility() {
        tilePaletteAccessibilityController?.reset()
        tilePaletteAccessibilitySnapshot = tilePaletteAccessibilityController?.snapshot
        lastTilePaletteAccessibilityError = tilePaletteAccessibilityController?.lastError
    }

    public func recordBoardSnapshot(_ record: BoardSnapshotRecord) {
        boardSnapshotGalleryController?.record(record)
        boardSnapshotGallerySnapshot = boardSnapshotGalleryController?.snapshot
        lastBoardSnapshotGalleryError = boardSnapshotGalleryController?.lastError
    }

    public func resetBoardSnapshotGallery() {
        boardSnapshotGalleryController?.reset()
        boardSnapshotGallerySnapshot = boardSnapshotGalleryController?.snapshot
        lastBoardSnapshotGalleryError = boardSnapshotGalleryController?.lastError
    }

    public func selectTileContrastStandard(_ standard: TileContrastStandard) {
        tileLabelContrastController?.selectStandard(standard)
        tileLabelContrastPreference = tileLabelContrastController?.preference
        lastTileLabelContrastError = tileLabelContrastController?.lastError
    }

    public func toggleTileContrastAutoBoost() {
        tileLabelContrastController?.toggleAutoBoost()
        tileLabelContrastPreference = tileLabelContrastController?.preference
        lastTileLabelContrastError = tileLabelContrastController?.lastError
    }

    public func resetTileLabelContrast() {
        tileLabelContrastController?.reset()
        tileLabelContrastPreference = tileLabelContrastController?.preference
        lastTileLabelContrastError = tileLabelContrastController?.lastError
    }

    @discardableResult
    public func earnDailyStreakShield() -> Bool {
        let earned = dailyStreakShieldController?.earnShield() ?? false
        dailyStreakShieldSnapshot = dailyStreakShieldController?.snapshot
        lastDailyStreakShieldError = dailyStreakShieldController?.lastError
        return earned
    }

    @discardableResult
    public func useDailyStreakShield(for dateKey: String) -> Bool {
        let used = dailyStreakShieldController?.consumeShield(for: dateKey) ?? false
        dailyStreakShieldSnapshot = dailyStreakShieldController?.snapshot
        lastDailyStreakShieldError = dailyStreakShieldController?.lastError
        return used
    }

    public func resetDailyStreakShield() {
        dailyStreakShieldController?.reset()
        dailyStreakShieldSnapshot = dailyStreakShieldController?.snapshot
        lastDailyStreakShieldError = dailyStreakShieldController?.lastError
    }

    public func appendReplayStep(direction: MoveDirection, scoreDelta: Int) {
        moveReplayTimelineController?.append(
            direction: direction,
            scoreAfter: rootState.currentScore,
            scoreDelta: scoreDelta,
            highestTile: rootState.board.highestTile(),
            cells: rootState.board.cells
        )
        moveReplayTimelineSnapshot = moveReplayTimelineController?.snapshot
        lastMoveReplayTimelineError = moveReplayTimelineController?.lastError
    }

    public func stepReplayBackward() {
        moveReplayTimelineController?.stepBackward()
        moveReplayTimelineSnapshot = moveReplayTimelineController?.snapshot
        lastMoveReplayTimelineError = moveReplayTimelineController?.lastError
    }

    public func stepReplayForward() {
        moveReplayTimelineController?.stepForward()
        moveReplayTimelineSnapshot = moveReplayTimelineController?.snapshot
        lastMoveReplayTimelineError = moveReplayTimelineController?.lastError
    }

    public func toggleReplayPlayback() {
        moveReplayTimelineController?.togglePlayback()
        moveReplayTimelineSnapshot = moveReplayTimelineController?.snapshot
        lastMoveReplayTimelineError = moveReplayTimelineController?.lastError
    }

    public func resetMoveReplayTimeline() {
        moveReplayTimelineController?.reset()
        moveReplayTimelineSnapshot = moveReplayTimelineController?.snapshot
        lastMoveReplayTimelineError = moveReplayTimelineController?.lastError
    }

    public func recordGameOverInsight(score: Int, highestTile: Int, totalMerges: Int) {
        gameOverInsightController?.record(
            score: score,
            highestTile: highestTile,
            totalMerges: totalMerges
        )
        gameOverInsightSnapshot = gameOverInsightController?.snapshot
        lastGameOverInsightError = gameOverInsightController?.lastError
    }

    public func resetGameOverInsights() {
        gameOverInsightController?.reset()
        gameOverInsightSnapshot = gameOverInsightController?.snapshot
        lastGameOverInsightError = gameOverInsightController?.lastError
    }

    public func selectSwipeSensitivityPreset(_ preset: SwipeSensitivityPreset) {
        swipeSensitivityController?.selectPreset(preset)
        swipeSensitivitySnapshot = swipeSensitivityController?.snapshot
        lastSwipeSensitivityError = swipeSensitivityController?.lastError
    }

    public func setSwipeMinimumDistance(_ distance: Double) {
        swipeSensitivityController?.setMinimumDistance(distance)
        swipeSensitivitySnapshot = swipeSensitivityController?.snapshot
        lastSwipeSensitivityError = swipeSensitivityController?.lastError
    }

    public func toggleSwipeDiagonalTolerance() {
        swipeSensitivityController?.toggleDiagonalTolerance()
        swipeSensitivitySnapshot = swipeSensitivityController?.snapshot
        lastSwipeSensitivityError = swipeSensitivityController?.lastError
    }

    public func resetSwipeSensitivity() {
        swipeSensitivityController?.reset()
        swipeSensitivitySnapshot = swipeSensitivityController?.snapshot
        lastSwipeSensitivityError = swipeSensitivityController?.lastError
    }

    @discardableResult
    public func pauseGame(reason: GamePauseReason = .userRequested, at date: Date = Date()) -> Bool {
        guard let quickPauseController else {
            return false
        }
        let paused = quickPauseController.pause(reason: reason, at: date)
        quickPauseSnapshot = quickPauseController.snapshot
        lastQuickPauseError = quickPauseController.lastError
        return paused
    }

    @discardableResult
    public func resumeGame(at date: Date = Date()) -> Int? {
        guard let quickPauseController else {
            return nil
        }
        let elapsed = quickPauseController.resume(at: date)
        quickPauseSnapshot = quickPauseController.snapshot
        lastQuickPauseError = quickPauseController.lastError
        return elapsed
    }

    public func resetQuickPause() {
        quickPauseController?.reset()
        quickPauseSnapshot = quickPauseController?.snapshot
        lastQuickPauseError = quickPauseController?.lastError
    }

    @discardableResult
    public func completeTutorialStep(_ step: TutorialOnboardingStep) -> Bool {
        guard let tutorialOnboardingController else {
            return false
        }
        let completed = tutorialOnboardingController.completeStep(step)
        tutorialOnboardingSnapshot = tutorialOnboardingController.snapshot
        lastTutorialOnboardingError = tutorialOnboardingController.lastError
        return completed
    }

    public func skipTutorialOnboarding() {
        tutorialOnboardingController?.skipTutorial()
        tutorialOnboardingSnapshot = tutorialOnboardingController?.snapshot
        lastTutorialOnboardingError = tutorialOnboardingController?.lastError
    }

    public func restartTutorialOnboarding() {
        tutorialOnboardingController?.restart()
        tutorialOnboardingSnapshot = tutorialOnboardingController?.snapshot
        lastTutorialOnboardingError = tutorialOnboardingController?.lastError
    }

    @discardableResult
    public func addSessionBookmark(label: String, score: Int, highestTile: Int, boardSize: Int, savedAt: Date = Date()) -> Bool {
        guard let sessionBookmarkController else { return false }
        let added = sessionBookmarkController.addBookmark(label: label, score: score, highestTile: highestTile, boardSize: boardSize, savedAt: savedAt)
        sessionBookmarkSnapshot = sessionBookmarkController.snapshot
        lastSessionBookmarkError = sessionBookmarkController.lastError
        return added
    }

    @discardableResult
    public func removeSessionBookmark(id: String) -> Bool {
        guard let sessionBookmarkController else { return false }
        let removed = sessionBookmarkController.removeBookmark(id: id)
        sessionBookmarkSnapshot = sessionBookmarkController.snapshot
        lastSessionBookmarkError = sessionBookmarkController.lastError
        return removed
    }

    public func resetSessionBookmarks() {
        sessionBookmarkController?.reset()
        sessionBookmarkSnapshot = sessionBookmarkController?.snapshot
        lastSessionBookmarkError = sessionBookmarkController?.lastError
    }

    @discardableResult
    public func recordMovePaceSession(moves: Int, durationSeconds: Double) -> Bool {
        guard let movePaceController else { return false }
        let recorded = movePaceController.recordSession(moves: moves, durationSeconds: durationSeconds)
        movePaceSnapshot = movePaceController.snapshot
        lastMovePaceError = movePaceController.lastError
        return recorded
    }

    public func resetMovePace() {
        movePaceController?.reset()
        movePaceSnapshot = movePaceController?.snapshot
        lastMovePaceError = movePaceController?.lastError
    }

    @discardableResult
    public func selectFocusModePreset(_ preset: FocusModePreset) -> Bool {
        guard let focusModeController else { return false }
        let updated = focusModeController.selectPreset(preset)
        focusModeSnapshot = focusModeController.snapshot
        lastFocusModeError = focusModeController.lastError
        return updated
    }

    public func resetFocusMode() {
        focusModeController?.reset()
        focusModeSnapshot = focusModeController?.snapshot
        lastFocusModeError = focusModeController?.lastError
    }

    @discardableResult
    public func recordPersonalBestRun(boardSize: Int, score: Int, highestTile: Int, achievedAt: Date = Date()) -> Bool {
        guard let personalBestArchiveController else { return false }
        let recorded = personalBestArchiveController.recordRun(boardSize: boardSize, score: score, highestTile: highestTile, achievedAt: achievedAt)
        personalBestArchiveSnapshot = personalBestArchiveController.snapshot
        lastPersonalBestArchiveError = personalBestArchiveController.lastError
        return recorded
    }

    public func resetPersonalBestArchive() {
        personalBestArchiveController?.reset()
        personalBestArchiveSnapshot = personalBestArchiveController?.snapshot
        lastPersonalBestArchiveError = personalBestArchiveController?.lastError
    }

    @discardableResult
    public func completeWarmupDrillStep(_ step: WarmupDrillStep, dateIdentifier: String) -> Bool {
        guard let warmupDrillController else { return false }
        let completed = warmupDrillController.completeStep(step, dateIdentifier: dateIdentifier)
        warmupDrillSnapshot = warmupDrillController.snapshot
        lastWarmupDrillError = warmupDrillController.lastError
        return completed
    }

    public func resetWarmupDrill() {
        warmupDrillController?.reset()
        warmupDrillSnapshot = warmupDrillController?.snapshot
        lastWarmupDrillError = warmupDrillController?.lastError
    }

    @discardableResult
    public func selectPreferredCornerAnchor(_ corner: BoardCornerAnchor) -> Bool {
        guard let cornerAnchorController else { return false }
        let updated = cornerAnchorController.selectPreferredCorner(corner)
        cornerAnchorSnapshot = cornerAnchorController.snapshot
        lastCornerAnchorError = cornerAnchorController.lastError
        return updated
    }

    @discardableResult
    public func recordCornerAnchorCheck(isHighestTileAnchored: Bool) -> Bool {
        guard let cornerAnchorController else { return false }
        let recorded = cornerAnchorController.recordCheck(isHighestTileAnchored: isHighestTileAnchored)
        cornerAnchorSnapshot = cornerAnchorController.snapshot
        lastCornerAnchorError = cornerAnchorController.lastError
        return recorded
    }

    public func resetCornerAnchor() {
        cornerAnchorController?.reset()
        cornerAnchorSnapshot = cornerAnchorController?.snapshot
        lastCornerAnchorError = cornerAnchorController?.lastError
    }

    @discardableResult
    public func recordMergeEfficiencyRun(moves: Int, scoreGained: Int) -> Bool {
        guard let mergeEfficiencyController else { return false }
        let recorded = mergeEfficiencyController.recordRun(moves: moves, scoreGained: scoreGained)
        mergeEfficiencySnapshot = mergeEfficiencyController.snapshot
        lastMergeEfficiencyError = mergeEfficiencyController.lastError
        return recorded
    }

    public func resetMergeEfficiency() {
        mergeEfficiencyController?.reset()
        mergeEfficiencySnapshot = mergeEfficiencyController?.snapshot
        lastMergeEfficiencyError = mergeEfficiencyController?.lastError
    }

    @discardableResult
    public func selectTileGoalTarget(_ target: TileGoalOption) -> Bool {
        guard let tileGoalTargetController else { return false }
        let updated = tileGoalTargetController.selectTarget(target)
        tileGoalTargetSnapshot = tileGoalTargetController.snapshot
        lastTileGoalTargetError = tileGoalTargetController.lastError
        return updated
    }

    @discardableResult
    public func recordTileGoalReachedTile(_ tileValue: Int) -> Bool {
        guard let tileGoalTargetController else { return false }
        let recorded = tileGoalTargetController.recordReachedTile(tileValue)
        tileGoalTargetSnapshot = tileGoalTargetController.snapshot
        lastTileGoalTargetError = tileGoalTargetController.lastError
        return recorded
    }

    public func resetTileGoalTarget() {
        tileGoalTargetController?.reset()
        tileGoalTargetSnapshot = tileGoalTargetController?.snapshot
        lastTileGoalTargetError = tileGoalTargetController?.lastError
    }

    @discardableResult
    public func setRestReminderEnabled(_ enabled: Bool) -> Bool {
        guard let restReminderController else { return false }
        let updated = restReminderController.setEnabled(enabled)
        restReminderSnapshot = restReminderController.snapshot
        lastRestReminderError = restReminderController.lastError
        return updated
    }

    @discardableResult
    public func selectRestReminderInterval(_ interval: RestReminderInterval) -> Bool {
        guard let restReminderController else { return false }
        let updated = restReminderController.selectInterval(interval)
        restReminderSnapshot = restReminderController.snapshot
        lastRestReminderError = restReminderController.lastError
        return updated
    }

    @discardableResult
    public func recordRestReminderPlayDuration(_ seconds: Double) -> Bool {
        guard let restReminderController else { return false }
        let recorded = restReminderController.recordPlayDuration(seconds)
        restReminderSnapshot = restReminderController.snapshot
        lastRestReminderError = restReminderController.lastError
        return recorded
    }

    @discardableResult
    public func acknowledgeRestReminderBreak() -> Bool {
        guard let restReminderController else { return false }
        let acknowledged = restReminderController.acknowledgeBreak()
        restReminderSnapshot = restReminderController.snapshot
        lastRestReminderError = restReminderController.lastError
        return acknowledged
    }

    public func resetRestReminder() {
        restReminderController?.reset()
        restReminderSnapshot = restReminderController?.snapshot
        lastRestReminderError = restReminderController?.lastError
    }

    @discardableResult
    public func addBoardPresetFavorite(
        name: String,
        boardSize: Int,
        focusPreset: FocusModePreset = .standard
    ) -> Bool {
        guard let boardPresetFavoritesController else { return false }
        let added = boardPresetFavoritesController.addPreset(
            name: name,
            boardSize: boardSize,
            focusPreset: focusPreset
        )
        boardPresetFavoritesSnapshot = boardPresetFavoritesController.snapshot
        lastBoardPresetFavoritesError = boardPresetFavoritesController.lastError
        return added
    }

    @discardableResult
    public func removeBoardPresetFavorite(id: String) -> Bool {
        guard let boardPresetFavoritesController else { return false }
        let removed = boardPresetFavoritesController.removePreset(id: id)
        boardPresetFavoritesSnapshot = boardPresetFavoritesController.snapshot
        lastBoardPresetFavoritesError = boardPresetFavoritesController.lastError
        return removed
    }

    public func resetBoardPresetFavorites() {
        boardPresetFavoritesController?.reset()
        boardPresetFavoritesSnapshot = boardPresetFavoritesController?.snapshot
        lastBoardPresetFavoritesError = boardPresetFavoritesController?.lastError
    }

    @discardableResult
    public func selectEndlessScoreGoalTarget(_ target: EndlessScoreTarget) -> Bool {
        guard let endlessScoreGoalController else { return false }
        let updated = endlessScoreGoalController.selectTarget(target)
        endlessScoreGoalSnapshot = endlessScoreGoalController.snapshot
        lastEndlessScoreGoalError = endlessScoreGoalController.lastError
        return updated
    }

    @discardableResult
    public func recordEndlessScoreGoal(_ score: Int) -> Bool {
        guard let endlessScoreGoalController else { return false }
        let recorded = endlessScoreGoalController.recordEndlessScore(score)
        endlessScoreGoalSnapshot = endlessScoreGoalController.snapshot
        lastEndlessScoreGoalError = endlessScoreGoalController.lastError
        return recorded
    }

    public func resetEndlessScoreGoal() {
        endlessScoreGoalController?.reset()
        endlessScoreGoalSnapshot = endlessScoreGoalController?.snapshot
        lastEndlessScoreGoalError = endlessScoreGoalController?.lastError
    }

    public func resetUndoStreak() {
        undoStreakController?.reset()
        undoStreakSnapshot = undoStreakController?.snapshot
        lastUndoStreakError = undoStreakController?.lastError
    }

    @discardableResult
    public func dismissMilestoneCelebration() -> Bool {
        guard let milestoneCelebrationController else { return false }
        let dismissed = milestoneCelebrationController.dismissActive()
        milestoneCelebrationSnapshot = milestoneCelebrationController.snapshot
        lastMilestoneCelebrationError = milestoneCelebrationController.lastError
        return dismissed
    }

    public func resetMilestoneCelebration() {
        milestoneCelebrationController?.reset()
        milestoneCelebrationSnapshot = milestoneCelebrationController?.snapshot
        lastMilestoneCelebrationError = milestoneCelebrationController?.lastError
    }

    public func resetTileDiscoveryLog() {
        tileDiscoveryLogController?.reset()
        tileDiscoveryLogSnapshot = tileDiscoveryLogController?.snapshot
        lastTileDiscoveryLogError = tileDiscoveryLogController?.lastError
    }

    public func resetSessionGoalChecklist() {
        sessionGoalChecklistController?.reset()
        sessionGoalChecklistSnapshot = sessionGoalChecklistController?.snapshot
        lastSessionGoalChecklistError = sessionGoalChecklistController?.lastError
    }

    @discardableResult
    public func setScoreTarget(_ newTarget: Int) -> Bool {
        guard let scoreTargetAlertController else {
            return false
        }
        let didUpdate = scoreTargetAlertController.setTargetScore(newTarget)
        if didUpdate && rootState.currentScore >= newTarget {
            _ = scoreTargetAlertController.evaluateScore(rootState.currentScore)
        }
        scoreTargetAlertSnapshot = scoreTargetAlertController.snapshot
        lastScoreTargetAlertError = scoreTargetAlertController.lastError
        return didUpdate
    }

    @discardableResult
    public func dismissScoreTargetAlert() -> Bool {
        let didDismiss = scoreTargetAlertController?.dismissAlert() ?? false
        scoreTargetAlertSnapshot = scoreTargetAlertController?.snapshot
        lastScoreTargetAlertError = scoreTargetAlertController?.lastError
        return didDismiss
    }

    public func resetScoreTargetAlert() {
        scoreTargetAlertController?.reset()
        scoreTargetAlertSnapshot = scoreTargetAlertController?.snapshot
        lastScoreTargetAlertError = scoreTargetAlertController?.lastError
    }

    @discardableResult
    public func dismissComboBonusBanner() -> Bool {
        let didDismiss = comboBonusBannerController?.dismissBanner() ?? false
        comboBonusBannerSnapshot = comboBonusBannerController?.snapshot
        lastComboBonusBannerError = comboBonusBannerController?.lastError
        return didDismiss
    }

    public func resetComboBonusBanner() {
        comboBonusBannerController?.reset()
        comboBonusBannerSnapshot = comboBonusBannerController?.snapshot
        lastComboBonusBannerError = comboBonusBannerController?.lastError
    }

    @discardableResult
    public func applyDailyStreakFreeze(dateKey: String) -> Bool {
        let didApply = dailyStreakFreezeController?.applyFreeze(dateKey: dateKey) ?? false
        dailyStreakFreezeSnapshot = dailyStreakFreezeController?.snapshot
        lastDailyStreakFreezeError = dailyStreakFreezeController?.lastError
        return didApply
    }

    @discardableResult
    public func grantDailyStreakFreezeCharge() -> Bool {
        let didGrant = dailyStreakFreezeController?.grantCharge() ?? false
        dailyStreakFreezeSnapshot = dailyStreakFreezeController?.snapshot
        lastDailyStreakFreezeError = dailyStreakFreezeController?.lastError
        return didGrant
    }

    public func resetDailyStreakFreeze() {
        dailyStreakFreezeController?.reset()
        dailyStreakFreezeSnapshot = dailyStreakFreezeController?.snapshot
        lastDailyStreakFreezeError = dailyStreakFreezeController?.lastError
    }

    @discardableResult
    public func toggleFavoriteTileTheme(_ themeID: String) -> Bool {
        let didToggle = tileThemeFavoritesController?.toggleFavorite(themeID) ?? false
        tileThemeFavoritesSnapshot = tileThemeFavoritesController?.snapshot
        lastTileThemeFavoritesError = tileThemeFavoritesController?.lastError
        return didToggle
    }

    @discardableResult
    public func pinFavoriteTileTheme(_ themeID: String) -> Bool {
        let didPin = tileThemeFavoritesController?.pinTheme(themeID) ?? false
        tileThemeFavoritesSnapshot = tileThemeFavoritesController?.snapshot
        lastTileThemeFavoritesError = tileThemeFavoritesController?.lastError
        return didPin
    }

    public func resetTileThemeFavorites() {
        tileThemeFavoritesController?.reset()
        tileThemeFavoritesSnapshot = tileThemeFavoritesController?.snapshot
        lastTileThemeFavoritesError = tileThemeFavoritesController?.lastError
    }

    @discardableResult
    public func setMilestoneAudioCueEnabled(_ isEnabled: Bool) -> Bool {
        let didUpdate = milestoneAudioCuePreferencesController?.setEnabled(isEnabled) ?? false
        milestoneAudioCuePreferencesSnapshot = milestoneAudioCuePreferencesController?.snapshot
        lastMilestoneAudioCuePreferencesError = milestoneAudioCuePreferencesController?.lastError
        return didUpdate
    }

    @discardableResult
    public func selectMilestoneAudioCueStyle(_ style: MilestoneAudioCueStyle) -> Bool {
        let didSelect = milestoneAudioCuePreferencesController?.selectCueStyle(style) ?? false
        milestoneAudioCuePreferencesSnapshot = milestoneAudioCuePreferencesController?.snapshot
        lastMilestoneAudioCuePreferencesError = milestoneAudioCuePreferencesController?.lastError
        return didSelect
    }

    @discardableResult
    public func setMilestoneAudioCueMinimumTile(_ tileValue: Int) -> Bool {
        let didUpdate = milestoneAudioCuePreferencesController?.setMinimumTileValue(tileValue) ?? false
        milestoneAudioCuePreferencesSnapshot = milestoneAudioCuePreferencesController?.snapshot
        lastMilestoneAudioCuePreferencesError = milestoneAudioCuePreferencesController?.lastError
        return didUpdate
    }

    public func resetMilestoneAudioCuePreferences() {
        milestoneAudioCuePreferencesController?.reset()
        milestoneAudioCuePreferencesSnapshot = milestoneAudioCuePreferencesController?.snapshot
        lastMilestoneAudioCuePreferencesError = milestoneAudioCuePreferencesController?.lastError
    }

    @discardableResult
    public func setBoardRotationHintEnabled(_ isEnabled: Bool) -> Bool {
        let didUpdate = boardRotationHintController?.setEnabled(isEnabled) ?? false
        boardRotationHintSnapshot = boardRotationHintController?.snapshot
        lastBoardRotationHintError = boardRotationHintController?.lastError
        return didUpdate
    }

    @discardableResult
    public func showBoardRotationHint(direction: BoardRotationDirection? = nil) -> Bool {
        let didShow = boardRotationHintController?.showHint(direction: direction) ?? false
        boardRotationHintSnapshot = boardRotationHintController?.snapshot
        lastBoardRotationHintError = boardRotationHintController?.lastError
        return didShow
    }

    @discardableResult
    public func dismissBoardRotationHint() -> Bool {
        let didDismiss = boardRotationHintController?.dismissHint() ?? false
        boardRotationHintSnapshot = boardRotationHintController?.snapshot
        lastBoardRotationHintError = boardRotationHintController?.lastError
        return didDismiss
    }

    @discardableResult
    public func selectBoardRotationHintDirection(_ direction: BoardRotationDirection) -> Bool {
        let didSelect = boardRotationHintController?.selectDirection(direction) ?? false
        boardRotationHintSnapshot = boardRotationHintController?.snapshot
        lastBoardRotationHintError = boardRotationHintController?.lastError
        return didSelect
    }

    public func resetBoardRotationHint() {
        boardRotationHintController?.reset()
        boardRotationHintSnapshot = boardRotationHintController?.snapshot
        lastBoardRotationHintError = boardRotationHintController?.lastError
    }

    @discardableResult
    public func selectSessionTimerStyle(_ style: SessionTimerStyle) -> Bool {
        let didSelect = sessionTimerModeController?.selectStyle(style) ?? false
        sessionTimerModeSnapshot = sessionTimerModeController?.snapshot
        lastSessionTimerModeError = sessionTimerModeController?.lastError
        return didSelect
    }

    @discardableResult
    public func setSessionTimerCountdownMinutes(_ minutes: Int) -> Bool {
        let didUpdate = sessionTimerModeController?.setCountdownMinutes(minutes) ?? false
        sessionTimerModeSnapshot = sessionTimerModeController?.snapshot
        lastSessionTimerModeError = sessionTimerModeController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setSessionTimerShowSeconds(_ showSeconds: Bool) -> Bool {
        let didUpdate = sessionTimerModeController?.setShowSeconds(showSeconds) ?? false
        sessionTimerModeSnapshot = sessionTimerModeController?.snapshot
        lastSessionTimerModeError = sessionTimerModeController?.lastError
        return didUpdate
    }

    public func resetSessionTimerMode() {
        sessionTimerModeController?.reset()
        sessionTimerModeSnapshot = sessionTimerModeController?.snapshot
        lastSessionTimerModeError = sessionTimerModeController?.lastError
    }

    @discardableResult
    public func setQuickRestartGuardEnabled(_ isEnabled: Bool) -> Bool {
        let didUpdate = quickRestartGuardController?.setEnabled(isEnabled) ?? false
        quickRestartGuardSnapshot = quickRestartGuardController?.snapshot
        lastQuickRestartGuardError = quickRestartGuardController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setQuickRestartGuardMinimumScoreThreshold(_ threshold: Int) -> Bool {
        let didUpdate = quickRestartGuardController?.setMinimumScoreThreshold(threshold) ?? false
        quickRestartGuardSnapshot = quickRestartGuardController?.snapshot
        lastQuickRestartGuardError = quickRestartGuardController?.lastError
        return didUpdate
    }

    @discardableResult
    public func recordPreventedQuickRestart() -> Bool {
        let didRecord = quickRestartGuardController?.recordPreventedRestart() ?? false
        quickRestartGuardSnapshot = quickRestartGuardController?.snapshot
        lastQuickRestartGuardError = quickRestartGuardController?.lastError
        return didRecord
    }

    public func resetQuickRestartGuard() {
        quickRestartGuardController?.reset()
        quickRestartGuardSnapshot = quickRestartGuardController?.snapshot
        lastQuickRestartGuardError = quickRestartGuardController?.lastError
    }

    @discardableResult
    public func setMergeChainGoalEnabled(_ isEnabled: Bool) -> Bool {
        let didUpdate = mergeChainGoalController?.setEnabled(isEnabled) ?? false
        mergeChainGoalSnapshot = mergeChainGoalController?.snapshot
        lastMergeChainGoalError = mergeChainGoalController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setMergeChainGoalTarget(_ target: Int) -> Bool {
        let didUpdate = mergeChainGoalController?.setTargetChainLength(target) ?? false
        mergeChainGoalSnapshot = mergeChainGoalController?.snapshot
        lastMergeChainGoalError = mergeChainGoalController?.lastError
        return didUpdate
    }

    @discardableResult
    public func recordMergeChain(_ length: Int) -> Bool {
        let didRecord = mergeChainGoalController?.recordChain(length) ?? false
        mergeChainGoalSnapshot = mergeChainGoalController?.snapshot
        lastMergeChainGoalError = mergeChainGoalController?.lastError
        return didRecord
    }

    @discardableResult
    public func resetMergeChainSessionProgress() -> Bool {
        let didReset = mergeChainGoalController?.resetSessionProgress() ?? false
        mergeChainGoalSnapshot = mergeChainGoalController?.snapshot
        lastMergeChainGoalError = mergeChainGoalController?.lastError
        return didReset
    }

    public func resetMergeChainGoal() {
        mergeChainGoalController?.reset()
        mergeChainGoalSnapshot = mergeChainGoalController?.snapshot
        lastMergeChainGoalError = mergeChainGoalController?.lastError
    }

    @discardableResult
    public func selectBoardContrastLevel(_ level: BoardContrastLevel) -> Bool {
        let didSelect = boardContrastPresetController?.selectLevel(level) ?? false
        boardContrastPresetSnapshot = boardContrastPresetController?.snapshot
        lastBoardContrastPresetError = boardContrastPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardContrastBoldTileLabels(_ bold: Bool) -> Bool {
        let didUpdate = boardContrastPresetController?.setBoldTileLabels(bold) ?? false
        boardContrastPresetSnapshot = boardContrastPresetController?.snapshot
        lastBoardContrastPresetError = boardContrastPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardContrastOutlineEmptyCells(_ outline: Bool) -> Bool {
        let didUpdate = boardContrastPresetController?.setOutlineEmptyCells(outline) ?? false
        boardContrastPresetSnapshot = boardContrastPresetController?.snapshot
        lastBoardContrastPresetError = boardContrastPresetController?.lastError
        return didUpdate
    }

    public func resetBoardContrastPreset() {
        boardContrastPresetController?.reset()
        boardContrastPresetSnapshot = boardContrastPresetController?.snapshot
        lastBoardContrastPresetError = boardContrastPresetController?.lastError
    }

    @discardableResult
    public func selectTouchTargetSizeOption(_ option: TouchTargetSizeOption) -> Bool {
        let didSelect = touchTargetSizePreferenceController?.selectSizeOption(option) ?? false
        touchTargetSizePreferenceSnapshot = touchTargetSizePreferenceController?.snapshot
        lastTouchTargetSizePreferenceError = touchTargetSizePreferenceController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTouchTargetExpandSwipeMargins(_ expand: Bool) -> Bool {
        let didUpdate = touchTargetSizePreferenceController?.setExpandSwipeMargins(expand) ?? false
        touchTargetSizePreferenceSnapshot = touchTargetSizePreferenceController?.snapshot
        lastTouchTargetSizePreferenceError = touchTargetSizePreferenceController?.lastError
        return didUpdate
    }

    public func resetTouchTargetSizePreference() {
        touchTargetSizePreferenceController?.reset()
        touchTargetSizePreferenceSnapshot = touchTargetSizePreferenceController?.snapshot
        lastTouchTargetSizePreferenceError = touchTargetSizePreferenceController?.lastError
    }

    @discardableResult
    public func selectScorePopupStyle(_ style: ScorePopupStyleOption) -> Bool {
        let didSelect = scorePopupStyleController?.selectStyle(style) ?? false
        scorePopupStyleSnapshot = scorePopupStyleController?.snapshot
        lastScorePopupStyleError = scorePopupStyleController?.lastError
        return didSelect
    }

    @discardableResult
    public func setScorePopupMinimumPoints(_ points: Int) -> Bool {
        let didUpdate = scorePopupStyleController?.setMinimumPointsToShow(points) ?? false
        scorePopupStyleSnapshot = scorePopupStyleController?.snapshot
        lastScorePopupStyleError = scorePopupStyleController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setScorePopupShowPlusSign(_ show: Bool) -> Bool {
        let didUpdate = scorePopupStyleController?.setShowPlusSign(show) ?? false
        scorePopupStyleSnapshot = scorePopupStyleController?.snapshot
        lastScorePopupStyleError = scorePopupStyleController?.lastError
        return didUpdate
    }

    public func resetScorePopupStyle() {
        scorePopupStyleController?.reset()
        scorePopupStyleSnapshot = scorePopupStyleController?.snapshot
        lastScorePopupStyleError = scorePopupStyleController?.lastError
    }

    @discardableResult
    public func selectAutoSaveInterval(_ interval: AutoSaveIntervalOption) -> Bool {
        let didSelect = autoSaveIntervalPreferenceController?.selectInterval(interval) ?? false
        autoSaveIntervalPreferenceSnapshot = autoSaveIntervalPreferenceController?.snapshot
        lastAutoSaveIntervalPreferenceError = autoSaveIntervalPreferenceController?.lastError
        return didSelect
    }

    @discardableResult
    public func setAutoSaveOnBackground(_ enabled: Bool) -> Bool {
        let didUpdate = autoSaveIntervalPreferenceController?.setSaveOnBackground(enabled) ?? false
        autoSaveIntervalPreferenceSnapshot = autoSaveIntervalPreferenceController?.snapshot
        lastAutoSaveIntervalPreferenceError = autoSaveIntervalPreferenceController?.lastError
        return didUpdate
    }

    public func resetAutoSaveIntervalPreference() {
        autoSaveIntervalPreferenceController?.reset()
        autoSaveIntervalPreferenceSnapshot = autoSaveIntervalPreferenceController?.snapshot
        lastAutoSaveIntervalPreferenceError = autoSaveIntervalPreferenceController?.lastError
    }

    @discardableResult
    public func selectKeyboardShortcutHintLayout(_ layout: KeyboardShortcutHintLayout) -> Bool {
        let didSelect = keyboardShortcutHintBannerController?.selectLayout(layout) ?? false
        keyboardShortcutHintBannerSnapshot = keyboardShortcutHintBannerController?.snapshot
        lastKeyboardShortcutHintBannerError = keyboardShortcutHintBannerController?.lastError
        return didSelect
    }

    @discardableResult
    public func dismissKeyboardShortcutHintBanner() -> Bool {
        let didDismiss = keyboardShortcutHintBannerController?.dismiss() ?? false
        keyboardShortcutHintBannerSnapshot = keyboardShortcutHintBannerController?.snapshot
        lastKeyboardShortcutHintBannerError = keyboardShortcutHintBannerController?.lastError
        return didDismiss
    }

    @discardableResult
    public func showKeyboardShortcutHintBanner() -> Bool {
        let didShow = keyboardShortcutHintBannerController?.show() ?? false
        keyboardShortcutHintBannerSnapshot = keyboardShortcutHintBannerController?.snapshot
        lastKeyboardShortcutHintBannerError = keyboardShortcutHintBannerController?.lastError
        return didShow
    }

    public func resetKeyboardShortcutHintBanner() {
        keyboardShortcutHintBannerController?.reset()
        keyboardShortcutHintBannerSnapshot = keyboardShortcutHintBannerController?.snapshot
        lastKeyboardShortcutHintBannerError = keyboardShortcutHintBannerController?.lastError
    }

    @discardableResult
    public func setIdleReminderBannerEnabled(_ isEnabled: Bool) -> Bool {
        let didUpdate = idleReminderBannerController?.setEnabled(isEnabled) ?? false
        idleReminderBannerSnapshot = idleReminderBannerController?.snapshot
        lastIdleReminderBannerError = idleReminderBannerController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setIdleReminderBannerDelaySeconds(_ seconds: Int) -> Bool {
        let didUpdate = idleReminderBannerController?.setDelaySeconds(seconds) ?? false
        idleReminderBannerSnapshot = idleReminderBannerController?.snapshot
        lastIdleReminderBannerError = idleReminderBannerController?.lastError
        return didUpdate
    }

    @discardableResult
    public func recordIdleReminderBannerShown() -> Bool {
        let didRecord = idleReminderBannerController?.recordReminderShown() ?? false
        idleReminderBannerSnapshot = idleReminderBannerController?.snapshot
        lastIdleReminderBannerError = idleReminderBannerController?.lastError
        return didRecord
    }

    public func resetIdleReminderBanner() {
        idleReminderBannerController?.reset()
        idleReminderBannerSnapshot = idleReminderBannerController?.snapshot
        lastIdleReminderBannerError = idleReminderBannerController?.lastError
    }

    @discardableResult
    public func selectTileSpawnAnimationStyle(_ style: TileSpawnAnimationStyle) -> Bool {
        let didSelect = tileSpawnAnimationPresetController?.selectStyle(style) ?? false
        tileSpawnAnimationPresetSnapshot = tileSpawnAnimationPresetController?.snapshot
        lastTileSpawnAnimationPresetError = tileSpawnAnimationPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func selectTileSpawnAnimationDurationMilliseconds(_ duration: Int) -> Bool {
        let didSelect = tileSpawnAnimationPresetController?.selectDurationMilliseconds(duration) ?? false
        tileSpawnAnimationPresetSnapshot = tileSpawnAnimationPresetController?.snapshot
        lastTileSpawnAnimationPresetError = tileSpawnAnimationPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileSpawnAnimationReduceMotionOverride(_ enabled: Bool) -> Bool {
        let didUpdate = tileSpawnAnimationPresetController?.setReduceMotionOverride(enabled) ?? false
        tileSpawnAnimationPresetSnapshot = tileSpawnAnimationPresetController?.snapshot
        lastTileSpawnAnimationPresetError = tileSpawnAnimationPresetController?.lastError
        return didUpdate
    }

    public func resetTileSpawnAnimationPreset() {
        tileSpawnAnimationPresetController?.reset()
        tileSpawnAnimationPresetSnapshot = tileSpawnAnimationPresetController?.snapshot
        lastTileSpawnAnimationPresetError = tileSpawnAnimationPresetController?.lastError
    }

    @discardableResult
    public func setUndoConfirmGuardEnabled(_ enabled: Bool) -> Bool {
        let didUpdate = undoConfirmGuardController?.setEnabled(enabled) ?? false
        undoConfirmGuardSnapshot = undoConfirmGuardController?.snapshot
        lastUndoConfirmGuardError = undoConfirmGuardController?.lastError
        return didUpdate
    }

    @discardableResult
    public func selectUndoConfirmGuardThreshold(_ threshold: Int) -> Bool {
        let didSelect = undoConfirmGuardController?.selectMinimumScoreThreshold(threshold) ?? false
        undoConfirmGuardSnapshot = undoConfirmGuardController?.snapshot
        lastUndoConfirmGuardError = undoConfirmGuardController?.lastError
        return didSelect
    }

    @discardableResult
    public func setUndoConfirmGuardConfirmEvenOnFirstUndo(_ confirm: Bool) -> Bool {
        let didUpdate = undoConfirmGuardController?.setConfirmEvenOnFirstUndo(confirm) ?? false
        undoConfirmGuardSnapshot = undoConfirmGuardController?.snapshot
        lastUndoConfirmGuardError = undoConfirmGuardController?.lastError
        return didUpdate
    }

    public func shouldConfirmUndo(currentScore: Int, undoCountInGame: Int = 0) -> Bool {
        undoConfirmGuardController?.shouldConfirmUndo(currentScore: currentScore, undoCountInGame: undoCountInGame) ?? false
    }

    public func resetUndoConfirmGuard() {
        undoConfirmGuardController?.reset()
        undoConfirmGuardSnapshot = undoConfirmGuardController?.snapshot
        lastUndoConfirmGuardError = undoConfirmGuardController?.lastError
    }

    @discardableResult
    public func selectGridLineOpacityLevel(_ level: GridLineOpacityLevel) -> Bool {
        let didSelect = gridLineOpacityPresetController?.selectLevel(level) ?? false
        gridLineOpacityPresetSnapshot = gridLineOpacityPresetController?.snapshot
        lastGridLineOpacityPresetError = gridLineOpacityPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setGridLineCornerGuideDots(_ show: Bool) -> Bool {
        let didUpdate = gridLineOpacityPresetController?.setShowCornerGuideDots(show) ?? false
        gridLineOpacityPresetSnapshot = gridLineOpacityPresetController?.snapshot
        lastGridLineOpacityPresetError = gridLineOpacityPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setGridLineThickerOuterBorder(_ thicker: Bool) -> Bool {
        let didUpdate = gridLineOpacityPresetController?.setThickerOuterBorder(thicker) ?? false
        gridLineOpacityPresetSnapshot = gridLineOpacityPresetController?.snapshot
        lastGridLineOpacityPresetError = gridLineOpacityPresetController?.lastError
        return didUpdate
    }

    public func resetGridLineOpacityPreset() {
        gridLineOpacityPresetController?.reset()
        gridLineOpacityPresetSnapshot = gridLineOpacityPresetController?.snapshot
        lastGridLineOpacityPresetError = gridLineOpacityPresetController?.lastError
    }

    @discardableResult
    public func selectMovePreviewIntensity(_ intensity: MovePreviewIntensity) -> Bool {
        let didSelect = movePreviewHighlightController?.selectIntensity(intensity) ?? false
        movePreviewHighlightSnapshot = movePreviewHighlightController?.snapshot
        lastMovePreviewHighlightError = movePreviewHighlightController?.lastError
        return didSelect
    }

    @discardableResult
    public func setMovePreviewHighlightMergeTargets(_ enabled: Bool) -> Bool {
        let didUpdate = movePreviewHighlightController?.setHighlightMergeTargets(enabled) ?? false
        movePreviewHighlightSnapshot = movePreviewHighlightController?.snapshot
        lastMovePreviewHighlightError = movePreviewHighlightController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setMovePreviewHighlightEmptyDestinations(_ enabled: Bool) -> Bool {
        let didUpdate = movePreviewHighlightController?.setHighlightEmptyDestinations(enabled) ?? false
        movePreviewHighlightSnapshot = movePreviewHighlightController?.snapshot
        lastMovePreviewHighlightError = movePreviewHighlightController?.lastError
        return didUpdate
    }

    public func resetMovePreviewHighlight() {
        movePreviewHighlightController?.reset()
        movePreviewHighlightSnapshot = movePreviewHighlightController?.snapshot
        lastMovePreviewHighlightError = movePreviewHighlightController?.lastError
    }

    @discardableResult
    public func selectCornerBadgeVariant(_ variant: CornerBadgeVariant) -> Bool {
        let didSelect = cornerBadgeStyleController?.selectVariant(variant) ?? false
        cornerBadgeStyleSnapshot = cornerBadgeStyleController?.snapshot
        lastCornerBadgeStyleError = cornerBadgeStyleController?.lastError
        return didSelect
    }

    @discardableResult
    public func setCornerBadgeShowMultiplierText(_ show: Bool) -> Bool {
        let didUpdate = cornerBadgeStyleController?.setShowMultiplierText(show) ?? false
        cornerBadgeStyleSnapshot = cornerBadgeStyleController?.snapshot
        lastCornerBadgeStyleError = cornerBadgeStyleController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setCornerBadgePulseOnNewBest(_ enabled: Bool) -> Bool {
        let didUpdate = cornerBadgeStyleController?.setPulseOnNewBest(enabled) ?? false
        cornerBadgeStyleSnapshot = cornerBadgeStyleController?.snapshot
        lastCornerBadgeStyleError = cornerBadgeStyleController?.lastError
        return didUpdate
    }

    public func resetCornerBadgeStyle() {
        cornerBadgeStyleController?.reset()
        cornerBadgeStyleSnapshot = cornerBadgeStyleController?.snapshot
        lastCornerBadgeStyleError = cornerBadgeStyleController?.lastError
    }

    @discardableResult
    public func selectHapticPatternProfile(_ profile: HapticPatternProfile) -> Bool {
        let didSelect = hapticPatternPresetController?.selectProfile(profile) ?? false
        hapticPatternPresetSnapshot = hapticPatternPresetController?.snapshot
        lastHapticPatternPresetError = hapticPatternPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setHapticPatternVibrateOnMerge(_ enabled: Bool) -> Bool {
        let didUpdate = hapticPatternPresetController?.setVibrateOnMerge(enabled) ?? false
        hapticPatternPresetSnapshot = hapticPatternPresetController?.snapshot
        lastHapticPatternPresetError = hapticPatternPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setHapticPatternVibrateOnBoundaryBump(_ enabled: Bool) -> Bool {
        let didUpdate = hapticPatternPresetController?.setVibrateOnBoundaryBump(enabled) ?? false
        hapticPatternPresetSnapshot = hapticPatternPresetController?.snapshot
        lastHapticPatternPresetError = hapticPatternPresetController?.lastError
        return didUpdate
    }

    public func resetHapticPatternPreset() {
        hapticPatternPresetController?.reset()
        hapticPatternPresetSnapshot = hapticPatternPresetController?.snapshot
        lastHapticPatternPresetError = hapticPatternPresetController?.lastError
    }

    @discardableResult
    public func selectHighScoreBannerVariant(_ variant: HighScoreBannerVariant) -> Bool {
        let didSelect = highScoreBannerStyleController?.selectVariant(variant) ?? false
        highScoreBannerStyleSnapshot = highScoreBannerStyleController?.snapshot
        lastHighScoreBannerStyleError = highScoreBannerStyleController?.lastError
        return didSelect
    }

    @discardableResult
    public func setHighScoreBannerShowDeltaPoints(_ show: Bool) -> Bool {
        let didUpdate = highScoreBannerStyleController?.setShowDeltaPoints(show) ?? false
        highScoreBannerStyleSnapshot = highScoreBannerStyleController?.snapshot
        lastHighScoreBannerStyleError = highScoreBannerStyleController?.lastError
        return didUpdate
    }

    @discardableResult
    public func selectHighScoreBannerAutoDismissSeconds(_ seconds: Int) -> Bool {
        let didSelect = highScoreBannerStyleController?.selectAutoDismissSeconds(seconds) ?? false
        highScoreBannerStyleSnapshot = highScoreBannerStyleController?.snapshot
        lastHighScoreBannerStyleError = highScoreBannerStyleController?.lastError
        return didSelect
    }

    public func resetHighScoreBannerStyle() {
        highScoreBannerStyleController?.reset()
        highScoreBannerStyleSnapshot = highScoreBannerStyleController?.snapshot
        lastHighScoreBannerStyleError = highScoreBannerStyleController?.lastError
    }

    @discardableResult
    public func selectGestureDeadzoneDistancePoints(_ distance: Int) -> Bool {
        let didSelect = gestureDeadzonePresetController?.selectMinimumDistancePoints(distance) ?? false
        gestureDeadzonePresetSnapshot = gestureDeadzonePresetController?.snapshot
        lastGestureDeadzonePresetError = gestureDeadzonePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setGestureDeadzoneDirectionalLock(_ required: Bool) -> Bool {
        let didUpdate = gestureDeadzonePresetController?.setRequireDirectionalLock(required) ?? false
        gestureDeadzonePresetSnapshot = gestureDeadzonePresetController?.snapshot
        lastGestureDeadzonePresetError = gestureDeadzonePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setGestureDeadzoneIgnoreEdgeSwipes(_ ignore: Bool) -> Bool {
        let didUpdate = gestureDeadzonePresetController?.setIgnoreEdgeSwipes(ignore) ?? false
        gestureDeadzonePresetSnapshot = gestureDeadzonePresetController?.snapshot
        lastGestureDeadzonePresetError = gestureDeadzonePresetController?.lastError
        return didUpdate
    }

    public func shouldAcceptSwipe(deltaX: Double, deltaY: Double, startedNearEdge: Bool = false) -> Bool {
        gestureDeadzonePresetController?.shouldAcceptSwipe(deltaX: deltaX, deltaY: deltaY, startedNearEdge: startedNearEdge) ?? true
    }

    public func resetGestureDeadzonePreset() {
        gestureDeadzonePresetController?.reset()
        gestureDeadzonePresetSnapshot = gestureDeadzonePresetController?.snapshot
        lastGestureDeadzonePresetError = gestureDeadzonePresetController?.lastError
    }

    @discardableResult
    public func selectComboGlowMode(_ mode: ComboGlowMode) -> Bool {
        let didSelect = comboGlowStyleController?.selectMode(mode) ?? false
        comboGlowStyleSnapshot = comboGlowStyleController?.snapshot
        lastComboGlowStyleError = comboGlowStyleController?.lastError
        return didSelect
    }

    @discardableResult
    public func selectComboGlowMinimumComboCount(_ count: Int) -> Bool {
        let didSelect = comboGlowStyleController?.selectMinimumComboCount(count) ?? false
        comboGlowStyleSnapshot = comboGlowStyleController?.snapshot
        lastComboGlowStyleError = comboGlowStyleController?.lastError
        return didSelect
    }

    @discardableResult
    public func setComboGlowPulseWithSound(_ enabled: Bool) -> Bool {
        let didUpdate = comboGlowStyleController?.setPulseWithSound(enabled) ?? false
        comboGlowStyleSnapshot = comboGlowStyleController?.snapshot
        lastComboGlowStyleError = comboGlowStyleController?.lastError
        return didUpdate
    }

    public func shouldGlow(forComboCount comboCount: Int) -> Bool {
        comboGlowStyleController?.shouldGlow(forComboCount: comboCount) ?? false
    }

    public func resetComboGlowStyle() {
        comboGlowStyleController?.reset()
        comboGlowStyleSnapshot = comboGlowStyleController?.snapshot
        lastComboGlowStyleError = comboGlowStyleController?.lastError
    }

    @discardableResult
    public func selectPauseOverlayBackdrop(_ backdrop: PauseOverlayBackdrop) -> Bool {
        let didSelect = pauseOverlayStyleController?.selectBackdrop(backdrop) ?? false
        pauseOverlayStyleSnapshot = pauseOverlayStyleController?.snapshot
        lastPauseOverlayStyleError = pauseOverlayStyleController?.lastError
        return didSelect
    }

    @discardableResult
    public func setPauseOverlayHideBoardTiles(_ hide: Bool) -> Bool {
        let didUpdate = pauseOverlayStyleController?.setHideBoardTiles(hide) ?? false
        pauseOverlayStyleSnapshot = pauseOverlayStyleController?.snapshot
        lastPauseOverlayStyleError = pauseOverlayStyleController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setPauseOverlayShowSessionSummary(_ show: Bool) -> Bool {
        let didUpdate = pauseOverlayStyleController?.setShowSessionSummary(show) ?? false
        pauseOverlayStyleSnapshot = pauseOverlayStyleController?.snapshot
        lastPauseOverlayStyleError = pauseOverlayStyleController?.lastError
        return didUpdate
    }

    public func resetPauseOverlayStyle() {
        pauseOverlayStyleController?.reset()
        pauseOverlayStyleSnapshot = pauseOverlayStyleController?.snapshot
        lastPauseOverlayStyleError = pauseOverlayStyleController?.lastError
    }

    @discardableResult
    public func selectMoveHistoryLayoutMode(_ mode: MoveHistoryLayoutMode) -> Bool {
        let didSelect = moveHistoryDensityController?.selectLayoutMode(mode) ?? false
        moveHistoryDensitySnapshot = moveHistoryDensityController?.snapshot
        lastMoveHistoryDensityError = moveHistoryDensityController?.lastError
        return didSelect
    }

    @discardableResult
    public func selectMoveHistoryMaxVisibleEntries(_ count: Int) -> Bool {
        let didSelect = moveHistoryDensityController?.selectMaxVisibleEntries(count) ?? false
        moveHistoryDensitySnapshot = moveHistoryDensityController?.snapshot
        lastMoveHistoryDensityError = moveHistoryDensityController?.lastError
        return didSelect
    }

    @discardableResult
    public func setMoveHistoryShowDirectionArrows(_ show: Bool) -> Bool {
        let didUpdate = moveHistoryDensityController?.setShowDirectionArrows(show) ?? false
        moveHistoryDensitySnapshot = moveHistoryDensityController?.snapshot
        lastMoveHistoryDensityError = moveHistoryDensityController?.lastError
        return didUpdate
    }

    public func resetMoveHistoryDensity() {
        moveHistoryDensityController?.reset()
        moveHistoryDensitySnapshot = moveHistoryDensityController?.snapshot
        lastMoveHistoryDensityError = moveHistoryDensityController?.lastError
    }

    @discardableResult
    public func selectTileShadowLevel(_ level: TileShadowLevel) -> Bool {
        let didSelect = tileShadowDepthController?.selectLevel(level) ?? false
        tileShadowDepthSnapshot = tileShadowDepthController?.snapshot
        lastTileShadowDepthError = tileShadowDepthController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileShadowBoostHighValueTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileShadowDepthController?.setBoostHighValueTiles(enabled) ?? false
        tileShadowDepthSnapshot = tileShadowDepthController?.snapshot
        lastTileShadowDepthError = tileShadowDepthController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileShadowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileShadowDepthController?.setSoftenInDarkMode(enabled) ?? false
        tileShadowDepthSnapshot = tileShadowDepthController?.snapshot
        lastTileShadowDepthError = tileShadowDepthController?.lastError
        return didUpdate
    }

    public func resetTileShadowDepth() {
        tileShadowDepthController?.reset()
        tileShadowDepthSnapshot = tileShadowDepthController?.snapshot
        lastTileShadowDepthError = tileShadowDepthController?.lastError
    }

    @discardableResult
    public func selectBoardPaddingOption(_ option: BoardPaddingOption) -> Bool {
        let didSelect = boardPaddingPresetController?.selectOption(option) ?? false
        boardPaddingPresetSnapshot = boardPaddingPresetController?.snapshot
        lastBoardPaddingPresetError = boardPaddingPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardPaddingCenterVertically(_ centered: Bool) -> Bool {
        let didUpdate = boardPaddingPresetController?.setCenterVertically(centered) ?? false
        boardPaddingPresetSnapshot = boardPaddingPresetController?.snapshot
        lastBoardPaddingPresetError = boardPaddingPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardPaddingCompactInLandscape(_ compact: Bool) -> Bool {
        let didUpdate = boardPaddingPresetController?.setCompactInLandscape(compact) ?? false
        boardPaddingPresetSnapshot = boardPaddingPresetController?.snapshot
        lastBoardPaddingPresetError = boardPaddingPresetController?.lastError
        return didUpdate
    }

    public func resetBoardPaddingPreset() {
        boardPaddingPresetController?.reset()
        boardPaddingPresetSnapshot = boardPaddingPresetController?.snapshot
        lastBoardPaddingPresetError = boardPaddingPresetController?.lastError
    }

    @discardableResult
    public func selectTileCornerRadiusOption(_ option: TileCornerRadiusOption) -> Bool {
        let didSelect = tileCornerRadiusPresetController?.selectOption(option) ?? false
        tileCornerRadiusPresetSnapshot = tileCornerRadiusPresetController?.snapshot
        lastTileCornerRadiusPresetError = tileCornerRadiusPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileCornerRadiusScaleWithTileSize(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerRadiusPresetController?.setScaleWithTileSize(enabled) ?? false
        tileCornerRadiusPresetSnapshot = tileCornerRadiusPresetController?.snapshot
        lastTileCornerRadiusPresetError = tileCornerRadiusPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileCornerRadiusMatchBoardCorner(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerRadiusPresetController?.setMatchBoardCorner(enabled) ?? false
        tileCornerRadiusPresetSnapshot = tileCornerRadiusPresetController?.snapshot
        lastTileCornerRadiusPresetError = tileCornerRadiusPresetController?.lastError
        return didUpdate
    }

    public func resetTileCornerRadiusPreset() {
        tileCornerRadiusPresetController?.reset()
        tileCornerRadiusPresetSnapshot = tileCornerRadiusPresetController?.snapshot
        lastTileCornerRadiusPresetError = tileCornerRadiusPresetController?.lastError
    }

    @discardableResult
    public func selectBoardBackgroundTexture(_ texture: BoardBackgroundTexture) -> Bool {
        let didSelect = boardBackgroundTexturePresetController?.selectTexture(texture) ?? false
        boardBackgroundTexturePresetSnapshot = boardBackgroundTexturePresetController?.snapshot
        lastBoardBackgroundTexturePresetError = boardBackgroundTexturePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardBackgroundHighContrastSoftening(_ enabled: Bool) -> Bool {
        let didUpdate = boardBackgroundTexturePresetController?.setHighContrastSoftening(enabled) ?? false
        boardBackgroundTexturePresetSnapshot = boardBackgroundTexturePresetController?.snapshot
        lastBoardBackgroundTexturePresetError = boardBackgroundTexturePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardBackgroundMatchSystemAppearance(_ enabled: Bool) -> Bool {
        let didUpdate = boardBackgroundTexturePresetController?.setMatchSystemAppearance(enabled) ?? false
        boardBackgroundTexturePresetSnapshot = boardBackgroundTexturePresetController?.snapshot
        lastBoardBackgroundTexturePresetError = boardBackgroundTexturePresetController?.lastError
        return didUpdate
    }

    public func resetBoardBackgroundTexturePreset() {
        boardBackgroundTexturePresetController?.reset()
        boardBackgroundTexturePresetSnapshot = boardBackgroundTexturePresetController?.snapshot
        lastBoardBackgroundTexturePresetError = boardBackgroundTexturePresetController?.lastError
    }

    @discardableResult
    public func selectMoveSoundPitchScale(_ scale: MoveSoundPitchScale) -> Bool {
        let didSelect = moveSoundPitchPresetController?.selectScale(scale) ?? false
        moveSoundPitchPresetSnapshot = moveSoundPitchPresetController?.snapshot
        lastMoveSoundPitchPresetError = moveSoundPitchPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setMoveSoundPitchScaleWithCombo(_ enabled: Bool) -> Bool {
        let didUpdate = moveSoundPitchPresetController?.setScaleWithCombo(enabled) ?? false
        moveSoundPitchPresetSnapshot = moveSoundPitchPresetController?.snapshot
        lastMoveSoundPitchPresetError = moveSoundPitchPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setMoveSoundPitchRespectSilentMode(_ enabled: Bool) -> Bool {
        let didUpdate = moveSoundPitchPresetController?.setRespectSilentMode(enabled) ?? false
        moveSoundPitchPresetSnapshot = moveSoundPitchPresetController?.snapshot
        lastMoveSoundPitchPresetError = moveSoundPitchPresetController?.lastError
        return didUpdate
    }

    public func resetMoveSoundPitchPreset() {
        moveSoundPitchPresetController?.reset()
        moveSoundPitchPresetSnapshot = moveSoundPitchPresetController?.snapshot
        lastMoveSoundPitchPresetError = moveSoundPitchPresetController?.lastError
    }

    @discardableResult
    public func selectTileFontWeight(_ weight: TileFontWeightOption) -> Bool {
        let didSelect = tileFontWeightPresetController?.selectWeight(weight) ?? false
        tileFontWeightPresetSnapshot = tileFontWeightPresetController?.snapshot
        lastTileFontWeightPresetError = tileFontWeightPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileFontWeightAutoShrinkLargeValues(_ enabled: Bool) -> Bool {
        let didUpdate = tileFontWeightPresetController?.setAutoShrinkLargeValues(enabled) ?? false
        tileFontWeightPresetSnapshot = tileFontWeightPresetController?.snapshot
        lastTileFontWeightPresetError = tileFontWeightPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileFontWeightTabularDigits(_ enabled: Bool) -> Bool {
        let didUpdate = tileFontWeightPresetController?.setTabularDigits(enabled) ?? false
        tileFontWeightPresetSnapshot = tileFontWeightPresetController?.snapshot
        lastTileFontWeightPresetError = tileFontWeightPresetController?.lastError
        return didUpdate
    }

    public func resetTileFontWeightPreset() {
        tileFontWeightPresetController?.reset()
        tileFontWeightPresetSnapshot = tileFontWeightPresetController?.snapshot
        lastTileFontWeightPresetError = tileFontWeightPresetController?.lastError
    }

    @discardableResult
    public func selectSwipeTrailStyle(_ style: SwipeTrailStyleOption) -> Bool {
        let didSelect = swipeTrailStylePresetController?.selectStyle(style) ?? false
        swipeTrailStylePresetSnapshot = swipeTrailStylePresetController?.snapshot
        lastSwipeTrailStylePresetError = swipeTrailStylePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setSwipeTrailScaleWithVelocity(_ enabled: Bool) -> Bool {
        let didUpdate = swipeTrailStylePresetController?.setScaleWithVelocity(enabled) ?? false
        swipeTrailStylePresetSnapshot = swipeTrailStylePresetController?.snapshot
        lastSwipeTrailStylePresetError = swipeTrailStylePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setSwipeTrailFadeOnRelease(_ enabled: Bool) -> Bool {
        let didUpdate = swipeTrailStylePresetController?.setFadeOnRelease(enabled) ?? false
        swipeTrailStylePresetSnapshot = swipeTrailStylePresetController?.snapshot
        lastSwipeTrailStylePresetError = swipeTrailStylePresetController?.lastError
        return didUpdate
    }

    public func resetSwipeTrailStylePreset() {
        swipeTrailStylePresetController?.reset()
        swipeTrailStylePresetSnapshot = swipeTrailStylePresetController?.snapshot
        lastSwipeTrailStylePresetError = swipeTrailStylePresetController?.lastError
    }

    @discardableResult
    public func selectBoardGlowFrameStyle(_ style: BoardGlowFrameOption) -> Bool {
        let didSelect = boardGlowFramePresetController?.selectStyle(style) ?? false
        boardGlowFramePresetSnapshot = boardGlowFramePresetController?.snapshot
        lastBoardGlowFramePresetError = boardGlowFramePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardGlowFramePulseOnCombo(_ enabled: Bool) -> Bool {
        let didUpdate = boardGlowFramePresetController?.setPulseOnCombo(enabled) ?? false
        boardGlowFramePresetSnapshot = boardGlowFramePresetController?.snapshot
        lastBoardGlowFramePresetError = boardGlowFramePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardGlowFrameDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardGlowFramePresetController?.setDimInLowPowerMode(enabled) ?? false
        boardGlowFramePresetSnapshot = boardGlowFramePresetController?.snapshot
        lastBoardGlowFramePresetError = boardGlowFramePresetController?.lastError
        return didUpdate
    }

    public func resetBoardGlowFramePreset() {
        boardGlowFramePresetController?.reset()
        boardGlowFramePresetSnapshot = boardGlowFramePresetController?.snapshot
        lastBoardGlowFramePresetError = boardGlowFramePresetController?.lastError
    }

    @discardableResult
    public func selectTilePopEffect(_ effect: TilePopEffectOption) -> Bool {
        let didSelect = tilePopEffectPresetController?.selectEffect(effect) ?? false
        tilePopEffectPresetSnapshot = tilePopEffectPresetController?.snapshot
        lastTilePopEffectPresetError = tilePopEffectPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTilePopEffectScaleWithCombo(_ enabled: Bool) -> Bool {
        let didUpdate = tilePopEffectPresetController?.setScaleWithCombo(enabled) ?? false
        tilePopEffectPresetSnapshot = tilePopEffectPresetController?.snapshot
        lastTilePopEffectPresetError = tilePopEffectPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTilePopEffectRespectReduceMotion(_ enabled: Bool) -> Bool {
        let didUpdate = tilePopEffectPresetController?.setRespectReduceMotion(enabled) ?? false
        tilePopEffectPresetSnapshot = tilePopEffectPresetController?.snapshot
        lastTilePopEffectPresetError = tilePopEffectPresetController?.lastError
        return didUpdate
    }

    public func resetTilePopEffectPreset() {
        tilePopEffectPresetController?.reset()
        tilePopEffectPresetSnapshot = tilePopEffectPresetController?.snapshot
        lastTilePopEffectPresetError = tilePopEffectPresetController?.lastError
    }

    @discardableResult
    public func selectVictoryConfettiStyle(_ style: VictoryConfettiOption) -> Bool {
        let didSelect = victoryConfettiPresetController?.selectStyle(style) ?? false
        victoryConfettiPresetSnapshot = victoryConfettiPresetController?.snapshot
        lastVictoryConfettiPresetError = victoryConfettiPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setVictoryConfettiReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = victoryConfettiPresetController?.setReduceInLowPowerMode(enabled) ?? false
        victoryConfettiPresetSnapshot = victoryConfettiPresetController?.snapshot
        lastVictoryConfettiPresetError = victoryConfettiPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setVictoryConfettiRespectReduceMotion(_ enabled: Bool) -> Bool {
        let didUpdate = victoryConfettiPresetController?.setRespectReduceMotion(enabled) ?? false
        victoryConfettiPresetSnapshot = victoryConfettiPresetController?.snapshot
        lastVictoryConfettiPresetError = victoryConfettiPresetController?.lastError
        return didUpdate
    }

    public func resetVictoryConfettiPreset() {
        victoryConfettiPresetController?.reset()
        victoryConfettiPresetSnapshot = victoryConfettiPresetController?.snapshot
        lastVictoryConfettiPresetError = victoryConfettiPresetController?.lastError
    }

    @discardableResult
    public func selectBoardGridStyle(_ style: BoardGridStyleOption) -> Bool {
        let didSelect = boardGridStylePresetController?.selectStyle(style) ?? false
        boardGridStylePresetSnapshot = boardGridStylePresetController?.snapshot
        lastBoardGridStylePresetError = boardGridStylePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardGridScaleWithBoardSize(_ enabled: Bool) -> Bool {
        let didUpdate = boardGridStylePresetController?.setScaleWithBoardSize(enabled) ?? false
        boardGridStylePresetSnapshot = boardGridStylePresetController?.snapshot
        lastBoardGridStylePresetError = boardGridStylePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardGridBoostContrastInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardGridStylePresetController?.setBoostContrastInDarkMode(enabled) ?? false
        boardGridStylePresetSnapshot = boardGridStylePresetController?.snapshot
        lastBoardGridStylePresetError = boardGridStylePresetController?.lastError
        return didUpdate
    }

    public func resetBoardGridStylePreset() {
        boardGridStylePresetController?.reset()
        boardGridStylePresetSnapshot = boardGridStylePresetController?.snapshot
        lastBoardGridStylePresetError = boardGridStylePresetController?.lastError
    }

    @discardableResult
    public func selectScoreMilestoneAlertStyle(_ style: ScoreMilestoneAlertOption) -> Bool {
        let didSelect = scoreMilestoneAlertPresetController?.selectStyle(style) ?? false
        scoreMilestoneAlertPresetSnapshot = scoreMilestoneAlertPresetController?.snapshot
        lastScoreMilestoneAlertPresetError = scoreMilestoneAlertPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setScoreMilestoneAlertRespectDoNotDisturb(_ enabled: Bool) -> Bool {
        let didUpdate = scoreMilestoneAlertPresetController?.setRespectDoNotDisturb(enabled) ?? false
        scoreMilestoneAlertPresetSnapshot = scoreMilestoneAlertPresetController?.snapshot
        lastScoreMilestoneAlertPresetError = scoreMilestoneAlertPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setScoreMilestoneAlertBoostHighContrast(_ enabled: Bool) -> Bool {
        let didUpdate = scoreMilestoneAlertPresetController?.setBoostHighContrast(enabled) ?? false
        scoreMilestoneAlertPresetSnapshot = scoreMilestoneAlertPresetController?.snapshot
        lastScoreMilestoneAlertPresetError = scoreMilestoneAlertPresetController?.lastError
        return didUpdate
    }

    public func resetScoreMilestoneAlertPreset() {
        scoreMilestoneAlertPresetController?.reset()
        scoreMilestoneAlertPresetSnapshot = scoreMilestoneAlertPresetController?.snapshot
        lastScoreMilestoneAlertPresetError = scoreMilestoneAlertPresetController?.lastError
    }

    @discardableResult
    public func selectTurnHintDelayPreset(_ preset: TurnHintDelayOption) -> Bool {
        let didSelect = turnHintDelayPresetController?.selectPreset(preset) ?? false
        turnHintDelayPresetSnapshot = turnHintDelayPresetController?.snapshot
        lastTurnHintDelayPresetError = turnHintDelayPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTurnHintDelayShortenForBeginners(_ enabled: Bool) -> Bool {
        let didUpdate = turnHintDelayPresetController?.setShortenForBeginners(enabled) ?? false
        turnHintDelayPresetSnapshot = turnHintDelayPresetController?.snapshot
        lastTurnHintDelayPresetError = turnHintDelayPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTurnHintDelayPauseWhenIdleOverLimit(_ enabled: Bool) -> Bool {
        let didUpdate = turnHintDelayPresetController?.setPauseWhenIdleOverLimit(enabled) ?? false
        turnHintDelayPresetSnapshot = turnHintDelayPresetController?.snapshot
        lastTurnHintDelayPresetError = turnHintDelayPresetController?.lastError
        return didUpdate
    }

    public func resetTurnHintDelayPreset() {
        turnHintDelayPresetController?.reset()
        turnHintDelayPresetSnapshot = turnHintDelayPresetController?.snapshot
        lastTurnHintDelayPresetError = turnHintDelayPresetController?.lastError
    }

    @discardableResult
    public func selectTileLabelFormat(_ format: TileLabelFormatOption) -> Bool {
        let didSelect = tileLabelFormatPresetController?.selectFormat(format) ?? false
        tileLabelFormatPresetSnapshot = tileLabelFormatPresetController?.snapshot
        lastTileLabelFormatPresetError = tileLabelFormatPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileLabelFormatUppercaseSuffix(_ enabled: Bool) -> Bool {
        let didUpdate = tileLabelFormatPresetController?.setUppercaseSuffix(enabled) ?? false
        tileLabelFormatPresetSnapshot = tileLabelFormatPresetController?.snapshot
        lastTileLabelFormatPresetError = tileLabelFormatPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileLabelFormatShowBasePrefix(_ enabled: Bool) -> Bool {
        let didUpdate = tileLabelFormatPresetController?.setShowBasePrefix(enabled) ?? false
        tileLabelFormatPresetSnapshot = tileLabelFormatPresetController?.snapshot
        lastTileLabelFormatPresetError = tileLabelFormatPresetController?.lastError
        return didUpdate
    }

    public func resetTileLabelFormatPreset() {
        tileLabelFormatPresetController?.reset()
        tileLabelFormatPresetSnapshot = tileLabelFormatPresetController?.snapshot
        lastTileLabelFormatPresetError = tileLabelFormatPresetController?.lastError
    }

    @discardableResult
    public func selectMergeStreakBannerStyle(_ style: MergeStreakBannerOption) -> Bool {
        let didSelect = mergeStreakBannerPresetController?.selectStyle(style) ?? false
        mergeStreakBannerPresetSnapshot = mergeStreakBannerPresetController?.snapshot
        lastMergeStreakBannerPresetError = mergeStreakBannerPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setMergeStreakBannerShowMultiplierBadge(_ enabled: Bool) -> Bool {
        let didUpdate = mergeStreakBannerPresetController?.setShowMultiplierBadge(enabled) ?? false
        mergeStreakBannerPresetSnapshot = mergeStreakBannerPresetController?.snapshot
        lastMergeStreakBannerPresetError = mergeStreakBannerPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setMergeStreakBannerKeepVisibleDuringCombo(_ enabled: Bool) -> Bool {
        let didUpdate = mergeStreakBannerPresetController?.setKeepVisibleDuringCombo(enabled) ?? false
        mergeStreakBannerPresetSnapshot = mergeStreakBannerPresetController?.snapshot
        lastMergeStreakBannerPresetError = mergeStreakBannerPresetController?.lastError
        return didUpdate
    }

    public func resetMergeStreakBannerPreset() {
        mergeStreakBannerPresetController?.reset()
        mergeStreakBannerPresetSnapshot = mergeStreakBannerPresetController?.snapshot
        lastMergeStreakBannerPresetError = mergeStreakBannerPresetController?.lastError
    }

    @discardableResult
    public func selectGameOverSummaryStyle(_ style: GameOverSummaryStyleOption) -> Bool {
        let didSelect = gameOverSummaryStylePresetController?.selectStyle(style) ?? false
        gameOverSummaryStylePresetSnapshot = gameOverSummaryStylePresetController?.snapshot
        lastGameOverSummaryStylePresetError = gameOverSummaryStylePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setGameOverSummaryBoostHighContrast(_ enabled: Bool) -> Bool {
        let didUpdate = gameOverSummaryStylePresetController?.setBoostHighContrast(enabled) ?? false
        gameOverSummaryStylePresetSnapshot = gameOverSummaryStylePresetController?.snapshot
        lastGameOverSummaryStylePresetError = gameOverSummaryStylePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setGameOverSummaryIncludeShareBadge(_ enabled: Bool) -> Bool {
        let didUpdate = gameOverSummaryStylePresetController?.setIncludeShareBadge(enabled) ?? false
        gameOverSummaryStylePresetSnapshot = gameOverSummaryStylePresetController?.snapshot
        lastGameOverSummaryStylePresetError = gameOverSummaryStylePresetController?.lastError
        return didUpdate
    }

    public func resetGameOverSummaryStylePreset() {
        gameOverSummaryStylePresetController?.reset()
        gameOverSummaryStylePresetSnapshot = gameOverSummaryStylePresetController?.snapshot
        lastGameOverSummaryStylePresetError = gameOverSummaryStylePresetController?.lastError
    }

    @discardableResult
    public func selectTileShimmerEffectStyle(_ style: TileShimmerEffectOption) -> Bool {
        let didSelect = tileShimmerEffectPresetController?.selectStyle(style) ?? false
        tileShimmerEffectPresetSnapshot = tileShimmerEffectPresetController?.snapshot
        lastTileShimmerEffectPresetError = tileShimmerEffectPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileShimmerPauseForReduceMotion(_ enabled: Bool) -> Bool {
        let didUpdate = tileShimmerEffectPresetController?.setPauseForReduceMotion(enabled) ?? false
        tileShimmerEffectPresetSnapshot = tileShimmerEffectPresetController?.snapshot
        lastTileShimmerEffectPresetError = tileShimmerEffectPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileShimmerHighlightMergedOnly(_ enabled: Bool) -> Bool {
        let didUpdate = tileShimmerEffectPresetController?.setHighlightMergedOnly(enabled) ?? false
        tileShimmerEffectPresetSnapshot = tileShimmerEffectPresetController?.snapshot
        lastTileShimmerEffectPresetError = tileShimmerEffectPresetController?.lastError
        return didUpdate
    }

    public func resetTileShimmerEffectPreset() {
        tileShimmerEffectPresetController?.reset()
        tileShimmerEffectPresetSnapshot = tileShimmerEffectPresetController?.snapshot
        lastTileShimmerEffectPresetError = tileShimmerEffectPresetController?.lastError
    }

    @discardableResult
    public func selectBoardBorderStyle(_ style: BoardBorderStyleOption) -> Bool {
        let didSelect = boardBorderStylePresetController?.selectStyle(style) ?? false
        boardBorderStylePresetSnapshot = boardBorderStylePresetController?.snapshot
        lastBoardBorderStylePresetError = boardBorderStylePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardBorderAdaptToHighContrast(_ enabled: Bool) -> Bool {
        let didUpdate = boardBorderStylePresetController?.setAdaptToHighContrast(enabled) ?? false
        boardBorderStylePresetSnapshot = boardBorderStylePresetController?.snapshot
        lastBoardBorderStylePresetError = boardBorderStylePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardBorderMatchBoardThemeTint(_ enabled: Bool) -> Bool {
        let didUpdate = boardBorderStylePresetController?.setMatchBoardThemeTint(enabled) ?? false
        boardBorderStylePresetSnapshot = boardBorderStylePresetController?.snapshot
        lastBoardBorderStylePresetError = boardBorderStylePresetController?.lastError
        return didUpdate
    }

    public func resetBoardBorderStylePreset() {
        boardBorderStylePresetController?.reset()
        boardBorderStylePresetSnapshot = boardBorderStylePresetController?.snapshot
        lastBoardBorderStylePresetError = boardBorderStylePresetController?.lastError
    }

    @discardableResult
    public func selectTileElevationShadowDepth(_ depth: TileElevationShadowOption) -> Bool {
        let didSelect = tileElevationShadowPresetController?.selectDepth(depth) ?? false
        tileElevationShadowPresetSnapshot = tileElevationShadowPresetController?.snapshot
        lastTileElevationShadowPresetError = tileElevationShadowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileElevationShadowFlattenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileElevationShadowPresetController?.setFlattenInDarkMode(enabled) ?? false
        tileElevationShadowPresetSnapshot = tileElevationShadowPresetController?.snapshot
        lastTileElevationShadowPresetError = tileElevationShadowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileElevationShadowEmphasizeHighValueTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileElevationShadowPresetController?.setEmphasizeHighValueTiles(enabled) ?? false
        tileElevationShadowPresetSnapshot = tileElevationShadowPresetController?.snapshot
        lastTileElevationShadowPresetError = tileElevationShadowPresetController?.lastError
        return didUpdate
    }

    public func resetTileElevationShadowPreset() {
        tileElevationShadowPresetController?.reset()
        tileElevationShadowPresetSnapshot = tileElevationShadowPresetController?.snapshot
        lastTileElevationShadowPresetError = tileElevationShadowPresetController?.lastError
    }

    @discardableResult
    public func selectScoreBadgeLayout(_ layout: ScoreBadgeLayoutOption) -> Bool {
        let didSelect = scoreBadgeLayoutPresetController?.selectLayout(layout) ?? false
        scoreBadgeLayoutPresetSnapshot = scoreBadgeLayoutPresetController?.snapshot
        lastScoreBadgeLayoutPresetError = scoreBadgeLayoutPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setScoreBadgeShowBestDelta(_ enabled: Bool) -> Bool {
        let didUpdate = scoreBadgeLayoutPresetController?.setShowBestDelta(enabled) ?? false
        scoreBadgeLayoutPresetSnapshot = scoreBadgeLayoutPresetController?.snapshot
        lastScoreBadgeLayoutPresetError = scoreBadgeLayoutPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setScoreBadgeAlignNumbersTrailing(_ enabled: Bool) -> Bool {
        let didUpdate = scoreBadgeLayoutPresetController?.setAlignNumbersTrailing(enabled) ?? false
        scoreBadgeLayoutPresetSnapshot = scoreBadgeLayoutPresetController?.snapshot
        lastScoreBadgeLayoutPresetError = scoreBadgeLayoutPresetController?.lastError
        return didUpdate
    }

    public func resetScoreBadgeLayoutPreset() {
        scoreBadgeLayoutPresetController?.reset()
        scoreBadgeLayoutPresetSnapshot = scoreBadgeLayoutPresetController?.snapshot
        lastScoreBadgeLayoutPresetError = scoreBadgeLayoutPresetController?.lastError
    }

    @discardableResult
    public func selectUndoButtonPlacement(_ placement: UndoButtonPlacementOption) -> Bool {
        let didSelect = undoButtonPlacementPresetController?.selectPlacement(placement) ?? false
        undoButtonPlacementPresetSnapshot = undoButtonPlacementPresetController?.snapshot
        lastUndoButtonPlacementPresetError = undoButtonPlacementPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setUndoButtonShowRemainingCountBadge(_ enabled: Bool) -> Bool {
        let didUpdate = undoButtonPlacementPresetController?.setShowRemainingCountBadge(enabled) ?? false
        undoButtonPlacementPresetSnapshot = undoButtonPlacementPresetController?.snapshot
        lastUndoButtonPlacementPresetError = undoButtonPlacementPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setUndoButtonConfirmInBottomBar(_ enabled: Bool) -> Bool {
        let didUpdate = undoButtonPlacementPresetController?.setConfirmInBottomBar(enabled) ?? false
        undoButtonPlacementPresetSnapshot = undoButtonPlacementPresetController?.snapshot
        lastUndoButtonPlacementPresetError = undoButtonPlacementPresetController?.lastError
        return didUpdate
    }

    public func resetUndoButtonPlacementPreset() {
        undoButtonPlacementPresetController?.reset()
        undoButtonPlacementPresetSnapshot = undoButtonPlacementPresetController?.snapshot
        lastUndoButtonPlacementPresetError = undoButtonPlacementPresetController?.lastError
    }

    @discardableResult
    public func selectMoveCounterStyle(_ style: MoveCounterStyleOption) -> Bool {
        let didSelect = moveCounterStylePresetController?.selectStyle(style) ?? false
        moveCounterStylePresetSnapshot = moveCounterStylePresetController?.snapshot
        lastMoveCounterStylePresetError = moveCounterStylePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setMoveCounterShowMovesPerMinute(_ enabled: Bool) -> Bool {
        let didUpdate = moveCounterStylePresetController?.setShowMovesPerMinute(enabled) ?? false
        moveCounterStylePresetSnapshot = moveCounterStylePresetController?.snapshot
        lastMoveCounterStylePresetError = moveCounterStylePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setMoveCounterHighlightLowMoves(_ enabled: Bool) -> Bool {
        let didUpdate = moveCounterStylePresetController?.setHighlightLowMoves(enabled) ?? false
        moveCounterStylePresetSnapshot = moveCounterStylePresetController?.snapshot
        lastMoveCounterStylePresetError = moveCounterStylePresetController?.lastError
        return didUpdate
    }

    public func resetMoveCounterStylePreset() {
        moveCounterStylePresetController?.reset()
        moveCounterStylePresetSnapshot = moveCounterStylePresetController?.snapshot
        lastMoveCounterStylePresetError = moveCounterStylePresetController?.lastError
    }

    @discardableResult
    public func selectBoardPaddingDensity(_ density: BoardPaddingDensityOption) -> Bool {
        let didSelect = boardPaddingDensityPresetController?.selectDensity(density) ?? false
        boardPaddingDensityPresetSnapshot = boardPaddingDensityPresetController?.snapshot
        lastBoardPaddingDensityPresetError = boardPaddingDensityPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardPaddingCompactOnSmallScreens(_ enabled: Bool) -> Bool {
        let didUpdate = boardPaddingDensityPresetController?.setCompactOnSmallScreens(enabled) ?? false
        boardPaddingDensityPresetSnapshot = boardPaddingDensityPresetController?.snapshot
        lastBoardPaddingDensityPresetError = boardPaddingDensityPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardPaddingMirrorInnerSpacing(_ enabled: Bool) -> Bool {
        let didUpdate = boardPaddingDensityPresetController?.setMirrorInnerSpacing(enabled) ?? false
        boardPaddingDensityPresetSnapshot = boardPaddingDensityPresetController?.snapshot
        lastBoardPaddingDensityPresetError = boardPaddingDensityPresetController?.lastError
        return didUpdate
    }

    public func resetBoardPaddingDensityPreset() {
        boardPaddingDensityPresetController?.reset()
        boardPaddingDensityPresetSnapshot = boardPaddingDensityPresetController?.snapshot
        lastBoardPaddingDensityPresetError = boardPaddingDensityPresetController?.lastError
    }

    @discardableResult
    public func selectBoardThemeAccent(_ accent: BoardThemeAccentOption) -> Bool {
        let didSelect = boardThemeAccentPresetController?.selectAccent(accent) ?? false
        boardThemeAccentPresetSnapshot = boardThemeAccentPresetController?.snapshot
        lastBoardThemeAccentPresetError = boardThemeAccentPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardThemeSyncButtonsWithAccent(_ enabled: Bool) -> Bool {
        let didUpdate = boardThemeAccentPresetController?.setSyncButtonsWithAccent(enabled) ?? false
        boardThemeAccentPresetSnapshot = boardThemeAccentPresetController?.snapshot
        lastBoardThemeAccentPresetError = boardThemeAccentPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardThemeBoostContrastInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardThemeAccentPresetController?.setBoostContrastInDarkMode(enabled) ?? false
        boardThemeAccentPresetSnapshot = boardThemeAccentPresetController?.snapshot
        lastBoardThemeAccentPresetError = boardThemeAccentPresetController?.lastError
        return didUpdate
    }

    public func resetBoardThemeAccentPreset() {
        boardThemeAccentPresetController?.reset()
        boardThemeAccentPresetSnapshot = boardThemeAccentPresetController?.snapshot
        lastBoardThemeAccentPresetError = boardThemeAccentPresetController?.lastError
    }

    @discardableResult
    public func selectBoardBackdropBlurStyle(_ style: BoardBackdropBlurOption) -> Bool {
        let didSelect = boardBackdropBlurPresetController?.selectStyle(style) ?? false
        boardBackdropBlurPresetSnapshot = boardBackdropBlurPresetController?.snapshot
        lastBoardBackdropBlurPresetError = boardBackdropBlurPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardBackdropBlurRespectReduceTransparency(_ enabled: Bool) -> Bool {
        let didUpdate = boardBackdropBlurPresetController?.setRespectReduceTransparency(enabled) ?? false
        boardBackdropBlurPresetSnapshot = boardBackdropBlurPresetController?.snapshot
        lastBoardBackdropBlurPresetError = boardBackdropBlurPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardBackdropBlurTintWithThemeColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardBackdropBlurPresetController?.setTintWithThemeColor(enabled) ?? false
        boardBackdropBlurPresetSnapshot = boardBackdropBlurPresetController?.snapshot
        lastBoardBackdropBlurPresetError = boardBackdropBlurPresetController?.lastError
        return didUpdate
    }

    public func resetBoardBackdropBlurPreset() {
        boardBackdropBlurPresetController?.reset()
        boardBackdropBlurPresetSnapshot = boardBackdropBlurPresetController?.snapshot
        lastBoardBackdropBlurPresetError = boardBackdropBlurPresetController?.lastError
    }

    @discardableResult
    public func selectBoardGridGap(_ gap: BoardGridGapOption) -> Bool {
        let didSelect = boardGridGapPresetController?.selectGap(gap) ?? false
        boardGridGapPresetSnapshot = boardGridGapPresetController?.snapshot
        lastBoardGridGapPresetError = boardGridGapPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardGridGapScaleForLargeBoards(_ enabled: Bool) -> Bool {
        let didUpdate = boardGridGapPresetController?.setScaleForLargeBoards(enabled) ?? false
        boardGridGapPresetSnapshot = boardGridGapPresetController?.snapshot
        lastBoardGridGapPresetError = boardGridGapPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardGridGapMatchOuterPadding(_ enabled: Bool) -> Bool {
        let didUpdate = boardGridGapPresetController?.setMatchOuterPadding(enabled) ?? false
        boardGridGapPresetSnapshot = boardGridGapPresetController?.snapshot
        lastBoardGridGapPresetError = boardGridGapPresetController?.lastError
        return didUpdate
    }

    public func resetBoardGridGapPreset() {
        boardGridGapPresetController?.reset()
        boardGridGapPresetSnapshot = boardGridGapPresetController?.snapshot
        lastBoardGridGapPresetError = boardGridGapPresetController?.lastError
    }

    @discardableResult
    public func selectTileSwipeTrailStyle(_ style: TileSwipeTrailOption) -> Bool {
        let didSelect = tileSwipeTrailPresetController?.selectStyle(style) ?? false
        tileSwipeTrailPresetSnapshot = tileSwipeTrailPresetController?.snapshot
        lastTileSwipeTrailPresetError = tileSwipeTrailPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileSwipeTrailRespectReduceMotion(_ enabled: Bool) -> Bool {
        let didUpdate = tileSwipeTrailPresetController?.setRespectReduceMotion(enabled) ?? false
        tileSwipeTrailPresetSnapshot = tileSwipeTrailPresetController?.snapshot
        lastTileSwipeTrailPresetError = tileSwipeTrailPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileSwipeTrailFadeOnMerge(_ enabled: Bool) -> Bool {
        let didUpdate = tileSwipeTrailPresetController?.setFadeOnMerge(enabled) ?? false
        tileSwipeTrailPresetSnapshot = tileSwipeTrailPresetController?.snapshot
        lastTileSwipeTrailPresetError = tileSwipeTrailPresetController?.lastError
        return didUpdate
    }

    public func resetTileSwipeTrailPreset() {
        tileSwipeTrailPresetController?.reset()
        tileSwipeTrailPresetSnapshot = tileSwipeTrailPresetController?.snapshot
        lastTileSwipeTrailPresetError = tileSwipeTrailPresetController?.lastError
    }

    @discardableResult
    public func selectTileMergePulseStyle(_ style: TileMergePulseOption) -> Bool {
        let didSelect = tileMergePulsePresetController?.selectStyle(style) ?? false
        tileMergePulsePresetSnapshot = tileMergePulsePresetController?.snapshot
        lastTileMergePulsePresetError = tileMergePulsePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileMergePulseRespectReduceMotion(_ enabled: Bool) -> Bool {
        let didUpdate = tileMergePulsePresetController?.setRespectReduceMotion(enabled) ?? false
        tileMergePulsePresetSnapshot = tileMergePulsePresetController?.snapshot
        lastTileMergePulsePresetError = tileMergePulsePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileMergePulseEmphasizeHighValueMerges(_ enabled: Bool) -> Bool {
        let didUpdate = tileMergePulsePresetController?.setEmphasizeHighValueMerges(enabled) ?? false
        tileMergePulsePresetSnapshot = tileMergePulsePresetController?.snapshot
        lastTileMergePulsePresetError = tileMergePulsePresetController?.lastError
        return didUpdate
    }

    public func resetTileMergePulsePreset() {
        tileMergePulsePresetController?.reset()
        tileMergePulsePresetSnapshot = tileMergePulsePresetController?.snapshot
        lastTileMergePulsePresetError = tileMergePulsePresetController?.lastError
    }

    @discardableResult
    public func selectBoardCornerStyle(_ style: BoardCornerStyleOption) -> Bool {
        let didSelect = boardCornerStylePresetController?.selectStyle(style) ?? false
        boardCornerStylePresetSnapshot = boardCornerStylePresetController?.snapshot
        lastBoardCornerStylePresetError = boardCornerStylePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardCornerContinuousCurve(_ enabled: Bool) -> Bool {
        let didUpdate = boardCornerStylePresetController?.setContinuousCurve(enabled) ?? false
        boardCornerStylePresetSnapshot = boardCornerStylePresetController?.snapshot
        lastBoardCornerStylePresetError = boardCornerStylePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardCornerSyncWithTileCorners(_ enabled: Bool) -> Bool {
        let didUpdate = boardCornerStylePresetController?.setSyncWithTileCorners(enabled) ?? false
        boardCornerStylePresetSnapshot = boardCornerStylePresetController?.snapshot
        lastBoardCornerStylePresetError = boardCornerStylePresetController?.lastError
        return didUpdate
    }

    public func resetBoardCornerStylePreset() {
        boardCornerStylePresetController?.reset()
        boardCornerStylePresetSnapshot = boardCornerStylePresetController?.snapshot
        lastBoardCornerStylePresetError = boardCornerStylePresetController?.lastError
    }

    @discardableResult
    public func selectBoardDropShadowDepth(_ depth: BoardDropShadowOption) -> Bool {
        let didSelect = boardDropShadowPresetController?.selectDepth(depth) ?? false
        boardDropShadowPresetSnapshot = boardDropShadowPresetController?.snapshot
        lastBoardDropShadowPresetError = boardDropShadowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardDropShadowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardDropShadowPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardDropShadowPresetSnapshot = boardDropShadowPresetController?.snapshot
        lastBoardDropShadowPresetError = boardDropShadowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardDropShadowTintWithBoardTheme(_ enabled: Bool) -> Bool {
        let didUpdate = boardDropShadowPresetController?.setTintWithBoardTheme(enabled) ?? false
        boardDropShadowPresetSnapshot = boardDropShadowPresetController?.snapshot
        lastBoardDropShadowPresetError = boardDropShadowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardDropShadowPreset() {
        boardDropShadowPresetController?.reset()
        boardDropShadowPresetSnapshot = boardDropShadowPresetController?.snapshot
        lastBoardDropShadowPresetError = boardDropShadowPresetController?.lastError
    }

    @discardableResult
    public func selectBoardInnerHighlightStyle(_ style: BoardInnerHighlightOption) -> Bool {
        let didSelect = boardInnerHighlightPresetController?.selectStyle(style) ?? false
        boardInnerHighlightPresetSnapshot = boardInnerHighlightPresetController?.snapshot
        lastBoardInnerHighlightPresetError = boardInnerHighlightPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardInnerHighlightSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardInnerHighlightPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardInnerHighlightPresetSnapshot = boardInnerHighlightPresetController?.snapshot
        lastBoardInnerHighlightPresetError = boardInnerHighlightPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardInnerHighlightTopEdgeOnly(_ enabled: Bool) -> Bool {
        let didUpdate = boardInnerHighlightPresetController?.setTopEdgeOnly(enabled) ?? false
        boardInnerHighlightPresetSnapshot = boardInnerHighlightPresetController?.snapshot
        lastBoardInnerHighlightPresetError = boardInnerHighlightPresetController?.lastError
        return didUpdate
    }

    public func resetBoardInnerHighlightPreset() {
        boardInnerHighlightPresetController?.reset()
        boardInnerHighlightPresetSnapshot = boardInnerHighlightPresetController?.snapshot
        lastBoardInnerHighlightPresetError = boardInnerHighlightPresetController?.lastError
    }

    @discardableResult
    public func selectTileLabelWeight(_ weight: TileLabelWeightOption) -> Bool {
        let didSelect = tileLabelWeightPresetController?.selectWeight(weight) ?? false
        tileLabelWeightPresetSnapshot = tileLabelWeightPresetController?.snapshot
        lastTileLabelWeightPresetError = tileLabelWeightPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileLabelWeightRespectLegibilitySetting(_ enabled: Bool) -> Bool {
        let didUpdate = tileLabelWeightPresetController?.setRespectLegibilitySetting(enabled) ?? false
        tileLabelWeightPresetSnapshot = tileLabelWeightPresetController?.snapshot
        lastTileLabelWeightPresetError = tileLabelWeightPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileLabelWeightLightenHighValueTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileLabelWeightPresetController?.setLightenHighValueTiles(enabled) ?? false
        tileLabelWeightPresetSnapshot = tileLabelWeightPresetController?.snapshot
        lastTileLabelWeightPresetError = tileLabelWeightPresetController?.lastError
        return didUpdate
    }

    public func resetTileLabelWeightPreset() {
        tileLabelWeightPresetController?.reset()
        tileLabelWeightPresetSnapshot = tileLabelWeightPresetController?.snapshot
        lastTileLabelWeightPresetError = tileLabelWeightPresetController?.lastError
    }

    @discardableResult
    public func selectBoardSurfaceTexture(_ texture: BoardSurfaceTextureOption) -> Bool {
        let didSelect = boardSurfaceTexturePresetController?.selectTexture(texture) ?? false
        boardSurfaceTexturePresetSnapshot = boardSurfaceTexturePresetController?.snapshot
        lastBoardSurfaceTexturePresetError = boardSurfaceTexturePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardSurfaceTextureReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardSurfaceTexturePresetController?.setReduceInLowPowerMode(enabled) ?? false
        boardSurfaceTexturePresetSnapshot = boardSurfaceTexturePresetController?.snapshot
        lastBoardSurfaceTexturePresetError = boardSurfaceTexturePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardSurfaceTextureSubtleInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardSurfaceTexturePresetController?.setSubtleInDarkMode(enabled) ?? false
        boardSurfaceTexturePresetSnapshot = boardSurfaceTexturePresetController?.snapshot
        lastBoardSurfaceTexturePresetError = boardSurfaceTexturePresetController?.lastError
        return didUpdate
    }

    public func resetBoardSurfaceTexturePreset() {
        boardSurfaceTexturePresetController?.reset()
        boardSurfaceTexturePresetSnapshot = boardSurfaceTexturePresetController?.snapshot
        lastBoardSurfaceTexturePresetError = boardSurfaceTexturePresetController?.lastError
    }

    @discardableResult
    public func selectBoardFrameThickness(_ thickness: BoardFrameThicknessOption) -> Bool {
        let didSelect = boardFrameThicknessPresetController?.selectThickness(thickness) ?? false
        boardFrameThicknessPresetSnapshot = boardFrameThicknessPresetController?.snapshot
        lastBoardFrameThicknessPresetError = boardFrameThicknessPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardFrameThicknessAdaptForCompactWidth(_ enabled: Bool) -> Bool {
        let didUpdate = boardFrameThicknessPresetController?.setAdaptForCompactWidth(enabled) ?? false
        boardFrameThicknessPresetSnapshot = boardFrameThicknessPresetController?.snapshot
        lastBoardFrameThicknessPresetError = boardFrameThicknessPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardFrameThicknessHighContrastStroke(_ enabled: Bool) -> Bool {
        let didUpdate = boardFrameThicknessPresetController?.setHighContrastStroke(enabled) ?? false
        boardFrameThicknessPresetSnapshot = boardFrameThicknessPresetController?.snapshot
        lastBoardFrameThicknessPresetError = boardFrameThicknessPresetController?.lastError
        return didUpdate
    }

    public func resetBoardFrameThicknessPreset() {
        boardFrameThicknessPresetController?.reset()
        boardFrameThicknessPresetSnapshot = boardFrameThicknessPresetController?.snapshot
        lastBoardFrameThicknessPresetError = boardFrameThicknessPresetController?.lastError
    }

    @discardableResult
    public func selectBoardCornerAccentStyle(_ style: BoardCornerAccentStyle) -> Bool {
        let didSelect = boardCornerAccentPresetController?.selectStyle(style) ?? false
        boardCornerAccentPresetSnapshot = boardCornerAccentPresetController?.snapshot
        lastBoardCornerAccentPresetError = boardCornerAccentPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardCornerAccentTintWithTheme(_ enabled: Bool) -> Bool {
        let didUpdate = boardCornerAccentPresetController?.setTintWithTheme(enabled) ?? false
        boardCornerAccentPresetSnapshot = boardCornerAccentPresetController?.snapshot
        lastBoardCornerAccentPresetError = boardCornerAccentPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardCornerAccentEmphasizeOnHighScore(_ enabled: Bool) -> Bool {
        let didUpdate = boardCornerAccentPresetController?.setEmphasizeOnHighScore(enabled) ?? false
        boardCornerAccentPresetSnapshot = boardCornerAccentPresetController?.snapshot
        lastBoardCornerAccentPresetError = boardCornerAccentPresetController?.lastError
        return didUpdate
    }

    public func resetBoardCornerAccentPreset() {
        boardCornerAccentPresetController?.reset()
        boardCornerAccentPresetSnapshot = boardCornerAccentPresetController?.snapshot
        lastBoardCornerAccentPresetError = boardCornerAccentPresetController?.lastError
    }

    @discardableResult
    public func selectTileBorderGlowLevel(_ level: TileBorderGlowLevel) -> Bool {
        let didSelect = tileBorderGlowPresetController?.selectLevel(level) ?? false
        tileBorderGlowPresetSnapshot = tileBorderGlowPresetController?.snapshot
        lastTileBorderGlowPresetError = tileBorderGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileBorderGlowOnlyHighValueTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileBorderGlowPresetController?.setOnlyHighValueTiles(enabled) ?? false
        tileBorderGlowPresetSnapshot = tileBorderGlowPresetController?.snapshot
        lastTileBorderGlowPresetError = tileBorderGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileBorderGlowPulseOnMerge(_ enabled: Bool) -> Bool {
        let didUpdate = tileBorderGlowPresetController?.setPulseOnMerge(enabled) ?? false
        tileBorderGlowPresetSnapshot = tileBorderGlowPresetController?.snapshot
        lastTileBorderGlowPresetError = tileBorderGlowPresetController?.lastError
        return didUpdate
    }

    public func resetTileBorderGlowPreset() {
        tileBorderGlowPresetController?.reset()
        tileBorderGlowPresetSnapshot = tileBorderGlowPresetController?.snapshot
        lastTileBorderGlowPresetError = tileBorderGlowPresetController?.lastError
    }

    @discardableResult
    public func selectTileInnerBevelDepth(_ depth: TileInnerBevelDepth) -> Bool {
        let didSelect = tileInnerBevelPresetController?.selectDepth(depth) ?? false
        tileInnerBevelPresetSnapshot = tileInnerBevelPresetController?.snapshot
        lastTileInnerBevelPresetError = tileInnerBevelPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileInnerBevelFlipInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileInnerBevelPresetController?.setFlipInDarkMode(enabled) ?? false
        tileInnerBevelPresetSnapshot = tileInnerBevelPresetController?.snapshot
        lastTileInnerBevelPresetError = tileInnerBevelPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileInnerBevelSoftenLowValueTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileInnerBevelPresetController?.setSoftenLowValueTiles(enabled) ?? false
        tileInnerBevelPresetSnapshot = tileInnerBevelPresetController?.snapshot
        lastTileInnerBevelPresetError = tileInnerBevelPresetController?.lastError
        return didUpdate
    }

    public func resetTileInnerBevelPreset() {
        tileInnerBevelPresetController?.reset()
        tileInnerBevelPresetSnapshot = tileInnerBevelPresetController?.snapshot
        lastTileInnerBevelPresetError = tileInnerBevelPresetController?.lastError
    }

    @discardableResult
    public func selectBoardBackdropPattern(_ pattern: BoardBackdropPatternStyle) -> Bool {
        let didSelect = boardBackdropPatternPresetController?.selectPattern(pattern) ?? false
        boardBackdropPatternPresetSnapshot = boardBackdropPatternPresetController?.snapshot
        lastBoardBackdropPatternPresetError = boardBackdropPatternPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardBackdropPatternHideInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardBackdropPatternPresetController?.setHideInLowPowerMode(enabled) ?? false
        boardBackdropPatternPresetSnapshot = boardBackdropPatternPresetController?.snapshot
        lastBoardBackdropPatternPresetError = boardBackdropPatternPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardBackdropPatternDimBehindTiles(_ enabled: Bool) -> Bool {
        let didUpdate = boardBackdropPatternPresetController?.setDimBehindTiles(enabled) ?? false
        boardBackdropPatternPresetSnapshot = boardBackdropPatternPresetController?.snapshot
        lastBoardBackdropPatternPresetError = boardBackdropPatternPresetController?.lastError
        return didUpdate
    }

    public func resetBoardBackdropPatternPreset() {
        boardBackdropPatternPresetController?.reset()
        boardBackdropPatternPresetSnapshot = boardBackdropPatternPresetController?.snapshot
        lastBoardBackdropPatternPresetError = boardBackdropPatternPresetController?.lastError
    }

    @discardableResult
    public func selectTileCornerGlossStyle(_ style: TileCornerGlossStyle) -> Bool {
        let didSelect = tileCornerGlossPresetController?.selectStyle(style) ?? false
        tileCornerGlossPresetSnapshot = tileCornerGlossPresetController?.snapshot
        lastTileCornerGlossPresetError = tileCornerGlossPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileCornerGlossReduceInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerGlossPresetController?.setReduceInDarkMode(enabled) ?? false
        tileCornerGlossPresetSnapshot = tileCornerGlossPresetController?.snapshot
        lastTileCornerGlossPresetError = tileCornerGlossPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileCornerGlossHighlightTopCornerOnly(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerGlossPresetController?.setHighlightTopCornerOnly(enabled) ?? false
        tileCornerGlossPresetSnapshot = tileCornerGlossPresetController?.snapshot
        lastTileCornerGlossPresetError = tileCornerGlossPresetController?.lastError
        return didUpdate
    }

    public func resetTileCornerGlossPreset() {
        tileCornerGlossPresetController?.reset()
        tileCornerGlossPresetSnapshot = tileCornerGlossPresetController?.snapshot
        lastTileCornerGlossPresetError = tileCornerGlossPresetController?.lastError
    }

    @discardableResult
    public func selectBoardOuterRimStyle(_ style: BoardOuterRimStyle) -> Bool {
        let didSelect = boardOuterRimPresetController?.selectStyle(style) ?? false
        boardOuterRimPresetSnapshot = boardOuterRimPresetController?.snapshot
        lastBoardOuterRimPresetError = boardOuterRimPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardOuterRimScaleForCompactWidth(_ enabled: Bool) -> Bool {
        let didUpdate = boardOuterRimPresetController?.setScaleForCompactWidth(enabled) ?? false
        boardOuterRimPresetSnapshot = boardOuterRimPresetController?.snapshot
        lastBoardOuterRimPresetError = boardOuterRimPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardOuterRimAccentuateInFocusMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardOuterRimPresetController?.setAccentuateInFocusMode(enabled) ?? false
        boardOuterRimPresetSnapshot = boardOuterRimPresetController?.snapshot
        lastBoardOuterRimPresetError = boardOuterRimPresetController?.lastError
        return didUpdate
    }

    public func resetBoardOuterRimPreset() {
        boardOuterRimPresetController?.reset()
        boardOuterRimPresetSnapshot = boardOuterRimPresetController?.snapshot
        lastBoardOuterRimPresetError = boardOuterRimPresetController?.lastError
    }

    @discardableResult
    public func selectTileEdgeHighlightStyle(_ style: TileEdgeHighlightStyle) -> Bool {
        let didSelect = tileEdgeHighlightPresetController?.selectStyle(style) ?? false
        tileEdgeHighlightPresetSnapshot = tileEdgeHighlightPresetController?.snapshot
        lastTileEdgeHighlightPresetError = tileEdgeHighlightPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileEdgeHighlightDimInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileEdgeHighlightPresetController?.setDimInDarkMode(enabled) ?? false
        tileEdgeHighlightPresetSnapshot = tileEdgeHighlightPresetController?.snapshot
        lastTileEdgeHighlightPresetError = tileEdgeHighlightPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileEdgeHighlightTopAndLeadingOnly(_ enabled: Bool) -> Bool {
        let didUpdate = tileEdgeHighlightPresetController?.setTopAndLeadingOnly(enabled) ?? false
        tileEdgeHighlightPresetSnapshot = tileEdgeHighlightPresetController?.snapshot
        lastTileEdgeHighlightPresetError = tileEdgeHighlightPresetController?.lastError
        return didUpdate
    }

    public func resetTileEdgeHighlightPreset() {
        tileEdgeHighlightPresetController?.reset()
        tileEdgeHighlightPresetSnapshot = tileEdgeHighlightPresetController?.snapshot
        lastTileEdgeHighlightPresetError = tileEdgeHighlightPresetController?.lastError
    }

    @discardableResult
    public func selectBoardTintOverlayStrength(_ strength: BoardTintOverlayStrength) -> Bool {
        let didSelect = boardTintOverlayPresetController?.selectStrength(strength) ?? false
        boardTintOverlayPresetSnapshot = boardTintOverlayPresetController?.snapshot
        lastBoardTintOverlayPresetError = boardTintOverlayPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardTintOverlayFollowSystemAppearance(_ enabled: Bool) -> Bool {
        let didUpdate = boardTintOverlayPresetController?.setFollowSystemAppearance(enabled) ?? false
        boardTintOverlayPresetSnapshot = boardTintOverlayPresetController?.snapshot
        lastBoardTintOverlayPresetError = boardTintOverlayPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardTintOverlayPauseWhenGameOver(_ enabled: Bool) -> Bool {
        let didUpdate = boardTintOverlayPresetController?.setPauseWhenGameOver(enabled) ?? false
        boardTintOverlayPresetSnapshot = boardTintOverlayPresetController?.snapshot
        lastBoardTintOverlayPresetError = boardTintOverlayPresetController?.lastError
        return didUpdate
    }

    public func resetBoardTintOverlayPreset() {
        boardTintOverlayPresetController?.reset()
        boardTintOverlayPresetSnapshot = boardTintOverlayPresetController?.snapshot
        lastBoardTintOverlayPresetError = boardTintOverlayPresetController?.lastError
    }

    @discardableResult
    public func selectTileNumberOutlineWidth(_ width: TileNumberOutlineWidth) -> Bool {
        let didSelect = tileNumberOutlinePresetController?.selectWidth(width) ?? false
        tileNumberOutlinePresetSnapshot = tileNumberOutlinePresetController?.snapshot
        lastTileNumberOutlinePresetError = tileNumberOutlinePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileNumberOutlineHighContrastOnly(_ enabled: Bool) -> Bool {
        let didUpdate = tileNumberOutlinePresetController?.setHighContrastOnly(enabled) ?? false
        tileNumberOutlinePresetSnapshot = tileNumberOutlinePresetController?.snapshot
        lastTileNumberOutlinePresetError = tileNumberOutlinePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileNumberOutlineDarkModeBoost(_ enabled: Bool) -> Bool {
        let didUpdate = tileNumberOutlinePresetController?.setDarkModeBoost(enabled) ?? false
        tileNumberOutlinePresetSnapshot = tileNumberOutlinePresetController?.snapshot
        lastTileNumberOutlinePresetError = tileNumberOutlinePresetController?.lastError
        return didUpdate
    }

    public func resetTileNumberOutlinePreset() {
        tileNumberOutlinePresetController?.reset()
        tileNumberOutlinePresetSnapshot = tileNumberOutlinePresetController?.snapshot
        lastTileNumberOutlinePresetError = tileNumberOutlinePresetController?.lastError
    }

    @discardableResult
    public func selectBoardInnerBevelDepth(_ depth: BoardInnerBevelDepth) -> Bool {
        let didSelect = boardInnerBevelPresetController?.selectDepth(depth) ?? false
        boardInnerBevelPresetSnapshot = boardInnerBevelPresetController?.snapshot
        lastBoardInnerBevelPresetError = boardInnerBevelPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardInnerBevelSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardInnerBevelPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardInnerBevelPresetSnapshot = boardInnerBevelPresetController?.snapshot
        lastBoardInnerBevelPresetError = boardInnerBevelPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardInnerBevelMatchBoardCornerRadius(_ enabled: Bool) -> Bool {
        let didUpdate = boardInnerBevelPresetController?.setMatchBoardCornerRadius(enabled) ?? false
        boardInnerBevelPresetSnapshot = boardInnerBevelPresetController?.snapshot
        lastBoardInnerBevelPresetError = boardInnerBevelPresetController?.lastError
        return didUpdate
    }

    public func resetBoardInnerBevelPreset() {
        boardInnerBevelPresetController?.reset()
        boardInnerBevelPresetSnapshot = boardInnerBevelPresetController?.snapshot
        lastBoardInnerBevelPresetError = boardInnerBevelPresetController?.lastError
    }

    @discardableResult
    public func selectTileGlossAngle(_ angle: TileGlossAngleOption) -> Bool {
        let didSelect = tileGlossAnglePresetController?.selectAngle(angle) ?? false
        tileGlossAnglePresetSnapshot = tileGlossAnglePresetController?.snapshot
        lastTileGlossAnglePresetError = tileGlossAnglePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileGlossAngleSoftInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileGlossAnglePresetController?.setSoftInDarkMode(enabled) ?? false
        tileGlossAnglePresetSnapshot = tileGlossAnglePresetController?.snapshot
        lastTileGlossAnglePresetError = tileGlossAnglePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileGlossAngleHighTilesOnly(_ enabled: Bool) -> Bool {
        let didUpdate = tileGlossAnglePresetController?.setHighTilesOnly(enabled) ?? false
        tileGlossAnglePresetSnapshot = tileGlossAnglePresetController?.snapshot
        lastTileGlossAnglePresetError = tileGlossAnglePresetController?.lastError
        return didUpdate
    }

    public func resetTileGlossAnglePreset() {
        tileGlossAnglePresetController?.reset()
        tileGlossAnglePresetSnapshot = tileGlossAnglePresetController?.snapshot
        lastTileGlossAnglePresetError = tileGlossAnglePresetController?.lastError
    }

    @discardableResult
    public func selectBoardCornerGlowIntensity(_ intensity: BoardCornerGlowIntensity) -> Bool {
        let didSelect = boardCornerGlowPresetController?.selectIntensity(intensity) ?? false
        boardCornerGlowPresetSnapshot = boardCornerGlowPresetController?.snapshot
        lastBoardCornerGlowPresetError = boardCornerGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardCornerGlowPulseOnNewBest(_ enabled: Bool) -> Bool {
        let didUpdate = boardCornerGlowPresetController?.setPulseOnNewBest(enabled) ?? false
        boardCornerGlowPresetSnapshot = boardCornerGlowPresetController?.snapshot
        lastBoardCornerGlowPresetError = boardCornerGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardCornerGlowDisableInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardCornerGlowPresetController?.setDisableInLowPowerMode(enabled) ?? false
        boardCornerGlowPresetSnapshot = boardCornerGlowPresetController?.snapshot
        lastBoardCornerGlowPresetError = boardCornerGlowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardCornerGlowPreset() {
        boardCornerGlowPresetController?.reset()
        boardCornerGlowPresetSnapshot = boardCornerGlowPresetController?.snapshot
        lastBoardCornerGlowPresetError = boardCornerGlowPresetController?.lastError
    }

    @discardableResult
    public func selectTileCornerShadeStrength(_ strength: TileCornerShadeStrength) -> Bool {
        let didSelect = tileCornerShadePresetController?.selectStrength(strength) ?? false
        tileCornerShadePresetSnapshot = tileCornerShadePresetController?.snapshot
        lastTileCornerShadePresetError = tileCornerShadePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileCornerShadeBottomCornersOnly(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerShadePresetController?.setBottomCornersOnly(enabled) ?? false
        tileCornerShadePresetSnapshot = tileCornerShadePresetController?.snapshot
        lastTileCornerShadePresetError = tileCornerShadePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileCornerShadeReduceInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerShadePresetController?.setReduceInDarkMode(enabled) ?? false
        tileCornerShadePresetSnapshot = tileCornerShadePresetController?.snapshot
        lastTileCornerShadePresetError = tileCornerShadePresetController?.lastError
        return didUpdate
    }

    public func resetTileCornerShadePreset() {
        tileCornerShadePresetController?.reset()
        tileCornerShadePresetSnapshot = tileCornerShadePresetController?.snapshot
        lastTileCornerShadePresetError = tileCornerShadePresetController?.lastError
    }

    @discardableResult
    public func selectBoardFrameGlowLevel(_ level: BoardFrameGlowLevel) -> Bool {
        let didSelect = boardFrameGlowPresetController?.selectLevel(level) ?? false
        boardFrameGlowPresetSnapshot = boardFrameGlowPresetController?.snapshot
        lastBoardFrameGlowPresetError = boardFrameGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardFrameGlowTintWithTheme(_ enabled: Bool) -> Bool {
        let didUpdate = boardFrameGlowPresetController?.setTintWithTheme(enabled) ?? false
        boardFrameGlowPresetSnapshot = boardFrameGlowPresetController?.snapshot
        lastBoardFrameGlowPresetError = boardFrameGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardFrameGlowSuppressInFocusMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardFrameGlowPresetController?.setSuppressInFocusMode(enabled) ?? false
        boardFrameGlowPresetSnapshot = boardFrameGlowPresetController?.snapshot
        lastBoardFrameGlowPresetError = boardFrameGlowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardFrameGlowPreset() {
        boardFrameGlowPresetController?.reset()
        boardFrameGlowPresetSnapshot = boardFrameGlowPresetController?.snapshot
        lastBoardFrameGlowPresetError = boardFrameGlowPresetController?.lastError
    }

    @discardableResult
    public func selectTileDropShadowDepth(_ depth: TileDropShadowDepth) -> Bool {
        let didSelect = tileDropShadowPresetController?.selectDepth(depth) ?? false
        tileDropShadowPresetSnapshot = tileDropShadowPresetController?.snapshot
        lastTileDropShadowPresetError = tileDropShadowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileDropShadowReduceInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileDropShadowPresetController?.setReduceInDarkMode(enabled) ?? false
        tileDropShadowPresetSnapshot = tileDropShadowPresetController?.snapshot
        lastTileDropShadowPresetError = tileDropShadowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileDropShadowHighTilesOnly(_ enabled: Bool) -> Bool {
        let didUpdate = tileDropShadowPresetController?.setHighTilesOnly(enabled) ?? false
        tileDropShadowPresetSnapshot = tileDropShadowPresetController?.snapshot
        lastTileDropShadowPresetError = tileDropShadowPresetController?.lastError
        return didUpdate
    }

    public func resetTileDropShadowPreset() {
        tileDropShadowPresetController?.reset()
        tileDropShadowPresetSnapshot = tileDropShadowPresetController?.snapshot
        lastTileDropShadowPresetError = tileDropShadowPresetController?.lastError
    }

    @discardableResult
    public func selectBoardOuterGlowIntensity(_ intensity: BoardOuterGlowIntensity) -> Bool {
        let didSelect = boardOuterGlowPresetController?.selectIntensity(intensity) ?? false
        boardOuterGlowPresetSnapshot = boardOuterGlowPresetController?.snapshot
        lastBoardOuterGlowPresetError = boardOuterGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardOuterGlowPulseOnCombo(_ enabled: Bool) -> Bool {
        let didUpdate = boardOuterGlowPresetController?.setPulseOnCombo(enabled) ?? false
        boardOuterGlowPresetSnapshot = boardOuterGlowPresetController?.snapshot
        lastBoardOuterGlowPresetError = boardOuterGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardOuterGlowDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardOuterGlowPresetController?.setDimInLowPowerMode(enabled) ?? false
        boardOuterGlowPresetSnapshot = boardOuterGlowPresetController?.snapshot
        lastBoardOuterGlowPresetError = boardOuterGlowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardOuterGlowPreset() {
        boardOuterGlowPresetController?.reset()
        boardOuterGlowPresetSnapshot = boardOuterGlowPresetController?.snapshot
        lastBoardOuterGlowPresetError = boardOuterGlowPresetController?.lastError
    }

    @discardableResult
    public func selectTileCornerHighlightStyle(_ style: TileCornerHighlightStyle) -> Bool {
        let didSelect = tileCornerHighlightPresetController?.selectStyle(style) ?? false
        tileCornerHighlightPresetSnapshot = tileCornerHighlightPresetController?.snapshot
        lastTileCornerHighlightPresetError = tileCornerHighlightPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileCornerHighlightTopLeadingOnly(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerHighlightPresetController?.setTopLeadingOnly(enabled) ?? false
        tileCornerHighlightPresetSnapshot = tileCornerHighlightPresetController?.snapshot
        lastTileCornerHighlightPresetError = tileCornerHighlightPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileCornerHighlightSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerHighlightPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileCornerHighlightPresetSnapshot = tileCornerHighlightPresetController?.snapshot
        lastTileCornerHighlightPresetError = tileCornerHighlightPresetController?.lastError
        return didUpdate
    }

    public func resetTileCornerHighlightPreset() {
        tileCornerHighlightPresetController?.reset()
        tileCornerHighlightPresetSnapshot = tileCornerHighlightPresetController?.snapshot
        lastTileCornerHighlightPresetError = tileCornerHighlightPresetController?.lastError
    }

    @discardableResult
    public func selectTileCornerBorderStyle(_ style: TileCornerBorderStyle) -> Bool {
        let didSelect = tileCornerBorderPresetController?.selectStyle(style) ?? false
        tileCornerBorderPresetSnapshot = tileCornerBorderPresetController?.snapshot
        lastTileCornerBorderPresetError = tileCornerBorderPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileCornerBorderHighTilesOnly(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerBorderPresetController?.setHighTilesOnly(enabled) ?? false
        tileCornerBorderPresetSnapshot = tileCornerBorderPresetController?.snapshot
        lastTileCornerBorderPresetError = tileCornerBorderPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileCornerBorderMuteInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerBorderPresetController?.setMuteInDarkMode(enabled) ?? false
        tileCornerBorderPresetSnapshot = tileCornerBorderPresetController?.snapshot
        lastTileCornerBorderPresetError = tileCornerBorderPresetController?.lastError
        return didUpdate
    }

    public func resetTileCornerBorderPreset() {
        tileCornerBorderPresetController?.reset()
        tileCornerBorderPresetSnapshot = tileCornerBorderPresetController?.snapshot
        lastTileCornerBorderPresetError = tileCornerBorderPresetController?.lastError
    }

    @discardableResult
    public func selectBoardEdgeGlowLevel(_ level: BoardEdgeGlowLevel) -> Bool {
        let didSelect = boardEdgeGlowPresetController?.selectLevel(level) ?? false
        boardEdgeGlowPresetSnapshot = boardEdgeGlowPresetController?.snapshot
        lastBoardEdgeGlowPresetError = boardEdgeGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardEdgeGlowPulseOnBestScore(_ enabled: Bool) -> Bool {
        let didUpdate = boardEdgeGlowPresetController?.setPulseOnBestScore(enabled) ?? false
        boardEdgeGlowPresetSnapshot = boardEdgeGlowPresetController?.snapshot
        lastBoardEdgeGlowPresetError = boardEdgeGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardEdgeGlowDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardEdgeGlowPresetController?.setDimInLowPowerMode(enabled) ?? false
        boardEdgeGlowPresetSnapshot = boardEdgeGlowPresetController?.snapshot
        lastBoardEdgeGlowPresetError = boardEdgeGlowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardEdgeGlowPreset() {
        boardEdgeGlowPresetController?.reset()
        boardEdgeGlowPresetSnapshot = boardEdgeGlowPresetController?.snapshot
        lastBoardEdgeGlowPresetError = boardEdgeGlowPresetController?.lastError
    }

    @discardableResult
    public func selectTileRimLightIntensity(_ intensity: TileRimLightIntensity) -> Bool {
        let didSelect = tileRimLightPresetController?.selectIntensity(intensity) ?? false
        tileRimLightPresetSnapshot = tileRimLightPresetController?.snapshot
        lastTileRimLightPresetError = tileRimLightPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileRimLightTopEdgeFocus(_ enabled: Bool) -> Bool {
        let didUpdate = tileRimLightPresetController?.setTopEdgeFocus(enabled) ?? false
        tileRimLightPresetSnapshot = tileRimLightPresetController?.snapshot
        lastTileRimLightPresetError = tileRimLightPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileRimLightDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileRimLightPresetController?.setDimInLowPowerMode(enabled) ?? false
        tileRimLightPresetSnapshot = tileRimLightPresetController?.snapshot
        lastTileRimLightPresetError = tileRimLightPresetController?.lastError
        return didUpdate
    }

    public func resetTileRimLightPreset() {
        tileRimLightPresetController?.reset()
        tileRimLightPresetSnapshot = tileRimLightPresetController?.snapshot
        lastTileRimLightPresetError = tileRimLightPresetController?.lastError
    }

    @discardableResult
    public func selectBoardShadowDepth(_ depth: BoardShadowDepthOption) -> Bool {
        let didSelect = boardShadowDepthPresetController?.selectDepth(depth) ?? false
        boardShadowDepthPresetSnapshot = boardShadowDepthPresetController?.snapshot
        lastBoardShadowDepthPresetError = boardShadowDepthPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardShadowDepthSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardShadowDepthPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardShadowDepthPresetSnapshot = boardShadowDepthPresetController?.snapshot
        lastBoardShadowDepthPresetError = boardShadowDepthPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardShadowDepthFlattenInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardShadowDepthPresetController?.setFlattenInLowPowerMode(enabled) ?? false
        boardShadowDepthPresetSnapshot = boardShadowDepthPresetController?.snapshot
        lastBoardShadowDepthPresetError = boardShadowDepthPresetController?.lastError
        return didUpdate
    }

    public func resetBoardShadowDepthPreset() {
        boardShadowDepthPresetController?.reset()
        boardShadowDepthPresetSnapshot = boardShadowDepthPresetController?.snapshot
        lastBoardShadowDepthPresetError = boardShadowDepthPresetController?.lastError
    }

    @discardableResult
    public func selectTileSpecularSheenStyle(_ style: TileSpecularSheenStyle) -> Bool {
        let didSelect = tileSpecularSheenPresetController?.selectStyle(style) ?? false
        tileSpecularSheenPresetSnapshot = tileSpecularSheenPresetController?.snapshot
        lastTileSpecularSheenPresetError = tileSpecularSheenPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileSpecularSheenFollowTileValue(_ enabled: Bool) -> Bool {
        let didUpdate = tileSpecularSheenPresetController?.setFollowTileValue(enabled) ?? false
        tileSpecularSheenPresetSnapshot = tileSpecularSheenPresetController?.snapshot
        lastTileSpecularSheenPresetError = tileSpecularSheenPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileSpecularSheenSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileSpecularSheenPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileSpecularSheenPresetSnapshot = tileSpecularSheenPresetController?.snapshot
        lastTileSpecularSheenPresetError = tileSpecularSheenPresetController?.lastError
        return didUpdate
    }

    public func resetTileSpecularSheenPreset() {
        tileSpecularSheenPresetController?.reset()
        tileSpecularSheenPresetSnapshot = tileSpecularSheenPresetController?.snapshot
        lastTileSpecularSheenPresetError = tileSpecularSheenPresetController?.lastError
    }

    @discardableResult
    public func selectBoardMatteFinishLevel(_ level: BoardMatteFinishLevel) -> Bool {
        let didSelect = boardMatteFinishPresetController?.selectLevel(level) ?? false
        boardMatteFinishPresetSnapshot = boardMatteFinishPresetController?.snapshot
        lastBoardMatteFinishPresetError = boardMatteFinishPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardMatteFinishWarmInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardMatteFinishPresetController?.setWarmInDarkMode(enabled) ?? false
        boardMatteFinishPresetSnapshot = boardMatteFinishPresetController?.snapshot
        lastBoardMatteFinishPresetError = boardMatteFinishPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardMatteFinishReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardMatteFinishPresetController?.setReduceInLowPowerMode(enabled) ?? false
        boardMatteFinishPresetSnapshot = boardMatteFinishPresetController?.snapshot
        lastBoardMatteFinishPresetError = boardMatteFinishPresetController?.lastError
        return didUpdate
    }

    public func resetBoardMatteFinishPreset() {
        boardMatteFinishPresetController?.reset()
        boardMatteFinishPresetSnapshot = boardMatteFinishPresetController?.snapshot
        lastBoardMatteFinishPresetError = boardMatteFinishPresetController?.lastError
    }

    @discardableResult
    public func selectTileInnerShadowDepth(_ depth: TileInnerShadowDepth) -> Bool {
        let didSelect = tileInnerShadowPresetController?.selectDepth(depth) ?? false
        tileInnerShadowPresetSnapshot = tileInnerShadowPresetController?.snapshot
        lastTileInnerShadowPresetError = tileInnerShadowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileInnerShadowBottomEdgeOnly(_ enabled: Bool) -> Bool {
        let didUpdate = tileInnerShadowPresetController?.setBottomEdgeOnly(enabled) ?? false
        tileInnerShadowPresetSnapshot = tileInnerShadowPresetController?.snapshot
        lastTileInnerShadowPresetError = tileInnerShadowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileInnerShadowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileInnerShadowPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileInnerShadowPresetSnapshot = tileInnerShadowPresetController?.snapshot
        lastTileInnerShadowPresetError = tileInnerShadowPresetController?.lastError
        return didUpdate
    }

    public func resetTileInnerShadowPreset() {
        tileInnerShadowPresetController?.reset()
        tileInnerShadowPresetSnapshot = tileInnerShadowPresetController?.snapshot
        lastTileInnerShadowPresetError = tileInnerShadowPresetController?.lastError
    }

    @discardableResult
    public func selectBoardCornerBevelStyle(_ style: BoardCornerBevelStyle) -> Bool {
        let didSelect = boardCornerBevelPresetController?.selectStyle(style) ?? false
        boardCornerBevelPresetSnapshot = boardCornerBevelPresetController?.snapshot
        lastBoardCornerBevelPresetError = boardCornerBevelPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardCornerBevelMatchBoardTheme(_ enabled: Bool) -> Bool {
        let didUpdate = boardCornerBevelPresetController?.setMatchBoardTheme(enabled) ?? false
        boardCornerBevelPresetSnapshot = boardCornerBevelPresetController?.snapshot
        lastBoardCornerBevelPresetError = boardCornerBevelPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardCornerBevelSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardCornerBevelPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardCornerBevelPresetSnapshot = boardCornerBevelPresetController?.snapshot
        lastBoardCornerBevelPresetError = boardCornerBevelPresetController?.lastError
        return didUpdate
    }

    public func resetBoardCornerBevelPreset() {
        boardCornerBevelPresetController?.reset()
        boardCornerBevelPresetSnapshot = boardCornerBevelPresetController?.snapshot
        lastBoardCornerBevelPresetError = boardCornerBevelPresetController?.lastError
    }

    @discardableResult
    public func selectBoardSurfaceGrainStyle(_ style: BoardSurfaceGrainStyle) -> Bool {
        let didSelect = boardSurfaceGrainPresetController?.selectStyle(style) ?? false
        boardSurfaceGrainPresetSnapshot = boardSurfaceGrainPresetController?.snapshot
        lastBoardSurfaceGrainPresetError = boardSurfaceGrainPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardSurfaceGrainMatchBoardTheme(_ enabled: Bool) -> Bool {
        let didUpdate = boardSurfaceGrainPresetController?.setMatchBoardTheme(enabled) ?? false
        boardSurfaceGrainPresetSnapshot = boardSurfaceGrainPresetController?.snapshot
        lastBoardSurfaceGrainPresetError = boardSurfaceGrainPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardSurfaceGrainSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardSurfaceGrainPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardSurfaceGrainPresetSnapshot = boardSurfaceGrainPresetController?.snapshot
        lastBoardSurfaceGrainPresetError = boardSurfaceGrainPresetController?.lastError
        return didUpdate
    }

    public func resetBoardSurfaceGrainPreset() {
        boardSurfaceGrainPresetController?.reset()
        boardSurfaceGrainPresetSnapshot = boardSurfaceGrainPresetController?.snapshot
        lastBoardSurfaceGrainPresetError = boardSurfaceGrainPresetController?.lastError
    }

    @discardableResult
    public func selectTileDropBounceStyle(_ style: TileDropBounceStyle) -> Bool {
        let didSelect = tileDropBouncePresetController?.selectStyle(style) ?? false
        tileDropBouncePresetSnapshot = tileDropBouncePresetController?.snapshot
        lastTileDropBouncePresetError = tileDropBouncePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileDropBounceScaleWithTileValue(_ enabled: Bool) -> Bool {
        let didUpdate = tileDropBouncePresetController?.setScaleWithTileValue(enabled) ?? false
        tileDropBouncePresetSnapshot = tileDropBouncePresetController?.snapshot
        lastTileDropBouncePresetError = tileDropBouncePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileDropBounceReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileDropBouncePresetController?.setReduceInLowPowerMode(enabled) ?? false
        tileDropBouncePresetSnapshot = tileDropBouncePresetController?.snapshot
        lastTileDropBouncePresetError = tileDropBouncePresetController?.lastError
        return didUpdate
    }

    public func resetTileDropBouncePreset() {
        tileDropBouncePresetController?.reset()
        tileDropBouncePresetSnapshot = tileDropBouncePresetController?.snapshot
        lastTileDropBouncePresetError = tileDropBouncePresetController?.lastError
    }

    @discardableResult
    public func selectTileBevelEdgeStyle(_ style: TileBevelEdgeStyle) -> Bool {
        let didSelect = tileBevelEdgePresetController?.selectStyle(style) ?? false
        tileBevelEdgePresetSnapshot = tileBevelEdgePresetController?.snapshot
        lastTileBevelEdgePresetError = tileBevelEdgePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileBevelEdgeHighlightTopEdge(_ enabled: Bool) -> Bool {
        let didUpdate = tileBevelEdgePresetController?.setHighlightTopEdge(enabled) ?? false
        tileBevelEdgePresetSnapshot = tileBevelEdgePresetController?.snapshot
        lastTileBevelEdgePresetError = tileBevelEdgePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileBevelEdgeSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileBevelEdgePresetController?.setSoftenInDarkMode(enabled) ?? false
        tileBevelEdgePresetSnapshot = tileBevelEdgePresetController?.snapshot
        lastTileBevelEdgePresetError = tileBevelEdgePresetController?.lastError
        return didUpdate
    }

    public func resetTileBevelEdgePreset() {
        tileBevelEdgePresetController?.reset()
        tileBevelEdgePresetSnapshot = tileBevelEdgePresetController?.snapshot
        lastTileBevelEdgePresetError = tileBevelEdgePresetController?.lastError
    }

    @discardableResult
    public func selectBoardAmbientGlowStyle(_ style: BoardAmbientGlowStyle) -> Bool {
        let didSelect = boardAmbientGlowPresetController?.selectStyle(style) ?? false
        boardAmbientGlowPresetSnapshot = boardAmbientGlowPresetController?.snapshot
        lastBoardAmbientGlowPresetError = boardAmbientGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardAmbientGlowFollowScoreTier(_ enabled: Bool) -> Bool {
        let didUpdate = boardAmbientGlowPresetController?.setFollowScoreTier(enabled) ?? false
        boardAmbientGlowPresetSnapshot = boardAmbientGlowPresetController?.snapshot
        lastBoardAmbientGlowPresetError = boardAmbientGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardAmbientGlowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardAmbientGlowPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardAmbientGlowPresetSnapshot = boardAmbientGlowPresetController?.snapshot
        lastBoardAmbientGlowPresetError = boardAmbientGlowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardAmbientGlowPreset() {
        boardAmbientGlowPresetController?.reset()
        boardAmbientGlowPresetSnapshot = boardAmbientGlowPresetController?.snapshot
        lastBoardAmbientGlowPresetError = boardAmbientGlowPresetController?.lastError
    }

    @discardableResult
    public func selectTileHighlightRingStyle(_ style: TileHighlightRingStyle) -> Bool {
        let didSelect = tileHighlightRingPresetController?.selectStyle(style) ?? false
        tileHighlightRingPresetSnapshot = tileHighlightRingPresetController?.snapshot
        lastTileHighlightRingPresetError = tileHighlightRingPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileHighlightRingEmphasizeHighTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileHighlightRingPresetController?.setEmphasizeHighTiles(enabled) ?? false
        tileHighlightRingPresetSnapshot = tileHighlightRingPresetController?.snapshot
        lastTileHighlightRingPresetError = tileHighlightRingPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileHighlightRingSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileHighlightRingPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileHighlightRingPresetSnapshot = tileHighlightRingPresetController?.snapshot
        lastTileHighlightRingPresetError = tileHighlightRingPresetController?.lastError
        return didUpdate
    }

    public func resetTileHighlightRingPreset() {
        tileHighlightRingPresetController?.reset()
        tileHighlightRingPresetSnapshot = tileHighlightRingPresetController?.snapshot
        lastTileHighlightRingPresetError = tileHighlightRingPresetController?.lastError
    }

    @discardableResult
    public func selectBoardEdgeTrimStyle(_ style: BoardEdgeTrimStyle) -> Bool {
        let didSelect = boardEdgeTrimPresetController?.selectStyle(style) ?? false
        boardEdgeTrimPresetSnapshot = boardEdgeTrimPresetController?.snapshot
        lastBoardEdgeTrimPresetError = boardEdgeTrimPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardEdgeTrimMatchBoardTheme(_ enabled: Bool) -> Bool {
        let didUpdate = boardEdgeTrimPresetController?.setMatchBoardTheme(enabled) ?? false
        boardEdgeTrimPresetSnapshot = boardEdgeTrimPresetController?.snapshot
        lastBoardEdgeTrimPresetError = boardEdgeTrimPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardEdgeTrimDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardEdgeTrimPresetController?.setDimInLowPowerMode(enabled) ?? false
        boardEdgeTrimPresetSnapshot = boardEdgeTrimPresetController?.snapshot
        lastBoardEdgeTrimPresetError = boardEdgeTrimPresetController?.lastError
        return didUpdate
    }

    public func resetBoardEdgeTrimPreset() {
        boardEdgeTrimPresetController?.reset()
        boardEdgeTrimPresetSnapshot = boardEdgeTrimPresetController?.snapshot
        lastBoardEdgeTrimPresetError = boardEdgeTrimPresetController?.lastError
    }

    @discardableResult
    public func selectBoardPanelTintStyle(_ style: BoardPanelTintStyle) -> Bool {
        let didSelect = boardPanelTintPresetController?.selectStyle(style) ?? false
        boardPanelTintPresetSnapshot = boardPanelTintPresetController?.snapshot
        lastBoardPanelTintPresetError = boardPanelTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardPanelTintMatchBoardTheme(_ enabled: Bool) -> Bool {
        let didUpdate = boardPanelTintPresetController?.setMatchBoardTheme(enabled) ?? false
        boardPanelTintPresetSnapshot = boardPanelTintPresetController?.snapshot
        lastBoardPanelTintPresetError = boardPanelTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardPanelTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardPanelTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardPanelTintPresetSnapshot = boardPanelTintPresetController?.snapshot
        lastBoardPanelTintPresetError = boardPanelTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardPanelTintPreset() {
        boardPanelTintPresetController?.reset()
        boardPanelTintPresetSnapshot = boardPanelTintPresetController?.snapshot
        lastBoardPanelTintPresetError = boardPanelTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileAccentFrameStyle(_ style: TileAccentFrameStyle) -> Bool {
        let didSelect = tileAccentFramePresetController?.selectStyle(style) ?? false
        tileAccentFramePresetSnapshot = tileAccentFramePresetController?.snapshot
        lastTileAccentFramePresetError = tileAccentFramePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileAccentFrameEmphasizeHighTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileAccentFramePresetController?.setEmphasizeHighTiles(enabled) ?? false
        tileAccentFramePresetSnapshot = tileAccentFramePresetController?.snapshot
        lastTileAccentFramePresetError = tileAccentFramePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileAccentFrameSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileAccentFramePresetController?.setSoftenInDarkMode(enabled) ?? false
        tileAccentFramePresetSnapshot = tileAccentFramePresetController?.snapshot
        lastTileAccentFramePresetError = tileAccentFramePresetController?.lastError
        return didUpdate
    }

    public func resetTileAccentFramePreset() {
        tileAccentFramePresetController?.reset()
        tileAccentFramePresetSnapshot = tileAccentFramePresetController?.snapshot
        lastTileAccentFramePresetError = tileAccentFramePresetController?.lastError
    }

    @discardableResult
    public func selectBoardDepthRimStyle(_ style: BoardDepthRimStyle) -> Bool {
        let didSelect = boardDepthRimPresetController?.selectStyle(style) ?? false
        boardDepthRimPresetSnapshot = boardDepthRimPresetController?.snapshot
        lastBoardDepthRimPresetError = boardDepthRimPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardDepthRimFollowScoreTier(_ enabled: Bool) -> Bool {
        let didUpdate = boardDepthRimPresetController?.setFollowScoreTier(enabled) ?? false
        boardDepthRimPresetSnapshot = boardDepthRimPresetController?.snapshot
        lastBoardDepthRimPresetError = boardDepthRimPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardDepthRimDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardDepthRimPresetController?.setDimInLowPowerMode(enabled) ?? false
        boardDepthRimPresetSnapshot = boardDepthRimPresetController?.snapshot
        lastBoardDepthRimPresetError = boardDepthRimPresetController?.lastError
        return didUpdate
    }

    public func resetBoardDepthRimPreset() {
        boardDepthRimPresetController?.reset()
        boardDepthRimPresetSnapshot = boardDepthRimPresetController?.snapshot
        lastBoardDepthRimPresetError = boardDepthRimPresetController?.lastError
    }

    @discardableResult
    public func selectBoardVignetteEdgeStyle(_ style: BoardVignetteEdgeStyle) -> Bool {
        let didSelect = boardVignetteEdgePresetController?.selectStyle(style) ?? false
        boardVignetteEdgePresetSnapshot = boardVignetteEdgePresetController?.snapshot
        lastBoardVignetteEdgePresetError = boardVignetteEdgePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardVignetteEdgeMatchBoardTheme(_ enabled: Bool) -> Bool {
        let didUpdate = boardVignetteEdgePresetController?.setMatchBoardTheme(enabled) ?? false
        boardVignetteEdgePresetSnapshot = boardVignetteEdgePresetController?.snapshot
        lastBoardVignetteEdgePresetError = boardVignetteEdgePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardVignetteEdgeSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardVignetteEdgePresetController?.setSoftenInDarkMode(enabled) ?? false
        boardVignetteEdgePresetSnapshot = boardVignetteEdgePresetController?.snapshot
        lastBoardVignetteEdgePresetError = boardVignetteEdgePresetController?.lastError
        return didUpdate
    }

    public func resetBoardVignetteEdgePreset() {
        boardVignetteEdgePresetController?.reset()
        boardVignetteEdgePresetSnapshot = boardVignetteEdgePresetController?.snapshot
        lastBoardVignetteEdgePresetError = boardVignetteEdgePresetController?.lastError
    }

    @discardableResult
    public func selectTileFrostTintStyle(_ style: TileFrostTintStyle) -> Bool {
        let didSelect = tileFrostTintPresetController?.selectStyle(style) ?? false
        tileFrostTintPresetSnapshot = tileFrostTintPresetController?.snapshot
        lastTileFrostTintPresetError = tileFrostTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileFrostTintEmphasizeHighTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileFrostTintPresetController?.setEmphasizeHighTiles(enabled) ?? false
        tileFrostTintPresetSnapshot = tileFrostTintPresetController?.snapshot
        lastTileFrostTintPresetError = tileFrostTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileFrostTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileFrostTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileFrostTintPresetSnapshot = tileFrostTintPresetController?.snapshot
        lastTileFrostTintPresetError = tileFrostTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileFrostTintPreset() {
        tileFrostTintPresetController?.reset()
        tileFrostTintPresetSnapshot = tileFrostTintPresetController?.snapshot
        lastTileFrostTintPresetError = tileFrostTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardInlayLineStyle(_ style: BoardInlayLineStyle) -> Bool {
        let didSelect = boardInlayLinePresetController?.selectStyle(style) ?? false
        boardInlayLinePresetSnapshot = boardInlayLinePresetController?.snapshot
        lastBoardInlayLinePresetError = boardInlayLinePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardInlayLineFollowScoreTier(_ enabled: Bool) -> Bool {
        let didUpdate = boardInlayLinePresetController?.setFollowScoreTier(enabled) ?? false
        boardInlayLinePresetSnapshot = boardInlayLinePresetController?.snapshot
        lastBoardInlayLinePresetError = boardInlayLinePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardInlayLineDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardInlayLinePresetController?.setDimInLowPowerMode(enabled) ?? false
        boardInlayLinePresetSnapshot = boardInlayLinePresetController?.snapshot
        lastBoardInlayLinePresetError = boardInlayLinePresetController?.lastError
        return didUpdate
    }

    public func resetBoardInlayLinePreset() {
        boardInlayLinePresetController?.reset()
        boardInlayLinePresetSnapshot = boardInlayLinePresetController?.snapshot
        lastBoardInlayLinePresetError = boardInlayLinePresetController?.lastError
    }

    @discardableResult
    public func selectTileOuterGlowStyle(_ style: TileOuterGlowStyle) -> Bool {
        let didSelect = tileOuterGlowPresetController?.selectStyle(style) ?? false
        tileOuterGlowPresetSnapshot = tileOuterGlowPresetController?.snapshot
        lastTileOuterGlowPresetError = tileOuterGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileOuterGlowEmphasizeHighTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileOuterGlowPresetController?.setEmphasizeHighTiles(enabled) ?? false
        tileOuterGlowPresetSnapshot = tileOuterGlowPresetController?.snapshot
        lastTileOuterGlowPresetError = tileOuterGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileOuterGlowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileOuterGlowPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileOuterGlowPresetSnapshot = tileOuterGlowPresetController?.snapshot
        lastTileOuterGlowPresetError = tileOuterGlowPresetController?.lastError
        return didUpdate
    }

    public func resetTileOuterGlowPreset() {
        tileOuterGlowPresetController?.reset()
        tileOuterGlowPresetSnapshot = tileOuterGlowPresetController?.snapshot
        lastTileOuterGlowPresetError = tileOuterGlowPresetController?.lastError
    }

    @discardableResult
    public func selectBoardOuterShadowStyle(_ style: BoardOuterShadowStyle) -> Bool {
        let didSelect = boardOuterShadowPresetController?.selectStyle(style) ?? false
        boardOuterShadowPresetSnapshot = boardOuterShadowPresetController?.snapshot
        lastBoardOuterShadowPresetError = boardOuterShadowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardOuterShadowLiftOnActiveMove(_ enabled: Bool) -> Bool {
        let didUpdate = boardOuterShadowPresetController?.setLiftOnActiveMove(enabled) ?? false
        boardOuterShadowPresetSnapshot = boardOuterShadowPresetController?.snapshot
        lastBoardOuterShadowPresetError = boardOuterShadowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardOuterShadowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardOuterShadowPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardOuterShadowPresetSnapshot = boardOuterShadowPresetController?.snapshot
        lastBoardOuterShadowPresetError = boardOuterShadowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardOuterShadowPreset() {
        boardOuterShadowPresetController?.reset()
        boardOuterShadowPresetSnapshot = boardOuterShadowPresetController?.snapshot
        lastBoardOuterShadowPresetError = boardOuterShadowPresetController?.lastError
    }

    @discardableResult
    public func selectTileSatinSheenStyle(_ style: TileSatinSheenStyle) -> Bool {
        let didSelect = tileSatinSheenPresetController?.selectStyle(style) ?? false
        tileSatinSheenPresetSnapshot = tileSatinSheenPresetController?.snapshot
        lastTileSatinSheenPresetError = tileSatinSheenPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileSatinSheenBoostOnHighTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileSatinSheenPresetController?.setBoostOnHighTiles(enabled) ?? false
        tileSatinSheenPresetSnapshot = tileSatinSheenPresetController?.snapshot
        lastTileSatinSheenPresetError = tileSatinSheenPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileSatinSheenMuteInReducedMotion(_ enabled: Bool) -> Bool {
        let didUpdate = tileSatinSheenPresetController?.setMuteInReducedMotion(enabled) ?? false
        tileSatinSheenPresetSnapshot = tileSatinSheenPresetController?.snapshot
        lastTileSatinSheenPresetError = tileSatinSheenPresetController?.lastError
        return didUpdate
    }

    public func resetTileSatinSheenPreset() {
        tileSatinSheenPresetController?.reset()
        tileSatinSheenPresetSnapshot = tileSatinSheenPresetController?.snapshot
        lastTileSatinSheenPresetError = tileSatinSheenPresetController?.lastError
    }

    @discardableResult
    public func selectBoardInnerFrameStyle(_ style: BoardInnerFrameStyle) -> Bool {
        let didSelect = boardInnerFramePresetController?.selectStyle(style) ?? false
        boardInnerFramePresetSnapshot = boardInnerFramePresetController?.snapshot
        lastBoardInnerFramePresetError = boardInnerFramePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardInnerFrameEmphasizeOnHighScore(_ enabled: Bool) -> Bool {
        let didUpdate = boardInnerFramePresetController?.setEmphasizeOnHighScore(enabled) ?? false
        boardInnerFramePresetSnapshot = boardInnerFramePresetController?.snapshot
        lastBoardInnerFramePresetError = boardInnerFramePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardInnerFrameDimWhenPaused(_ enabled: Bool) -> Bool {
        let didUpdate = boardInnerFramePresetController?.setDimWhenPaused(enabled) ?? false
        boardInnerFramePresetSnapshot = boardInnerFramePresetController?.snapshot
        lastBoardInnerFramePresetError = boardInnerFramePresetController?.lastError
        return didUpdate
    }

    public func resetBoardInnerFramePreset() {
        boardInnerFramePresetController?.reset()
        boardInnerFramePresetSnapshot = boardInnerFramePresetController?.snapshot
        lastBoardInnerFramePresetError = boardInnerFramePresetController?.lastError
    }

    @discardableResult
    public func selectTileInnerGlowStyle(_ style: TileInnerGlowStyle) -> Bool {
        let didSelect = tileInnerGlowPresetController?.selectStyle(style) ?? false
        tileInnerGlowPresetSnapshot = tileInnerGlowPresetController?.snapshot
        lastTileInnerGlowPresetError = tileInnerGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileInnerGlowBoostOnMergeChain(_ enabled: Bool) -> Bool {
        let didUpdate = tileInnerGlowPresetController?.setBoostOnMergeChain(enabled) ?? false
        tileInnerGlowPresetSnapshot = tileInnerGlowPresetController?.snapshot
        lastTileInnerGlowPresetError = tileInnerGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileInnerGlowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileInnerGlowPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileInnerGlowPresetSnapshot = tileInnerGlowPresetController?.snapshot
        lastTileInnerGlowPresetError = tileInnerGlowPresetController?.lastError
        return didUpdate
    }

    public func resetTileInnerGlowPreset() {
        tileInnerGlowPresetController?.reset()
        tileInnerGlowPresetSnapshot = tileInnerGlowPresetController?.snapshot
        lastTileInnerGlowPresetError = tileInnerGlowPresetController?.lastError
    }

    @discardableResult
    public func selectBoardSurfaceSheenStyle(_ style: BoardSurfaceSheenStyle) -> Bool {
        let didSelect = boardSurfaceSheenPresetController?.selectStyle(style) ?? false
        boardSurfaceSheenPresetSnapshot = boardSurfaceSheenPresetController?.snapshot
        lastBoardSurfaceSheenPresetError = boardSurfaceSheenPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardSurfaceSheenShiftWithTheme(_ enabled: Bool) -> Bool {
        let didUpdate = boardSurfaceSheenPresetController?.setShiftWithTheme(enabled) ?? false
        boardSurfaceSheenPresetSnapshot = boardSurfaceSheenPresetController?.snapshot
        lastBoardSurfaceSheenPresetError = boardSurfaceSheenPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardSurfaceSheenDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardSurfaceSheenPresetController?.setDimInLowPowerMode(enabled) ?? false
        boardSurfaceSheenPresetSnapshot = boardSurfaceSheenPresetController?.snapshot
        lastBoardSurfaceSheenPresetError = boardSurfaceSheenPresetController?.lastError
        return didUpdate
    }

    public func resetBoardSurfaceSheenPreset() {
        boardSurfaceSheenPresetController?.reset()
        boardSurfaceSheenPresetSnapshot = boardSurfaceSheenPresetController?.snapshot
        lastBoardSurfaceSheenPresetError = boardSurfaceSheenPresetController?.lastError
    }

    @discardableResult
    public func selectTileMatteFinishStyle(_ style: TileMatteFinishStyle) -> Bool {
        let didSelect = tileMatteFinishPresetController?.selectStyle(style) ?? false
        tileMatteFinishPresetSnapshot = tileMatteFinishPresetController?.snapshot
        lastTileMatteFinishPresetError = tileMatteFinishPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileMatteFinishEnhanceLowTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileMatteFinishPresetController?.setEnhanceLowTiles(enabled) ?? false
        tileMatteFinishPresetSnapshot = tileMatteFinishPresetController?.snapshot
        lastTileMatteFinishPresetError = tileMatteFinishPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileMatteFinishReduceWhenPaused(_ enabled: Bool) -> Bool {
        let didUpdate = tileMatteFinishPresetController?.setReduceWhenPaused(enabled) ?? false
        tileMatteFinishPresetSnapshot = tileMatteFinishPresetController?.snapshot
        lastTileMatteFinishPresetError = tileMatteFinishPresetController?.lastError
        return didUpdate
    }

    public func resetTileMatteFinishPreset() {
        tileMatteFinishPresetController?.reset()
        tileMatteFinishPresetSnapshot = tileMatteFinishPresetController?.snapshot
        lastTileMatteFinishPresetError = tileMatteFinishPresetController?.lastError
    }

    @discardableResult
    public func selectBoardRimGlowStyle(_ style: BoardRimGlowStyle) -> Bool {
        let didSelect = boardRimGlowPresetController?.selectStyle(style) ?? false
        boardRimGlowPresetSnapshot = boardRimGlowPresetController?.snapshot
        lastBoardRimGlowPresetError = boardRimGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardRimGlowPulseOnHighScore(_ enabled: Bool) -> Bool {
        let didUpdate = boardRimGlowPresetController?.setPulseOnHighScore(enabled) ?? false
        boardRimGlowPresetSnapshot = boardRimGlowPresetController?.snapshot
        lastBoardRimGlowPresetError = boardRimGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardRimGlowDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardRimGlowPresetController?.setDimInLowPowerMode(enabled) ?? false
        boardRimGlowPresetSnapshot = boardRimGlowPresetController?.snapshot
        lastBoardRimGlowPresetError = boardRimGlowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardRimGlowPreset() {
        boardRimGlowPresetController?.reset()
        boardRimGlowPresetSnapshot = boardRimGlowPresetController?.snapshot
        lastBoardRimGlowPresetError = boardRimGlowPresetController?.lastError
    }

    @discardableResult
    public func selectTileEdgeGlintStyle(_ style: TileEdgeGlintStyle) -> Bool {
        let didSelect = tileEdgeGlintPresetController?.selectStyle(style) ?? false
        tileEdgeGlintPresetSnapshot = tileEdgeGlintPresetController?.snapshot
        lastTileEdgeGlintPresetError = tileEdgeGlintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileEdgeGlintBoostOnHighTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileEdgeGlintPresetController?.setBoostOnHighTiles(enabled) ?? false
        tileEdgeGlintPresetSnapshot = tileEdgeGlintPresetController?.snapshot
        lastTileEdgeGlintPresetError = tileEdgeGlintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileEdgeGlintMuteInReducedMotion(_ enabled: Bool) -> Bool {
        let didUpdate = tileEdgeGlintPresetController?.setMuteInReducedMotion(enabled) ?? false
        tileEdgeGlintPresetSnapshot = tileEdgeGlintPresetController?.snapshot
        lastTileEdgeGlintPresetError = tileEdgeGlintPresetController?.lastError
        return didUpdate
    }

    public func resetTileEdgeGlintPreset() {
        tileEdgeGlintPresetController?.reset()
        tileEdgeGlintPresetSnapshot = tileEdgeGlintPresetController?.snapshot
        lastTileEdgeGlintPresetError = tileEdgeGlintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardOuterBevelStyle(_ style: BoardOuterBevelStyle) -> Bool {
        let didSelect = boardOuterBevelPresetController?.selectStyle(style) ?? false
        boardOuterBevelPresetSnapshot = boardOuterBevelPresetController?.snapshot
        lastBoardOuterBevelPresetError = boardOuterBevelPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardOuterBevelEmphasizeInFocusMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardOuterBevelPresetController?.setEmphasizeInFocusMode(enabled) ?? false
        boardOuterBevelPresetSnapshot = boardOuterBevelPresetController?.snapshot
        lastBoardOuterBevelPresetError = boardOuterBevelPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardOuterBevelSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardOuterBevelPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardOuterBevelPresetSnapshot = boardOuterBevelPresetController?.snapshot
        lastBoardOuterBevelPresetError = boardOuterBevelPresetController?.lastError
        return didUpdate
    }

    public func resetBoardOuterBevelPreset() {
        boardOuterBevelPresetController?.reset()
        boardOuterBevelPresetSnapshot = boardOuterBevelPresetController?.snapshot
        lastBoardOuterBevelPresetError = boardOuterBevelPresetController?.lastError
    }

    @discardableResult
    public func selectTileCornerTintStyle(_ style: TileCornerTintStyle) -> Bool {
        let didSelect = tileCornerTintPresetController?.selectStyle(style) ?? false
        tileCornerTintPresetSnapshot = tileCornerTintPresetController?.snapshot
        lastTileCornerTintPresetError = tileCornerTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileCornerTintAccentHighTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerTintPresetController?.setAccentHighTiles(enabled) ?? false
        tileCornerTintPresetSnapshot = tileCornerTintPresetController?.snapshot
        lastTileCornerTintPresetError = tileCornerTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileCornerTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileCornerTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileCornerTintPresetSnapshot = tileCornerTintPresetController?.snapshot
        lastTileCornerTintPresetError = tileCornerTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileCornerTintPreset() {
        tileCornerTintPresetController?.reset()
        tileCornerTintPresetSnapshot = tileCornerTintPresetController?.snapshot
        lastTileCornerTintPresetError = tileCornerTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardSoftBorderStyle(_ style: BoardSoftBorderStyle) -> Bool {
        let didSelect = boardSoftBorderPresetController?.selectStyle(style) ?? false
        boardSoftBorderPresetSnapshot = boardSoftBorderPresetController?.snapshot
        lastBoardSoftBorderPresetError = boardSoftBorderPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardSoftBorderHighlightActiveBoard(_ enabled: Bool) -> Bool {
        let didUpdate = boardSoftBorderPresetController?.setHighlightActiveBoard(enabled) ?? false
        boardSoftBorderPresetSnapshot = boardSoftBorderPresetController?.snapshot
        lastBoardSoftBorderPresetError = boardSoftBorderPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardSoftBorderDimWhenPaused(_ enabled: Bool) -> Bool {
        let didUpdate = boardSoftBorderPresetController?.setDimWhenPaused(enabled) ?? false
        boardSoftBorderPresetSnapshot = boardSoftBorderPresetController?.snapshot
        lastBoardSoftBorderPresetError = boardSoftBorderPresetController?.lastError
        return didUpdate
    }

    public func resetBoardSoftBorderPreset() {
        boardSoftBorderPresetController?.reset()
        boardSoftBorderPresetSnapshot = boardSoftBorderPresetController?.snapshot
        lastBoardSoftBorderPresetError = boardSoftBorderPresetController?.lastError
    }

    @discardableResult
    public func selectTileFaceGrainStyle(_ style: TileFaceGrainStyle) -> Bool {
        let didSelect = tileFaceGrainPresetController?.selectStyle(style) ?? false
        tileFaceGrainPresetSnapshot = tileFaceGrainPresetController?.snapshot
        lastTileFaceGrainPresetError = tileFaceGrainPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileFaceGrainDeepenOnWarmTheme(_ enabled: Bool) -> Bool {
        let didUpdate = tileFaceGrainPresetController?.setDeepenOnWarmTheme(enabled) ?? false
        tileFaceGrainPresetSnapshot = tileFaceGrainPresetController?.snapshot
        lastTileFaceGrainPresetError = tileFaceGrainPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileFaceGrainReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileFaceGrainPresetController?.setReduceInLowPowerMode(enabled) ?? false
        tileFaceGrainPresetSnapshot = tileFaceGrainPresetController?.snapshot
        lastTileFaceGrainPresetError = tileFaceGrainPresetController?.lastError
        return didUpdate
    }

    public func resetTileFaceGrainPreset() {
        tileFaceGrainPresetController?.reset()
        tileFaceGrainPresetSnapshot = tileFaceGrainPresetController?.snapshot
        lastTileFaceGrainPresetError = tileFaceGrainPresetController?.lastError
    }

    @discardableResult
    public func selectBoardEdgeShadowStyle(_ style: BoardEdgeShadowStyle) -> Bool {
        let didSelect = boardEdgeShadowPresetController?.selectStyle(style) ?? false
        boardEdgeShadowPresetSnapshot = boardEdgeShadowPresetController?.snapshot
        lastBoardEdgeShadowPresetError = boardEdgeShadowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardEdgeShadowExpandOnMove(_ enabled: Bool) -> Bool {
        let didUpdate = boardEdgeShadowPresetController?.setExpandOnMove(enabled) ?? false
        boardEdgeShadowPresetSnapshot = boardEdgeShadowPresetController?.snapshot
        lastBoardEdgeShadowPresetError = boardEdgeShadowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardEdgeShadowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardEdgeShadowPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardEdgeShadowPresetSnapshot = boardEdgeShadowPresetController?.snapshot
        lastBoardEdgeShadowPresetError = boardEdgeShadowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardEdgeShadowPreset() {
        boardEdgeShadowPresetController?.reset()
        boardEdgeShadowPresetSnapshot = boardEdgeShadowPresetController?.snapshot
        lastBoardEdgeShadowPresetError = boardEdgeShadowPresetController?.lastError
    }

    @discardableResult
    public func selectTileSubtleRimStyle(_ style: TileSubtleRimStyle) -> Bool {
        let didSelect = tileSubtleRimPresetController?.selectStyle(style) ?? false
        tileSubtleRimPresetSnapshot = tileSubtleRimPresetController?.snapshot
        lastTileSubtleRimPresetError = tileSubtleRimPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileSubtleRimBrightenHighTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileSubtleRimPresetController?.setBrightenHighTiles(enabled) ?? false
        tileSubtleRimPresetSnapshot = tileSubtleRimPresetController?.snapshot
        lastTileSubtleRimPresetError = tileSubtleRimPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileSubtleRimMuteWhenPaused(_ enabled: Bool) -> Bool {
        let didUpdate = tileSubtleRimPresetController?.setMuteWhenPaused(enabled) ?? false
        tileSubtleRimPresetSnapshot = tileSubtleRimPresetController?.snapshot
        lastTileSubtleRimPresetError = tileSubtleRimPresetController?.lastError
        return didUpdate
    }

    public func resetTileSubtleRimPreset() {
        tileSubtleRimPresetController?.reset()
        tileSubtleRimPresetSnapshot = tileSubtleRimPresetController?.snapshot
        lastTileSubtleRimPresetError = tileSubtleRimPresetController?.lastError
    }

    @discardableResult
    public func selectBoardAccentGlowStyle(_ style: BoardAccentGlowStyle) -> Bool {
        let didSelect = boardAccentGlowPresetController?.selectStyle(style) ?? false
        boardAccentGlowPresetSnapshot = boardAccentGlowPresetController?.snapshot
        lastBoardAccentGlowPresetError = boardAccentGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardAccentGlowReactToNewBest(_ enabled: Bool) -> Bool {
        let didUpdate = boardAccentGlowPresetController?.setReactToNewBest(enabled) ?? false
        boardAccentGlowPresetSnapshot = boardAccentGlowPresetController?.snapshot
        lastBoardAccentGlowPresetError = boardAccentGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardAccentGlowDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardAccentGlowPresetController?.setDimInLowPowerMode(enabled) ?? false
        boardAccentGlowPresetSnapshot = boardAccentGlowPresetController?.snapshot
        lastBoardAccentGlowPresetError = boardAccentGlowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardAccentGlowPreset() {
        boardAccentGlowPresetController?.reset()
        boardAccentGlowPresetSnapshot = boardAccentGlowPresetController?.snapshot
        lastBoardAccentGlowPresetError = boardAccentGlowPresetController?.lastError
    }

    @discardableResult
    public func selectBoardMatBorderStyle(_ style: BoardMatBorderStyle) -> Bool {
        let didSelect = boardMatBorderPresetController?.selectStyle(style) ?? false
        boardMatBorderPresetSnapshot = boardMatBorderPresetController?.snapshot
        lastBoardMatBorderPresetError = boardMatBorderPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardMatBorderExpandOnLargeBoard(_ enabled: Bool) -> Bool {
        let didUpdate = boardMatBorderPresetController?.setExpandOnLargeBoard(enabled) ?? false
        boardMatBorderPresetSnapshot = boardMatBorderPresetController?.snapshot
        lastBoardMatBorderPresetError = boardMatBorderPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardMatBorderMuteInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardMatBorderPresetController?.setMuteInDarkMode(enabled) ?? false
        boardMatBorderPresetSnapshot = boardMatBorderPresetController?.snapshot
        lastBoardMatBorderPresetError = boardMatBorderPresetController?.lastError
        return didUpdate
    }

    public func resetBoardMatBorderPreset() {
        boardMatBorderPresetController?.reset()
        boardMatBorderPresetSnapshot = boardMatBorderPresetController?.snapshot
        lastBoardMatBorderPresetError = boardMatBorderPresetController?.lastError
    }

    @discardableResult
    public func selectTileEdgeFadeStyle(_ style: TileEdgeFadeStyle) -> Bool {
        let didSelect = tileEdgeFadePresetController?.selectStyle(style) ?? false
        tileEdgeFadePresetSnapshot = tileEdgeFadePresetController?.snapshot
        lastTileEdgeFadePresetError = tileEdgeFadePresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileEdgeFadeSoftenLowTiles(_ enabled: Bool) -> Bool {
        let didUpdate = tileEdgeFadePresetController?.setSoftenLowTiles(enabled) ?? false
        tileEdgeFadePresetSnapshot = tileEdgeFadePresetController?.snapshot
        lastTileEdgeFadePresetError = tileEdgeFadePresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileEdgeFadeReduceWhenPaused(_ enabled: Bool) -> Bool {
        let didUpdate = tileEdgeFadePresetController?.setReduceWhenPaused(enabled) ?? false
        tileEdgeFadePresetSnapshot = tileEdgeFadePresetController?.snapshot
        lastTileEdgeFadePresetError = tileEdgeFadePresetController?.lastError
        return didUpdate
    }

    public func resetTileEdgeFadePreset() {
        tileEdgeFadePresetController?.reset()
        tileEdgeFadePresetSnapshot = tileEdgeFadePresetController?.snapshot
        lastTileEdgeFadePresetError = tileEdgeFadePresetController?.lastError
    }

    @discardableResult
    public func selectBoardInsetGlowStyle(_ style: BoardInsetGlowStyle) -> Bool {
        let didSelect = boardInsetGlowPresetController?.selectStyle(style) ?? false
        boardInsetGlowPresetSnapshot = boardInsetGlowPresetController?.snapshot
        lastBoardInsetGlowPresetError = boardInsetGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardInsetGlowBoostOnStreak(_ enabled: Bool) -> Bool {
        let didUpdate = boardInsetGlowPresetController?.setBoostOnStreak(enabled) ?? false
        boardInsetGlowPresetSnapshot = boardInsetGlowPresetController?.snapshot
        lastBoardInsetGlowPresetError = boardInsetGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardInsetGlowDimInLowPowerMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardInsetGlowPresetController?.setDimInLowPowerMode(enabled) ?? false
        boardInsetGlowPresetSnapshot = boardInsetGlowPresetController?.snapshot
        lastBoardInsetGlowPresetError = boardInsetGlowPresetController?.lastError
        return didUpdate
    }

    public func resetBoardInsetGlowPreset() {
        boardInsetGlowPresetController?.reset()
        boardInsetGlowPresetSnapshot = boardInsetGlowPresetController?.snapshot
        lastBoardInsetGlowPresetError = boardInsetGlowPresetController?.lastError
    }

    @discardableResult
    public func selectTileSurfaceHaloStyle(_ style: TileSurfaceHaloStyle) -> Bool {
        let didSelect = tileSurfaceHaloPresetController?.selectStyle(style) ?? false
        tileSurfaceHaloPresetSnapshot = tileSurfaceHaloPresetController?.snapshot
        lastTileSurfaceHaloPresetError = tileSurfaceHaloPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileSurfaceHaloAmplifyOnMerge(_ enabled: Bool) -> Bool {
        let didUpdate = tileSurfaceHaloPresetController?.setAmplifyOnMerge(enabled) ?? false
        tileSurfaceHaloPresetSnapshot = tileSurfaceHaloPresetController?.snapshot
        lastTileSurfaceHaloPresetError = tileSurfaceHaloPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileSurfaceHaloSoftenInReducedMotion(_ enabled: Bool) -> Bool {
        let didUpdate = tileSurfaceHaloPresetController?.setSoftenInReducedMotion(enabled) ?? false
        tileSurfaceHaloPresetSnapshot = tileSurfaceHaloPresetController?.snapshot
        lastTileSurfaceHaloPresetError = tileSurfaceHaloPresetController?.lastError
        return didUpdate
    }

    public func resetTileSurfaceHaloPreset() {
        tileSurfaceHaloPresetController?.reset()
        tileSurfaceHaloPresetSnapshot = tileSurfaceHaloPresetController?.snapshot
        lastTileSurfaceHaloPresetError = tileSurfaceHaloPresetController?.lastError
    }

    @discardableResult
    public func selectTileSoftGlowStyle(_ style: TileSoftGlowStyle) -> Bool {
        let didSelect = tileSoftGlowPresetController?.selectStyle(style) ?? false
        tileSoftGlowPresetSnapshot = tileSoftGlowPresetController?.snapshot
        lastTileSoftGlowPresetError = tileSoftGlowPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileSoftGlowBoostOnHighTile(_ enabled: Bool) -> Bool {
        let didUpdate = tileSoftGlowPresetController?.setBoostOnHighTile(enabled) ?? false
        tileSoftGlowPresetSnapshot = tileSoftGlowPresetController?.snapshot
        lastTileSoftGlowPresetError = tileSoftGlowPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileSoftGlowSoftenInNightMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileSoftGlowPresetController?.setSoftenInNightMode(enabled) ?? false
        tileSoftGlowPresetSnapshot = tileSoftGlowPresetController?.snapshot
        lastTileSoftGlowPresetError = tileSoftGlowPresetController?.lastError
        return didUpdate
    }

    public func resetTileSoftGlowPreset() {
        tileSoftGlowPresetController?.reset()
        tileSoftGlowPresetSnapshot = tileSoftGlowPresetController?.snapshot
        lastTileSoftGlowPresetError = tileSoftGlowPresetController?.lastError
    }

    @discardableResult
    public func selectTileTopSheenStyle(_ style: TileTopSheenStyle) -> Bool {
        let didSelect = tileTopSheenPresetController?.selectStyle(style) ?? false
        tileTopSheenPresetSnapshot = tileTopSheenPresetController?.snapshot
        lastTileTopSheenPresetError = tileTopSheenPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileTopSheenTiltWithDeviceAngle(_ enabled: Bool) -> Bool {
        let didUpdate = tileTopSheenPresetController?.setTiltWithDeviceAngle(enabled) ?? false
        tileTopSheenPresetSnapshot = tileTopSheenPresetController?.snapshot
        lastTileTopSheenPresetError = tileTopSheenPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileTopSheenSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileTopSheenPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileTopSheenPresetSnapshot = tileTopSheenPresetController?.snapshot
        lastTileTopSheenPresetError = tileTopSheenPresetController?.lastError
        return didUpdate
    }

    public func resetTileTopSheenPreset() {
        tileTopSheenPresetController?.reset()
        tileTopSheenPresetSnapshot = tileTopSheenPresetController?.snapshot
        lastTileTopSheenPresetError = tileTopSheenPresetController?.lastError
    }

    @discardableResult
    public func selectBoardEdgeSheenStyle(_ style: BoardEdgeSheenStyle) -> Bool {
        let didSelect = boardEdgeSheenPresetController?.selectStyle(style) ?? false
        boardEdgeSheenPresetSnapshot = boardEdgeSheenPresetController?.snapshot
        lastBoardEdgeSheenPresetError = boardEdgeSheenPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardEdgeSheenSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardEdgeSheenPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardEdgeSheenPresetSnapshot = boardEdgeSheenPresetController?.snapshot
        lastBoardEdgeSheenPresetError = boardEdgeSheenPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardEdgeSheenBoostOnCombo(_ enabled: Bool) -> Bool {
        let didUpdate = boardEdgeSheenPresetController?.setBoostOnCombo(enabled) ?? false
        boardEdgeSheenPresetSnapshot = boardEdgeSheenPresetController?.snapshot
        lastBoardEdgeSheenPresetError = boardEdgeSheenPresetController?.lastError
        return didUpdate
    }

    public func resetBoardEdgeSheenPreset() {
        boardEdgeSheenPresetController?.reset()
        boardEdgeSheenPresetSnapshot = boardEdgeSheenPresetController?.snapshot
        lastBoardEdgeSheenPresetError = boardEdgeSheenPresetController?.lastError
    }

    @discardableResult
    public func selectTileInnerTintStyle(_ style: TileInnerTintStyle) -> Bool {
        let didSelect = tileInnerTintPresetController?.selectStyle(style) ?? false
        tileInnerTintPresetSnapshot = tileInnerTintPresetController?.snapshot
        lastTileInnerTintPresetError = tileInnerTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileInnerTintBoostOnMerge(_ enabled: Bool) -> Bool {
        let didUpdate = tileInnerTintPresetController?.setBoostOnMerge(enabled) ?? false
        tileInnerTintPresetSnapshot = tileInnerTintPresetController?.snapshot
        lastTileInnerTintPresetError = tileInnerTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileInnerTintSoftenInLightMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileInnerTintPresetController?.setSoftenInLightMode(enabled) ?? false
        tileInnerTintPresetSnapshot = tileInnerTintPresetController?.snapshot
        lastTileInnerTintPresetError = tileInnerTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileInnerTintPreset() {
        tileInnerTintPresetController?.reset()
        tileInnerTintPresetSnapshot = tileInnerTintPresetController?.snapshot
        lastTileInnerTintPresetError = tileInnerTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardOuterTintStyle(_ style: BoardOuterTintStyle) -> Bool {
        let didSelect = boardOuterTintPresetController?.selectStyle(style) ?? false
        boardOuterTintPresetSnapshot = boardOuterTintPresetController?.snapshot
        lastBoardOuterTintPresetError = boardOuterTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardOuterTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardOuterTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardOuterTintPresetSnapshot = boardOuterTintPresetController?.snapshot
        lastBoardOuterTintPresetError = boardOuterTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardOuterTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardOuterTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardOuterTintPresetSnapshot = boardOuterTintPresetController?.snapshot
        lastBoardOuterTintPresetError = boardOuterTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardOuterTintPreset() {
        boardOuterTintPresetController?.reset()
        boardOuterTintPresetSnapshot = boardOuterTintPresetController?.snapshot
        lastBoardOuterTintPresetError = boardOuterTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileFaceTintStyle(_ style: TileFaceTintStyle) -> Bool {
        let didSelect = tileFaceTintPresetController?.selectStyle(style) ?? false
        tileFaceTintPresetSnapshot = tileFaceTintPresetController?.snapshot
        lastTileFaceTintPresetError = tileFaceTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileFaceTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileFaceTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileFaceTintPresetSnapshot = tileFaceTintPresetController?.snapshot
        lastTileFaceTintPresetError = tileFaceTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileFaceTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = tileFaceTintPresetController?.setMatchAccentColor(enabled) ?? false
        tileFaceTintPresetSnapshot = tileFaceTintPresetController?.snapshot
        lastTileFaceTintPresetError = tileFaceTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileFaceTintPreset() {
        tileFaceTintPresetController?.reset()
        tileFaceTintPresetSnapshot = tileFaceTintPresetController?.snapshot
        lastTileFaceTintPresetError = tileFaceTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardSubtleTintStyle(_ style: BoardSubtleTintStyle) -> Bool {
        let didSelect = boardSubtleTintPresetController?.selectStyle(style) ?? false
        boardSubtleTintPresetSnapshot = boardSubtleTintPresetController?.snapshot
        lastBoardSubtleTintPresetError = boardSubtleTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardSubtleTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardSubtleTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardSubtleTintPresetSnapshot = boardSubtleTintPresetController?.snapshot
        lastBoardSubtleTintPresetError = boardSubtleTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardSubtleTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardSubtleTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardSubtleTintPresetSnapshot = boardSubtleTintPresetController?.snapshot
        lastBoardSubtleTintPresetError = boardSubtleTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardSubtleTintPreset() {
        boardSubtleTintPresetController?.reset()
        boardSubtleTintPresetSnapshot = boardSubtleTintPresetController?.snapshot
        lastBoardSubtleTintPresetError = boardSubtleTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileEdgeTintStyle(_ style: TileEdgeTintStyle) -> Bool {
        let didSelect = tileEdgeTintPresetController?.selectStyle(style) ?? false
        tileEdgeTintPresetSnapshot = tileEdgeTintPresetController?.snapshot
        lastTileEdgeTintPresetError = tileEdgeTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileEdgeTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileEdgeTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileEdgeTintPresetSnapshot = tileEdgeTintPresetController?.snapshot
        lastTileEdgeTintPresetError = tileEdgeTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileEdgeTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = tileEdgeTintPresetController?.setMatchAccentColor(enabled) ?? false
        tileEdgeTintPresetSnapshot = tileEdgeTintPresetController?.snapshot
        lastTileEdgeTintPresetError = tileEdgeTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileEdgeTintPreset() {
        tileEdgeTintPresetController?.reset()
        tileEdgeTintPresetSnapshot = tileEdgeTintPresetController?.snapshot
        lastTileEdgeTintPresetError = tileEdgeTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardEdgeTintStyle(_ style: BoardEdgeTintStyle) -> Bool {
        let didSelect = boardEdgeTintPresetController?.selectStyle(style) ?? false
        boardEdgeTintPresetSnapshot = boardEdgeTintPresetController?.snapshot
        lastBoardEdgeTintPresetError = boardEdgeTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardEdgeTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardEdgeTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardEdgeTintPresetSnapshot = boardEdgeTintPresetController?.snapshot
        lastBoardEdgeTintPresetError = boardEdgeTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardEdgeTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardEdgeTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardEdgeTintPresetSnapshot = boardEdgeTintPresetController?.snapshot
        lastBoardEdgeTintPresetError = boardEdgeTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardEdgeTintPreset() {
        boardEdgeTintPresetController?.reset()
        boardEdgeTintPresetSnapshot = boardEdgeTintPresetController?.snapshot
        lastBoardEdgeTintPresetError = boardEdgeTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardTopTintStyle(_ style: BoardTopTintStyle) -> Bool {
        let didSelect = boardTopTintPresetController?.selectStyle(style) ?? false
        boardTopTintPresetSnapshot = boardTopTintPresetController?.snapshot
        lastBoardTopTintPresetError = boardTopTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardTopTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardTopTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardTopTintPresetSnapshot = boardTopTintPresetController?.snapshot
        lastBoardTopTintPresetError = boardTopTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardTopTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardTopTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardTopTintPresetSnapshot = boardTopTintPresetController?.snapshot
        lastBoardTopTintPresetError = boardTopTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardTopTintPreset() {
        boardTopTintPresetController?.reset()
        boardTopTintPresetSnapshot = boardTopTintPresetController?.snapshot
        lastBoardTopTintPresetError = boardTopTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileTopTintStyle(_ style: TileTopTintStyle) -> Bool {
        let didSelect = tileTopTintPresetController?.selectStyle(style) ?? false
        tileTopTintPresetSnapshot = tileTopTintPresetController?.snapshot
        lastTileTopTintPresetError = tileTopTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileTopTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileTopTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileTopTintPresetSnapshot = tileTopTintPresetController?.snapshot
        lastTileTopTintPresetError = tileTopTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileTopTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = tileTopTintPresetController?.setMatchAccentColor(enabled) ?? false
        tileTopTintPresetSnapshot = tileTopTintPresetController?.snapshot
        lastTileTopTintPresetError = tileTopTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileTopTintPreset() {
        tileTopTintPresetController?.reset()
        tileTopTintPresetSnapshot = tileTopTintPresetController?.snapshot
        lastTileTopTintPresetError = tileTopTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardBottomTintStyle(_ style: BoardBottomTintStyle) -> Bool {
        let didSelect = boardBottomTintPresetController?.selectStyle(style) ?? false
        boardBottomTintPresetSnapshot = boardBottomTintPresetController?.snapshot
        lastBoardBottomTintPresetError = boardBottomTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardBottomTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardBottomTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardBottomTintPresetSnapshot = boardBottomTintPresetController?.snapshot
        lastBoardBottomTintPresetError = boardBottomTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardBottomTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardBottomTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardBottomTintPresetSnapshot = boardBottomTintPresetController?.snapshot
        lastBoardBottomTintPresetError = boardBottomTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardBottomTintPreset() {
        boardBottomTintPresetController?.reset()
        boardBottomTintPresetSnapshot = boardBottomTintPresetController?.snapshot
        lastBoardBottomTintPresetError = boardBottomTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileBottomTintStyle(_ style: TileBottomTintStyle) -> Bool {
        let didSelect = tileBottomTintPresetController?.selectStyle(style) ?? false
        tileBottomTintPresetSnapshot = tileBottomTintPresetController?.snapshot
        lastTileBottomTintPresetError = tileBottomTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileBottomTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileBottomTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileBottomTintPresetSnapshot = tileBottomTintPresetController?.snapshot
        lastTileBottomTintPresetError = tileBottomTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileBottomTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = tileBottomTintPresetController?.setMatchAccentColor(enabled) ?? false
        tileBottomTintPresetSnapshot = tileBottomTintPresetController?.snapshot
        lastTileBottomTintPresetError = tileBottomTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileBottomTintPreset() {
        tileBottomTintPresetController?.reset()
        tileBottomTintPresetSnapshot = tileBottomTintPresetController?.snapshot
        lastTileBottomTintPresetError = tileBottomTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardLeftTintStyle(_ style: BoardLeftTintStyle) -> Bool {
        let didSelect = boardLeftTintPresetController?.selectStyle(style) ?? false
        boardLeftTintPresetSnapshot = boardLeftTintPresetController?.snapshot
        lastBoardLeftTintPresetError = boardLeftTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardLeftTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardLeftTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardLeftTintPresetSnapshot = boardLeftTintPresetController?.snapshot
        lastBoardLeftTintPresetError = boardLeftTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardLeftTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardLeftTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardLeftTintPresetSnapshot = boardLeftTintPresetController?.snapshot
        lastBoardLeftTintPresetError = boardLeftTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardLeftTintPreset() {
        boardLeftTintPresetController?.reset()
        boardLeftTintPresetSnapshot = boardLeftTintPresetController?.snapshot
        lastBoardLeftTintPresetError = boardLeftTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardRightTintStyle(_ style: BoardRightTintStyle) -> Bool {
        let didSelect = boardRightTintPresetController?.selectStyle(style) ?? false
        boardRightTintPresetSnapshot = boardRightTintPresetController?.snapshot
        lastBoardRightTintPresetError = boardRightTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardRightTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardRightTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardRightTintPresetSnapshot = boardRightTintPresetController?.snapshot
        lastBoardRightTintPresetError = boardRightTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardRightTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardRightTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardRightTintPresetSnapshot = boardRightTintPresetController?.snapshot
        lastBoardRightTintPresetError = boardRightTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardRightTintPreset() {
        boardRightTintPresetController?.reset()
        boardRightTintPresetSnapshot = boardRightTintPresetController?.snapshot
        lastBoardRightTintPresetError = boardRightTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileRightTintStyle(_ style: TileRightTintStyle) -> Bool {
        let didSelect = tileRightTintPresetController?.selectStyle(style) ?? false
        tileRightTintPresetSnapshot = tileRightTintPresetController?.snapshot
        lastTileRightTintPresetError = tileRightTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileRightTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileRightTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileRightTintPresetSnapshot = tileRightTintPresetController?.snapshot
        lastTileRightTintPresetError = tileRightTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileRightTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = tileRightTintPresetController?.setMatchAccentColor(enabled) ?? false
        tileRightTintPresetSnapshot = tileRightTintPresetController?.snapshot
        lastTileRightTintPresetError = tileRightTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileRightTintPreset() {
        tileRightTintPresetController?.reset()
        tileRightTintPresetSnapshot = tileRightTintPresetController?.snapshot
        lastTileRightTintPresetError = tileRightTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileLeftTintStyle(_ style: TileLeftTintStyle) -> Bool {
        let didSelect = tileLeftTintPresetController?.selectStyle(style) ?? false
        tileLeftTintPresetSnapshot = tileLeftTintPresetController?.snapshot
        lastTileLeftTintPresetError = tileLeftTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileLeftTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileLeftTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileLeftTintPresetSnapshot = tileLeftTintPresetController?.snapshot
        lastTileLeftTintPresetError = tileLeftTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileLeftTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = tileLeftTintPresetController?.setMatchAccentColor(enabled) ?? false
        tileLeftTintPresetSnapshot = tileLeftTintPresetController?.snapshot
        lastTileLeftTintPresetError = tileLeftTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileLeftTintPreset() {
        tileLeftTintPresetController?.reset()
        tileLeftTintPresetSnapshot = tileLeftTintPresetController?.snapshot
        lastTileLeftTintPresetError = tileLeftTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardCenterTintStyle(_ style: BoardCenterTintStyle) -> Bool {
        let didSelect = boardCenterTintPresetController?.selectStyle(style) ?? false
        boardCenterTintPresetSnapshot = boardCenterTintPresetController?.snapshot
        lastBoardCenterTintPresetError = boardCenterTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardCenterTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardCenterTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardCenterTintPresetSnapshot = boardCenterTintPresetController?.snapshot
        lastBoardCenterTintPresetError = boardCenterTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardCenterTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardCenterTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardCenterTintPresetSnapshot = boardCenterTintPresetController?.snapshot
        lastBoardCenterTintPresetError = boardCenterTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardCenterTintPreset() {
        boardCenterTintPresetController?.reset()
        boardCenterTintPresetSnapshot = boardCenterTintPresetController?.snapshot
        lastBoardCenterTintPresetError = boardCenterTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileCenterTintStyle(_ style: TileCenterTintStyle) -> Bool {
        let didSelect = tileCenterTintPresetController?.selectStyle(style) ?? false
        tileCenterTintPresetSnapshot = tileCenterTintPresetController?.snapshot
        lastTileCenterTintPresetError = tileCenterTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileCenterTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileCenterTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileCenterTintPresetSnapshot = tileCenterTintPresetController?.snapshot
        lastTileCenterTintPresetError = tileCenterTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileCenterTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = tileCenterTintPresetController?.setMatchAccentColor(enabled) ?? false
        tileCenterTintPresetSnapshot = tileCenterTintPresetController?.snapshot
        lastTileCenterTintPresetError = tileCenterTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileCenterTintPreset() {
        tileCenterTintPresetController?.reset()
        tileCenterTintPresetSnapshot = tileCenterTintPresetController?.snapshot
        lastTileCenterTintPresetError = tileCenterTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardInnerTintStyle(_ style: BoardInnerTintStyle) -> Bool {
        let didSelect = boardInnerTintPresetController?.selectStyle(style) ?? false
        boardInnerTintPresetSnapshot = boardInnerTintPresetController?.snapshot
        lastBoardInnerTintPresetError = boardInnerTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardInnerTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardInnerTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardInnerTintPresetSnapshot = boardInnerTintPresetController?.snapshot
        lastBoardInnerTintPresetError = boardInnerTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardInnerTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardInnerTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardInnerTintPresetSnapshot = boardInnerTintPresetController?.snapshot
        lastBoardInnerTintPresetError = boardInnerTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardInnerTintPreset() {
        boardInnerTintPresetController?.reset()
        boardInnerTintPresetSnapshot = boardInnerTintPresetController?.snapshot
        lastBoardInnerTintPresetError = boardInnerTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardBackTintStyle(_ style: BoardBackTintStyle) -> Bool {
        let didSelect = boardBackTintPresetController?.selectStyle(style) ?? false
        boardBackTintPresetSnapshot = boardBackTintPresetController?.snapshot
        lastBoardBackTintPresetError = boardBackTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardBackTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardBackTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardBackTintPresetSnapshot = boardBackTintPresetController?.snapshot
        lastBoardBackTintPresetError = boardBackTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardBackTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardBackTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardBackTintPresetSnapshot = boardBackTintPresetController?.snapshot
        lastBoardBackTintPresetError = boardBackTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardBackTintPreset() {
        boardBackTintPresetController?.reset()
        boardBackTintPresetSnapshot = boardBackTintPresetController?.snapshot
        lastBoardBackTintPresetError = boardBackTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileBackTintStyle(_ style: TileBackTintStyle) -> Bool {
        let didSelect = tileBackTintPresetController?.selectStyle(style) ?? false
        tileBackTintPresetSnapshot = tileBackTintPresetController?.snapshot
        lastTileBackTintPresetError = tileBackTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileBackTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileBackTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileBackTintPresetSnapshot = tileBackTintPresetController?.snapshot
        lastTileBackTintPresetError = tileBackTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileBackTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = tileBackTintPresetController?.setMatchAccentColor(enabled) ?? false
        tileBackTintPresetSnapshot = tileBackTintPresetController?.snapshot
        lastTileBackTintPresetError = tileBackTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileBackTintPreset() {
        tileBackTintPresetController?.reset()
        tileBackTintPresetSnapshot = tileBackTintPresetController?.snapshot
        lastTileBackTintPresetError = tileBackTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardBaseTintStyle(_ style: BoardBaseTintStyle) -> Bool {
        let didSelect = boardBaseTintPresetController?.selectStyle(style) ?? false
        boardBaseTintPresetSnapshot = boardBaseTintPresetController?.snapshot
        lastBoardBaseTintPresetError = boardBaseTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardBaseTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardBaseTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardBaseTintPresetSnapshot = boardBaseTintPresetController?.snapshot
        lastBoardBaseTintPresetError = boardBaseTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardBaseTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardBaseTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardBaseTintPresetSnapshot = boardBaseTintPresetController?.snapshot
        lastBoardBaseTintPresetError = boardBaseTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardBaseTintPreset() {
        boardBaseTintPresetController?.reset()
        boardBaseTintPresetSnapshot = boardBaseTintPresetController?.snapshot
        lastBoardBaseTintPresetError = boardBaseTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileBaseTintStyle(_ style: TileBaseTintStyle) -> Bool {
        let didSelect = tileBaseTintPresetController?.selectStyle(style) ?? false
        tileBaseTintPresetSnapshot = tileBaseTintPresetController?.snapshot
        lastTileBaseTintPresetError = tileBaseTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileBaseTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileBaseTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileBaseTintPresetSnapshot = tileBaseTintPresetController?.snapshot
        lastTileBaseTintPresetError = tileBaseTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileBaseTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = tileBaseTintPresetController?.setMatchAccentColor(enabled) ?? false
        tileBaseTintPresetSnapshot = tileBaseTintPresetController?.snapshot
        lastTileBaseTintPresetError = tileBaseTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileBaseTintPreset() {
        tileBaseTintPresetController?.reset()
        tileBaseTintPresetSnapshot = tileBaseTintPresetController?.snapshot
        lastTileBaseTintPresetError = tileBaseTintPresetController?.lastError
    }

    @discardableResult
    public func selectBoardSurfaceTintStyle(_ style: BoardSurfaceTintStyle) -> Bool {
        let didSelect = boardSurfaceTintPresetController?.selectStyle(style) ?? false
        boardSurfaceTintPresetSnapshot = boardSurfaceTintPresetController?.snapshot
        lastBoardSurfaceTintPresetError = boardSurfaceTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setBoardSurfaceTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = boardSurfaceTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        boardSurfaceTintPresetSnapshot = boardSurfaceTintPresetController?.snapshot
        lastBoardSurfaceTintPresetError = boardSurfaceTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setBoardSurfaceTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = boardSurfaceTintPresetController?.setMatchAccentColor(enabled) ?? false
        boardSurfaceTintPresetSnapshot = boardSurfaceTintPresetController?.snapshot
        lastBoardSurfaceTintPresetError = boardSurfaceTintPresetController?.lastError
        return didUpdate
    }

    public func resetBoardSurfaceTintPreset() {
        boardSurfaceTintPresetController?.reset()
        boardSurfaceTintPresetSnapshot = boardSurfaceTintPresetController?.snapshot
        lastBoardSurfaceTintPresetError = boardSurfaceTintPresetController?.lastError
    }

    @discardableResult
    public func selectTileSurfaceTintStyle(_ style: TileSurfaceTintStyle) -> Bool {
        let didSelect = tileSurfaceTintPresetController?.selectStyle(style) ?? false
        tileSurfaceTintPresetSnapshot = tileSurfaceTintPresetController?.snapshot
        lastTileSurfaceTintPresetError = tileSurfaceTintPresetController?.lastError
        return didSelect
    }

    @discardableResult
    public func setTileSurfaceTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        let didUpdate = tileSurfaceTintPresetController?.setSoftenInDarkMode(enabled) ?? false
        tileSurfaceTintPresetSnapshot = tileSurfaceTintPresetController?.snapshot
        lastTileSurfaceTintPresetError = tileSurfaceTintPresetController?.lastError
        return didUpdate
    }

    @discardableResult
    public func setTileSurfaceTintMatchAccentColor(_ enabled: Bool) -> Bool {
        let didUpdate = tileSurfaceTintPresetController?.setMatchAccentColor(enabled) ?? false
        tileSurfaceTintPresetSnapshot = tileSurfaceTintPresetController?.snapshot
        lastTileSurfaceTintPresetError = tileSurfaceTintPresetController?.lastError
        return didUpdate
    }

    public func resetTileSurfaceTintPreset() {
        tileSurfaceTintPresetController?.reset()
        tileSurfaceTintPresetSnapshot = tileSurfaceTintPresetController?.snapshot
        lastTileSurfaceTintPresetError = tileSurfaceTintPresetController?.lastError
    }

    public func startDailyChallenge(date: Date = Date(), size: BoardSizeOption? = nil) {
        send(.startDailyChallenge(date: date, size: size ?? rootState.selectedSize))
    }

    public func retryCurrentDailyChallenge(fallbackDate: Date = Date()) {
        let targetDate: Date
        if let activeSeed = dispatcher.coordinator.activeDailySeed {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(secondsFromGMT: 0)!
            let components = DateComponents(year: activeSeed.year, month: activeSeed.month, day: activeSeed.day)
            targetDate = calendar.date(from: components) ?? fallbackDate
        } else {
            targetDate = fallbackDate
        }
        send(.startDailyChallenge(date: targetDate, size: rootState.selectedSize))
    }

    public func resetDailyChallengeStats() {
        dailyStatsController?.reset()
        refreshDailyBadgeSummary()
    }

    public func refreshDailyBadgeSummary(asOf seed: DailyChallengeSeed? = nil) {
        let targetSeed = seed ?? dispatcher.coordinator.activeDailySeed
        dailyBadgeSummary = Self.computeDailyBadgeSummary(
            controller: dailyStatsController,
            seed: targetSeed
        )
    }

    public func dismissActiveBanner() {
        guard let banner = activeBanner else {
            return
        }
        send(.dismissBanner(banner.kind.key))
    }

    public func toggleSettings() {
        isSettingsPresented.toggle()
    }

    public func setSettingsPresented(_ presented: Bool) {
        isSettingsPresented = presented
    }

    public func handleDrag(dx: Double, dy: Double) {
        if let sensitivity = swipeSensitivitySnapshot,
           !sensitivity.acceptsTranslation(dx: dx, dy: dy) {
            return
        }
        send(.swipe(SwipeVector(dx: dx, dy: dy)))
    }

    public func applySuggestedMove() {
        send(.applySuggestedMove)
    }

    public func continuePlayingEndless() {
        send(.continuePlayingEndless)
    }

    public var unlockedAchievementCount: Int {
        achievementSnapshot.unlockedCount
    }

    public var statisticsSummaryText: String {
        dispatcher.coordinator.statisticsTracker.summaryText
    }

    public var recentGames: [GameHistoryEntry] {
        statisticsSnapshot.recentGames
    }

    public var filteredRecentGames: [GameHistoryEntry] {
        selectedHistorySortOrder.sort(
            statisticsSnapshot.recentGames.filter { entry in
                selectedHistoryFilter.matches(entry) && selectedHistoryBoardSizeFilter.matches(entry)
            }
        )
    }

    public func selectHistoryFilter(_ filter: GameHistoryFilter) {
        guard selectedHistoryFilter != filter else {
            return
        }
        selectedHistoryFilter = filter
        lastSharedHistorySummaryText = nil
    }

    public func selectHistoryBoardSizeFilter(_ filter: GameHistoryBoardSizeFilter) {
        guard selectedHistoryBoardSizeFilter != filter else {
            return
        }
        selectedHistoryBoardSizeFilter = filter
        lastSharedHistorySummaryText = nil
    }

    public func selectHistorySortOrder(_ sortOrder: GameHistorySortOrder) {
        guard selectedHistorySortOrder != sortOrder else {
            return
        }
        selectedHistorySortOrder = sortOrder
        lastSharedHistorySummaryText = nil
    }

    public var hasActiveHistoryFilters: Bool {
        selectedHistoryFilter != .all || selectedHistoryBoardSizeFilter != .all || selectedHistorySortOrder != .newest
    }

    public func resetHistoryFilters() {
        if hasActiveHistoryFilters {
            lastSharedHistorySummaryText = nil
        }
        selectedHistoryFilter = .all
        selectedHistoryBoardSizeFilter = .all
        selectedHistorySortOrder = .newest
    }

    public func recordSharedHistorySummary(_ text: String) {
        let normalized = GameHistoryTextNormalization.normalizedSummaryText(text)
        guard !normalized.isEmpty else {
            return
        }
        lastSharedHistorySummaryText = normalized
    }

    public func resetGameStatistics() {
        dispatcher.coordinator.resetGameStatistics()
        statisticsSnapshot = dispatcher.coordinator.statisticsSnapshot
        lastSharedHistorySummaryText = nil
        resetHistoryFilters()
    }

    public func resetAchievements() {
        dispatcher.coordinator.resetAchievements()
        achievementSnapshot = dispatcher.coordinator.achievementSnapshot
        recentlyUnlockedAchievements = dispatcher.coordinator.recentlyUnlockedAchievements
    }

    public var achievementSummaryText: String {
        "\(achievementSnapshot.unlockedCount)/\(achievementSnapshot.totalCount) Achievements Unlocked"
    }

    @discardableResult
    public func shareCurrentResult() -> String {
        let text = currentResultSummary.shareText
        lastSharedResultText = text
        return text
    }

    private static func computeDailyBadgeSummary(
        controller: DailyChallengeStatsController?,
        seed: DailyChallengeSeed?
    ) -> DailyChallengeBadgeSummary? {
        guard let controller, let seed else {
            return nil
        }
        return controller.badgeSummary(asOf: seed)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleGameScreen: View {
    @ObservedObject private var viewModel: PuzzleGameViewModel
    @ObservedObject private var settingsViewModel: PuzzleSettingsViewModel
    public let dailyBadgeSummary: DailyChallengeBadgeSummary?
    public let dailyReferenceDate: Date
    public let onShareResult: ((String) -> Void)?
    public let onShareHistorySummary: ((String) -> Void)?

    public init(
        viewModel: PuzzleGameViewModel,
        settingsViewModel: PuzzleSettingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        ),
        dailyBadgeSummary: DailyChallengeBadgeSummary? = nil,
        dailyReferenceDate: Date = Date(),
        onShareHistorySummary: ((String) -> Void)? = nil,
        onShareResult: ((String) -> Void)? = nil
    ) {
        self.viewModel = viewModel
        self.settingsViewModel = settingsViewModel
        self.dailyBadgeSummary = dailyBadgeSummary
        self.dailyReferenceDate = dailyReferenceDate
        self.onShareResult = onShareResult
        self.onShareHistorySummary = onShareHistorySummary
    }

    public var activePalette: PuzzleThemePalette {
        PuzzleThemePalette.forTheme(settingsViewModel.settings.theme)
    }

    public var resolvedDailyBadgeSummary: DailyChallengeBadgeSummary? {
        dailyBadgeSummary ?? viewModel.dailyBadgeSummary
    }

    public var dailyChallengeButtonAccessibilityLabel: String {
        viewModel.isDailyChallengeActive ? "Retry Daily Challenge" : "Start Daily Challenge"
    }

    public var settingsButtonAccessibilityLabel: String {
        viewModel.isSettingsPresented ? "Close Settings" : "Open Settings"
    }

    public var dailyChallengeButtonAccessibilityHint: String {
        viewModel.isDailyChallengeActive
            ? "Restarts today's daily puzzle with the same seed"
            : "Switches to today's seeded daily puzzle"
    }

    public var settingsButtonAccessibilityHint: String {
        viewModel.isSettingsPresented
            ? "Dismisses the settings sheet"
            : "Opens sound, haptics, theme, and daily stats settings"
    }

    public var boardGestureAccessibilityHint: String {
        "Swipe up, down, left, or right to slide tiles"
    }

    public var effectiveDragMinimumDistance: CGFloat {
        CGFloat(viewModel.swipeSensitivitySnapshot?.minimumDistance ?? 12.0)
    }

    public var boardSummaryAccessibilityLabel: String {
        viewModel.currentBoardSummary.accessibilityDescription
    }

    public var isBoardEmpty: Bool {
        viewModel.isBoardEmpty
    }

    public var isBoardFull: Bool {
        viewModel.isBoardFull
    }

    public var boardFillRatio: Double {
        viewModel.boardFillRatio
    }

    public var boardOccupiedCells: Int {
        viewModel.boardOccupiedCells
    }

    public var boardEmptyCells: Int {
        viewModel.boardEmptyCells
    }

    public var boardTotalCells: Int {
        viewModel.boardTotalCells
    }

    public var boardHighestTile: Int {
        viewModel.boardHighestTile
    }

    public var boardHasMergeableMove: Bool {
        viewModel.boardHasMergeableMove
    }

    public var boardFillPercentage: Int {
        viewModel.boardFillPercentage
    }

    public var boardAccessibilityDescription: String {
        viewModel.boardAccessibilityDescription
    }

    public var boardSize: Int {
        viewModel.boardSize
    }

    public var boardScore: Int {
        viewModel.boardScore
    }

    public var boardStatus: GameStatus {
        viewModel.boardStatus
    }

    public var isBoardPlaying: Bool {
        viewModel.isBoardPlaying
    }

    public var isBoardWon: Bool {
        viewModel.isBoardWon
    }

    public var isBoardLost: Bool {
        viewModel.isBoardLost
    }

    public var suggestedMoveMergeScore: Int {
        viewModel.suggestedMoveMergeScore
    }

    public var hasMergeableSuggestedMove: Bool {
        viewModel.hasMergeableSuggestedMove
    }

    public var moveHintAccessibilityLabel: String {
        guard let direction = viewModel.suggestedMoveDirection else {
            return "No move available"
        }
        let score = viewModel.mergeScore(for: direction)
        if score > 0 {
            return "Suggested move \(direction.rawValue), +\(score) merge score"
        }
        return "Suggested move \(direction.rawValue), slide only"
    }

    public var moveHintButtonAccessibilityHint: String {
        guard let direction = viewModel.suggestedMoveDirection else {
            return "No valid move is currently available"
        }
        let score = viewModel.mergeScore(for: direction)
        if score > 0 {
            return "Applies the suggested \(direction.rawValue) move for +\(score) merge score"
        }
        return "Applies the suggested \(direction.rawValue) move"
    }

    public var screenAccessibilitySummary: String {
        let mode = viewModel.isDailyChallengeActive ? "Daily" : "Standard"
        let theme = settingsViewModel.settings.theme.rawValue
        var parts = [
            mode,
            viewModel.rootState.headerAccessibilityLabel,
            "Theme \(theme)",
            isMoveHintVisible ? "Move hints enabled" : "Move hints disabled"
        ]
        if let badge = resolvedDailyBadgeSummary {
            let completion = badge.isCompletedToday ? "Completed today" : "Not completed today"
            parts.append("\(badge.badgeText), \(completion)")
        }
        return parts.joined(separator: ", ")
    }

    public func triggerDailyChallengeAction() {
        if viewModel.isDailyChallengeActive {
            viewModel.retryCurrentDailyChallenge(fallbackDate: dailyReferenceDate)
        } else {
            viewModel.startDailyChallenge(date: dailyReferenceDate)
        }
    }

    public func triggerResetDailyStats() {
        viewModel.resetDailyChallengeStats()
    }

    public func triggerSuggestedMove() {
        viewModel.applySuggestedMove()
    }

    public func triggerContinueEndless() {
        viewModel.continuePlayingEndless()
    }

    public var isMoveHintVisible: Bool {
        settingsViewModel.settings.showMoveHints
    }

    public func makeRootView() -> PuzzleRootView {
        PuzzleRootView(
            state: viewModel.rootState,
            palette: activePalette,
            onUndo: { viewModel.send(.undo) },
            onReset: { viewModel.send(.startNewGame) },
            onSelectSize: { viewModel.send(.selectBoardSize($0)) },
            onHint: isMoveHintVisible ? { viewModel.applySuggestedMove() } : nil,
            dailyDateIdentifier: viewModel.activeDailyDateIdentifier,
            onShareResult: { text in
                viewModel.shareCurrentResult()
                onShareResult?(text)
            },
            onContinueEndless: { viewModel.continuePlayingEndless() },
            achievementSnapshot: viewModel.achievementSnapshot,
            milestoneSnapshot: viewModel.milestoneSnapshot,
            milestoneUnlockNotice: viewModel.milestoneUnlockNotice,
            onDismissMilestoneNotice: { viewModel.dismissMilestoneUnlockNotice() },
            milestoneStoreError: viewModel.lastMilestoneStoreError,
            onResetMilestones: { viewModel.resetTileMilestones() },
            dailyPlayGoalSnapshot: viewModel.dailyPlayGoalSnapshot,
            dailyPlayGoalStoreError: viewModel.lastDailyPlayGoalStoreError,
            onResetDailyPlayGoal: { viewModel.resetDailyPlayGoal() },
            coinWalletSnapshot: viewModel.coinWalletSnapshot,
            coinWalletError: viewModel.lastCoinWalletError,
            onResetCoinWallet: { viewModel.resetCoinWallet() },
            hintQuotaSnapshot: viewModel.hintQuotaSnapshot,
            hintQuotaCountdownSeconds: viewModel.hintQuotaCountdownSeconds(),
            hintQuotaError: viewModel.lastHintQuotaError,
            onResetHintQuota: { viewModel.resetHintQuota() },
            powerUpSnapshot: viewModel.powerUpSnapshot,
            powerUpErrorMessage: viewModel.lastPowerUpStoreError?.userFacingMessage ?? viewModel.lastPowerUpUsageError?.userFacingMessage,
            onSelectPowerUp: { viewModel.usePowerUp($0) },
            onResetPowerUps: { viewModel.resetPowerUps() },
            weeklyLeaderboardSnapshot: viewModel.weeklyLeaderboardSnapshot,
            weeklyLeaderboardStoreError: viewModel.lastWeeklyLeaderboardStoreError,
            onResetWeeklyLeaderboard: { viewModel.resetWeeklyLeaderboard() },
            loginStreakSnapshot: viewModel.loginStreakSnapshot,
            loginStreakError: viewModel.lastLoginStreakError,
            onClaimLoginStreak: { _ = viewModel.claimLoginStreakReward() },
            onResetLoginStreak: { viewModel.resetLoginStreak() },
            weeklyQuestSnapshot: viewModel.weeklyQuestSnapshot,
            weeklyQuestError: viewModel.lastWeeklyQuestError,
            onClaimWeeklyQuest: { _ = viewModel.claimWeeklyQuestReward(questID: $0) },
            onResetWeeklyQuests: { viewModel.resetWeeklyQuests() },
            boardSkinSnapshot: viewModel.boardSkinSnapshot,
            boardSkinError: viewModel.lastBoardSkinError,
            onSelectBoardSkin: { _ = viewModel.selectBoardSkin($0) },
            onResetBoardSkins: { viewModel.resetBoardSkins() },
            soundHapticsProfileSnapshot: viewModel.soundHapticsProfileSnapshot,
            soundHapticsProfileError: viewModel.lastSoundHapticsProfileError,
            onSelectFeedbackPreset: { viewModel.selectFeedbackPreset($0) },
            onToggleFeedbackMute: { viewModel.toggleFeedbackMute() },
            onResetSoundHapticsProfile: { viewModel.resetSoundAndHapticsProfile() },
            moveUndoQuotaSnapshot: viewModel.moveUndoQuotaSnapshot,
            moveUndoQuotaError: viewModel.lastMoveUndoQuotaError,
            onResetMoveUndoQuota: { viewModel.resetMoveUndoQuota() },
            comboStreakSnapshot: viewModel.comboStreakSnapshot,
            comboStreakError: viewModel.lastComboStreakError,
            onResetComboStreak: { viewModel.resetComboStreak() },
            playtimeSessionSnapshot: viewModel.playtimeSessionSnapshot,
            playtimeSessionError: viewModel.lastPlaytimeSessionError,
            onResetPlaytimeSession: { viewModel.resetPlaytimeSession() },
            tilePaletteAccessibilitySnapshot: viewModel.tilePaletteAccessibilitySnapshot,
            tilePaletteAccessibilityError: viewModel.lastTilePaletteAccessibilityError,
            boardSnapshotGallerySnapshot: viewModel.boardSnapshotGallerySnapshot,
            boardSnapshotGalleryError: viewModel.lastBoardSnapshotGalleryError,
            onResetBoardSnapshotGallery: { viewModel.resetBoardSnapshotGallery() },
            tileLabelContrastPreference: viewModel.tileLabelContrastPreference,
            tileLabelContrastError: viewModel.lastTileLabelContrastError,
            dailyStreakShieldSnapshot: viewModel.dailyStreakShieldSnapshot,
            dailyStreakShieldError: viewModel.lastDailyStreakShieldError,
            onUseDailyStreakShield: {
                _ = viewModel.useDailyStreakShield(for: PuzzleGameViewModel.utcDayFormatter.string(from: Date()))
            },
            onResetDailyStreakShield: { viewModel.resetDailyStreakShield() },
            moveReplayTimelineSnapshot: viewModel.moveReplayTimelineSnapshot,
            moveReplayTimelineError: viewModel.lastMoveReplayTimelineError,
            onStepReplayBackward: { viewModel.stepReplayBackward() },
            onToggleReplayPlayback: { viewModel.toggleReplayPlayback() },
            onStepReplayForward: { viewModel.stepReplayForward() },
            onResetMoveReplayTimeline: { viewModel.resetMoveReplayTimeline() },
            gameOverInsightSnapshot: viewModel.gameOverInsightSnapshot,
            gameOverInsightError: viewModel.lastGameOverInsightError,
            onResetGameOverInsights: { viewModel.resetGameOverInsights() },
            swipeSensitivitySnapshot: viewModel.swipeSensitivitySnapshot,
            swipeSensitivityError: viewModel.lastSwipeSensitivityError,
            onSelectSwipeSensitivityPreset: { viewModel.selectSwipeSensitivityPreset($0) },
            onToggleSwipeDiagonalTolerance: { viewModel.toggleSwipeDiagonalTolerance() },
            onResetSwipeSensitivity: { viewModel.resetSwipeSensitivity() },
            onSelectTilePaletteMode: { viewModel.selectTilePaletteMode($0) },
            onToggleBoldTileLabels: { viewModel.toggleBoldTileLabels() },
            onToggleReducedTileMotion: { viewModel.toggleReducedTileMotion() },
            onResetTilePaletteAccessibility: { viewModel.resetTilePaletteAccessibility() },
            quickPauseSnapshot: viewModel.quickPauseSnapshot,
            quickPauseError: viewModel.lastQuickPauseError,
            onResumeGame: { _ = viewModel.resumeGame() },
            onResetQuickPause: { viewModel.resetQuickPause() },
            tutorialOnboardingSnapshot: viewModel.tutorialOnboardingSnapshot,
            tutorialOnboardingError: viewModel.lastTutorialOnboardingError,
            onSkipTutorial: { viewModel.skipTutorialOnboarding() },
            onRestartTutorial: { viewModel.restartTutorialOnboarding() },
            sessionBookmarkSnapshot: viewModel.sessionBookmarkSnapshot,
            sessionBookmarkError: viewModel.lastSessionBookmarkError,
            onRemoveSessionBookmark: { _ = viewModel.removeSessionBookmark(id: $0) },
            onResetSessionBookmarks: { viewModel.resetSessionBookmarks() },
            movePaceSnapshot: viewModel.movePaceSnapshot,
            movePaceError: viewModel.lastMovePaceError,
            onResetMovePace: { viewModel.resetMovePace() },
            focusModeSnapshot: viewModel.focusModeSnapshot,
            focusModeError: viewModel.lastFocusModeError,
            onSelectFocusModePreset: { _ = viewModel.selectFocusModePreset($0) },
            onResetFocusMode: { viewModel.resetFocusMode() },
            personalBestArchiveSnapshot: viewModel.personalBestArchiveSnapshot,
            personalBestArchiveError: viewModel.lastPersonalBestArchiveError,
            onResetPersonalBestArchive: { viewModel.resetPersonalBestArchive() },
            warmupDrillSnapshot: viewModel.warmupDrillSnapshot,
            warmupDrillError: viewModel.lastWarmupDrillError,
            onResetWarmupDrill: { viewModel.resetWarmupDrill() },
            cornerAnchorSnapshot: viewModel.cornerAnchorSnapshot,
            cornerAnchorError: viewModel.lastCornerAnchorError,
            onSelectCornerAnchor: { _ = viewModel.selectPreferredCornerAnchor($0) },
            onResetCornerAnchor: { viewModel.resetCornerAnchor() },
            mergeEfficiencySnapshot: viewModel.mergeEfficiencySnapshot,
            mergeEfficiencyError: viewModel.lastMergeEfficiencyError,
            onResetMergeEfficiency: { viewModel.resetMergeEfficiency() },
            tileGoalTargetSnapshot: viewModel.tileGoalTargetSnapshot,
            tileGoalTargetError: viewModel.lastTileGoalTargetError,
            onSelectTileGoalTarget: { _ = viewModel.selectTileGoalTarget($0) },
            onResetTileGoalTarget: { viewModel.resetTileGoalTarget() },
            restReminderSnapshot: viewModel.restReminderSnapshot,
            restReminderError: viewModel.lastRestReminderError,
            onAcknowledgeRestReminderBreak: { _ = viewModel.acknowledgeRestReminderBreak() },
            onResetRestReminder: { viewModel.resetRestReminder() },
            boardPresetFavoritesSnapshot: viewModel.boardPresetFavoritesSnapshot,
            boardPresetFavoritesError: viewModel.lastBoardPresetFavoritesError,
            onSelectBoardPresetFavorite: { preset in
                if let size = BoardSizeOption(rawValue: preset.boardSize) {
                    viewModel.send(.selectBoardSize(size))
                }
                _ = viewModel.selectFocusModePreset(preset.focusPreset)
            },
            onResetBoardPresetFavorites: { viewModel.resetBoardPresetFavorites() },
            endlessScoreGoalSnapshot: viewModel.endlessScoreGoalSnapshot,
            endlessScoreGoalError: viewModel.lastEndlessScoreGoalError,
            onSelectEndlessScoreGoalTarget: { _ = viewModel.selectEndlessScoreGoalTarget($0) },
            onResetEndlessScoreGoal: { viewModel.resetEndlessScoreGoal() },
            undoStreakSnapshot: viewModel.undoStreakSnapshot,
            undoStreakError: viewModel.lastUndoStreakError,
            onResetUndoStreak: { viewModel.resetUndoStreak() },
            milestoneCelebrationSnapshot: viewModel.milestoneCelebrationSnapshot,
            milestoneCelebrationError: viewModel.lastMilestoneCelebrationError,
            onDismissMilestoneCelebration: { _ = viewModel.dismissMilestoneCelebration() },
            onResetMilestoneCelebration: { viewModel.resetMilestoneCelebration() },
            tileDiscoveryLogSnapshot: viewModel.tileDiscoveryLogSnapshot,
            tileDiscoveryLogError: viewModel.lastTileDiscoveryLogError,
            onResetTileDiscoveryLog: { viewModel.resetTileDiscoveryLog() },
            sessionGoalChecklistSnapshot: viewModel.sessionGoalChecklistSnapshot,
            sessionGoalChecklistError: viewModel.lastSessionGoalChecklistError,
            onResetSessionGoalChecklist: { viewModel.resetSessionGoalChecklist() },
            scoreTargetAlertSnapshot: viewModel.scoreTargetAlertSnapshot,
            scoreTargetAlertError: viewModel.lastScoreTargetAlertError,
            onDismissScoreTargetAlert: { _ = viewModel.dismissScoreTargetAlert() },
            onSelectScoreTarget: { _ = viewModel.setScoreTarget($0) },
            onResetScoreTargetAlert: { viewModel.resetScoreTargetAlert() },
            comboBonusBannerSnapshot: viewModel.comboBonusBannerSnapshot,
            comboBonusBannerError: viewModel.lastComboBonusBannerError,
            onDismissComboBonusBanner: { _ = viewModel.dismissComboBonusBanner() },
            onResetComboBonusBanner: { viewModel.resetComboBonusBanner() },
            dailyStreakFreezeSnapshot: viewModel.dailyStreakFreezeSnapshot,
            dailyStreakFreezeError: viewModel.lastDailyStreakFreezeError,
            dailyStreakFreezeCurrentDateKey: viewModel.activeDailyDateIdentifier ?? PuzzleGameViewModel.utcDayFormatter.string(from: Date()),
            onUseDailyStreakFreeze: { _ = viewModel.applyDailyStreakFreeze(dateKey: viewModel.activeDailyDateIdentifier ?? PuzzleGameViewModel.utcDayFormatter.string(from: Date())) },
            onResetDailyStreakFreeze: { viewModel.resetDailyStreakFreeze() },
            tileThemeFavoritesSnapshot: viewModel.tileThemeFavoritesSnapshot,
            tileThemeFavoritesError: viewModel.lastTileThemeFavoritesError,
            onSelectFavoriteTileTheme: { _ = viewModel.pinFavoriteTileTheme($0) },
            onResetTileThemeFavorites: { viewModel.resetTileThemeFavorites() },
            milestoneAudioCuePreferencesSnapshot: viewModel.milestoneAudioCuePreferencesSnapshot,
            milestoneAudioCuePreferencesError: viewModel.lastMilestoneAudioCuePreferencesError,
            onToggleMilestoneAudioCueEnabled: { let current = viewModel.milestoneAudioCuePreferencesSnapshot?.isEnabled ?? true; _ = viewModel.setMilestoneAudioCueEnabled(!current) },
            onSelectMilestoneAudioCueStyle: { _ = viewModel.selectMilestoneAudioCueStyle($0) },
            onSelectMilestoneAudioCueMinimumTile: { _ = viewModel.setMilestoneAudioCueMinimumTile($0) },
            onResetMilestoneAudioCuePreferences: { viewModel.resetMilestoneAudioCuePreferences() },
            boardRotationHintSnapshot: viewModel.boardRotationHintSnapshot,
            boardRotationHintError: viewModel.lastBoardRotationHintError,
            onDismissBoardRotationHint: { _ = viewModel.dismissBoardRotationHint() },
            onToggleBoardRotationHintEnabled: { let current = viewModel.boardRotationHintSnapshot?.isEnabled ?? true; _ = viewModel.setBoardRotationHintEnabled(!current) },
            onSelectBoardRotationHintDirection: { _ = viewModel.selectBoardRotationHintDirection($0) },
            onResetBoardRotationHint: { viewModel.resetBoardRotationHint() },
            sessionTimerModeSnapshot: viewModel.sessionTimerModeSnapshot,
            sessionTimerModeError: viewModel.lastSessionTimerModeError,
            onSelectSessionTimerStyle: { _ = viewModel.selectSessionTimerStyle($0) },
            onSelectSessionTimerCountdownMinutes: { _ = viewModel.setSessionTimerCountdownMinutes($0) },
            onToggleSessionTimerShowSeconds: { let current = viewModel.sessionTimerModeSnapshot?.showSeconds ?? true; _ = viewModel.setSessionTimerShowSeconds(!current) },
            onResetSessionTimerMode: { viewModel.resetSessionTimerMode() },
            quickRestartGuardSnapshot: viewModel.quickRestartGuardSnapshot,
            quickRestartGuardError: viewModel.lastQuickRestartGuardError,
            onToggleQuickRestartGuardEnabled: { let current = viewModel.quickRestartGuardSnapshot?.isEnabled ?? true; _ = viewModel.setQuickRestartGuardEnabled(!current) },
            onSelectQuickRestartGuardThreshold: { _ = viewModel.setQuickRestartGuardMinimumScoreThreshold($0) },
            onResetQuickRestartGuard: { viewModel.resetQuickRestartGuard() },
            mergeChainGoalSnapshot: viewModel.mergeChainGoalSnapshot,
            mergeChainGoalError: viewModel.lastMergeChainGoalError,
            onToggleMergeChainGoalEnabled: { let current = viewModel.mergeChainGoalSnapshot?.isEnabled ?? true; _ = viewModel.setMergeChainGoalEnabled(!current) },
            onSelectMergeChainGoalTarget: { _ = viewModel.setMergeChainGoalTarget($0) },
            onResetMergeChainGoal: { viewModel.resetMergeChainGoal() },
            boardContrastPresetSnapshot: viewModel.boardContrastPresetSnapshot,
            boardContrastPresetError: viewModel.lastBoardContrastPresetError,
            onSelectBoardContrastLevel: { _ = viewModel.selectBoardContrastLevel($0) },
            onToggleBoardContrastBoldLabels: { let current = viewModel.boardContrastPresetSnapshot?.boldTileLabels ?? false; _ = viewModel.setBoardContrastBoldTileLabels(!current) },
            onToggleBoardContrastOutlineEmptyCells: { let current = viewModel.boardContrastPresetSnapshot?.outlineEmptyCells ?? false; _ = viewModel.setBoardContrastOutlineEmptyCells(!current) },
            onResetBoardContrastPreset: { viewModel.resetBoardContrastPreset() },
            touchTargetSizePreferenceSnapshot: viewModel.touchTargetSizePreferenceSnapshot,
            touchTargetSizePreferenceError: viewModel.lastTouchTargetSizePreferenceError,
            onSelectTouchTargetSizeOption: { _ = viewModel.selectTouchTargetSizeOption($0) },
            onToggleTouchTargetExpandMargins: { let current = viewModel.touchTargetSizePreferenceSnapshot?.expandSwipeMargins ?? false; _ = viewModel.setTouchTargetExpandSwipeMargins(!current) },
            onResetTouchTargetSizePreference: { viewModel.resetTouchTargetSizePreference() },
            scorePopupStyleSnapshot: viewModel.scorePopupStyleSnapshot,
            scorePopupStyleError: viewModel.lastScorePopupStyleError,
            onSelectScorePopupStyle: { _ = viewModel.selectScorePopupStyle($0) },
            onSelectScorePopupMinimumPoints: { _ = viewModel.setScorePopupMinimumPoints($0) },
            onToggleScorePopupPlusSign: { let current = viewModel.scorePopupStyleSnapshot?.showPlusSign ?? true; _ = viewModel.setScorePopupShowPlusSign(!current) },
            onResetScorePopupStyle: { viewModel.resetScorePopupStyle() },
            autoSaveIntervalPreferenceSnapshot: viewModel.autoSaveIntervalPreferenceSnapshot,
            autoSaveIntervalPreferenceError: viewModel.lastAutoSaveIntervalPreferenceError,
            onSelectAutoSaveInterval: { _ = viewModel.selectAutoSaveInterval($0) },
            onToggleAutoSaveOnBackground: { let current = viewModel.autoSaveIntervalPreferenceSnapshot?.saveOnBackground ?? true; _ = viewModel.setAutoSaveOnBackground(!current) },
            onResetAutoSaveIntervalPreference: { viewModel.resetAutoSaveIntervalPreference() },
            keyboardShortcutHintBannerSnapshot: viewModel.keyboardShortcutHintBannerSnapshot,
            keyboardShortcutHintBannerError: viewModel.lastKeyboardShortcutHintBannerError,
            onSelectKeyboardShortcutHintLayout: { _ = viewModel.selectKeyboardShortcutHintLayout($0) },
            onDismissKeyboardShortcutHintBanner: { _ = viewModel.dismissKeyboardShortcutHintBanner() },
            onShowKeyboardShortcutHintBanner: { _ = viewModel.showKeyboardShortcutHintBanner() },
            onResetKeyboardShortcutHintBanner: { viewModel.resetKeyboardShortcutHintBanner() },
            idleReminderBannerSnapshot: viewModel.idleReminderBannerSnapshot,
            idleReminderBannerError: viewModel.lastIdleReminderBannerError,
            onToggleIdleReminderBannerEnabled: { let current = viewModel.idleReminderBannerSnapshot?.isEnabled ?? true; _ = viewModel.setIdleReminderBannerEnabled(!current) },
            onSelectIdleReminderBannerDelay: { _ = viewModel.setIdleReminderBannerDelaySeconds($0) },
            onResetIdleReminderBanner: { viewModel.resetIdleReminderBanner() },
            tileSpawnAnimationPresetSnapshot: viewModel.tileSpawnAnimationPresetSnapshot,
            tileSpawnAnimationPresetError: viewModel.lastTileSpawnAnimationPresetError,
            onSelectTileSpawnAnimationStyle: { _ = viewModel.selectTileSpawnAnimationStyle($0) },
            onSelectTileSpawnAnimationDuration: { _ = viewModel.selectTileSpawnAnimationDurationMilliseconds($0) },
            onToggleTileSpawnAnimationReduceMotion: { let current = viewModel.tileSpawnAnimationPresetSnapshot?.reduceMotionOverride ?? false; _ = viewModel.setTileSpawnAnimationReduceMotionOverride(!current) },
            onResetTileSpawnAnimationPreset: { viewModel.resetTileSpawnAnimationPreset() },
            undoConfirmGuardSnapshot: viewModel.undoConfirmGuardSnapshot,
            undoConfirmGuardError: viewModel.lastUndoConfirmGuardError,
            onToggleUndoConfirmGuardEnabled: { let current = viewModel.undoConfirmGuardSnapshot?.isEnabled ?? true; _ = viewModel.setUndoConfirmGuardEnabled(!current) },
            onSelectUndoConfirmGuardThreshold: { _ = viewModel.selectUndoConfirmGuardThreshold($0) },
            onToggleUndoConfirmGuardFirstUndo: { let current = viewModel.undoConfirmGuardSnapshot?.confirmEvenOnFirstUndo ?? false; _ = viewModel.setUndoConfirmGuardConfirmEvenOnFirstUndo(!current) },
            onResetUndoConfirmGuard: { viewModel.resetUndoConfirmGuard() },
            gridLineOpacityPresetSnapshot: viewModel.gridLineOpacityPresetSnapshot,
            gridLineOpacityPresetError: viewModel.lastGridLineOpacityPresetError,
            onSelectGridLineOpacityLevel: { _ = viewModel.selectGridLineOpacityLevel($0) },
            onToggleGridLineCornerGuideDots: { let current = viewModel.gridLineOpacityPresetSnapshot?.showCornerGuideDots ?? false; _ = viewModel.setGridLineCornerGuideDots(!current) },
            onToggleGridLineThickerOuterBorder: { let current = viewModel.gridLineOpacityPresetSnapshot?.thickerOuterBorder ?? false; _ = viewModel.setGridLineThickerOuterBorder(!current) },
            onResetGridLineOpacityPreset: { viewModel.resetGridLineOpacityPreset() },
            movePreviewHighlightSnapshot: viewModel.movePreviewHighlightSnapshot,
            movePreviewHighlightError: viewModel.lastMovePreviewHighlightError,
            onSelectMovePreviewIntensity: { _ = viewModel.selectMovePreviewIntensity($0) },
            onToggleMovePreviewMergeTargets: { let current = viewModel.movePreviewHighlightSnapshot?.highlightMergeTargets ?? true; _ = viewModel.setMovePreviewHighlightMergeTargets(!current) },
            onToggleMovePreviewEmptyDestinations: { let current = viewModel.movePreviewHighlightSnapshot?.highlightEmptyDestinations ?? false; _ = viewModel.setMovePreviewHighlightEmptyDestinations(!current) },
            onResetMovePreviewHighlight: { viewModel.resetMovePreviewHighlight() },
            cornerBadgeStyleSnapshot: viewModel.cornerBadgeStyleSnapshot,
            cornerBadgeStyleError: viewModel.lastCornerBadgeStyleError,
            onSelectCornerBadgeVariant: { _ = viewModel.selectCornerBadgeVariant($0) },
            onToggleCornerBadgeMultiplierText: { let current = viewModel.cornerBadgeStyleSnapshot?.showMultiplierText ?? true; _ = viewModel.setCornerBadgeShowMultiplierText(!current) },
            onToggleCornerBadgePulseOnNewBest: { let current = viewModel.cornerBadgeStyleSnapshot?.pulseOnNewBest ?? false; _ = viewModel.setCornerBadgePulseOnNewBest(!current) },
            onResetCornerBadgeStyle: { viewModel.resetCornerBadgeStyle() },
            hapticPatternPresetSnapshot: viewModel.hapticPatternPresetSnapshot,
            hapticPatternPresetError: viewModel.lastHapticPatternPresetError,
            onSelectHapticPatternProfile: { _ = viewModel.selectHapticPatternProfile($0) },
            onToggleHapticPatternMerge: { let current = viewModel.hapticPatternPresetSnapshot?.vibrateOnMerge ?? true; _ = viewModel.setHapticPatternVibrateOnMerge(!current) },
            onToggleHapticPatternBoundaryBump: { let current = viewModel.hapticPatternPresetSnapshot?.vibrateOnBoundaryBump ?? false; _ = viewModel.setHapticPatternVibrateOnBoundaryBump(!current) },
            onResetHapticPatternPreset: { viewModel.resetHapticPatternPreset() },
            highScoreBannerStyleSnapshot: viewModel.highScoreBannerStyleSnapshot,
            highScoreBannerStyleError: viewModel.lastHighScoreBannerStyleError,
            onSelectHighScoreBannerVariant: { _ = viewModel.selectHighScoreBannerVariant($0) },
            onToggleHighScoreBannerDeltaPoints: { let current = viewModel.highScoreBannerStyleSnapshot?.showDeltaPoints ?? true; _ = viewModel.setHighScoreBannerShowDeltaPoints(!current) },
            onSelectHighScoreBannerAutoDismissSeconds: { _ = viewModel.selectHighScoreBannerAutoDismissSeconds($0) },
            onResetHighScoreBannerStyle: { viewModel.resetHighScoreBannerStyle() },
            gestureDeadzonePresetSnapshot: viewModel.gestureDeadzonePresetSnapshot,
            gestureDeadzonePresetError: viewModel.lastGestureDeadzonePresetError,
            onSelectGestureDeadzoneDistance: { _ = viewModel.selectGestureDeadzoneDistancePoints($0) },
            onToggleGestureDeadzoneDirectionalLock: { let current = viewModel.gestureDeadzonePresetSnapshot?.requireDirectionalLock ?? true; _ = viewModel.setGestureDeadzoneDirectionalLock(!current) },
            onToggleGestureDeadzoneIgnoreEdgeSwipes: { let current = viewModel.gestureDeadzonePresetSnapshot?.ignoreEdgeSwipes ?? false; _ = viewModel.setGestureDeadzoneIgnoreEdgeSwipes(!current) },
            onResetGestureDeadzonePreset: { viewModel.resetGestureDeadzonePreset() },
            comboGlowStyleSnapshot: viewModel.comboGlowStyleSnapshot,
            comboGlowStyleError: viewModel.lastComboGlowStyleError,
            onSelectComboGlowMode: { _ = viewModel.selectComboGlowMode($0) },
            onSelectComboGlowMinimumComboCount: { _ = viewModel.selectComboGlowMinimumComboCount($0) },
            onToggleComboGlowPulseWithSound: { let current = viewModel.comboGlowStyleSnapshot?.pulseWithSound ?? true; _ = viewModel.setComboGlowPulseWithSound(!current) },
            onResetComboGlowStyle: { viewModel.resetComboGlowStyle() },
            pauseOverlayStyleSnapshot: viewModel.pauseOverlayStyleSnapshot,
            pauseOverlayStyleError: viewModel.lastPauseOverlayStyleError,
            onSelectPauseOverlayBackdrop: { _ = viewModel.selectPauseOverlayBackdrop($0) },
            onTogglePauseOverlayHideBoardTiles: { let current = viewModel.pauseOverlayStyleSnapshot?.hideBoardTiles ?? true; _ = viewModel.setPauseOverlayHideBoardTiles(!current) },
            onTogglePauseOverlayShowSessionSummary: { let current = viewModel.pauseOverlayStyleSnapshot?.showSessionSummary ?? true; _ = viewModel.setPauseOverlayShowSessionSummary(!current) },
            onResetPauseOverlayStyle: { viewModel.resetPauseOverlayStyle() },
            moveHistoryDensitySnapshot: viewModel.moveHistoryDensitySnapshot,
            moveHistoryDensityError: viewModel.lastMoveHistoryDensityError,
            onSelectMoveHistoryLayoutMode: { _ = viewModel.selectMoveHistoryLayoutMode($0) },
            onSelectMoveHistoryMaxEntries: { _ = viewModel.selectMoveHistoryMaxVisibleEntries($0) },
            onToggleMoveHistoryDirectionArrows: { let current = viewModel.moveHistoryDensitySnapshot?.showDirectionArrows ?? true; _ = viewModel.setMoveHistoryShowDirectionArrows(!current) },
            onResetMoveHistoryDensity: { viewModel.resetMoveHistoryDensity() },
            tileShadowDepthSnapshot: viewModel.tileShadowDepthSnapshot,
            tileShadowDepthError: viewModel.lastTileShadowDepthError,
            onSelectTileShadowLevel: { _ = viewModel.selectTileShadowLevel($0) },
            onToggleTileShadowBoostHighValueTiles: { let current = viewModel.tileShadowDepthSnapshot?.boostHighValueTiles ?? true; _ = viewModel.setTileShadowBoostHighValueTiles(!current) },
            onToggleTileShadowSoftenInDarkMode: { let current = viewModel.tileShadowDepthSnapshot?.softenInDarkMode ?? false; _ = viewModel.setTileShadowSoftenInDarkMode(!current) },
            onResetTileShadowDepth: { viewModel.resetTileShadowDepth() },
            boardPaddingPresetSnapshot: viewModel.boardPaddingPresetSnapshot,
            boardPaddingPresetError: viewModel.lastBoardPaddingPresetError,
            onSelectBoardPaddingOption: { _ = viewModel.selectBoardPaddingOption($0) },
            onToggleBoardPaddingCenterVertically: { let current = viewModel.boardPaddingPresetSnapshot?.centerVertically ?? true; _ = viewModel.setBoardPaddingCenterVertically(!current) },
            onToggleBoardPaddingCompactInLandscape: { let current = viewModel.boardPaddingPresetSnapshot?.compactInLandscape ?? true; _ = viewModel.setBoardPaddingCompactInLandscape(!current) },
            onResetBoardPaddingPreset: { viewModel.resetBoardPaddingPreset() },
            tileCornerRadiusPresetSnapshot: viewModel.tileCornerRadiusPresetSnapshot,
            tileCornerRadiusPresetError: viewModel.lastTileCornerRadiusPresetError,
            onSelectTileCornerRadiusOption: { _ = viewModel.selectTileCornerRadiusOption($0) },
            onToggleTileCornerRadiusScaleWithTileSize: { let current = viewModel.tileCornerRadiusPresetSnapshot?.scaleWithTileSize ?? true; _ = viewModel.setTileCornerRadiusScaleWithTileSize(!current) },
            onToggleTileCornerRadiusMatchBoardCorner: { let current = viewModel.tileCornerRadiusPresetSnapshot?.matchBoardCorner ?? false; _ = viewModel.setTileCornerRadiusMatchBoardCorner(!current) },
            onResetTileCornerRadiusPreset: { viewModel.resetTileCornerRadiusPreset() },
            boardBackgroundTexturePresetSnapshot: viewModel.boardBackgroundTexturePresetSnapshot,
            boardBackgroundTexturePresetError: viewModel.lastBoardBackgroundTexturePresetError,
            onSelectBoardBackgroundTexture: { _ = viewModel.selectBoardBackgroundTexture($0) },
            onToggleBoardBackgroundHighContrastSoftening: { let current = viewModel.boardBackgroundTexturePresetSnapshot?.highContrastSoftening ?? true; _ = viewModel.setBoardBackgroundHighContrastSoftening(!current) },
            onToggleBoardBackgroundMatchSystemAppearance: { let current = viewModel.boardBackgroundTexturePresetSnapshot?.matchSystemAppearance ?? true; _ = viewModel.setBoardBackgroundMatchSystemAppearance(!current) },
            onResetBoardBackgroundTexturePreset: { viewModel.resetBoardBackgroundTexturePreset() },
            moveSoundPitchPresetSnapshot: viewModel.moveSoundPitchPresetSnapshot,
            moveSoundPitchPresetError: viewModel.lastMoveSoundPitchPresetError,
            onSelectMoveSoundPitchScale: { _ = viewModel.selectMoveSoundPitchScale($0) },
            onToggleMoveSoundPitchScaleWithCombo: { let current = viewModel.moveSoundPitchPresetSnapshot?.scaleWithCombo ?? true; _ = viewModel.setMoveSoundPitchScaleWithCombo(!current) },
            onToggleMoveSoundPitchRespectSilentMode: { let current = viewModel.moveSoundPitchPresetSnapshot?.respectSilentMode ?? true; _ = viewModel.setMoveSoundPitchRespectSilentMode(!current) },
            onResetMoveSoundPitchPreset: { viewModel.resetMoveSoundPitchPreset() },
            tileFontWeightPresetSnapshot: viewModel.tileFontWeightPresetSnapshot,
            tileFontWeightPresetError: viewModel.lastTileFontWeightPresetError,
            onSelectTileFontWeight: { _ = viewModel.selectTileFontWeight($0) },
            onToggleTileFontWeightAutoShrinkLargeValues: { let current = viewModel.tileFontWeightPresetSnapshot?.autoShrinkLargeValues ?? true; _ = viewModel.setTileFontWeightAutoShrinkLargeValues(!current) },
            onToggleTileFontWeightTabularDigits: { let current = viewModel.tileFontWeightPresetSnapshot?.tabularDigits ?? true; _ = viewModel.setTileFontWeightTabularDigits(!current) },
            onResetTileFontWeightPreset: { viewModel.resetTileFontWeightPreset() },
            swipeTrailStylePresetSnapshot: viewModel.swipeTrailStylePresetSnapshot,
            swipeTrailStylePresetError: viewModel.lastSwipeTrailStylePresetError,
            onSelectSwipeTrailStyle: { _ = viewModel.selectSwipeTrailStyle($0) },
            onToggleSwipeTrailScaleWithVelocity: { let current = viewModel.swipeTrailStylePresetSnapshot?.scaleWithVelocity ?? true; _ = viewModel.setSwipeTrailScaleWithVelocity(!current) },
            onToggleSwipeTrailFadeOnRelease: { let current = viewModel.swipeTrailStylePresetSnapshot?.fadeOnRelease ?? true; _ = viewModel.setSwipeTrailFadeOnRelease(!current) },
            onResetSwipeTrailStylePreset: { viewModel.resetSwipeTrailStylePreset() },
            boardGlowFramePresetSnapshot: viewModel.boardGlowFramePresetSnapshot,
            boardGlowFramePresetError: viewModel.lastBoardGlowFramePresetError,
            onSelectBoardGlowFrameStyle: { _ = viewModel.selectBoardGlowFrameStyle($0) },
            onToggleBoardGlowFramePulseOnCombo: { let current = viewModel.boardGlowFramePresetSnapshot?.pulseOnCombo ?? true; _ = viewModel.setBoardGlowFramePulseOnCombo(!current) },
            onToggleBoardGlowFrameDimInLowPowerMode: { let current = viewModel.boardGlowFramePresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setBoardGlowFrameDimInLowPowerMode(!current) },
            onResetBoardGlowFramePreset: { viewModel.resetBoardGlowFramePreset() },
            tilePopEffectPresetSnapshot: viewModel.tilePopEffectPresetSnapshot,
            tilePopEffectPresetError: viewModel.lastTilePopEffectPresetError,
            onSelectTilePopEffect: { _ = viewModel.selectTilePopEffect($0) },
            onToggleTilePopEffectScaleWithCombo: { let current = viewModel.tilePopEffectPresetSnapshot?.scaleWithCombo ?? true; _ = viewModel.setTilePopEffectScaleWithCombo(!current) },
            onToggleTilePopEffectRespectReduceMotion: { let current = viewModel.tilePopEffectPresetSnapshot?.respectReduceMotion ?? true; _ = viewModel.setTilePopEffectRespectReduceMotion(!current) },
            onResetTilePopEffectPreset: { viewModel.resetTilePopEffectPreset() },
            victoryConfettiPresetSnapshot: viewModel.victoryConfettiPresetSnapshot,
            victoryConfettiPresetError: viewModel.lastVictoryConfettiPresetError,
            onSelectVictoryConfettiStyle: { _ = viewModel.selectVictoryConfettiStyle($0) },
            onToggleVictoryConfettiReduceInLowPowerMode: { let current = viewModel.victoryConfettiPresetSnapshot?.reduceInLowPowerMode ?? true; _ = viewModel.setVictoryConfettiReduceInLowPowerMode(!current) },
            onToggleVictoryConfettiRespectReduceMotion: { let current = viewModel.victoryConfettiPresetSnapshot?.respectReduceMotion ?? true; _ = viewModel.setVictoryConfettiRespectReduceMotion(!current) },
            onResetVictoryConfettiPreset: { viewModel.resetVictoryConfettiPreset() },
            boardGridStylePresetSnapshot: viewModel.boardGridStylePresetSnapshot,
            boardGridStylePresetError: viewModel.lastBoardGridStylePresetError,
            onSelectBoardGridStyle: { _ = viewModel.selectBoardGridStyle($0) },
            onToggleBoardGridScaleWithBoardSize: { let current = viewModel.boardGridStylePresetSnapshot?.scaleWithBoardSize ?? true; _ = viewModel.setBoardGridScaleWithBoardSize(!current) },
            onToggleBoardGridBoostContrastInDarkMode: { let current = viewModel.boardGridStylePresetSnapshot?.boostContrastInDarkMode ?? true; _ = viewModel.setBoardGridBoostContrastInDarkMode(!current) },
            onResetBoardGridStylePreset: { viewModel.resetBoardGridStylePreset() },
            scoreMilestoneAlertPresetSnapshot: viewModel.scoreMilestoneAlertPresetSnapshot,
            scoreMilestoneAlertPresetError: viewModel.lastScoreMilestoneAlertPresetError,
            onSelectScoreMilestoneAlertStyle: { _ = viewModel.selectScoreMilestoneAlertStyle($0) },
            onToggleScoreMilestoneAlertRespectDoNotDisturb: { let current = viewModel.scoreMilestoneAlertPresetSnapshot?.respectDoNotDisturb ?? true; _ = viewModel.setScoreMilestoneAlertRespectDoNotDisturb(!current) },
            onToggleScoreMilestoneAlertBoostHighContrast: { let current = viewModel.scoreMilestoneAlertPresetSnapshot?.boostHighContrast ?? true; _ = viewModel.setScoreMilestoneAlertBoostHighContrast(!current) },
            onResetScoreMilestoneAlertPreset: { viewModel.resetScoreMilestoneAlertPreset() },
            turnHintDelayPresetSnapshot: viewModel.turnHintDelayPresetSnapshot,
            turnHintDelayPresetError: viewModel.lastTurnHintDelayPresetError,
            onSelectTurnHintDelayPreset: { _ = viewModel.selectTurnHintDelayPreset($0) },
            onToggleTurnHintDelayShortenForBeginners: { let current = viewModel.turnHintDelayPresetSnapshot?.shortenForBeginners ?? true; _ = viewModel.setTurnHintDelayShortenForBeginners(!current) },
            onToggleTurnHintDelayPauseWhenIdleOverLimit: { let current = viewModel.turnHintDelayPresetSnapshot?.pauseWhenIdleOverLimit ?? true; _ = viewModel.setTurnHintDelayPauseWhenIdleOverLimit(!current) },
            onResetTurnHintDelayPreset: { viewModel.resetTurnHintDelayPreset() },
            tileLabelFormatPresetSnapshot: viewModel.tileLabelFormatPresetSnapshot,
            tileLabelFormatPresetError: viewModel.lastTileLabelFormatPresetError,
            onSelectTileLabelFormat: { _ = viewModel.selectTileLabelFormat($0) },
            onToggleTileLabelFormatUppercaseSuffix: { let current = viewModel.tileLabelFormatPresetSnapshot?.uppercaseSuffix ?? true; _ = viewModel.setTileLabelFormatUppercaseSuffix(!current) },
            onToggleTileLabelFormatShowBasePrefix: { let current = viewModel.tileLabelFormatPresetSnapshot?.showBasePrefix ?? false; _ = viewModel.setTileLabelFormatShowBasePrefix(!current) },
            onResetTileLabelFormatPreset: { viewModel.resetTileLabelFormatPreset() },
            mergeStreakBannerPresetSnapshot: viewModel.mergeStreakBannerPresetSnapshot,
            mergeStreakBannerPresetError: viewModel.lastMergeStreakBannerPresetError,
            onSelectMergeStreakBannerStyle: { _ = viewModel.selectMergeStreakBannerStyle($0) },
            onToggleMergeStreakBannerShowMultiplierBadge: { let current = viewModel.mergeStreakBannerPresetSnapshot?.showMultiplierBadge ?? true; _ = viewModel.setMergeStreakBannerShowMultiplierBadge(!current) },
            onToggleMergeStreakBannerKeepVisibleDuringCombo: { let current = viewModel.mergeStreakBannerPresetSnapshot?.keepVisibleDuringCombo ?? true; _ = viewModel.setMergeStreakBannerKeepVisibleDuringCombo(!current) },
            onResetMergeStreakBannerPreset: { viewModel.resetMergeStreakBannerPreset() },
            gameOverSummaryStylePresetSnapshot: viewModel.gameOverSummaryStylePresetSnapshot,
            gameOverSummaryStylePresetError: viewModel.lastGameOverSummaryStylePresetError,
            onSelectGameOverSummaryStyle: { _ = viewModel.selectGameOverSummaryStyle($0) },
            onToggleGameOverSummaryBoostHighContrast: { let current = viewModel.gameOverSummaryStylePresetSnapshot?.boostHighContrast ?? true; _ = viewModel.setGameOverSummaryBoostHighContrast(!current) },
            onToggleGameOverSummaryIncludeShareBadge: { let current = viewModel.gameOverSummaryStylePresetSnapshot?.includeShareBadge ?? false; _ = viewModel.setGameOverSummaryIncludeShareBadge(!current) },
            onResetGameOverSummaryStylePreset: { viewModel.resetGameOverSummaryStylePreset() },
            tileShimmerEffectPresetSnapshot: viewModel.tileShimmerEffectPresetSnapshot,
            tileShimmerEffectPresetError: viewModel.lastTileShimmerEffectPresetError,
            onSelectTileShimmerEffectStyle: { _ = viewModel.selectTileShimmerEffectStyle($0) },
            onToggleTileShimmerPauseForReduceMotion: { let current = viewModel.tileShimmerEffectPresetSnapshot?.pauseForReduceMotion ?? true; _ = viewModel.setTileShimmerPauseForReduceMotion(!current) },
            onToggleTileShimmerHighlightMergedOnly: { let current = viewModel.tileShimmerEffectPresetSnapshot?.highlightMergedOnly ?? false; _ = viewModel.setTileShimmerHighlightMergedOnly(!current) },
            onResetTileShimmerEffectPreset: { viewModel.resetTileShimmerEffectPreset() },
            boardBorderStylePresetSnapshot: viewModel.boardBorderStylePresetSnapshot,
            boardBorderStylePresetError: viewModel.lastBoardBorderStylePresetError,
            onSelectBoardBorderStyle: { _ = viewModel.selectBoardBorderStyle($0) },
            onToggleBoardBorderAdaptToHighContrast: { let current = viewModel.boardBorderStylePresetSnapshot?.adaptToHighContrast ?? true; _ = viewModel.setBoardBorderAdaptToHighContrast(!current) },
            onToggleBoardBorderMatchBoardThemeTint: { let current = viewModel.boardBorderStylePresetSnapshot?.matchBoardThemeTint ?? true; _ = viewModel.setBoardBorderMatchBoardThemeTint(!current) },
            onResetBoardBorderStylePreset: { viewModel.resetBoardBorderStylePreset() },
            tileElevationShadowPresetSnapshot: viewModel.tileElevationShadowPresetSnapshot,
            tileElevationShadowPresetError: viewModel.lastTileElevationShadowPresetError,
            onSelectTileElevationShadowDepth: { _ = viewModel.selectTileElevationShadowDepth($0) },
            onToggleTileElevationShadowFlattenInDarkMode: { let current = viewModel.tileElevationShadowPresetSnapshot?.flattenInDarkMode ?? false; _ = viewModel.setTileElevationShadowFlattenInDarkMode(!current) },
            onToggleTileElevationShadowEmphasizeHighValueTiles: { let current = viewModel.tileElevationShadowPresetSnapshot?.emphasizeHighValueTiles ?? true; _ = viewModel.setTileElevationShadowEmphasizeHighValueTiles(!current) },
            onResetTileElevationShadowPreset: { viewModel.resetTileElevationShadowPreset() },
            scoreBadgeLayoutPresetSnapshot: viewModel.scoreBadgeLayoutPresetSnapshot,
            scoreBadgeLayoutPresetError: viewModel.lastScoreBadgeLayoutPresetError,
            onSelectScoreBadgeLayout: { _ = viewModel.selectScoreBadgeLayout($0) },
            onToggleScoreBadgeShowBestDelta: { let current = viewModel.scoreBadgeLayoutPresetSnapshot?.showBestDelta ?? true; _ = viewModel.setScoreBadgeShowBestDelta(!current) },
            onToggleScoreBadgeAlignNumbersTrailing: { let current = viewModel.scoreBadgeLayoutPresetSnapshot?.alignNumbersTrailing ?? false; _ = viewModel.setScoreBadgeAlignNumbersTrailing(!current) },
            onResetScoreBadgeLayoutPreset: { viewModel.resetScoreBadgeLayoutPreset() },
            undoButtonPlacementPresetSnapshot: viewModel.undoButtonPlacementPresetSnapshot,
            undoButtonPlacementPresetError: viewModel.lastUndoButtonPlacementPresetError,
            onSelectUndoButtonPlacement: { _ = viewModel.selectUndoButtonPlacement($0) },
            onToggleUndoButtonShowRemainingCountBadge: { let current = viewModel.undoButtonPlacementPresetSnapshot?.showRemainingCountBadge ?? true; _ = viewModel.setUndoButtonShowRemainingCountBadge(!current) },
            onToggleUndoButtonConfirmInBottomBar: { let current = viewModel.undoButtonPlacementPresetSnapshot?.confirmInBottomBar ?? false; _ = viewModel.setUndoButtonConfirmInBottomBar(!current) },
            onResetUndoButtonPlacementPreset: { viewModel.resetUndoButtonPlacementPreset() },
            moveCounterStylePresetSnapshot: viewModel.moveCounterStylePresetSnapshot,
            moveCounterStylePresetError: viewModel.lastMoveCounterStylePresetError,
            onSelectMoveCounterStyle: { _ = viewModel.selectMoveCounterStyle($0) },
            onToggleMoveCounterShowMovesPerMinute: { let current = viewModel.moveCounterStylePresetSnapshot?.showMovesPerMinute ?? false; _ = viewModel.setMoveCounterShowMovesPerMinute(!current) },
            onToggleMoveCounterHighlightLowMoves: { let current = viewModel.moveCounterStylePresetSnapshot?.highlightLowMoves ?? true; _ = viewModel.setMoveCounterHighlightLowMoves(!current) },
            onResetMoveCounterStylePreset: { viewModel.resetMoveCounterStylePreset() },
            boardPaddingDensityPresetSnapshot: viewModel.boardPaddingDensityPresetSnapshot,
            boardPaddingDensityPresetError: viewModel.lastBoardPaddingDensityPresetError,
            onSelectBoardPaddingDensity: { _ = viewModel.selectBoardPaddingDensity($0) },
            onToggleBoardPaddingCompactOnSmallScreens: { let current = viewModel.boardPaddingDensityPresetSnapshot?.compactOnSmallScreens ?? true; _ = viewModel.setBoardPaddingCompactOnSmallScreens(!current) },
            onToggleBoardPaddingMirrorInnerSpacing: { let current = viewModel.boardPaddingDensityPresetSnapshot?.mirrorInnerSpacing ?? false; _ = viewModel.setBoardPaddingMirrorInnerSpacing(!current) },
            onResetBoardPaddingDensityPreset: { viewModel.resetBoardPaddingDensityPreset() },
            boardThemeAccentPresetSnapshot: viewModel.boardThemeAccentPresetSnapshot,
            boardThemeAccentPresetError: viewModel.lastBoardThemeAccentPresetError,
            onSelectBoardThemeAccent: { _ = viewModel.selectBoardThemeAccent($0) },
            onToggleBoardThemeSyncButtonsWithAccent: { let current = viewModel.boardThemeAccentPresetSnapshot?.syncButtonsWithAccent ?? true; _ = viewModel.setBoardThemeSyncButtonsWithAccent(!current) },
            onToggleBoardThemeBoostContrastInDarkMode: { let current = viewModel.boardThemeAccentPresetSnapshot?.boostContrastInDarkMode ?? true; _ = viewModel.setBoardThemeBoostContrastInDarkMode(!current) },
            onResetBoardThemeAccentPreset: { viewModel.resetBoardThemeAccentPreset() },
            boardBackdropBlurPresetSnapshot: viewModel.boardBackdropBlurPresetSnapshot,
            boardBackdropBlurPresetError: viewModel.lastBoardBackdropBlurPresetError,
            onSelectBoardBackdropBlurStyle: { _ = viewModel.selectBoardBackdropBlurStyle($0) },
            onToggleBoardBackdropBlurRespectReduceTransparency: { let current = viewModel.boardBackdropBlurPresetSnapshot?.respectReduceTransparency ?? true; _ = viewModel.setBoardBackdropBlurRespectReduceTransparency(!current) },
            onToggleBoardBackdropBlurTintWithThemeColor: { let current = viewModel.boardBackdropBlurPresetSnapshot?.tintWithThemeColor ?? false; _ = viewModel.setBoardBackdropBlurTintWithThemeColor(!current) },
            onResetBoardBackdropBlurPreset: { viewModel.resetBoardBackdropBlurPreset() },
            boardGridGapPresetSnapshot: viewModel.boardGridGapPresetSnapshot,
            boardGridGapPresetError: viewModel.lastBoardGridGapPresetError,
            onSelectBoardGridGap: { _ = viewModel.selectBoardGridGap($0) },
            onToggleBoardGridGapScaleForLargeBoards: { let current = viewModel.boardGridGapPresetSnapshot?.scaleForLargeBoards ?? true; _ = viewModel.setBoardGridGapScaleForLargeBoards(!current) },
            onToggleBoardGridGapMatchOuterPadding: { let current = viewModel.boardGridGapPresetSnapshot?.matchOuterPadding ?? false; _ = viewModel.setBoardGridGapMatchOuterPadding(!current) },
            onResetBoardGridGapPreset: { viewModel.resetBoardGridGapPreset() },
            tileSwipeTrailPresetSnapshot: viewModel.tileSwipeTrailPresetSnapshot,
            tileSwipeTrailPresetError: viewModel.lastTileSwipeTrailPresetError,
            onSelectTileSwipeTrailStyle: { _ = viewModel.selectTileSwipeTrailStyle($0) },
            onToggleTileSwipeTrailRespectReduceMotion: { let current = viewModel.tileSwipeTrailPresetSnapshot?.respectReduceMotion ?? true; _ = viewModel.setTileSwipeTrailRespectReduceMotion(!current) },
            onToggleTileSwipeTrailFadeOnMerge: { let current = viewModel.tileSwipeTrailPresetSnapshot?.fadeOnMerge ?? true; _ = viewModel.setTileSwipeTrailFadeOnMerge(!current) },
            onResetTileSwipeTrailPreset: { viewModel.resetTileSwipeTrailPreset() },
            tileMergePulsePresetSnapshot: viewModel.tileMergePulsePresetSnapshot,
            tileMergePulsePresetError: viewModel.lastTileMergePulsePresetError,
            onSelectTileMergePulseStyle: { _ = viewModel.selectTileMergePulseStyle($0) },
            onToggleTileMergePulseRespectReduceMotion: { let current = viewModel.tileMergePulsePresetSnapshot?.respectReduceMotion ?? true; _ = viewModel.setTileMergePulseRespectReduceMotion(!current) },
            onToggleTileMergePulseEmphasizeHighValueMerges: { let current = viewModel.tileMergePulsePresetSnapshot?.emphasizeHighValueMerges ?? true; _ = viewModel.setTileMergePulseEmphasizeHighValueMerges(!current) },
            onResetTileMergePulsePreset: { viewModel.resetTileMergePulsePreset() },
            boardCornerStylePresetSnapshot: viewModel.boardCornerStylePresetSnapshot,
            boardCornerStylePresetError: viewModel.lastBoardCornerStylePresetError,
            onSelectBoardCornerStyle: { _ = viewModel.selectBoardCornerStyle($0) },
            onToggleBoardCornerContinuousCurve: { let current = viewModel.boardCornerStylePresetSnapshot?.continuousCurve ?? true; _ = viewModel.setBoardCornerContinuousCurve(!current) },
            onToggleBoardCornerSyncWithTileCorners: { let current = viewModel.boardCornerStylePresetSnapshot?.syncWithTileCorners ?? false; _ = viewModel.setBoardCornerSyncWithTileCorners(!current) },
            onResetBoardCornerStylePreset: { viewModel.resetBoardCornerStylePreset() },
            boardDropShadowPresetSnapshot: viewModel.boardDropShadowPresetSnapshot,
            boardDropShadowPresetError: viewModel.lastBoardDropShadowPresetError,
            onSelectBoardDropShadowDepth: { _ = viewModel.selectBoardDropShadowDepth($0) },
            onToggleBoardDropShadowSoftenInDarkMode: { let current = viewModel.boardDropShadowPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardDropShadowSoftenInDarkMode(!current) },
            onToggleBoardDropShadowTintWithBoardTheme: { let current = viewModel.boardDropShadowPresetSnapshot?.tintWithBoardTheme ?? false; _ = viewModel.setBoardDropShadowTintWithBoardTheme(!current) },
            onResetBoardDropShadowPreset: { viewModel.resetBoardDropShadowPreset() },
            boardInnerHighlightPresetSnapshot: viewModel.boardInnerHighlightPresetSnapshot,
            boardInnerHighlightPresetError: viewModel.lastBoardInnerHighlightPresetError,
            onSelectBoardInnerHighlightStyle: { _ = viewModel.selectBoardInnerHighlightStyle($0) },
            onToggleBoardInnerHighlightSoftenInDarkMode: { let current = viewModel.boardInnerHighlightPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardInnerHighlightSoftenInDarkMode(!current) },
            onToggleBoardInnerHighlightTopEdgeOnly: { let current = viewModel.boardInnerHighlightPresetSnapshot?.topEdgeOnly ?? true; _ = viewModel.setBoardInnerHighlightTopEdgeOnly(!current) },
            onResetBoardInnerHighlightPreset: { viewModel.resetBoardInnerHighlightPreset() },
            tileLabelWeightPresetSnapshot: viewModel.tileLabelWeightPresetSnapshot,
            tileLabelWeightPresetError: viewModel.lastTileLabelWeightPresetError,
            onSelectTileLabelWeight: { _ = viewModel.selectTileLabelWeight($0) },
            onToggleTileLabelWeightRespectLegibilitySetting: { let current = viewModel.tileLabelWeightPresetSnapshot?.respectLegibilitySetting ?? true; _ = viewModel.setTileLabelWeightRespectLegibilitySetting(!current) },
            onToggleTileLabelWeightLightenHighValueTiles: { let current = viewModel.tileLabelWeightPresetSnapshot?.lightenHighValueTiles ?? false; _ = viewModel.setTileLabelWeightLightenHighValueTiles(!current) },
            onResetTileLabelWeightPreset: { viewModel.resetTileLabelWeightPreset() },
            boardSurfaceTexturePresetSnapshot: viewModel.boardSurfaceTexturePresetSnapshot,
            boardSurfaceTexturePresetError: viewModel.lastBoardSurfaceTexturePresetError,
            onSelectBoardSurfaceTexture: { _ = viewModel.selectBoardSurfaceTexture($0) },
            onToggleBoardSurfaceTextureReduceInLowPowerMode: { let current = viewModel.boardSurfaceTexturePresetSnapshot?.reduceInLowPowerMode ?? true; _ = viewModel.setBoardSurfaceTextureReduceInLowPowerMode(!current) },
            onToggleBoardSurfaceTextureSubtleInDarkMode: { let current = viewModel.boardSurfaceTexturePresetSnapshot?.subtleInDarkMode ?? true; _ = viewModel.setBoardSurfaceTextureSubtleInDarkMode(!current) },
            onResetBoardSurfaceTexturePreset: { viewModel.resetBoardSurfaceTexturePreset() },
            boardFrameThicknessPresetSnapshot: viewModel.boardFrameThicknessPresetSnapshot,
            boardFrameThicknessPresetError: viewModel.lastBoardFrameThicknessPresetError,
            onSelectBoardFrameThickness: { _ = viewModel.selectBoardFrameThickness($0) },
            onToggleBoardFrameThicknessAdaptForCompactWidth: { let current = viewModel.boardFrameThicknessPresetSnapshot?.adaptForCompactWidth ?? true; _ = viewModel.setBoardFrameThicknessAdaptForCompactWidth(!current) },
            onToggleBoardFrameThicknessHighContrastStroke: { let current = viewModel.boardFrameThicknessPresetSnapshot?.highContrastStroke ?? false; _ = viewModel.setBoardFrameThicknessHighContrastStroke(!current) },
            onResetBoardFrameThicknessPreset: { viewModel.resetBoardFrameThicknessPreset() },
            boardCornerAccentPresetSnapshot: viewModel.boardCornerAccentPresetSnapshot,
            boardCornerAccentPresetError: viewModel.lastBoardCornerAccentPresetError,
            onSelectBoardCornerAccentStyle: { _ = viewModel.selectBoardCornerAccentStyle($0) },
            onToggleBoardCornerAccentTintWithTheme: { let current = viewModel.boardCornerAccentPresetSnapshot?.tintWithTheme ?? true; _ = viewModel.setBoardCornerAccentTintWithTheme(!current) },
            onToggleBoardCornerAccentEmphasizeOnHighScore: { let current = viewModel.boardCornerAccentPresetSnapshot?.emphasizeOnHighScore ?? false; _ = viewModel.setBoardCornerAccentEmphasizeOnHighScore(!current) },
            onResetBoardCornerAccentPreset: { viewModel.resetBoardCornerAccentPreset() },
            tileBorderGlowPresetSnapshot: viewModel.tileBorderGlowPresetSnapshot,
            tileBorderGlowPresetError: viewModel.lastTileBorderGlowPresetError,
            onSelectTileBorderGlowLevel: { _ = viewModel.selectTileBorderGlowLevel($0) },
            onToggleTileBorderGlowOnlyHighValueTiles: { let current = viewModel.tileBorderGlowPresetSnapshot?.onlyHighValueTiles ?? true; _ = viewModel.setTileBorderGlowOnlyHighValueTiles(!current) },
            onToggleTileBorderGlowPulseOnMerge: { let current = viewModel.tileBorderGlowPresetSnapshot?.pulseOnMerge ?? false; _ = viewModel.setTileBorderGlowPulseOnMerge(!current) },
            onResetTileBorderGlowPreset: { viewModel.resetTileBorderGlowPreset() },
            tileInnerBevelPresetSnapshot: viewModel.tileInnerBevelPresetSnapshot,
            tileInnerBevelPresetError: viewModel.lastTileInnerBevelPresetError,
            onSelectTileInnerBevelDepth: { _ = viewModel.selectTileInnerBevelDepth($0) },
            onToggleTileInnerBevelFlipInDarkMode: { let current = viewModel.tileInnerBevelPresetSnapshot?.flipInDarkMode ?? false; _ = viewModel.setTileInnerBevelFlipInDarkMode(!current) },
            onToggleTileInnerBevelSoftenLowValueTiles: { let current = viewModel.tileInnerBevelPresetSnapshot?.softenLowValueTiles ?? true; _ = viewModel.setTileInnerBevelSoftenLowValueTiles(!current) },
            onResetTileInnerBevelPreset: { viewModel.resetTileInnerBevelPreset() },
            boardBackdropPatternPresetSnapshot: viewModel.boardBackdropPatternPresetSnapshot,
            boardBackdropPatternPresetError: viewModel.lastBoardBackdropPatternPresetError,
            onSelectBoardBackdropPattern: { _ = viewModel.selectBoardBackdropPattern($0) },
            onToggleBoardBackdropPatternHideInLowPowerMode: { let current = viewModel.boardBackdropPatternPresetSnapshot?.hideInLowPowerMode ?? true; _ = viewModel.setBoardBackdropPatternHideInLowPowerMode(!current) },
            onToggleBoardBackdropPatternDimBehindTiles: { let current = viewModel.boardBackdropPatternPresetSnapshot?.dimBehindTiles ?? true; _ = viewModel.setBoardBackdropPatternDimBehindTiles(!current) },
            onResetBoardBackdropPatternPreset: { viewModel.resetBoardBackdropPatternPreset() },
            tileCornerGlossPresetSnapshot: viewModel.tileCornerGlossPresetSnapshot,
            tileCornerGlossPresetError: viewModel.lastTileCornerGlossPresetError,
            onSelectTileCornerGlossStyle: { _ = viewModel.selectTileCornerGlossStyle($0) },
            onToggleTileCornerGlossReduceInDarkMode: { let current = viewModel.tileCornerGlossPresetSnapshot?.reduceInDarkMode ?? true; _ = viewModel.setTileCornerGlossReduceInDarkMode(!current) },
            onToggleTileCornerGlossHighlightTopCornerOnly: { let current = viewModel.tileCornerGlossPresetSnapshot?.highlightTopCornerOnly ?? true; _ = viewModel.setTileCornerGlossHighlightTopCornerOnly(!current) },
            onResetTileCornerGlossPreset: { viewModel.resetTileCornerGlossPreset() },
            boardOuterRimPresetSnapshot: viewModel.boardOuterRimPresetSnapshot,
            boardOuterRimPresetError: viewModel.lastBoardOuterRimPresetError,
            onSelectBoardOuterRimStyle: { _ = viewModel.selectBoardOuterRimStyle($0) },
            onToggleBoardOuterRimScaleForCompactWidth: { let current = viewModel.boardOuterRimPresetSnapshot?.scaleForCompactWidth ?? true; _ = viewModel.setBoardOuterRimScaleForCompactWidth(!current) },
            onToggleBoardOuterRimAccentuateInFocusMode: { let current = viewModel.boardOuterRimPresetSnapshot?.accentuateInFocusMode ?? false; _ = viewModel.setBoardOuterRimAccentuateInFocusMode(!current) },
            onResetBoardOuterRimPreset: { viewModel.resetBoardOuterRimPreset() },
            tileEdgeHighlightPresetSnapshot: viewModel.tileEdgeHighlightPresetSnapshot,
            tileEdgeHighlightPresetError: viewModel.lastTileEdgeHighlightPresetError,
            onSelectTileEdgeHighlightStyle: { _ = viewModel.selectTileEdgeHighlightStyle($0) },
            onToggleTileEdgeHighlightDimInDarkMode: { let current = viewModel.tileEdgeHighlightPresetSnapshot?.dimInDarkMode ?? true; _ = viewModel.setTileEdgeHighlightDimInDarkMode(!current) },
            onToggleTileEdgeHighlightTopAndLeadingOnly: { let current = viewModel.tileEdgeHighlightPresetSnapshot?.topAndLeadingOnly ?? true; _ = viewModel.setTileEdgeHighlightTopAndLeadingOnly(!current) },
            onResetTileEdgeHighlightPreset: { viewModel.resetTileEdgeHighlightPreset() },
            boardTintOverlayPresetSnapshot: viewModel.boardTintOverlayPresetSnapshot,
            boardTintOverlayPresetError: viewModel.lastBoardTintOverlayPresetError,
            onSelectBoardTintOverlayStrength: { _ = viewModel.selectBoardTintOverlayStrength($0) },
            onToggleBoardTintOverlayFollowSystemAppearance: { let current = viewModel.boardTintOverlayPresetSnapshot?.followSystemAppearance ?? true; _ = viewModel.setBoardTintOverlayFollowSystemAppearance(!current) },
            onToggleBoardTintOverlayPauseWhenGameOver: { let current = viewModel.boardTintOverlayPresetSnapshot?.pauseWhenGameOver ?? true; _ = viewModel.setBoardTintOverlayPauseWhenGameOver(!current) },
            onResetBoardTintOverlayPreset: { viewModel.resetBoardTintOverlayPreset() },
            tileNumberOutlinePresetSnapshot: viewModel.tileNumberOutlinePresetSnapshot,
            tileNumberOutlinePresetError: viewModel.lastTileNumberOutlinePresetError,
            onSelectTileNumberOutlineWidth: { _ = viewModel.selectTileNumberOutlineWidth($0) },
            onToggleTileNumberOutlineHighContrastOnly: { let current = viewModel.tileNumberOutlinePresetSnapshot?.highContrastOnly ?? true; _ = viewModel.setTileNumberOutlineHighContrastOnly(!current) },
            onToggleTileNumberOutlineDarkModeBoost: { let current = viewModel.tileNumberOutlinePresetSnapshot?.darkModeBoost ?? false; _ = viewModel.setTileNumberOutlineDarkModeBoost(!current) },
            onResetTileNumberOutlinePreset: { viewModel.resetTileNumberOutlinePreset() },
            boardInnerBevelPresetSnapshot: viewModel.boardInnerBevelPresetSnapshot,
            boardInnerBevelPresetError: viewModel.lastBoardInnerBevelPresetError,
            onSelectBoardInnerBevelDepth: { _ = viewModel.selectBoardInnerBevelDepth($0) },
            onToggleBoardInnerBevelSoftenInDarkMode: { let current = viewModel.boardInnerBevelPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardInnerBevelSoftenInDarkMode(!current) },
            onToggleBoardInnerBevelMatchBoardCornerRadius: { let current = viewModel.boardInnerBevelPresetSnapshot?.matchBoardCornerRadius ?? true; _ = viewModel.setBoardInnerBevelMatchBoardCornerRadius(!current) },
            onResetBoardInnerBevelPreset: { viewModel.resetBoardInnerBevelPreset() },
            tileGlossAnglePresetSnapshot: viewModel.tileGlossAnglePresetSnapshot,
            tileGlossAnglePresetError: viewModel.lastTileGlossAnglePresetError,
            onSelectTileGlossAngle: { _ = viewModel.selectTileGlossAngle($0) },
            onToggleTileGlossAngleSoftInDarkMode: { let current = viewModel.tileGlossAnglePresetSnapshot?.softInDarkMode ?? true; _ = viewModel.setTileGlossAngleSoftInDarkMode(!current) },
            onToggleTileGlossAngleHighTilesOnly: { let current = viewModel.tileGlossAnglePresetSnapshot?.highTilesOnly ?? false; _ = viewModel.setTileGlossAngleHighTilesOnly(!current) },
            onResetTileGlossAnglePreset: { viewModel.resetTileGlossAnglePreset() },
            boardCornerGlowPresetSnapshot: viewModel.boardCornerGlowPresetSnapshot,
            boardCornerGlowPresetError: viewModel.lastBoardCornerGlowPresetError,
            onSelectBoardCornerGlowIntensity: { _ = viewModel.selectBoardCornerGlowIntensity($0) },
            onToggleBoardCornerGlowPulseOnNewBest: { let current = viewModel.boardCornerGlowPresetSnapshot?.pulseOnNewBest ?? true; _ = viewModel.setBoardCornerGlowPulseOnNewBest(!current) },
            onToggleBoardCornerGlowDisableInLowPowerMode: { let current = viewModel.boardCornerGlowPresetSnapshot?.disableInLowPowerMode ?? true; _ = viewModel.setBoardCornerGlowDisableInLowPowerMode(!current) },
            onResetBoardCornerGlowPreset: { viewModel.resetBoardCornerGlowPreset() },
            tileCornerShadePresetSnapshot: viewModel.tileCornerShadePresetSnapshot,
            tileCornerShadePresetError: viewModel.lastTileCornerShadePresetError,
            onSelectTileCornerShadeStrength: { _ = viewModel.selectTileCornerShadeStrength($0) },
            onToggleTileCornerShadeBottomCornersOnly: { let current = viewModel.tileCornerShadePresetSnapshot?.bottomCornersOnly ?? true; _ = viewModel.setTileCornerShadeBottomCornersOnly(!current) },
            onToggleTileCornerShadeReduceInDarkMode: { let current = viewModel.tileCornerShadePresetSnapshot?.reduceInDarkMode ?? false; _ = viewModel.setTileCornerShadeReduceInDarkMode(!current) },
            onResetTileCornerShadePreset: { viewModel.resetTileCornerShadePreset() },
            boardFrameGlowPresetSnapshot: viewModel.boardFrameGlowPresetSnapshot,
            boardFrameGlowPresetError: viewModel.lastBoardFrameGlowPresetError,
            onSelectBoardFrameGlowLevel: { _ = viewModel.selectBoardFrameGlowLevel($0) },
            onToggleBoardFrameGlowTintWithTheme: { let current = viewModel.boardFrameGlowPresetSnapshot?.tintWithTheme ?? true; _ = viewModel.setBoardFrameGlowTintWithTheme(!current) },
            onToggleBoardFrameGlowSuppressInFocusMode: { let current = viewModel.boardFrameGlowPresetSnapshot?.suppressInFocusMode ?? true; _ = viewModel.setBoardFrameGlowSuppressInFocusMode(!current) },
            onResetBoardFrameGlowPreset: { viewModel.resetBoardFrameGlowPreset() },
            tileDropShadowPresetSnapshot: viewModel.tileDropShadowPresetSnapshot,
            tileDropShadowPresetError: viewModel.lastTileDropShadowPresetError,
            onSelectTileDropShadowDepth: { _ = viewModel.selectTileDropShadowDepth($0) },
            onToggleTileDropShadowReduceInDarkMode: { let current = viewModel.tileDropShadowPresetSnapshot?.reduceInDarkMode ?? true; _ = viewModel.setTileDropShadowReduceInDarkMode(!current) },
            onToggleTileDropShadowHighTilesOnly: { let current = viewModel.tileDropShadowPresetSnapshot?.highTilesOnly ?? false; _ = viewModel.setTileDropShadowHighTilesOnly(!current) },
            onResetTileDropShadowPreset: { viewModel.resetTileDropShadowPreset() },
            boardOuterGlowPresetSnapshot: viewModel.boardOuterGlowPresetSnapshot,
            boardOuterGlowPresetError: viewModel.lastBoardOuterGlowPresetError,
            onSelectBoardOuterGlowIntensity: { _ = viewModel.selectBoardOuterGlowIntensity($0) },
            onToggleBoardOuterGlowPulseOnCombo: { let current = viewModel.boardOuterGlowPresetSnapshot?.pulseOnCombo ?? true; _ = viewModel.setBoardOuterGlowPulseOnCombo(!current) },
            onToggleBoardOuterGlowDimInLowPowerMode: { let current = viewModel.boardOuterGlowPresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setBoardOuterGlowDimInLowPowerMode(!current) },
            onResetBoardOuterGlowPreset: { viewModel.resetBoardOuterGlowPreset() },
            tileCornerHighlightPresetSnapshot: viewModel.tileCornerHighlightPresetSnapshot,
            tileCornerHighlightPresetError: viewModel.lastTileCornerHighlightPresetError,
            onSelectTileCornerHighlightStyle: { _ = viewModel.selectTileCornerHighlightStyle($0) },
            onToggleTileCornerHighlightTopLeadingOnly: { let current = viewModel.tileCornerHighlightPresetSnapshot?.topLeadingOnly ?? true; _ = viewModel.setTileCornerHighlightTopLeadingOnly(!current) },
            onToggleTileCornerHighlightSoftenInDarkMode: { let current = viewModel.tileCornerHighlightPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileCornerHighlightSoftenInDarkMode(!current) },
            onResetTileCornerHighlightPreset: { viewModel.resetTileCornerHighlightPreset() },
            tileCornerBorderPresetSnapshot: viewModel.tileCornerBorderPresetSnapshot,
            tileCornerBorderPresetError: viewModel.lastTileCornerBorderPresetError,
            onSelectTileCornerBorderStyle: { _ = viewModel.selectTileCornerBorderStyle($0) },
            onToggleTileCornerBorderHighTilesOnly: { let current = viewModel.tileCornerBorderPresetSnapshot?.highTilesOnly ?? false; _ = viewModel.setTileCornerBorderHighTilesOnly(!current) },
            onToggleTileCornerBorderMuteInDarkMode: { let current = viewModel.tileCornerBorderPresetSnapshot?.muteInDarkMode ?? true; _ = viewModel.setTileCornerBorderMuteInDarkMode(!current) },
            onResetTileCornerBorderPreset: { viewModel.resetTileCornerBorderPreset() },
            boardEdgeGlowPresetSnapshot: viewModel.boardEdgeGlowPresetSnapshot,
            boardEdgeGlowPresetError: viewModel.lastBoardEdgeGlowPresetError,
            onSelectBoardEdgeGlowLevel: { _ = viewModel.selectBoardEdgeGlowLevel($0) },
            onToggleBoardEdgeGlowPulseOnBestScore: { let current = viewModel.boardEdgeGlowPresetSnapshot?.pulseOnBestScore ?? true; _ = viewModel.setBoardEdgeGlowPulseOnBestScore(!current) },
            onToggleBoardEdgeGlowDimInLowPowerMode: { let current = viewModel.boardEdgeGlowPresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setBoardEdgeGlowDimInLowPowerMode(!current) },
            onResetBoardEdgeGlowPreset: { viewModel.resetBoardEdgeGlowPreset() },
            tileRimLightPresetSnapshot: viewModel.tileRimLightPresetSnapshot,
            tileRimLightPresetError: viewModel.lastTileRimLightPresetError,
            onSelectTileRimLightIntensity: { _ = viewModel.selectTileRimLightIntensity($0) },
            onToggleTileRimLightTopEdgeFocus: { let current = viewModel.tileRimLightPresetSnapshot?.topEdgeFocus ?? true; _ = viewModel.setTileRimLightTopEdgeFocus(!current) },
            onToggleTileRimLightDimInLowPowerMode: { let current = viewModel.tileRimLightPresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setTileRimLightDimInLowPowerMode(!current) },
            onResetTileRimLightPreset: { viewModel.resetTileRimLightPreset() },
            boardShadowDepthPresetSnapshot: viewModel.boardShadowDepthPresetSnapshot,
            boardShadowDepthPresetError: viewModel.lastBoardShadowDepthPresetError,
            onSelectBoardShadowDepth: { _ = viewModel.selectBoardShadowDepth($0) },
            onToggleBoardShadowDepthSoftenInDarkMode: { let current = viewModel.boardShadowDepthPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardShadowDepthSoftenInDarkMode(!current) },
            onToggleBoardShadowDepthFlattenInLowPowerMode: { let current = viewModel.boardShadowDepthPresetSnapshot?.flattenInLowPowerMode ?? true; _ = viewModel.setBoardShadowDepthFlattenInLowPowerMode(!current) },
            onResetBoardShadowDepthPreset: { viewModel.resetBoardShadowDepthPreset() },
            tileSpecularSheenPresetSnapshot: viewModel.tileSpecularSheenPresetSnapshot,
            tileSpecularSheenPresetError: viewModel.lastTileSpecularSheenPresetError,
            onSelectTileSpecularSheenStyle: { _ = viewModel.selectTileSpecularSheenStyle($0) },
            onToggleTileSpecularSheenFollowTileValue: { let current = viewModel.tileSpecularSheenPresetSnapshot?.followTileValue ?? true; _ = viewModel.setTileSpecularSheenFollowTileValue(!current) },
            onToggleTileSpecularSheenSoftenInDarkMode: { let current = viewModel.tileSpecularSheenPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileSpecularSheenSoftenInDarkMode(!current) },
            onResetTileSpecularSheenPreset: { viewModel.resetTileSpecularSheenPreset() },
            boardMatteFinishPresetSnapshot: viewModel.boardMatteFinishPresetSnapshot,
            boardMatteFinishPresetError: viewModel.lastBoardMatteFinishPresetError,
            onSelectBoardMatteFinishLevel: { _ = viewModel.selectBoardMatteFinishLevel($0) },
            onToggleBoardMatteFinishWarmInDarkMode: { let current = viewModel.boardMatteFinishPresetSnapshot?.warmInDarkMode ?? true; _ = viewModel.setBoardMatteFinishWarmInDarkMode(!current) },
            onToggleBoardMatteFinishReduceInLowPowerMode: { let current = viewModel.boardMatteFinishPresetSnapshot?.reduceInLowPowerMode ?? true; _ = viewModel.setBoardMatteFinishReduceInLowPowerMode(!current) },
            onResetBoardMatteFinishPreset: { viewModel.resetBoardMatteFinishPreset() },
            tileInnerShadowPresetSnapshot: viewModel.tileInnerShadowPresetSnapshot,
            tileInnerShadowPresetError: viewModel.lastTileInnerShadowPresetError,
            onSelectTileInnerShadowDepth: { _ = viewModel.selectTileInnerShadowDepth($0) },
            onToggleTileInnerShadowBottomEdgeOnly: { let current = viewModel.tileInnerShadowPresetSnapshot?.bottomEdgeOnly ?? true; _ = viewModel.setTileInnerShadowBottomEdgeOnly(!current) },
            onToggleTileInnerShadowSoftenInDarkMode: { let current = viewModel.tileInnerShadowPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileInnerShadowSoftenInDarkMode(!current) },
            onResetTileInnerShadowPreset: { viewModel.resetTileInnerShadowPreset() },
            boardCornerBevelPresetSnapshot: viewModel.boardCornerBevelPresetSnapshot,
            boardCornerBevelPresetError: viewModel.lastBoardCornerBevelPresetError,
            onSelectBoardCornerBevelStyle: { _ = viewModel.selectBoardCornerBevelStyle($0) },
            onToggleBoardCornerBevelMatchBoardTheme: { let current = viewModel.boardCornerBevelPresetSnapshot?.matchBoardTheme ?? true; _ = viewModel.setBoardCornerBevelMatchBoardTheme(!current) },
            onToggleBoardCornerBevelSoftenInDarkMode: { let current = viewModel.boardCornerBevelPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardCornerBevelSoftenInDarkMode(!current) },
            onResetBoardCornerBevelPreset: { viewModel.resetBoardCornerBevelPreset() },
            boardSurfaceGrainPresetSnapshot: viewModel.boardSurfaceGrainPresetSnapshot,
            boardSurfaceGrainPresetError: viewModel.lastBoardSurfaceGrainPresetError,
            onSelectBoardSurfaceGrainStyle: { _ = viewModel.selectBoardSurfaceGrainStyle($0) },
            onToggleBoardSurfaceGrainMatchBoardTheme: { let current = viewModel.boardSurfaceGrainPresetSnapshot?.matchBoardTheme ?? true; _ = viewModel.setBoardSurfaceGrainMatchBoardTheme(!current) },
            onToggleBoardSurfaceGrainSoftenInDarkMode: { let current = viewModel.boardSurfaceGrainPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardSurfaceGrainSoftenInDarkMode(!current) },
            onResetBoardSurfaceGrainPreset: { viewModel.resetBoardSurfaceGrainPreset() },
            tileDropBouncePresetSnapshot: viewModel.tileDropBouncePresetSnapshot,
            tileDropBouncePresetError: viewModel.lastTileDropBouncePresetError,
            onSelectTileDropBounceStyle: { _ = viewModel.selectTileDropBounceStyle($0) },
            onToggleTileDropBounceScaleWithTileValue: { let current = viewModel.tileDropBouncePresetSnapshot?.scaleWithTileValue ?? true; _ = viewModel.setTileDropBounceScaleWithTileValue(!current) },
            onToggleTileDropBounceReduceInLowPowerMode: { let current = viewModel.tileDropBouncePresetSnapshot?.reduceInLowPowerMode ?? true; _ = viewModel.setTileDropBounceReduceInLowPowerMode(!current) },
            onResetTileDropBouncePreset: { viewModel.resetTileDropBouncePreset() },
            tileBevelEdgePresetSnapshot: viewModel.tileBevelEdgePresetSnapshot,
            tileBevelEdgePresetError: viewModel.lastTileBevelEdgePresetError,
            onSelectTileBevelEdgeStyle: { _ = viewModel.selectTileBevelEdgeStyle($0) },
            onToggleTileBevelEdgeHighlightTopEdge: { let current = viewModel.tileBevelEdgePresetSnapshot?.highlightTopEdge ?? true; _ = viewModel.setTileBevelEdgeHighlightTopEdge(!current) },
            onToggleTileBevelEdgeSoftenInDarkMode: { let current = viewModel.tileBevelEdgePresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileBevelEdgeSoftenInDarkMode(!current) },
            onResetTileBevelEdgePreset: { viewModel.resetTileBevelEdgePreset() },
            boardAmbientGlowPresetSnapshot: viewModel.boardAmbientGlowPresetSnapshot,
            boardAmbientGlowPresetError: viewModel.lastBoardAmbientGlowPresetError,
            onSelectBoardAmbientGlowStyle: { _ = viewModel.selectBoardAmbientGlowStyle($0) },
            onToggleBoardAmbientGlowFollowScoreTier: { let current = viewModel.boardAmbientGlowPresetSnapshot?.followScoreTier ?? true; _ = viewModel.setBoardAmbientGlowFollowScoreTier(!current) },
            onToggleBoardAmbientGlowSoftenInDarkMode: { let current = viewModel.boardAmbientGlowPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardAmbientGlowSoftenInDarkMode(!current) },
            onResetBoardAmbientGlowPreset: { viewModel.resetBoardAmbientGlowPreset() },
            tileHighlightRingPresetSnapshot: viewModel.tileHighlightRingPresetSnapshot,
            tileHighlightRingPresetError: viewModel.lastTileHighlightRingPresetError,
            onSelectTileHighlightRingStyle: { _ = viewModel.selectTileHighlightRingStyle($0) },
            onToggleTileHighlightRingEmphasizeHighTiles: { let current = viewModel.tileHighlightRingPresetSnapshot?.emphasizeHighTiles ?? true; _ = viewModel.setTileHighlightRingEmphasizeHighTiles(!current) },
            onToggleTileHighlightRingSoftenInDarkMode: { let current = viewModel.tileHighlightRingPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileHighlightRingSoftenInDarkMode(!current) },
            onResetTileHighlightRingPreset: { viewModel.resetTileHighlightRingPreset() },
            boardEdgeTrimPresetSnapshot: viewModel.boardEdgeTrimPresetSnapshot,
            boardEdgeTrimPresetError: viewModel.lastBoardEdgeTrimPresetError,
            onSelectBoardEdgeTrimStyle: { _ = viewModel.selectBoardEdgeTrimStyle($0) },
            onToggleBoardEdgeTrimMatchBoardTheme: { let current = viewModel.boardEdgeTrimPresetSnapshot?.matchBoardTheme ?? true; _ = viewModel.setBoardEdgeTrimMatchBoardTheme(!current) },
            onToggleBoardEdgeTrimDimInLowPowerMode: { let current = viewModel.boardEdgeTrimPresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setBoardEdgeTrimDimInLowPowerMode(!current) },
            onResetBoardEdgeTrimPreset: { viewModel.resetBoardEdgeTrimPreset() },
            boardPanelTintPresetSnapshot: viewModel.boardPanelTintPresetSnapshot,
            boardPanelTintPresetError: viewModel.lastBoardPanelTintPresetError,
            onSelectBoardPanelTintStyle: { _ = viewModel.selectBoardPanelTintStyle($0) },
            onToggleBoardPanelTintMatchBoardTheme: { let current = viewModel.boardPanelTintPresetSnapshot?.matchBoardTheme ?? true; _ = viewModel.setBoardPanelTintMatchBoardTheme(!current) },
            onToggleBoardPanelTintSoftenInDarkMode: { let current = viewModel.boardPanelTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardPanelTintSoftenInDarkMode(!current) },
            onResetBoardPanelTintPreset: { viewModel.resetBoardPanelTintPreset() },
            tileAccentFramePresetSnapshot: viewModel.tileAccentFramePresetSnapshot,
            tileAccentFramePresetError: viewModel.lastTileAccentFramePresetError,
            onSelectTileAccentFrameStyle: { _ = viewModel.selectTileAccentFrameStyle($0) },
            onToggleTileAccentFrameEmphasizeHighTiles: { let current = viewModel.tileAccentFramePresetSnapshot?.emphasizeHighTiles ?? true; _ = viewModel.setTileAccentFrameEmphasizeHighTiles(!current) },
            onToggleTileAccentFrameSoftenInDarkMode: { let current = viewModel.tileAccentFramePresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileAccentFrameSoftenInDarkMode(!current) },
            onResetTileAccentFramePreset: { viewModel.resetTileAccentFramePreset() },
            boardDepthRimPresetSnapshot: viewModel.boardDepthRimPresetSnapshot,
            boardDepthRimPresetError: viewModel.lastBoardDepthRimPresetError,
            onSelectBoardDepthRimStyle: { _ = viewModel.selectBoardDepthRimStyle($0) },
            onToggleBoardDepthRimFollowScoreTier: { let current = viewModel.boardDepthRimPresetSnapshot?.followScoreTier ?? true; _ = viewModel.setBoardDepthRimFollowScoreTier(!current) },
            onToggleBoardDepthRimDimInLowPowerMode: { let current = viewModel.boardDepthRimPresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setBoardDepthRimDimInLowPowerMode(!current) },
            onResetBoardDepthRimPreset: { viewModel.resetBoardDepthRimPreset() },
            boardVignetteEdgePresetSnapshot: viewModel.boardVignetteEdgePresetSnapshot,
            boardVignetteEdgePresetError: viewModel.lastBoardVignetteEdgePresetError,
            onSelectBoardVignetteEdgeStyle: { _ = viewModel.selectBoardVignetteEdgeStyle($0) },
            onToggleBoardVignetteEdgeMatchBoardTheme: { let current = viewModel.boardVignetteEdgePresetSnapshot?.matchBoardTheme ?? true; _ = viewModel.setBoardVignetteEdgeMatchBoardTheme(!current) },
            onToggleBoardVignetteEdgeSoftenInDarkMode: { let current = viewModel.boardVignetteEdgePresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardVignetteEdgeSoftenInDarkMode(!current) },
            onResetBoardVignetteEdgePreset: { viewModel.resetBoardVignetteEdgePreset() },
            tileFrostTintPresetSnapshot: viewModel.tileFrostTintPresetSnapshot,
            tileFrostTintPresetError: viewModel.lastTileFrostTintPresetError,
            onSelectTileFrostTintStyle: { _ = viewModel.selectTileFrostTintStyle($0) },
            onToggleTileFrostTintEmphasizeHighTiles: { let current = viewModel.tileFrostTintPresetSnapshot?.emphasizeHighTiles ?? true; _ = viewModel.setTileFrostTintEmphasizeHighTiles(!current) },
            onToggleTileFrostTintSoftenInDarkMode: { let current = viewModel.tileFrostTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileFrostTintSoftenInDarkMode(!current) },
            onResetTileFrostTintPreset: { viewModel.resetTileFrostTintPreset() },
            boardInlayLinePresetSnapshot: viewModel.boardInlayLinePresetSnapshot,
            boardInlayLinePresetError: viewModel.lastBoardInlayLinePresetError,
            onSelectBoardInlayLineStyle: { _ = viewModel.selectBoardInlayLineStyle($0) },
            onToggleBoardInlayLineFollowScoreTier: { let current = viewModel.boardInlayLinePresetSnapshot?.followScoreTier ?? true; _ = viewModel.setBoardInlayLineFollowScoreTier(!current) },
            onToggleBoardInlayLineDimInLowPowerMode: { let current = viewModel.boardInlayLinePresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setBoardInlayLineDimInLowPowerMode(!current) },
            onResetBoardInlayLinePreset: { viewModel.resetBoardInlayLinePreset() },
            tileOuterGlowPresetSnapshot: viewModel.tileOuterGlowPresetSnapshot,
            tileOuterGlowPresetError: viewModel.lastTileOuterGlowPresetError,
            onSelectTileOuterGlowStyle: { _ = viewModel.selectTileOuterGlowStyle($0) },
            onToggleTileOuterGlowEmphasizeHighTiles: { let current = viewModel.tileOuterGlowPresetSnapshot?.emphasizeHighTiles ?? true; _ = viewModel.setTileOuterGlowEmphasizeHighTiles(!current) },
            onToggleTileOuterGlowSoftenInDarkMode: { let current = viewModel.tileOuterGlowPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileOuterGlowSoftenInDarkMode(!current) },
            onResetTileOuterGlowPreset: { viewModel.resetTileOuterGlowPreset() },
            boardOuterShadowPresetSnapshot: viewModel.boardOuterShadowPresetSnapshot,
            boardOuterShadowPresetError: viewModel.lastBoardOuterShadowPresetError,
            onSelectBoardOuterShadowStyle: { _ = viewModel.selectBoardOuterShadowStyle($0) },
            onToggleBoardOuterShadowLiftOnActiveMove: { let current = viewModel.boardOuterShadowPresetSnapshot?.liftOnActiveMove ?? true; _ = viewModel.setBoardOuterShadowLiftOnActiveMove(!current) },
            onToggleBoardOuterShadowSoftenInDarkMode: { let current = viewModel.boardOuterShadowPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardOuterShadowSoftenInDarkMode(!current) },
            onResetBoardOuterShadowPreset: { viewModel.resetBoardOuterShadowPreset() },
            tileSatinSheenPresetSnapshot: viewModel.tileSatinSheenPresetSnapshot,
            tileSatinSheenPresetError: viewModel.lastTileSatinSheenPresetError,
            onSelectTileSatinSheenStyle: { _ = viewModel.selectTileSatinSheenStyle($0) },
            onToggleTileSatinSheenBoostOnHighTiles: { let current = viewModel.tileSatinSheenPresetSnapshot?.boostOnHighTiles ?? true; _ = viewModel.setTileSatinSheenBoostOnHighTiles(!current) },
            onToggleTileSatinSheenMuteInReducedMotion: { let current = viewModel.tileSatinSheenPresetSnapshot?.muteInReducedMotion ?? true; _ = viewModel.setTileSatinSheenMuteInReducedMotion(!current) },
            onResetTileSatinSheenPreset: { viewModel.resetTileSatinSheenPreset() },
            boardInnerFramePresetSnapshot: viewModel.boardInnerFramePresetSnapshot,
            boardInnerFramePresetError: viewModel.lastBoardInnerFramePresetError,
            onSelectBoardInnerFrameStyle: { _ = viewModel.selectBoardInnerFrameStyle($0) },
            onToggleBoardInnerFrameEmphasizeOnHighScore: { let current = viewModel.boardInnerFramePresetSnapshot?.emphasizeOnHighScore ?? true; _ = viewModel.setBoardInnerFrameEmphasizeOnHighScore(!current) },
            onToggleBoardInnerFrameDimWhenPaused: { let current = viewModel.boardInnerFramePresetSnapshot?.dimWhenPaused ?? true; _ = viewModel.setBoardInnerFrameDimWhenPaused(!current) },
            onResetBoardInnerFramePreset: { viewModel.resetBoardInnerFramePreset() },
            tileInnerGlowPresetSnapshot: viewModel.tileInnerGlowPresetSnapshot,
            tileInnerGlowPresetError: viewModel.lastTileInnerGlowPresetError,
            onSelectTileInnerGlowStyle: { _ = viewModel.selectTileInnerGlowStyle($0) },
            onToggleTileInnerGlowBoostOnMergeChain: { let current = viewModel.tileInnerGlowPresetSnapshot?.boostOnMergeChain ?? true; _ = viewModel.setTileInnerGlowBoostOnMergeChain(!current) },
            onToggleTileInnerGlowSoftenInDarkMode: { let current = viewModel.tileInnerGlowPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileInnerGlowSoftenInDarkMode(!current) },
            onResetTileInnerGlowPreset: { viewModel.resetTileInnerGlowPreset() },
            boardSurfaceSheenPresetSnapshot: viewModel.boardSurfaceSheenPresetSnapshot,
            boardSurfaceSheenPresetError: viewModel.lastBoardSurfaceSheenPresetError,
            onSelectBoardSurfaceSheenStyle: { _ = viewModel.selectBoardSurfaceSheenStyle($0) },
            onToggleBoardSurfaceSheenShiftWithTheme: { let current = viewModel.boardSurfaceSheenPresetSnapshot?.shiftWithTheme ?? true; _ = viewModel.setBoardSurfaceSheenShiftWithTheme(!current) },
            onToggleBoardSurfaceSheenDimInLowPowerMode: { let current = viewModel.boardSurfaceSheenPresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setBoardSurfaceSheenDimInLowPowerMode(!current) },
            onResetBoardSurfaceSheenPreset: { viewModel.resetBoardSurfaceSheenPreset() },
            tileMatteFinishPresetSnapshot: viewModel.tileMatteFinishPresetSnapshot,
            tileMatteFinishPresetError: viewModel.lastTileMatteFinishPresetError,
            onSelectTileMatteFinishStyle: { _ = viewModel.selectTileMatteFinishStyle($0) },
            onToggleTileMatteFinishEnhanceLowTiles: { let current = viewModel.tileMatteFinishPresetSnapshot?.enhanceLowTiles ?? true; _ = viewModel.setTileMatteFinishEnhanceLowTiles(!current) },
            onToggleTileMatteFinishReduceWhenPaused: { let current = viewModel.tileMatteFinishPresetSnapshot?.reduceWhenPaused ?? true; _ = viewModel.setTileMatteFinishReduceWhenPaused(!current) },
            onResetTileMatteFinishPreset: { viewModel.resetTileMatteFinishPreset() },
            boardRimGlowPresetSnapshot: viewModel.boardRimGlowPresetSnapshot,
            boardRimGlowPresetError: viewModel.lastBoardRimGlowPresetError,
            onSelectBoardRimGlowStyle: { _ = viewModel.selectBoardRimGlowStyle($0) },
            onToggleBoardRimGlowPulseOnHighScore: { let current = viewModel.boardRimGlowPresetSnapshot?.pulseOnHighScore ?? true; _ = viewModel.setBoardRimGlowPulseOnHighScore(!current) },
            onToggleBoardRimGlowDimInLowPowerMode: { let current = viewModel.boardRimGlowPresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setBoardRimGlowDimInLowPowerMode(!current) },
            onResetBoardRimGlowPreset: { viewModel.resetBoardRimGlowPreset() },
            tileEdgeGlintPresetSnapshot: viewModel.tileEdgeGlintPresetSnapshot,
            tileEdgeGlintPresetError: viewModel.lastTileEdgeGlintPresetError,
            onSelectTileEdgeGlintStyle: { _ = viewModel.selectTileEdgeGlintStyle($0) },
            onToggleTileEdgeGlintBoostOnHighTiles: { let current = viewModel.tileEdgeGlintPresetSnapshot?.boostOnHighTiles ?? true; _ = viewModel.setTileEdgeGlintBoostOnHighTiles(!current) },
            onToggleTileEdgeGlintMuteInReducedMotion: { let current = viewModel.tileEdgeGlintPresetSnapshot?.muteInReducedMotion ?? true; _ = viewModel.setTileEdgeGlintMuteInReducedMotion(!current) },
            onResetTileEdgeGlintPreset: { viewModel.resetTileEdgeGlintPreset() },
            boardOuterBevelPresetSnapshot: viewModel.boardOuterBevelPresetSnapshot,
            boardOuterBevelPresetError: viewModel.lastBoardOuterBevelPresetError,
            onSelectBoardOuterBevelStyle: { _ = viewModel.selectBoardOuterBevelStyle($0) },
            onToggleBoardOuterBevelEmphasizeInFocusMode: { let current = viewModel.boardOuterBevelPresetSnapshot?.emphasizeInFocusMode ?? true; _ = viewModel.setBoardOuterBevelEmphasizeInFocusMode(!current) },
            onToggleBoardOuterBevelSoftenInDarkMode: { let current = viewModel.boardOuterBevelPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardOuterBevelSoftenInDarkMode(!current) },
            onResetBoardOuterBevelPreset: { viewModel.resetBoardOuterBevelPreset() },
            tileCornerTintPresetSnapshot: viewModel.tileCornerTintPresetSnapshot,
            tileCornerTintPresetError: viewModel.lastTileCornerTintPresetError,
            onSelectTileCornerTintStyle: { _ = viewModel.selectTileCornerTintStyle($0) },
            onToggleTileCornerTintAccentHighTiles: { let current = viewModel.tileCornerTintPresetSnapshot?.accentHighTiles ?? true; _ = viewModel.setTileCornerTintAccentHighTiles(!current) },
            onToggleTileCornerTintSoftenInDarkMode: { let current = viewModel.tileCornerTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileCornerTintSoftenInDarkMode(!current) },
            onResetTileCornerTintPreset: { viewModel.resetTileCornerTintPreset() },
            boardSoftBorderPresetSnapshot: viewModel.boardSoftBorderPresetSnapshot,
            boardSoftBorderPresetError: viewModel.lastBoardSoftBorderPresetError,
            onSelectBoardSoftBorderStyle: { _ = viewModel.selectBoardSoftBorderStyle($0) },
            onToggleBoardSoftBorderHighlightActiveBoard: { let current = viewModel.boardSoftBorderPresetSnapshot?.highlightActiveBoard ?? true; _ = viewModel.setBoardSoftBorderHighlightActiveBoard(!current) },
            onToggleBoardSoftBorderDimWhenPaused: { let current = viewModel.boardSoftBorderPresetSnapshot?.dimWhenPaused ?? true; _ = viewModel.setBoardSoftBorderDimWhenPaused(!current) },
            onResetBoardSoftBorderPreset: { viewModel.resetBoardSoftBorderPreset() },
            tileFaceGrainPresetSnapshot: viewModel.tileFaceGrainPresetSnapshot,
            tileFaceGrainPresetError: viewModel.lastTileFaceGrainPresetError,
            onSelectTileFaceGrainStyle: { _ = viewModel.selectTileFaceGrainStyle($0) },
            onToggleTileFaceGrainDeepenOnWarmTheme: { let current = viewModel.tileFaceGrainPresetSnapshot?.deepenOnWarmTheme ?? true; _ = viewModel.setTileFaceGrainDeepenOnWarmTheme(!current) },
            onToggleTileFaceGrainReduceInLowPowerMode: { let current = viewModel.tileFaceGrainPresetSnapshot?.reduceInLowPowerMode ?? true; _ = viewModel.setTileFaceGrainReduceInLowPowerMode(!current) },
            onResetTileFaceGrainPreset: { viewModel.resetTileFaceGrainPreset() },
            boardEdgeShadowPresetSnapshot: viewModel.boardEdgeShadowPresetSnapshot,
            boardEdgeShadowPresetError: viewModel.lastBoardEdgeShadowPresetError,
            onSelectBoardEdgeShadowStyle: { _ = viewModel.selectBoardEdgeShadowStyle($0) },
            onToggleBoardEdgeShadowExpandOnMove: { let current = viewModel.boardEdgeShadowPresetSnapshot?.expandOnMove ?? true; _ = viewModel.setBoardEdgeShadowExpandOnMove(!current) },
            onToggleBoardEdgeShadowSoftenInDarkMode: { let current = viewModel.boardEdgeShadowPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardEdgeShadowSoftenInDarkMode(!current) },
            onResetBoardEdgeShadowPreset: { viewModel.resetBoardEdgeShadowPreset() },
            tileSubtleRimPresetSnapshot: viewModel.tileSubtleRimPresetSnapshot,
            tileSubtleRimPresetError: viewModel.lastTileSubtleRimPresetError,
            onSelectTileSubtleRimStyle: { _ = viewModel.selectTileSubtleRimStyle($0) },
            onToggleTileSubtleRimBrightenHighTiles: { let current = viewModel.tileSubtleRimPresetSnapshot?.brightenHighTiles ?? true; _ = viewModel.setTileSubtleRimBrightenHighTiles(!current) },
            onToggleTileSubtleRimMuteWhenPaused: { let current = viewModel.tileSubtleRimPresetSnapshot?.muteWhenPaused ?? true; _ = viewModel.setTileSubtleRimMuteWhenPaused(!current) },
            onResetTileSubtleRimPreset: { viewModel.resetTileSubtleRimPreset() },
            boardAccentGlowPresetSnapshot: viewModel.boardAccentGlowPresetSnapshot,
            boardAccentGlowPresetError: viewModel.lastBoardAccentGlowPresetError,
            onSelectBoardAccentGlowStyle: { _ = viewModel.selectBoardAccentGlowStyle($0) },
            onToggleBoardAccentGlowReactToNewBest: { let current = viewModel.boardAccentGlowPresetSnapshot?.reactToNewBest ?? true; _ = viewModel.setBoardAccentGlowReactToNewBest(!current) },
            onToggleBoardAccentGlowDimInLowPowerMode: { let current = viewModel.boardAccentGlowPresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setBoardAccentGlowDimInLowPowerMode(!current) },
            onResetBoardAccentGlowPreset: { viewModel.resetBoardAccentGlowPreset() },
            boardMatBorderPresetSnapshot: viewModel.boardMatBorderPresetSnapshot,
            boardMatBorderPresetError: viewModel.lastBoardMatBorderPresetError,
            onSelectBoardMatBorderStyle: { _ = viewModel.selectBoardMatBorderStyle($0) },
            onToggleBoardMatBorderExpandOnLargeBoard: { let current = viewModel.boardMatBorderPresetSnapshot?.expandOnLargeBoard ?? true; _ = viewModel.setBoardMatBorderExpandOnLargeBoard(!current) },
            onToggleBoardMatBorderMuteInDarkMode: { let current = viewModel.boardMatBorderPresetSnapshot?.muteInDarkMode ?? true; _ = viewModel.setBoardMatBorderMuteInDarkMode(!current) },
            onResetBoardMatBorderPreset: { viewModel.resetBoardMatBorderPreset() },
            tileEdgeFadePresetSnapshot: viewModel.tileEdgeFadePresetSnapshot,
            tileEdgeFadePresetError: viewModel.lastTileEdgeFadePresetError,
            onSelectTileEdgeFadeStyle: { _ = viewModel.selectTileEdgeFadeStyle($0) },
            onToggleTileEdgeFadeSoftenLowTiles: { let current = viewModel.tileEdgeFadePresetSnapshot?.softenLowTiles ?? true; _ = viewModel.setTileEdgeFadeSoftenLowTiles(!current) },
            onToggleTileEdgeFadeReduceWhenPaused: { let current = viewModel.tileEdgeFadePresetSnapshot?.reduceWhenPaused ?? true; _ = viewModel.setTileEdgeFadeReduceWhenPaused(!current) },
            onResetTileEdgeFadePreset: { viewModel.resetTileEdgeFadePreset() },
            boardInsetGlowPresetSnapshot: viewModel.boardInsetGlowPresetSnapshot,
            boardInsetGlowPresetError: viewModel.lastBoardInsetGlowPresetError,
            onSelectBoardInsetGlowStyle: { _ = viewModel.selectBoardInsetGlowStyle($0) },
            onToggleBoardInsetGlowBoostOnStreak: { let current = viewModel.boardInsetGlowPresetSnapshot?.boostOnStreak ?? true; _ = viewModel.setBoardInsetGlowBoostOnStreak(!current) },
            onToggleBoardInsetGlowDimInLowPowerMode: { let current = viewModel.boardInsetGlowPresetSnapshot?.dimInLowPowerMode ?? true; _ = viewModel.setBoardInsetGlowDimInLowPowerMode(!current) },
            onResetBoardInsetGlowPreset: { viewModel.resetBoardInsetGlowPreset() },
            tileSurfaceHaloPresetSnapshot: viewModel.tileSurfaceHaloPresetSnapshot,
            tileSurfaceHaloPresetError: viewModel.lastTileSurfaceHaloPresetError,
            onSelectTileSurfaceHaloStyle: { _ = viewModel.selectTileSurfaceHaloStyle($0) },
            onToggleTileSurfaceHaloAmplifyOnMerge: { let current = viewModel.tileSurfaceHaloPresetSnapshot?.amplifyOnMerge ?? true; _ = viewModel.setTileSurfaceHaloAmplifyOnMerge(!current) },
            onToggleTileSurfaceHaloSoftenInReducedMotion: { let current = viewModel.tileSurfaceHaloPresetSnapshot?.softenInReducedMotion ?? true; _ = viewModel.setTileSurfaceHaloSoftenInReducedMotion(!current) },
            onResetTileSurfaceHaloPreset: { viewModel.resetTileSurfaceHaloPreset() },
            tileSoftGlowPresetSnapshot: viewModel.tileSoftGlowPresetSnapshot,
            tileSoftGlowPresetError: viewModel.lastTileSoftGlowPresetError,
            onSelectTileSoftGlowStyle: { _ = viewModel.selectTileSoftGlowStyle($0) },
            onToggleTileSoftGlowBoostOnHighTile: { let current = viewModel.tileSoftGlowPresetSnapshot?.boostOnHighTile ?? true; _ = viewModel.setTileSoftGlowBoostOnHighTile(!current) },
            onToggleTileSoftGlowSoftenInNightMode: { let current = viewModel.tileSoftGlowPresetSnapshot?.softenInNightMode ?? true; _ = viewModel.setTileSoftGlowSoftenInNightMode(!current) },
            onResetTileSoftGlowPreset: { viewModel.resetTileSoftGlowPreset() },
            tileTopSheenPresetSnapshot: viewModel.tileTopSheenPresetSnapshot,
            tileTopSheenPresetError: viewModel.lastTileTopSheenPresetError,
            onSelectTileTopSheenStyle: { _ = viewModel.selectTileTopSheenStyle($0) },
            onToggleTileTopSheenTiltWithDeviceAngle: { let current = viewModel.tileTopSheenPresetSnapshot?.tiltWithDeviceAngle ?? true; _ = viewModel.setTileTopSheenTiltWithDeviceAngle(!current) },
            onToggleTileTopSheenSoftenInDarkMode: { let current = viewModel.tileTopSheenPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileTopSheenSoftenInDarkMode(!current) },
            onResetTileTopSheenPreset: { viewModel.resetTileTopSheenPreset() },
            boardEdgeSheenPresetSnapshot: viewModel.boardEdgeSheenPresetSnapshot,
            boardEdgeSheenPresetError: viewModel.lastBoardEdgeSheenPresetError,
            onSelectBoardEdgeSheenStyle: { _ = viewModel.selectBoardEdgeSheenStyle($0) },
            onToggleBoardEdgeSheenSoftenInDarkMode: { let current = viewModel.boardEdgeSheenPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardEdgeSheenSoftenInDarkMode(!current) },
            onToggleBoardEdgeSheenBoostOnCombo: { let current = viewModel.boardEdgeSheenPresetSnapshot?.boostOnCombo ?? true; _ = viewModel.setBoardEdgeSheenBoostOnCombo(!current) },
            onResetBoardEdgeSheenPreset: { viewModel.resetBoardEdgeSheenPreset() },
            tileInnerTintPresetSnapshot: viewModel.tileInnerTintPresetSnapshot,
            tileInnerTintPresetError: viewModel.lastTileInnerTintPresetError,
            onSelectTileInnerTintStyle: { _ = viewModel.selectTileInnerTintStyle($0) },
            onToggleTileInnerTintBoostOnMerge: { let current = viewModel.tileInnerTintPresetSnapshot?.boostOnMerge ?? true; _ = viewModel.setTileInnerTintBoostOnMerge(!current) },
            onToggleTileInnerTintSoftenInLightMode: { let current = viewModel.tileInnerTintPresetSnapshot?.softenInLightMode ?? true; _ = viewModel.setTileInnerTintSoftenInLightMode(!current) },
            onResetTileInnerTintPreset: { viewModel.resetTileInnerTintPreset() },
            boardOuterTintPresetSnapshot: viewModel.boardOuterTintPresetSnapshot,
            boardOuterTintPresetError: viewModel.lastBoardOuterTintPresetError,
            onSelectBoardOuterTintStyle: { _ = viewModel.selectBoardOuterTintStyle($0) },
            onToggleBoardOuterTintSoftenInDarkMode: { let current = viewModel.boardOuterTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardOuterTintSoftenInDarkMode(!current) },
            onToggleBoardOuterTintMatchAccentColor: { let current = viewModel.boardOuterTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardOuterTintMatchAccentColor(!current) },
            onResetBoardOuterTintPreset: { viewModel.resetBoardOuterTintPreset() },
            tileFaceTintPresetSnapshot: viewModel.tileFaceTintPresetSnapshot,
            tileFaceTintPresetError: viewModel.lastTileFaceTintPresetError,
            onSelectTileFaceTintStyle: { _ = viewModel.selectTileFaceTintStyle($0) },
            onToggleTileFaceTintSoftenInDarkMode: { let current = viewModel.tileFaceTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileFaceTintSoftenInDarkMode(!current) },
            onToggleTileFaceTintMatchAccentColor: { let current = viewModel.tileFaceTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setTileFaceTintMatchAccentColor(!current) },
            onResetTileFaceTintPreset: { viewModel.resetTileFaceTintPreset() },
            boardSubtleTintPresetSnapshot: viewModel.boardSubtleTintPresetSnapshot,
            boardSubtleTintPresetError: viewModel.lastBoardSubtleTintPresetError,
            onSelectBoardSubtleTintStyle: { _ = viewModel.selectBoardSubtleTintStyle($0) },
            onToggleBoardSubtleTintSoftenInDarkMode: { let current = viewModel.boardSubtleTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardSubtleTintSoftenInDarkMode(!current) },
            onToggleBoardSubtleTintMatchAccentColor: { let current = viewModel.boardSubtleTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardSubtleTintMatchAccentColor(!current) },
            onResetBoardSubtleTintPreset: { viewModel.resetBoardSubtleTintPreset() },
            tileEdgeTintPresetSnapshot: viewModel.tileEdgeTintPresetSnapshot,
            tileEdgeTintPresetError: viewModel.lastTileEdgeTintPresetError,
            onSelectTileEdgeTintStyle: { _ = viewModel.selectTileEdgeTintStyle($0) },
            onToggleTileEdgeTintSoftenInDarkMode: { let current = viewModel.tileEdgeTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileEdgeTintSoftenInDarkMode(!current) },
            onToggleTileEdgeTintMatchAccentColor: { let current = viewModel.tileEdgeTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setTileEdgeTintMatchAccentColor(!current) },
            onResetTileEdgeTintPreset: { viewModel.resetTileEdgeTintPreset() },
            boardEdgeTintPresetSnapshot: viewModel.boardEdgeTintPresetSnapshot,
            boardEdgeTintPresetError: viewModel.lastBoardEdgeTintPresetError,
            onSelectBoardEdgeTintStyle: { _ = viewModel.selectBoardEdgeTintStyle($0) },
            onToggleBoardEdgeTintSoftenInDarkMode: { let current = viewModel.boardEdgeTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardEdgeTintSoftenInDarkMode(!current) },
            onToggleBoardEdgeTintMatchAccentColor: { let current = viewModel.boardEdgeTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardEdgeTintMatchAccentColor(!current) },
            onResetBoardEdgeTintPreset: { viewModel.resetBoardEdgeTintPreset() },
            boardTopTintPresetSnapshot: viewModel.boardTopTintPresetSnapshot,
            boardTopTintPresetError: viewModel.lastBoardTopTintPresetError,
            onSelectBoardTopTintStyle: { _ = viewModel.selectBoardTopTintStyle($0) },
            onToggleBoardTopTintSoftenInDarkMode: { let current = viewModel.boardTopTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardTopTintSoftenInDarkMode(!current) },
            onToggleBoardTopTintMatchAccentColor: { let current = viewModel.boardTopTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardTopTintMatchAccentColor(!current) },
            onResetBoardTopTintPreset: { viewModel.resetBoardTopTintPreset() },
            tileTopTintPresetSnapshot: viewModel.tileTopTintPresetSnapshot,
            tileTopTintPresetError: viewModel.lastTileTopTintPresetError,
            onSelectTileTopTintStyle: { _ = viewModel.selectTileTopTintStyle($0) },
            onToggleTileTopTintSoftenInDarkMode: { let current = viewModel.tileTopTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileTopTintSoftenInDarkMode(!current) },
            onToggleTileTopTintMatchAccentColor: { let current = viewModel.tileTopTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setTileTopTintMatchAccentColor(!current) },
            onResetTileTopTintPreset: { viewModel.resetTileTopTintPreset() },
            boardBottomTintPresetSnapshot: viewModel.boardBottomTintPresetSnapshot,
            boardBottomTintPresetError: viewModel.lastBoardBottomTintPresetError,
            onSelectBoardBottomTintStyle: { _ = viewModel.selectBoardBottomTintStyle($0) },
            onToggleBoardBottomTintSoftenInDarkMode: { let current = viewModel.boardBottomTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardBottomTintSoftenInDarkMode(!current) },
            onToggleBoardBottomTintMatchAccentColor: { let current = viewModel.boardBottomTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardBottomTintMatchAccentColor(!current) },
            onResetBoardBottomTintPreset: { viewModel.resetBoardBottomTintPreset() },
            tileBottomTintPresetSnapshot: viewModel.tileBottomTintPresetSnapshot,
            tileBottomTintPresetError: viewModel.lastTileBottomTintPresetError,
            onSelectTileBottomTintStyle: { _ = viewModel.selectTileBottomTintStyle($0) },
            onToggleTileBottomTintSoftenInDarkMode: { let current = viewModel.tileBottomTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileBottomTintSoftenInDarkMode(!current) },
            onToggleTileBottomTintMatchAccentColor: { let current = viewModel.tileBottomTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setTileBottomTintMatchAccentColor(!current) },
            onResetTileBottomTintPreset: { viewModel.resetTileBottomTintPreset() },
            boardLeftTintPresetSnapshot: viewModel.boardLeftTintPresetSnapshot,
            boardLeftTintPresetError: viewModel.lastBoardLeftTintPresetError,
            onSelectBoardLeftTintStyle: { _ = viewModel.selectBoardLeftTintStyle($0) },
            onToggleBoardLeftTintSoftenInDarkMode: { let current = viewModel.boardLeftTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardLeftTintSoftenInDarkMode(!current) },
            onToggleBoardLeftTintMatchAccentColor: { let current = viewModel.boardLeftTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardLeftTintMatchAccentColor(!current) },
            onResetBoardLeftTintPreset: { viewModel.resetBoardLeftTintPreset() },
            boardRightTintPresetSnapshot: viewModel.boardRightTintPresetSnapshot,
            boardRightTintPresetError: viewModel.lastBoardRightTintPresetError,
            onSelectBoardRightTintStyle: { _ = viewModel.selectBoardRightTintStyle($0) },
            onToggleBoardRightTintSoftenInDarkMode: { let current = viewModel.boardRightTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardRightTintSoftenInDarkMode(!current) },
            onToggleBoardRightTintMatchAccentColor: { let current = viewModel.boardRightTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardRightTintMatchAccentColor(!current) },
            onResetBoardRightTintPreset: { viewModel.resetBoardRightTintPreset() },
            tileRightTintPresetSnapshot: viewModel.tileRightTintPresetSnapshot,
            tileRightTintPresetError: viewModel.lastTileRightTintPresetError,
            onSelectTileRightTintStyle: { _ = viewModel.selectTileRightTintStyle($0) },
            onToggleTileRightTintSoftenInDarkMode: { let current = viewModel.tileRightTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileRightTintSoftenInDarkMode(!current) },
            onToggleTileRightTintMatchAccentColor: { let current = viewModel.tileRightTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setTileRightTintMatchAccentColor(!current) },
            onResetTileRightTintPreset: { viewModel.resetTileRightTintPreset() },
            tileLeftTintPresetSnapshot: viewModel.tileLeftTintPresetSnapshot,
            tileLeftTintPresetError: viewModel.lastTileLeftTintPresetError,
            onSelectTileLeftTintStyle: { _ = viewModel.selectTileLeftTintStyle($0) },
            onToggleTileLeftTintSoftenInDarkMode: { let current = viewModel.tileLeftTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileLeftTintSoftenInDarkMode(!current) },
            onToggleTileLeftTintMatchAccentColor: { let current = viewModel.tileLeftTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setTileLeftTintMatchAccentColor(!current) },
            onResetTileLeftTintPreset: { viewModel.resetTileLeftTintPreset() },
            boardCenterTintPresetSnapshot: viewModel.boardCenterTintPresetSnapshot,
            boardCenterTintPresetError: viewModel.lastBoardCenterTintPresetError,
            onSelectBoardCenterTintStyle: { _ = viewModel.selectBoardCenterTintStyle($0) },
            onToggleBoardCenterTintSoftenInDarkMode: { let current = viewModel.boardCenterTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardCenterTintSoftenInDarkMode(!current) },
            onToggleBoardCenterTintMatchAccentColor: { let current = viewModel.boardCenterTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardCenterTintMatchAccentColor(!current) },
            onResetBoardCenterTintPreset: { viewModel.resetBoardCenterTintPreset() },
            tileCenterTintPresetSnapshot: viewModel.tileCenterTintPresetSnapshot,
            tileCenterTintPresetError: viewModel.lastTileCenterTintPresetError,
            onSelectTileCenterTintStyle: { _ = viewModel.selectTileCenterTintStyle($0) },
            onToggleTileCenterTintSoftenInDarkMode: { let current = viewModel.tileCenterTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileCenterTintSoftenInDarkMode(!current) },
            onToggleTileCenterTintMatchAccentColor: { let current = viewModel.tileCenterTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setTileCenterTintMatchAccentColor(!current) },
            onResetTileCenterTintPreset: { viewModel.resetTileCenterTintPreset() },
            boardInnerTintPresetSnapshot: viewModel.boardInnerTintPresetSnapshot,
            boardInnerTintPresetError: viewModel.lastBoardInnerTintPresetError,
            onSelectBoardInnerTintStyle: { _ = viewModel.selectBoardInnerTintStyle($0) },
            onToggleBoardInnerTintSoftenInDarkMode: { let current = viewModel.boardInnerTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardInnerTintSoftenInDarkMode(!current) },
            onToggleBoardInnerTintMatchAccentColor: { let current = viewModel.boardInnerTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardInnerTintMatchAccentColor(!current) },
            onResetBoardInnerTintPreset: { viewModel.resetBoardInnerTintPreset() },
            boardBackTintPresetSnapshot: viewModel.boardBackTintPresetSnapshot,
            boardBackTintPresetError: viewModel.lastBoardBackTintPresetError,
            onSelectBoardBackTintStyle: { _ = viewModel.selectBoardBackTintStyle($0) },
            onToggleBoardBackTintSoftenInDarkMode: { let current = viewModel.boardBackTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardBackTintSoftenInDarkMode(!current) },
            onToggleBoardBackTintMatchAccentColor: { let current = viewModel.boardBackTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardBackTintMatchAccentColor(!current) },
            onResetBoardBackTintPreset: { viewModel.resetBoardBackTintPreset() },
            tileBackTintPresetSnapshot: viewModel.tileBackTintPresetSnapshot,
            tileBackTintPresetError: viewModel.lastTileBackTintPresetError,
            onSelectTileBackTintStyle: { _ = viewModel.selectTileBackTintStyle($0) },
            onToggleTileBackTintSoftenInDarkMode: { let current = viewModel.tileBackTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileBackTintSoftenInDarkMode(!current) },
            onToggleTileBackTintMatchAccentColor: { let current = viewModel.tileBackTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setTileBackTintMatchAccentColor(!current) },
            onResetTileBackTintPreset: { viewModel.resetTileBackTintPreset() },
            boardBaseTintPresetSnapshot: viewModel.boardBaseTintPresetSnapshot,
            boardBaseTintPresetError: viewModel.lastBoardBaseTintPresetError,
            onSelectBoardBaseTintStyle: { _ = viewModel.selectBoardBaseTintStyle($0) },
            onToggleBoardBaseTintSoftenInDarkMode: { let current = viewModel.boardBaseTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardBaseTintSoftenInDarkMode(!current) },
            onToggleBoardBaseTintMatchAccentColor: { let current = viewModel.boardBaseTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardBaseTintMatchAccentColor(!current) },
            onResetBoardBaseTintPreset: { viewModel.resetBoardBaseTintPreset() },
            tileBaseTintPresetSnapshot: viewModel.tileBaseTintPresetSnapshot,
            tileBaseTintPresetError: viewModel.lastTileBaseTintPresetError,
            onSelectTileBaseTintStyle: { _ = viewModel.selectTileBaseTintStyle($0) },
            onToggleTileBaseTintSoftenInDarkMode: { let current = viewModel.tileBaseTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileBaseTintSoftenInDarkMode(!current) },
            onToggleTileBaseTintMatchAccentColor: { let current = viewModel.tileBaseTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setTileBaseTintMatchAccentColor(!current) },
            onResetTileBaseTintPreset: { viewModel.resetTileBaseTintPreset() },
            boardSurfaceTintPresetSnapshot: viewModel.boardSurfaceTintPresetSnapshot,
            boardSurfaceTintPresetError: viewModel.lastBoardSurfaceTintPresetError,
            onSelectBoardSurfaceTintStyle: { _ = viewModel.selectBoardSurfaceTintStyle($0) },
            onToggleBoardSurfaceTintSoftenInDarkMode: { let current = viewModel.boardSurfaceTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setBoardSurfaceTintSoftenInDarkMode(!current) },
            onToggleBoardSurfaceTintMatchAccentColor: { let current = viewModel.boardSurfaceTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setBoardSurfaceTintMatchAccentColor(!current) },
            onResetBoardSurfaceTintPreset: { viewModel.resetBoardSurfaceTintPreset() },
            tileSurfaceTintPresetSnapshot: viewModel.tileSurfaceTintPresetSnapshot,
            tileSurfaceTintPresetError: viewModel.lastTileSurfaceTintPresetError,
            onSelectTileSurfaceTintStyle: { _ = viewModel.selectTileSurfaceTintStyle($0) },
            onToggleTileSurfaceTintSoftenInDarkMode: { let current = viewModel.tileSurfaceTintPresetSnapshot?.softenInDarkMode ?? true; _ = viewModel.setTileSurfaceTintSoftenInDarkMode(!current) },
            onToggleTileSurfaceTintMatchAccentColor: { let current = viewModel.tileSurfaceTintPresetSnapshot?.matchAccentColor ?? true; _ = viewModel.setTileSurfaceTintMatchAccentColor(!current) },
            onResetTileSurfaceTintPreset: { viewModel.resetTileSurfaceTintPreset() },
            statisticsSnapshot: viewModel.statisticsSnapshot,
            recentGames: viewModel.recentGames,
            selectedHistoryFilter: viewModel.selectedHistoryFilter,
            selectedHistoryBoardSizeFilter: viewModel.selectedHistoryBoardSizeFilter,
            selectedHistorySortOrder: viewModel.selectedHistorySortOrder,
            onSelectHistoryFilter: { viewModel.selectHistoryFilter($0) },
            onSelectHistoryBoardSizeFilter: { viewModel.selectHistoryBoardSizeFilter($0) },
            onSelectHistorySortOrder: { viewModel.selectHistorySortOrder($0) },
            onResetHistoryFilters: { viewModel.resetHistoryFilters() },
            lastSharedHistorySummaryText: viewModel.lastSharedHistorySummaryText,
            onShareHistorySummary: { text in
                viewModel.recordSharedHistorySummary(text)
                onShareHistorySummary?(text)
            }
        )
    }

    public var body: some View {
        VStack(spacing: 12) {
            HStack {
                if let badgeSummary = resolvedDailyBadgeSummary {
                    DailyChallengeBadgeView(
                        summary: badgeSummary,
                        palette: activePalette
                    )
                }
                Spacer()
                if isMoveHintVisible {
                    Button("Hint") {
                        triggerSuggestedMove()
                    }
                    .disabled(viewModel.suggestedMoveDirection == nil)
                    .accessibilityLabel(moveHintAccessibilityLabel)
                    .accessibilityHint(moveHintButtonAccessibilityHint)
                }
                Button(viewModel.dailyChallengeButtonTitle) {
                    triggerDailyChallengeAction()
                }
                .accessibilityLabel(dailyChallengeButtonAccessibilityLabel)
                .accessibilityHint(dailyChallengeButtonAccessibilityHint)
                Button("Settings") {
                    viewModel.toggleSettings()
                }
                .accessibilityLabel(settingsButtonAccessibilityLabel)
                .accessibilityHint(settingsButtonAccessibilityHint)
            }
            if let banner = viewModel.activeBanner {
                GameStatusBannerView(
                    banner: banner,
                    onDismiss: { viewModel.dismissActiveBanner() }
                )
            }
            makeRootView()
            .accessibilityHint(boardGestureAccessibilityHint)
            .gesture(
                DragGesture(minimumDistance: effectiveDragMinimumDistance)
                    .onEnded { value in
                        viewModel.handleDrag(
                            dx: Double(value.translation.width),
                            dy: Double(value.translation.height)
                        )
                    }
            )
        }
        .accessibilityValue(boardSummaryAccessibilityLabel)
        .sheet(isPresented: $viewModel.isSettingsPresented) {
            PuzzleSettingsView(
                viewModel: settingsViewModel,
                dailyBadgeSummary: resolvedDailyBadgeSummary,
                accessibilityMode: viewModel.tilePaletteAccessibilitySnapshot?.paletteMode ?? .standard,
                contrastPreference: viewModel.tileLabelContrastPreference,
                contrastError: viewModel.lastTileLabelContrastError,
                onSelectContrastStandard: { viewModel.selectTileContrastStandard($0) },
                onToggleContrastAutoBoost: { viewModel.toggleTileContrastAutoBoost() },
                swipeSensitivitySnapshot: viewModel.swipeSensitivitySnapshot,
                swipeSensitivityError: viewModel.lastSwipeSensitivityError,
                onSelectSwipeSensitivityPreset: { viewModel.selectSwipeSensitivityPreset($0) },
                onToggleSwipeDiagonalTolerance: { viewModel.toggleSwipeDiagonalTolerance() },
                onResetSwipeSensitivity: { viewModel.resetSwipeSensitivity() },
                onResetDailyStats: viewModel.dailyStatsController == nil
                    ? nil
                    : { viewModel.resetDailyChallengeStats() }
            )
        }
    }
}
#endif
