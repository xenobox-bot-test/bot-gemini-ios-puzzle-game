#if canImport(Combine) && canImport(SwiftUI)
import Combine
import Foundation
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public final class PuzzleGameAppAssembly {
    public let settingsController: PuzzleSettingsController
    public let dailyStatsController: DailyChallengeStatsController
    public let achievementStore: PlayerAchievementStore
    public let statisticsStore: GameStatisticsStore
    public let tileMilestoneStore: TileMilestoneStore
    public let tileMilestoneController: TileMilestoneController
    public let dailyPlayGoalStore: DailyPlayGoalStore
    public let dailyPlayGoalController: DailyPlayGoalController
    public let coinWalletStore: CoinWalletStore
    public let coinWalletController: CoinWalletController
    public let hintQuotaStore: HintQuotaStore
    public let hintQuotaController: HintQuotaController
    public let powerUpStore: BoardPowerUpStore
    public let powerUpController: BoardPowerUpController
    public let weeklyLeaderboardStore: WeeklyLeaderboardStore
    public let weeklyLeaderboardController: WeeklyLeaderboardController
    public let loginStreakStore: LoginStreakRewardStore
    public let loginStreakController: LoginStreakRewardController
    public let weeklyQuestStore: WeeklyQuestStore
    public let weeklyQuestController: WeeklyQuestController
    public let boardSkinStore: BoardSkinUnlockStore
    public let boardSkinController: BoardSkinUnlockController
    public let soundHapticsProfileStore: SoundAndHapticsProfileStore
    public let soundHapticsProfileController: SoundAndHapticsProfileController
    public let moveUndoQuotaStore: MoveUndoQuotaStore
    public let moveUndoQuotaController: MoveUndoQuotaController
    public let comboStreakStore: ComboStreakStore
    public let comboStreakController: ComboStreakController
    public let playtimeSessionStore: PlaytimeSessionStore
    public let playtimeSessionController: PlaytimeSessionController
    public let tilePaletteAccessibilityStore: TilePaletteAccessibilityStore
    public let tilePaletteAccessibilityController: TilePaletteAccessibilityController
    public let boardSnapshotGalleryStore: BoardSnapshotGalleryStore
    public let boardSnapshotGalleryController: BoardSnapshotGalleryController
    public let tileLabelContrastStore: TileLabelContrastStore
    public let tileLabelContrastController: TileLabelContrastController
    public let dailyStreakShieldStore: DailyStreakShieldStore
    public let dailyStreakShieldController: DailyStreakShieldController
    public let moveReplayTimelineStore: MoveReplayTimelineStore
    public let moveReplayTimelineController: MoveReplayTimelineController
    public let gameOverInsightStore: GameOverInsightStore
    public let gameOverInsightController: GameOverInsightController
    public let swipeSensitivityStore: SwipeSensitivityStore
    public let swipeSensitivityController: SwipeSensitivityController
    public let quickPauseStore: QuickPauseResumeStore
    public let quickPauseController: QuickPauseResumeController
    public let tutorialOnboardingStore: TutorialOnboardingStore
    public let tutorialOnboardingController: TutorialOnboardingController
    public let sessionBookmarkStore: SessionBookmarkStore
    public let sessionBookmarkController: SessionBookmarkController
    public let movePaceStore: MovePaceStore
    public let movePaceController: MovePaceController
    public let focusModeStore: FocusModeStore
    public let focusModeController: FocusModeController
    public let personalBestArchiveStore: PersonalBestArchiveStore
    public let personalBestArchiveController: PersonalBestArchiveController
    public let warmupDrillStore: WarmupDrillStore
    public let warmupDrillController: WarmupDrillController
    public let cornerAnchorStore: CornerAnchorStore
    public let cornerAnchorController: CornerAnchorController
    public let mergeEfficiencyStore: MergeEfficiencyStore
    public let mergeEfficiencyController: MergeEfficiencyController
    public let tileGoalTargetStore: TileGoalTargetStore
    public let tileGoalTargetController: TileGoalTargetController
    public let restReminderStore: RestReminderStore
    public let restReminderController: RestReminderController
    public let boardPresetFavoritesStore: BoardPresetFavoritesStore
    public let boardPresetFavoritesController: BoardPresetFavoritesController
    public let endlessScoreGoalStore: EndlessScoreGoalStore
    public let endlessScoreGoalController: EndlessScoreGoalController
    public let undoStreakStore: UndoStreakStore
    public let undoStreakController: UndoStreakController
    public let milestoneCelebrationStore: MilestoneCelebrationStore
    public let milestoneCelebrationController: MilestoneCelebrationController
    public let tileDiscoveryLogStore: TileDiscoveryLogStore
    public let tileDiscoveryLogController: TileDiscoveryLogController
    public let sessionGoalChecklistStore: SessionGoalChecklistStore
    public let sessionGoalChecklistController: SessionGoalChecklistController
    public let scoreTargetAlertStore: ScoreTargetAlertStore
    public let scoreTargetAlertController: ScoreTargetAlertController
    public let comboBonusBannerStore: ComboBonusBannerStore
    public let comboBonusBannerController: ComboBonusBannerController
    public let dailyStreakFreezeStore: DailyStreakFreezeStore
    public let dailyStreakFreezeController: DailyStreakFreezeController
    public let tileThemeFavoritesStore: TileThemeFavoritesStore
    public let tileThemeFavoritesController: TileThemeFavoritesController
    public let milestoneAudioCuePreferencesStore: MilestoneAudioCuePreferencesStore
    public let milestoneAudioCuePreferencesController: MilestoneAudioCuePreferencesController
    public let boardRotationHintStore: BoardRotationHintStore
    public let boardRotationHintController: BoardRotationHintController
    public let sessionTimerModeStore: SessionTimerModeStore
    public let sessionTimerModeController: SessionTimerModeController
    public let quickRestartGuardStore: QuickRestartGuardStore
    public let quickRestartGuardController: QuickRestartGuardController
    public let mergeChainGoalStore: MergeChainGoalStore
    public let mergeChainGoalController: MergeChainGoalController
    public let boardContrastPresetStore: BoardContrastPresetStore
    public let boardContrastPresetController: BoardContrastPresetController
    public let touchTargetSizePreferenceStore: TouchTargetSizePreferenceStore
    public let touchTargetSizePreferenceController: TouchTargetSizePreferenceController
    public let scorePopupStyleStore: ScorePopupStyleStore
    public let scorePopupStyleController: ScorePopupStyleController
    public let autoSaveIntervalPreferenceStore: AutoSaveIntervalPreferenceStore
    public let autoSaveIntervalPreferenceController: AutoSaveIntervalPreferenceController
    public let keyboardShortcutHintBannerStore: KeyboardShortcutHintBannerStore
    public let keyboardShortcutHintBannerController: KeyboardShortcutHintBannerController
    public let idleReminderBannerStore: IdleReminderBannerStore
    public let idleReminderBannerController: IdleReminderBannerController
    public let tileSpawnAnimationPresetStore: TileSpawnAnimationPresetStore
    public let tileSpawnAnimationPresetController: TileSpawnAnimationPresetController
    public let undoConfirmGuardStore: UndoConfirmGuardStore
    public let undoConfirmGuardController: UndoConfirmGuardController
    public let gridLineOpacityPresetStore: GridLineOpacityPresetStore
    public let gridLineOpacityPresetController: GridLineOpacityPresetController
    public let movePreviewHighlightStore: MovePreviewHighlightStore
    public let movePreviewHighlightController: MovePreviewHighlightController
    public let cornerBadgeStyleStore: CornerBadgeStyleStore
    public let cornerBadgeStyleController: CornerBadgeStyleController
    public let hapticPatternPresetStore: HapticPatternPresetStore
    public let hapticPatternPresetController: HapticPatternPresetController
    public let highScoreBannerStyleStore: HighScoreBannerStyleStore
    public let highScoreBannerStyleController: HighScoreBannerStyleController
    public let gestureDeadzonePresetStore: GestureDeadzonePresetStore
    public let gestureDeadzonePresetController: GestureDeadzonePresetController
    public let comboGlowStyleStore: ComboGlowStyleStore
    public let comboGlowStyleController: ComboGlowStyleController
    public let pauseOverlayStyleStore: PauseOverlayStyleStore
    public let pauseOverlayStyleController: PauseOverlayStyleController
    public let moveHistoryDensityStore: MoveHistoryDensityStore
    public let moveHistoryDensityController: MoveHistoryDensityController
    public let tileShadowDepthStore: TileShadowDepthStore
    public let tileShadowDepthController: TileShadowDepthController
    public let boardPaddingPresetStore: BoardPaddingPresetStore
    public let boardPaddingPresetController: BoardPaddingPresetController
    public let tileCornerRadiusPresetStore: TileCornerRadiusPresetStore
    public let tileCornerRadiusPresetController: TileCornerRadiusPresetController
    public let boardBackgroundTexturePresetStore: BoardBackgroundTexturePresetStore
    public let boardBackgroundTexturePresetController: BoardBackgroundTexturePresetController
    public let moveSoundPitchPresetStore: MoveSoundPitchPresetStore
    public let moveSoundPitchPresetController: MoveSoundPitchPresetController
    public let tileFontWeightPresetStore: TileFontWeightPresetStore
    public let tileFontWeightPresetController: TileFontWeightPresetController
    public let swipeTrailStylePresetStore: SwipeTrailStylePresetStore
    public let swipeTrailStylePresetController: SwipeTrailStylePresetController
    public let boardGlowFramePresetStore: BoardGlowFramePresetStore
    public let boardGlowFramePresetController: BoardGlowFramePresetController
    public let tilePopEffectPresetStore: TilePopEffectPresetStore
    public let tilePopEffectPresetController: TilePopEffectPresetController
    public let victoryConfettiPresetStore: VictoryConfettiPresetStore
    public let victoryConfettiPresetController: VictoryConfettiPresetController
    public let boardGridStylePresetStore: BoardGridStylePresetStore
    public let boardGridStylePresetController: BoardGridStylePresetController
    public let scoreMilestoneAlertPresetStore: ScoreMilestoneAlertPresetStore
    public let scoreMilestoneAlertPresetController: ScoreMilestoneAlertPresetController
    public let turnHintDelayPresetStore: TurnHintDelayPresetStore
    public let turnHintDelayPresetController: TurnHintDelayPresetController
    public let tileLabelFormatPresetStore: TileLabelFormatPresetStore
    public let tileLabelFormatPresetController: TileLabelFormatPresetController
    public let mergeStreakBannerPresetStore: MergeStreakBannerPresetStore
    public let mergeStreakBannerPresetController: MergeStreakBannerPresetController
    public let gameOverSummaryStylePresetStore: GameOverSummaryStylePresetStore
    public let gameOverSummaryStylePresetController: GameOverSummaryStylePresetController
    public let tileShimmerEffectPresetStore: TileShimmerEffectPresetStore
    public let tileShimmerEffectPresetController: TileShimmerEffectPresetController
    public let boardBorderStylePresetStore: BoardBorderStylePresetStore
    public let boardBorderStylePresetController: BoardBorderStylePresetController
    public let tileElevationShadowPresetStore: TileElevationShadowPresetStore
    public let tileElevationShadowPresetController: TileElevationShadowPresetController
    public let scoreBadgeLayoutPresetStore: ScoreBadgeLayoutPresetStore
    public let scoreBadgeLayoutPresetController: ScoreBadgeLayoutPresetController
    public let undoButtonPlacementPresetStore: UndoButtonPlacementPresetStore
    public let undoButtonPlacementPresetController: UndoButtonPlacementPresetController
    public let moveCounterStylePresetStore: MoveCounterStylePresetStore
    public let moveCounterStylePresetController: MoveCounterStylePresetController
    public let boardPaddingDensityPresetStore: BoardPaddingDensityPresetStore
    public let boardPaddingDensityPresetController: BoardPaddingDensityPresetController
    public let boardThemeAccentPresetStore: BoardThemeAccentPresetStore
    public let boardThemeAccentPresetController: BoardThemeAccentPresetController
    public let boardBackdropBlurPresetStore: BoardBackdropBlurPresetStore
    public let boardBackdropBlurPresetController: BoardBackdropBlurPresetController
    public let boardGridGapPresetStore: BoardGridGapPresetStore
    public let boardGridGapPresetController: BoardGridGapPresetController
    public let tileSwipeTrailPresetStore: TileSwipeTrailPresetStore
    public let tileSwipeTrailPresetController: TileSwipeTrailPresetController
    public let tileMergePulsePresetStore: TileMergePulsePresetStore
    public let tileMergePulsePresetController: TileMergePulsePresetController
    public let boardCornerStylePresetStore: BoardCornerStylePresetStore
    public let boardCornerStylePresetController: BoardCornerStylePresetController
    public let boardDropShadowPresetStore: BoardDropShadowPresetStore
    public let boardDropShadowPresetController: BoardDropShadowPresetController
    public let boardInnerHighlightPresetStore: BoardInnerHighlightPresetStore
    public let boardInnerHighlightPresetController: BoardInnerHighlightPresetController
    public let tileLabelWeightPresetStore: TileLabelWeightPresetStore
    public let tileLabelWeightPresetController: TileLabelWeightPresetController
    public let boardSurfaceTexturePresetStore: BoardSurfaceTexturePresetStore
    public let boardSurfaceTexturePresetController: BoardSurfaceTexturePresetController
    public let boardFrameThicknessPresetStore: BoardFrameThicknessPresetStore
    public let boardFrameThicknessPresetController: BoardFrameThicknessPresetController
    public let boardCornerAccentPresetStore: BoardCornerAccentPresetStore
    public let boardCornerAccentPresetController: BoardCornerAccentPresetController
    public let tileBorderGlowPresetStore: TileBorderGlowPresetStore
    public let tileBorderGlowPresetController: TileBorderGlowPresetController
    public let tileInnerBevelPresetStore: TileInnerBevelPresetStore
    public let tileInnerBevelPresetController: TileInnerBevelPresetController
    public let boardBackdropPatternPresetStore: BoardBackdropPatternPresetStore
    public let boardBackdropPatternPresetController: BoardBackdropPatternPresetController
    public let tileCornerGlossPresetStore: TileCornerGlossPresetStore
    public let tileCornerGlossPresetController: TileCornerGlossPresetController
    public let boardOuterRimPresetStore: BoardOuterRimPresetStore
    public let boardOuterRimPresetController: BoardOuterRimPresetController
    public let tileEdgeHighlightPresetStore: TileEdgeHighlightPresetStore
    public let tileEdgeHighlightPresetController: TileEdgeHighlightPresetController
    public let boardTintOverlayPresetStore: BoardTintOverlayPresetStore
    public let boardTintOverlayPresetController: BoardTintOverlayPresetController
    public let tileNumberOutlinePresetStore: TileNumberOutlinePresetStore
    public let tileNumberOutlinePresetController: TileNumberOutlinePresetController
    public let boardInnerBevelPresetStore: BoardInnerBevelPresetStore
    public let boardInnerBevelPresetController: BoardInnerBevelPresetController
    public let tileGlossAnglePresetStore: TileGlossAnglePresetStore
    public let tileGlossAnglePresetController: TileGlossAnglePresetController
    public let boardCornerGlowPresetStore: BoardCornerGlowPresetStore
    public let boardCornerGlowPresetController: BoardCornerGlowPresetController
    public let tileCornerShadePresetStore: TileCornerShadePresetStore
    public let tileCornerShadePresetController: TileCornerShadePresetController
    public let boardFrameGlowPresetStore: BoardFrameGlowPresetStore
    public let boardFrameGlowPresetController: BoardFrameGlowPresetController
    public let tileDropShadowPresetStore: TileDropShadowPresetStore
    public let tileDropShadowPresetController: TileDropShadowPresetController
    public let boardOuterGlowPresetStore: BoardOuterGlowPresetStore
    public let boardOuterGlowPresetController: BoardOuterGlowPresetController
    public let tileCornerHighlightPresetStore: TileCornerHighlightPresetStore
    public let tileCornerHighlightPresetController: TileCornerHighlightPresetController
    public let tileCornerBorderPresetStore: TileCornerBorderPresetStore
    public let tileCornerBorderPresetController: TileCornerBorderPresetController
    public let boardEdgeGlowPresetStore: BoardEdgeGlowPresetStore
    public let boardEdgeGlowPresetController: BoardEdgeGlowPresetController
    public let tileRimLightPresetStore: TileRimLightPresetStore
    public let tileRimLightPresetController: TileRimLightPresetController
    public let boardShadowDepthPresetStore: BoardShadowDepthPresetStore
    public let boardShadowDepthPresetController: BoardShadowDepthPresetController
    public let tileSpecularSheenPresetStore: TileSpecularSheenPresetStore
    public let tileSpecularSheenPresetController: TileSpecularSheenPresetController
    public let boardMatteFinishPresetStore: BoardMatteFinishPresetStore
    public let boardMatteFinishPresetController: BoardMatteFinishPresetController
    public let tileInnerShadowPresetStore: TileInnerShadowPresetStore
    public let tileInnerShadowPresetController: TileInnerShadowPresetController
    public let boardCornerBevelPresetStore: BoardCornerBevelPresetStore
    public let boardCornerBevelPresetController: BoardCornerBevelPresetController
    public let boardSurfaceGrainPresetStore: BoardSurfaceGrainPresetStore
    public let boardSurfaceGrainPresetController: BoardSurfaceGrainPresetController
    public let tileDropBouncePresetStore: TileDropBouncePresetStore
    public let tileDropBouncePresetController: TileDropBouncePresetController
    public let tileBevelEdgePresetStore: TileBevelEdgePresetStore
    public let tileBevelEdgePresetController: TileBevelEdgePresetController
    public let boardAmbientGlowPresetStore: BoardAmbientGlowPresetStore
    public let boardAmbientGlowPresetController: BoardAmbientGlowPresetController
    public let tileHighlightRingPresetStore: TileHighlightRingPresetStore
    public let tileHighlightRingPresetController: TileHighlightRingPresetController
    public let boardEdgeTrimPresetStore: BoardEdgeTrimPresetStore
    public let boardEdgeTrimPresetController: BoardEdgeTrimPresetController
    public let boardPanelTintPresetStore: BoardPanelTintPresetStore
    public let boardPanelTintPresetController: BoardPanelTintPresetController
    public let tileAccentFramePresetStore: TileAccentFramePresetStore
    public let tileAccentFramePresetController: TileAccentFramePresetController
    public let boardDepthRimPresetStore: BoardDepthRimPresetStore
    public let boardDepthRimPresetController: BoardDepthRimPresetController
    public let boardVignetteEdgePresetStore: BoardVignetteEdgePresetStore
    public let boardVignetteEdgePresetController: BoardVignetteEdgePresetController
    public let tileFrostTintPresetStore: TileFrostTintPresetStore
    public let tileFrostTintPresetController: TileFrostTintPresetController
    public let boardInlayLinePresetStore: BoardInlayLinePresetStore
    public let boardInlayLinePresetController: BoardInlayLinePresetController
    public let tileOuterGlowPresetStore: TileOuterGlowPresetStore
    public let tileOuterGlowPresetController: TileOuterGlowPresetController
    public let boardOuterShadowPresetStore: BoardOuterShadowPresetStore
    public let boardOuterShadowPresetController: BoardOuterShadowPresetController
    public let tileSatinSheenPresetStore: TileSatinSheenPresetStore
    public let tileSatinSheenPresetController: TileSatinSheenPresetController
    public let boardInnerFramePresetStore: BoardInnerFramePresetStore
    public let boardInnerFramePresetController: BoardInnerFramePresetController
    public let tileInnerGlowPresetStore: TileInnerGlowPresetStore
    public let tileInnerGlowPresetController: TileInnerGlowPresetController
    public let boardSurfaceSheenPresetStore: BoardSurfaceSheenPresetStore
    public let boardSurfaceSheenPresetController: BoardSurfaceSheenPresetController
    public let tileMatteFinishPresetStore: TileMatteFinishPresetStore
    public let tileMatteFinishPresetController: TileMatteFinishPresetController
    public let boardRimGlowPresetStore: BoardRimGlowPresetStore
    public let boardRimGlowPresetController: BoardRimGlowPresetController
    public let tileEdgeGlintPresetStore: TileEdgeGlintPresetStore
    public let tileEdgeGlintPresetController: TileEdgeGlintPresetController
    public let boardOuterBevelPresetStore: BoardOuterBevelPresetStore
    public let boardOuterBevelPresetController: BoardOuterBevelPresetController
    public let tileCornerTintPresetStore: TileCornerTintPresetStore
    public let tileCornerTintPresetController: TileCornerTintPresetController
    public let boardSoftBorderPresetStore: BoardSoftBorderPresetStore
    public let boardSoftBorderPresetController: BoardSoftBorderPresetController
    public let tileFaceGrainPresetStore: TileFaceGrainPresetStore
    public let tileFaceGrainPresetController: TileFaceGrainPresetController
    public let boardEdgeShadowPresetStore: BoardEdgeShadowPresetStore
    public let boardEdgeShadowPresetController: BoardEdgeShadowPresetController
    public let tileSubtleRimPresetStore: TileSubtleRimPresetStore
    public let tileSubtleRimPresetController: TileSubtleRimPresetController
    public let boardAccentGlowPresetStore: BoardAccentGlowPresetStore
    public let boardAccentGlowPresetController: BoardAccentGlowPresetController
    public let boardMatBorderPresetStore: BoardMatBorderPresetStore
    public let boardMatBorderPresetController: BoardMatBorderPresetController
    public let tileEdgeFadePresetStore: TileEdgeFadePresetStore
    public let tileEdgeFadePresetController: TileEdgeFadePresetController
    public let boardInsetGlowPresetStore: BoardInsetGlowPresetStore
    public let boardInsetGlowPresetController: BoardInsetGlowPresetController
    public let tileSurfaceHaloPresetStore: TileSurfaceHaloPresetStore
    public let tileSurfaceHaloPresetController: TileSurfaceHaloPresetController
    public let tileSoftGlowPresetStore: TileSoftGlowPresetStore
    public let tileSoftGlowPresetController: TileSoftGlowPresetController
    public let tileTopSheenPresetStore: TileTopSheenPresetStore
    public let tileTopSheenPresetController: TileTopSheenPresetController
    public let boardEdgeSheenPresetStore: BoardEdgeSheenPresetStore
    public let boardEdgeSheenPresetController: BoardEdgeSheenPresetController
    public let tileInnerTintPresetStore: TileInnerTintPresetStore
    public let tileInnerTintPresetController: TileInnerTintPresetController
    public let boardOuterTintPresetStore: BoardOuterTintPresetStore
    public let boardOuterTintPresetController: BoardOuterTintPresetController
    public let tileFaceTintPresetStore: TileFaceTintPresetStore
    public let tileFaceTintPresetController: TileFaceTintPresetController
    public let boardSubtleTintPresetStore: BoardSubtleTintPresetStore
    public let boardSubtleTintPresetController: BoardSubtleTintPresetController
    public let tileEdgeTintPresetStore: TileEdgeTintPresetStore
    public let tileEdgeTintPresetController: TileEdgeTintPresetController
    public let boardEdgeTintPresetStore: BoardEdgeTintPresetStore
    public let boardEdgeTintPresetController: BoardEdgeTintPresetController
    public let boardTopTintPresetStore: BoardTopTintPresetStore
    public let boardTopTintPresetController: BoardTopTintPresetController
    public let tileTopTintPresetStore: TileTopTintPresetStore
    public let tileTopTintPresetController: TileTopTintPresetController
    public let boardBottomTintPresetStore: BoardBottomTintPresetStore
    public let boardBottomTintPresetController: BoardBottomTintPresetController
    public let tileBottomTintPresetStore: TileBottomTintPresetStore
    public let tileBottomTintPresetController: TileBottomTintPresetController
    public let boardLeftTintPresetStore: BoardLeftTintPresetStore
    public let boardLeftTintPresetController: BoardLeftTintPresetController
    public let boardRightTintPresetStore: BoardRightTintPresetStore
    public let boardRightTintPresetController: BoardRightTintPresetController
    public let tileRightTintPresetStore: TileRightTintPresetStore
    public let tileRightTintPresetController: TileRightTintPresetController
    public let tileLeftTintPresetStore: TileLeftTintPresetStore
    public let tileLeftTintPresetController: TileLeftTintPresetController
    public let boardCenterTintPresetStore: BoardCenterTintPresetStore
    public let boardCenterTintPresetController: BoardCenterTintPresetController
    public let tileCenterTintPresetStore: TileCenterTintPresetStore
    public let tileCenterTintPresetController: TileCenterTintPresetController
    public let boardInnerTintPresetStore: BoardInnerTintPresetStore
    public let boardInnerTintPresetController: BoardInnerTintPresetController
    public let boardBackTintPresetStore: BoardBackTintPresetStore
    public let boardBackTintPresetController: BoardBackTintPresetController
    public let tileBackTintPresetStore: TileBackTintPresetStore
    public let tileBackTintPresetController: TileBackTintPresetController
    public let boardBaseTintPresetStore: BoardBaseTintPresetStore
    public let boardBaseTintPresetController: BoardBaseTintPresetController
    public let tileBaseTintPresetStore: TileBaseTintPresetStore
    public let tileBaseTintPresetController: TileBaseTintPresetController
    public let boardSurfaceTintPresetStore: BoardSurfaceTintPresetStore
    public let boardSurfaceTintPresetController: BoardSurfaceTintPresetController
    public let tileSurfaceTintPresetStore: TileSurfaceTintPresetStore
    public let tileSurfaceTintPresetController: TileSurfaceTintPresetController
    public let coordinator: PuzzleGameCoordinator
    public let settingsViewModel: PuzzleSettingsViewModel
    public let gameViewModel: PuzzleGameViewModel
    public let feedbackDispatcher: PuzzleFeedbackDispatcher

    public init(
        gameStore: GameStateStore = InMemoryGameStateStore(),
        settingsStore: PuzzleSettingsStore = InMemoryPuzzleSettingsStore(),
        dailyStatsStore: DailyChallengeStatsStore = InMemoryDailyChallengeStatsStore(),
        achievementStore: PlayerAchievementStore = InMemoryPlayerAchievementStore(),
        statisticsStore: GameStatisticsStore = InMemoryGameStatisticsStore(),
        tileMilestoneStore: TileMilestoneStore = InMemoryTileMilestoneStore(),
        dailyPlayGoalStore: DailyPlayGoalStore = InMemoryDailyPlayGoalStore(),
        coinWalletStore: CoinWalletStore = InMemoryCoinWalletStore(),
        hintQuotaStore: HintQuotaStore = InMemoryHintQuotaStore(),
        powerUpStore: BoardPowerUpStore = InMemoryBoardPowerUpStore(),
        weeklyLeaderboardStore: WeeklyLeaderboardStore = InMemoryWeeklyLeaderboardStore(),
        loginStreakStore: LoginStreakRewardStore = InMemoryLoginStreakRewardStore(),
        weeklyQuestStore: WeeklyQuestStore = InMemoryWeeklyQuestStore(),
        boardSkinStore: BoardSkinUnlockStore = InMemoryBoardSkinUnlockStore(),
        soundHapticsProfileStore: SoundAndHapticsProfileStore = InMemorySoundAndHapticsProfileStore(),
        moveUndoQuotaStore: MoveUndoQuotaStore = InMemoryMoveUndoQuotaStore(),
        comboStreakStore: ComboStreakStore = InMemoryComboStreakStore(),
        playtimeSessionStore: PlaytimeSessionStore = InMemoryPlaytimeSessionStore(),
        tilePaletteAccessibilityStore: TilePaletteAccessibilityStore = InMemoryTilePaletteAccessibilityStore(),
        boardSnapshotGalleryStore: BoardSnapshotGalleryStore = InMemoryBoardSnapshotGalleryStore(),
        tileLabelContrastStore: TileLabelContrastStore = InMemoryTileLabelContrastStore(),
        dailyStreakShieldStore: DailyStreakShieldStore = InMemoryDailyStreakShieldStore(),
        moveReplayTimelineStore: MoveReplayTimelineStore = InMemoryMoveReplayTimelineStore(),
        gameOverInsightStore: GameOverInsightStore = InMemoryGameOverInsightStore(),
        swipeSensitivityStore: SwipeSensitivityStore = InMemorySwipeSensitivityStore(),
        quickPauseStore: QuickPauseResumeStore = InMemoryQuickPauseResumeStore(),
        tutorialOnboardingStore: TutorialOnboardingStore = InMemoryTutorialOnboardingStore(),
        sessionBookmarkStore: SessionBookmarkStore = InMemorySessionBookmarkStore(),
        movePaceStore: MovePaceStore = InMemoryMovePaceStore(),
        focusModeStore: FocusModeStore = InMemoryFocusModeStore(),
        personalBestArchiveStore: PersonalBestArchiveStore = InMemoryPersonalBestArchiveStore(),
        warmupDrillStore: WarmupDrillStore = InMemoryWarmupDrillStore(),
        cornerAnchorStore: CornerAnchorStore = InMemoryCornerAnchorStore(),
        mergeEfficiencyStore: MergeEfficiencyStore = InMemoryMergeEfficiencyStore(),
        tileGoalTargetStore: TileGoalTargetStore = InMemoryTileGoalTargetStore(),
        restReminderStore: RestReminderStore = InMemoryRestReminderStore(),
        boardPresetFavoritesStore: BoardPresetFavoritesStore = InMemoryBoardPresetFavoritesStore(),
        endlessScoreGoalStore: EndlessScoreGoalStore = InMemoryEndlessScoreGoalStore(),
        undoStreakStore: UndoStreakStore = InMemoryUndoStreakStore(),
        milestoneCelebrationStore: MilestoneCelebrationStore = InMemoryMilestoneCelebrationStore(),
        tileDiscoveryLogStore: TileDiscoveryLogStore = InMemoryTileDiscoveryLogStore(),
        sessionGoalChecklistStore: SessionGoalChecklistStore = InMemorySessionGoalChecklistStore(),
        scoreTargetAlertStore: ScoreTargetAlertStore = InMemoryScoreTargetAlertStore(),
        comboBonusBannerStore: ComboBonusBannerStore = InMemoryComboBonusBannerStore(),
        dailyStreakFreezeStore: DailyStreakFreezeStore = InMemoryDailyStreakFreezeStore(),
        tileThemeFavoritesStore: TileThemeFavoritesStore = InMemoryTileThemeFavoritesStore(),
        milestoneAudioCuePreferencesStore: MilestoneAudioCuePreferencesStore = InMemoryMilestoneAudioCuePreferencesStore(),
        boardRotationHintStore: BoardRotationHintStore = InMemoryBoardRotationHintStore(),
        sessionTimerModeStore: SessionTimerModeStore = InMemorySessionTimerModeStore(),
        quickRestartGuardStore: QuickRestartGuardStore = InMemoryQuickRestartGuardStore(),
        mergeChainGoalStore: MergeChainGoalStore = InMemoryMergeChainGoalStore(),
        boardContrastPresetStore: BoardContrastPresetStore = InMemoryBoardContrastPresetStore(),
        touchTargetSizePreferenceStore: TouchTargetSizePreferenceStore = InMemoryTouchTargetSizePreferenceStore(),
        scorePopupStyleStore: ScorePopupStyleStore = InMemoryScorePopupStyleStore(),
        autoSaveIntervalPreferenceStore: AutoSaveIntervalPreferenceStore = InMemoryAutoSaveIntervalPreferenceStore(),
        keyboardShortcutHintBannerStore: KeyboardShortcutHintBannerStore = InMemoryKeyboardShortcutHintBannerStore(),
        idleReminderBannerStore: IdleReminderBannerStore = InMemoryIdleReminderBannerStore(),
        tileSpawnAnimationPresetStore: TileSpawnAnimationPresetStore = InMemoryTileSpawnAnimationPresetStore(),
        undoConfirmGuardStore: UndoConfirmGuardStore = InMemoryUndoConfirmGuardStore(),
        gridLineOpacityPresetStore: GridLineOpacityPresetStore = InMemoryGridLineOpacityPresetStore(),
        movePreviewHighlightStore: MovePreviewHighlightStore = InMemoryMovePreviewHighlightStore(),
        cornerBadgeStyleStore: CornerBadgeStyleStore = InMemoryCornerBadgeStyleStore(),
        hapticPatternPresetStore: HapticPatternPresetStore = InMemoryHapticPatternPresetStore(),
        highScoreBannerStyleStore: HighScoreBannerStyleStore = InMemoryHighScoreBannerStyleStore(),
        gestureDeadzonePresetStore: GestureDeadzonePresetStore = InMemoryGestureDeadzonePresetStore(),
        comboGlowStyleStore: ComboGlowStyleStore = InMemoryComboGlowStyleStore(),
        pauseOverlayStyleStore: PauseOverlayStyleStore = InMemoryPauseOverlayStyleStore(),
        moveHistoryDensityStore: MoveHistoryDensityStore = InMemoryMoveHistoryDensityStore(),
        tileShadowDepthStore: TileShadowDepthStore = InMemoryTileShadowDepthStore(),
        boardPaddingPresetStore: BoardPaddingPresetStore = InMemoryBoardPaddingPresetStore(),
        tileCornerRadiusPresetStore: TileCornerRadiusPresetStore = InMemoryTileCornerRadiusPresetStore(),
        boardBackgroundTexturePresetStore: BoardBackgroundTexturePresetStore = InMemoryBoardBackgroundTexturePresetStore(),
        moveSoundPitchPresetStore: MoveSoundPitchPresetStore = InMemoryMoveSoundPitchPresetStore(),
        tileFontWeightPresetStore: TileFontWeightPresetStore = InMemoryTileFontWeightPresetStore(),
        swipeTrailStylePresetStore: SwipeTrailStylePresetStore = InMemorySwipeTrailStylePresetStore(),
        boardGlowFramePresetStore: BoardGlowFramePresetStore = InMemoryBoardGlowFramePresetStore(),
        tilePopEffectPresetStore: TilePopEffectPresetStore = InMemoryTilePopEffectPresetStore(),
        victoryConfettiPresetStore: VictoryConfettiPresetStore = InMemoryVictoryConfettiPresetStore(),
        boardGridStylePresetStore: BoardGridStylePresetStore = InMemoryBoardGridStylePresetStore(),
        scoreMilestoneAlertPresetStore: ScoreMilestoneAlertPresetStore = InMemoryScoreMilestoneAlertPresetStore(),
        turnHintDelayPresetStore: TurnHintDelayPresetStore = InMemoryTurnHintDelayPresetStore(),
        tileLabelFormatPresetStore: TileLabelFormatPresetStore = InMemoryTileLabelFormatPresetStore(),
        mergeStreakBannerPresetStore: MergeStreakBannerPresetStore = InMemoryMergeStreakBannerPresetStore(),
        gameOverSummaryStylePresetStore: GameOverSummaryStylePresetStore = InMemoryGameOverSummaryStylePresetStore(),
        tileShimmerEffectPresetStore: TileShimmerEffectPresetStore = InMemoryTileShimmerEffectPresetStore(),
        boardBorderStylePresetStore: BoardBorderStylePresetStore = InMemoryBoardBorderStylePresetStore(),
        tileElevationShadowPresetStore: TileElevationShadowPresetStore = InMemoryTileElevationShadowPresetStore(),
        scoreBadgeLayoutPresetStore: ScoreBadgeLayoutPresetStore = InMemoryScoreBadgeLayoutPresetStore(),
        undoButtonPlacementPresetStore: UndoButtonPlacementPresetStore = InMemoryUndoButtonPlacementPresetStore(),
        moveCounterStylePresetStore: MoveCounterStylePresetStore = InMemoryMoveCounterStylePresetStore(),
        boardPaddingDensityPresetStore: BoardPaddingDensityPresetStore = InMemoryBoardPaddingDensityPresetStore(),
        boardThemeAccentPresetStore: BoardThemeAccentPresetStore = InMemoryBoardThemeAccentPresetStore(),
        boardBackdropBlurPresetStore: BoardBackdropBlurPresetStore = InMemoryBoardBackdropBlurPresetStore(),
        boardGridGapPresetStore: BoardGridGapPresetStore = InMemoryBoardGridGapPresetStore(),
        tileSwipeTrailPresetStore: TileSwipeTrailPresetStore = InMemoryTileSwipeTrailPresetStore(),
        tileMergePulsePresetStore: TileMergePulsePresetStore = InMemoryTileMergePulsePresetStore(),
        boardCornerStylePresetStore: BoardCornerStylePresetStore = InMemoryBoardCornerStylePresetStore(),
        boardDropShadowPresetStore: BoardDropShadowPresetStore = InMemoryBoardDropShadowPresetStore(),
        boardInnerHighlightPresetStore: BoardInnerHighlightPresetStore = InMemoryBoardInnerHighlightPresetStore(),
        tileLabelWeightPresetStore: TileLabelWeightPresetStore = InMemoryTileLabelWeightPresetStore(),
        boardSurfaceTexturePresetStore: BoardSurfaceTexturePresetStore = InMemoryBoardSurfaceTexturePresetStore(),
        boardFrameThicknessPresetStore: BoardFrameThicknessPresetStore = InMemoryBoardFrameThicknessPresetStore(),
        boardCornerAccentPresetStore: BoardCornerAccentPresetStore = InMemoryBoardCornerAccentPresetStore(),
        tileBorderGlowPresetStore: TileBorderGlowPresetStore = InMemoryTileBorderGlowPresetStore(),
        tileInnerBevelPresetStore: TileInnerBevelPresetStore = InMemoryTileInnerBevelPresetStore(),
        boardBackdropPatternPresetStore: BoardBackdropPatternPresetStore = InMemoryBoardBackdropPatternPresetStore(),
        tileCornerGlossPresetStore: TileCornerGlossPresetStore = InMemoryTileCornerGlossPresetStore(),
        boardOuterRimPresetStore: BoardOuterRimPresetStore = InMemoryBoardOuterRimPresetStore(),
        tileEdgeHighlightPresetStore: TileEdgeHighlightPresetStore = InMemoryTileEdgeHighlightPresetStore(),
        boardTintOverlayPresetStore: BoardTintOverlayPresetStore = InMemoryBoardTintOverlayPresetStore(),
        tileNumberOutlinePresetStore: TileNumberOutlinePresetStore = InMemoryTileNumberOutlinePresetStore(),
        boardInnerBevelPresetStore: BoardInnerBevelPresetStore = InMemoryBoardInnerBevelPresetStore(),
        tileGlossAnglePresetStore: TileGlossAnglePresetStore = InMemoryTileGlossAnglePresetStore(),
        boardCornerGlowPresetStore: BoardCornerGlowPresetStore = InMemoryBoardCornerGlowPresetStore(),
        tileCornerShadePresetStore: TileCornerShadePresetStore = InMemoryTileCornerShadePresetStore(),
        boardFrameGlowPresetStore: BoardFrameGlowPresetStore = InMemoryBoardFrameGlowPresetStore(),
        tileDropShadowPresetStore: TileDropShadowPresetStore = InMemoryTileDropShadowPresetStore(),
        boardOuterGlowPresetStore: BoardOuterGlowPresetStore = InMemoryBoardOuterGlowPresetStore(),
        tileCornerHighlightPresetStore: TileCornerHighlightPresetStore = InMemoryTileCornerHighlightPresetStore(),
        tileCornerBorderPresetStore: TileCornerBorderPresetStore = InMemoryTileCornerBorderPresetStore(),
        boardEdgeGlowPresetStore: BoardEdgeGlowPresetStore = InMemoryBoardEdgeGlowPresetStore(),
        tileRimLightPresetStore: TileRimLightPresetStore = InMemoryTileRimLightPresetStore(),
        boardShadowDepthPresetStore: BoardShadowDepthPresetStore = InMemoryBoardShadowDepthPresetStore(),
        tileSpecularSheenPresetStore: TileSpecularSheenPresetStore = InMemoryTileSpecularSheenPresetStore(),
        boardMatteFinishPresetStore: BoardMatteFinishPresetStore = InMemoryBoardMatteFinishPresetStore(),
        tileInnerShadowPresetStore: TileInnerShadowPresetStore = InMemoryTileInnerShadowPresetStore(),
        boardCornerBevelPresetStore: BoardCornerBevelPresetStore = InMemoryBoardCornerBevelPresetStore(),
        boardSurfaceGrainPresetStore: BoardSurfaceGrainPresetStore = InMemoryBoardSurfaceGrainPresetStore(),
        tileDropBouncePresetStore: TileDropBouncePresetStore = InMemoryTileDropBouncePresetStore(),
        tileBevelEdgePresetStore: TileBevelEdgePresetStore = InMemoryTileBevelEdgePresetStore(),
        boardAmbientGlowPresetStore: BoardAmbientGlowPresetStore = InMemoryBoardAmbientGlowPresetStore(),
        tileHighlightRingPresetStore: TileHighlightRingPresetStore = InMemoryTileHighlightRingPresetStore(),
        boardEdgeTrimPresetStore: BoardEdgeTrimPresetStore = InMemoryBoardEdgeTrimPresetStore(),
        boardPanelTintPresetStore: BoardPanelTintPresetStore = InMemoryBoardPanelTintPresetStore(),
        tileAccentFramePresetStore: TileAccentFramePresetStore = InMemoryTileAccentFramePresetStore(),
        boardDepthRimPresetStore: BoardDepthRimPresetStore = InMemoryBoardDepthRimPresetStore(),
        boardVignetteEdgePresetStore: BoardVignetteEdgePresetStore = InMemoryBoardVignetteEdgePresetStore(),
        tileFrostTintPresetStore: TileFrostTintPresetStore = InMemoryTileFrostTintPresetStore(),
        boardInlayLinePresetStore: BoardInlayLinePresetStore = InMemoryBoardInlayLinePresetStore(),
        tileOuterGlowPresetStore: TileOuterGlowPresetStore = InMemoryTileOuterGlowPresetStore(),
        boardOuterShadowPresetStore: BoardOuterShadowPresetStore = InMemoryBoardOuterShadowPresetStore(),
        tileSatinSheenPresetStore: TileSatinSheenPresetStore = InMemoryTileSatinSheenPresetStore(),
        boardInnerFramePresetStore: BoardInnerFramePresetStore = InMemoryBoardInnerFramePresetStore(),
        tileInnerGlowPresetStore: TileInnerGlowPresetStore = InMemoryTileInnerGlowPresetStore(),
        boardSurfaceSheenPresetStore: BoardSurfaceSheenPresetStore = InMemoryBoardSurfaceSheenPresetStore(),
        tileMatteFinishPresetStore: TileMatteFinishPresetStore = InMemoryTileMatteFinishPresetStore(),
        boardRimGlowPresetStore: BoardRimGlowPresetStore = InMemoryBoardRimGlowPresetStore(),
        tileEdgeGlintPresetStore: TileEdgeGlintPresetStore = InMemoryTileEdgeGlintPresetStore(),
        boardOuterBevelPresetStore: BoardOuterBevelPresetStore = InMemoryBoardOuterBevelPresetStore(),
        tileCornerTintPresetStore: TileCornerTintPresetStore = InMemoryTileCornerTintPresetStore(),
        boardSoftBorderPresetStore: BoardSoftBorderPresetStore = InMemoryBoardSoftBorderPresetStore(),
        tileFaceGrainPresetStore: TileFaceGrainPresetStore = InMemoryTileFaceGrainPresetStore(),
        boardEdgeShadowPresetStore: BoardEdgeShadowPresetStore = InMemoryBoardEdgeShadowPresetStore(),
        tileSubtleRimPresetStore: TileSubtleRimPresetStore = InMemoryTileSubtleRimPresetStore(),
        boardAccentGlowPresetStore: BoardAccentGlowPresetStore = InMemoryBoardAccentGlowPresetStore(),
        boardMatBorderPresetStore: BoardMatBorderPresetStore = InMemoryBoardMatBorderPresetStore(),
        tileEdgeFadePresetStore: TileEdgeFadePresetStore = InMemoryTileEdgeFadePresetStore(),
        boardInsetGlowPresetStore: BoardInsetGlowPresetStore = InMemoryBoardInsetGlowPresetStore(),
        tileSurfaceHaloPresetStore: TileSurfaceHaloPresetStore = InMemoryTileSurfaceHaloPresetStore(),
        tileSoftGlowPresetStore: TileSoftGlowPresetStore = InMemoryTileSoftGlowPresetStore(),
        tileTopSheenPresetStore: TileTopSheenPresetStore = InMemoryTileTopSheenPresetStore(),
        boardEdgeSheenPresetStore: BoardEdgeSheenPresetStore = InMemoryBoardEdgeSheenPresetStore(),
        tileInnerTintPresetStore: TileInnerTintPresetStore = InMemoryTileInnerTintPresetStore(),
        boardOuterTintPresetStore: BoardOuterTintPresetStore = InMemoryBoardOuterTintPresetStore(),
        tileFaceTintPresetStore: TileFaceTintPresetStore = InMemoryTileFaceTintPresetStore(),
        boardSubtleTintPresetStore: BoardSubtleTintPresetStore = InMemoryBoardSubtleTintPresetStore(),
        tileEdgeTintPresetStore: TileEdgeTintPresetStore = InMemoryTileEdgeTintPresetStore(),
        boardEdgeTintPresetStore: BoardEdgeTintPresetStore = InMemoryBoardEdgeTintPresetStore(),
        boardTopTintPresetStore: BoardTopTintPresetStore = InMemoryBoardTopTintPresetStore(),
        tileTopTintPresetStore: TileTopTintPresetStore = InMemoryTileTopTintPresetStore(),
        boardBottomTintPresetStore: BoardBottomTintPresetStore = InMemoryBoardBottomTintPresetStore(),
        tileBottomTintPresetStore: TileBottomTintPresetStore = InMemoryTileBottomTintPresetStore(),
        boardLeftTintPresetStore: BoardLeftTintPresetStore = InMemoryBoardLeftTintPresetStore(),
        boardRightTintPresetStore: BoardRightTintPresetStore = InMemoryBoardRightTintPresetStore(),
        tileRightTintPresetStore: TileRightTintPresetStore = InMemoryTileRightTintPresetStore(),
        tileLeftTintPresetStore: TileLeftTintPresetStore = InMemoryTileLeftTintPresetStore(),
        boardCenterTintPresetStore: BoardCenterTintPresetStore = InMemoryBoardCenterTintPresetStore(),
        tileCenterTintPresetStore: TileCenterTintPresetStore = InMemoryTileCenterTintPresetStore(),
        boardInnerTintPresetStore: BoardInnerTintPresetStore = InMemoryBoardInnerTintPresetStore(),
        boardBackTintPresetStore: BoardBackTintPresetStore = InMemoryBoardBackTintPresetStore(),
        tileBackTintPresetStore: TileBackTintPresetStore = InMemoryTileBackTintPresetStore(),
        boardBaseTintPresetStore: BoardBaseTintPresetStore = InMemoryBoardBaseTintPresetStore(),
        tileBaseTintPresetStore: TileBaseTintPresetStore = InMemoryTileBaseTintPresetStore(),
        boardSurfaceTintPresetStore: BoardSurfaceTintPresetStore = InMemoryBoardSurfaceTintPresetStore(),
        tileSurfaceTintPresetStore: TileSurfaceTintPresetStore = InMemoryTileSurfaceTintPresetStore(),
        defaultSize: BoardSizeOption = .fourByFour,
        generator: SeededGenerator,
        onSound: ((PuzzleSoundEffect) -> Void)? = nil,
        onHaptic: ((PuzzleHapticStyle) -> Void)? = nil
    ) {
        let settingsController = PuzzleSettingsController(store: settingsStore)
        let dailyStatsController = DailyChallengeStatsController(store: dailyStatsStore)
        let tileMilestoneController = TileMilestoneController(store: tileMilestoneStore)
        let dailyPlayGoalController = DailyPlayGoalController(store: dailyPlayGoalStore)
        let coinWalletController = CoinWalletController(store: coinWalletStore)
        let hintQuotaController = HintQuotaController(store: hintQuotaStore)
        let powerUpController = BoardPowerUpController(store: powerUpStore)
        let weeklyLeaderboardController = WeeklyLeaderboardController(store: weeklyLeaderboardStore)
        let loginStreakController = LoginStreakRewardController(store: loginStreakStore)
        let weeklyQuestController = WeeklyQuestController(store: weeklyQuestStore)
        let boardSkinController = BoardSkinUnlockController(store: boardSkinStore)
        let soundHapticsProfileController = SoundAndHapticsProfileController(store: soundHapticsProfileStore)
        let moveUndoQuotaController = MoveUndoQuotaController(store: moveUndoQuotaStore)
        let comboStreakController = ComboStreakController(store: comboStreakStore)
        let playtimeSessionController = PlaytimeSessionController(store: playtimeSessionStore)
        let tilePaletteAccessibilityController = TilePaletteAccessibilityController(store: tilePaletteAccessibilityStore)
        let boardSnapshotGalleryController = BoardSnapshotGalleryController(store: boardSnapshotGalleryStore)
        let tileLabelContrastController = TileLabelContrastController(store: tileLabelContrastStore)
        let dailyStreakShieldController = DailyStreakShieldController(store: dailyStreakShieldStore)
        let moveReplayTimelineController = MoveReplayTimelineController(store: moveReplayTimelineStore)
        let gameOverInsightController = GameOverInsightController(store: gameOverInsightStore)
        let swipeSensitivityController = SwipeSensitivityController(store: swipeSensitivityStore)
        let quickPauseController = QuickPauseResumeController(store: quickPauseStore)
        let tutorialOnboardingController = TutorialOnboardingController(store: tutorialOnboardingStore)
        let sessionBookmarkController = SessionBookmarkController(store: sessionBookmarkStore)
        let movePaceController = MovePaceController(store: movePaceStore)
        let focusModeController = FocusModeController(store: focusModeStore)
        let personalBestArchiveController = PersonalBestArchiveController(store: personalBestArchiveStore)
        let warmupDrillController = WarmupDrillController(store: warmupDrillStore)
        let cornerAnchorController = CornerAnchorController(store: cornerAnchorStore)
        let mergeEfficiencyController = MergeEfficiencyController(store: mergeEfficiencyStore)
        let tileGoalTargetController = TileGoalTargetController(store: tileGoalTargetStore)
        let restReminderController = RestReminderController(store: restReminderStore)
        let boardPresetFavoritesController = BoardPresetFavoritesController(store: boardPresetFavoritesStore)
        let endlessScoreGoalController = EndlessScoreGoalController(store: endlessScoreGoalStore)
        let undoStreakController = UndoStreakController(store: undoStreakStore)
        let milestoneCelebrationController = MilestoneCelebrationController(store: milestoneCelebrationStore)
        let tileDiscoveryLogController = TileDiscoveryLogController(store: tileDiscoveryLogStore)
        let sessionGoalChecklistController = SessionGoalChecklistController(store: sessionGoalChecklistStore)
        let scoreTargetAlertController = ScoreTargetAlertController(store: scoreTargetAlertStore)
        let comboBonusBannerController = ComboBonusBannerController(store: comboBonusBannerStore)
        let dailyStreakFreezeController = DailyStreakFreezeController(store: dailyStreakFreezeStore)
        let tileThemeFavoritesController = TileThemeFavoritesController(store: tileThemeFavoritesStore)
        let milestoneAudioCuePreferencesController = MilestoneAudioCuePreferencesController(store: milestoneAudioCuePreferencesStore)
        let boardRotationHintController = BoardRotationHintController(store: boardRotationHintStore)
        let sessionTimerModeController = SessionTimerModeController(store: sessionTimerModeStore)
        let quickRestartGuardController = QuickRestartGuardController(store: quickRestartGuardStore)
        let mergeChainGoalController = MergeChainGoalController(store: mergeChainGoalStore)
        let boardContrastPresetController = BoardContrastPresetController(store: boardContrastPresetStore)
        let touchTargetSizePreferenceController = TouchTargetSizePreferenceController(store: touchTargetSizePreferenceStore)
        let scorePopupStyleController = ScorePopupStyleController(store: scorePopupStyleStore)
        let autoSaveIntervalPreferenceController = AutoSaveIntervalPreferenceController(store: autoSaveIntervalPreferenceStore)
        let keyboardShortcutHintBannerController = KeyboardShortcutHintBannerController(store: keyboardShortcutHintBannerStore)
        let idleReminderBannerController = IdleReminderBannerController(store: idleReminderBannerStore)
        let tileSpawnAnimationPresetController = TileSpawnAnimationPresetController(store: tileSpawnAnimationPresetStore)
        let undoConfirmGuardController = UndoConfirmGuardController(store: undoConfirmGuardStore)
        let gridLineOpacityPresetController = GridLineOpacityPresetController(store: gridLineOpacityPresetStore)
        let movePreviewHighlightController = MovePreviewHighlightController(store: movePreviewHighlightStore)
        let cornerBadgeStyleController = CornerBadgeStyleController(store: cornerBadgeStyleStore)
        let hapticPatternPresetController = HapticPatternPresetController(store: hapticPatternPresetStore)
        let highScoreBannerStyleController = HighScoreBannerStyleController(store: highScoreBannerStyleStore)
        let gestureDeadzonePresetController = GestureDeadzonePresetController(store: gestureDeadzonePresetStore)
        let comboGlowStyleController = ComboGlowStyleController(store: comboGlowStyleStore)
        let pauseOverlayStyleController = PauseOverlayStyleController(store: pauseOverlayStyleStore)
        let moveHistoryDensityController = MoveHistoryDensityController(store: moveHistoryDensityStore)
        let tileShadowDepthController = TileShadowDepthController(store: tileShadowDepthStore)
        let boardPaddingPresetController = BoardPaddingPresetController(store: boardPaddingPresetStore)
        let tileCornerRadiusPresetController = TileCornerRadiusPresetController(store: tileCornerRadiusPresetStore)
        let boardBackgroundTexturePresetController = BoardBackgroundTexturePresetController(store: boardBackgroundTexturePresetStore)
        let moveSoundPitchPresetController = MoveSoundPitchPresetController(store: moveSoundPitchPresetStore)
        let tileFontWeightPresetController = TileFontWeightPresetController(store: tileFontWeightPresetStore)
        let swipeTrailStylePresetController = SwipeTrailStylePresetController(store: swipeTrailStylePresetStore)
        let boardGlowFramePresetController = BoardGlowFramePresetController(store: boardGlowFramePresetStore)
        let tilePopEffectPresetController = TilePopEffectPresetController(store: tilePopEffectPresetStore)
        let victoryConfettiPresetController = VictoryConfettiPresetController(store: victoryConfettiPresetStore)
        let boardGridStylePresetController = BoardGridStylePresetController(store: boardGridStylePresetStore)
        let scoreMilestoneAlertPresetController = ScoreMilestoneAlertPresetController(store: scoreMilestoneAlertPresetStore)
        let turnHintDelayPresetController = TurnHintDelayPresetController(store: turnHintDelayPresetStore)
        let tileLabelFormatPresetController = TileLabelFormatPresetController(store: tileLabelFormatPresetStore)
        let mergeStreakBannerPresetController = MergeStreakBannerPresetController(store: mergeStreakBannerPresetStore)
        let gameOverSummaryStylePresetController = GameOverSummaryStylePresetController(store: gameOverSummaryStylePresetStore)
        let tileShimmerEffectPresetController = TileShimmerEffectPresetController(store: tileShimmerEffectPresetStore)
        let boardBorderStylePresetController = BoardBorderStylePresetController(store: boardBorderStylePresetStore)
        let tileElevationShadowPresetController = TileElevationShadowPresetController(store: tileElevationShadowPresetStore)
        let scoreBadgeLayoutPresetController = ScoreBadgeLayoutPresetController(store: scoreBadgeLayoutPresetStore)
        let undoButtonPlacementPresetController = UndoButtonPlacementPresetController(store: undoButtonPlacementPresetStore)
        let moveCounterStylePresetController = MoveCounterStylePresetController(store: moveCounterStylePresetStore)
        let boardPaddingDensityPresetController = BoardPaddingDensityPresetController(store: boardPaddingDensityPresetStore)
        let boardThemeAccentPresetController = BoardThemeAccentPresetController(store: boardThemeAccentPresetStore)
        let boardBackdropBlurPresetController = BoardBackdropBlurPresetController(store: boardBackdropBlurPresetStore)
        let boardGridGapPresetController = BoardGridGapPresetController(store: boardGridGapPresetStore)
        let tileSwipeTrailPresetController = TileSwipeTrailPresetController(store: tileSwipeTrailPresetStore)
        let tileMergePulsePresetController = TileMergePulsePresetController(store: tileMergePulsePresetStore)
        let boardCornerStylePresetController = BoardCornerStylePresetController(store: boardCornerStylePresetStore)
        let boardDropShadowPresetController = BoardDropShadowPresetController(store: boardDropShadowPresetStore)
        let boardInnerHighlightPresetController = BoardInnerHighlightPresetController(store: boardInnerHighlightPresetStore)
        let tileLabelWeightPresetController = TileLabelWeightPresetController(store: tileLabelWeightPresetStore)
        let boardSurfaceTexturePresetController = BoardSurfaceTexturePresetController(store: boardSurfaceTexturePresetStore)
        let boardFrameThicknessPresetController = BoardFrameThicknessPresetController(store: boardFrameThicknessPresetStore)
        let boardCornerAccentPresetController = BoardCornerAccentPresetController(store: boardCornerAccentPresetStore)
        let tileBorderGlowPresetController = TileBorderGlowPresetController(store: tileBorderGlowPresetStore)
        let tileInnerBevelPresetController = TileInnerBevelPresetController(store: tileInnerBevelPresetStore)
        let boardBackdropPatternPresetController = BoardBackdropPatternPresetController(store: boardBackdropPatternPresetStore)
        let tileCornerGlossPresetController = TileCornerGlossPresetController(store: tileCornerGlossPresetStore)
        let boardOuterRimPresetController = BoardOuterRimPresetController(store: boardOuterRimPresetStore)
        let tileEdgeHighlightPresetController = TileEdgeHighlightPresetController(store: tileEdgeHighlightPresetStore)
        let boardTintOverlayPresetController = BoardTintOverlayPresetController(store: boardTintOverlayPresetStore)
        let tileNumberOutlinePresetController = TileNumberOutlinePresetController(store: tileNumberOutlinePresetStore)
        let boardInnerBevelPresetController = BoardInnerBevelPresetController(store: boardInnerBevelPresetStore)
        let tileGlossAnglePresetController = TileGlossAnglePresetController(store: tileGlossAnglePresetStore)
        let boardCornerGlowPresetController = BoardCornerGlowPresetController(store: boardCornerGlowPresetStore)
        let tileCornerShadePresetController = TileCornerShadePresetController(store: tileCornerShadePresetStore)
        let boardFrameGlowPresetController = BoardFrameGlowPresetController(store: boardFrameGlowPresetStore)
        let tileDropShadowPresetController = TileDropShadowPresetController(store: tileDropShadowPresetStore)
        let boardOuterGlowPresetController = BoardOuterGlowPresetController(store: boardOuterGlowPresetStore)
        let tileCornerHighlightPresetController = TileCornerHighlightPresetController(store: tileCornerHighlightPresetStore)
        let tileCornerBorderPresetController = TileCornerBorderPresetController(store: tileCornerBorderPresetStore)
        let boardEdgeGlowPresetController = BoardEdgeGlowPresetController(store: boardEdgeGlowPresetStore)
        let tileRimLightPresetController = TileRimLightPresetController(store: tileRimLightPresetStore)
        let boardShadowDepthPresetController = BoardShadowDepthPresetController(store: boardShadowDepthPresetStore)
        let tileSpecularSheenPresetController = TileSpecularSheenPresetController(store: tileSpecularSheenPresetStore)
        let boardMatteFinishPresetController = BoardMatteFinishPresetController(store: boardMatteFinishPresetStore)
        let tileInnerShadowPresetController = TileInnerShadowPresetController(store: tileInnerShadowPresetStore)
        let boardCornerBevelPresetController = BoardCornerBevelPresetController(store: boardCornerBevelPresetStore)
        let boardSurfaceGrainPresetController = BoardSurfaceGrainPresetController(store: boardSurfaceGrainPresetStore)
        let tileDropBouncePresetController = TileDropBouncePresetController(store: tileDropBouncePresetStore)
        let tileBevelEdgePresetController = TileBevelEdgePresetController(store: tileBevelEdgePresetStore)
        let boardAmbientGlowPresetController = BoardAmbientGlowPresetController(store: boardAmbientGlowPresetStore)
        let tileHighlightRingPresetController = TileHighlightRingPresetController(store: tileHighlightRingPresetStore)
        let boardEdgeTrimPresetController = BoardEdgeTrimPresetController(store: boardEdgeTrimPresetStore)
        let boardPanelTintPresetController = BoardPanelTintPresetController(store: boardPanelTintPresetStore)
        let tileAccentFramePresetController = TileAccentFramePresetController(store: tileAccentFramePresetStore)
        let boardDepthRimPresetController = BoardDepthRimPresetController(store: boardDepthRimPresetStore)
        let boardVignetteEdgePresetController = BoardVignetteEdgePresetController(store: boardVignetteEdgePresetStore)
        let tileFrostTintPresetController = TileFrostTintPresetController(store: tileFrostTintPresetStore)
        let boardInlayLinePresetController = BoardInlayLinePresetController(store: boardInlayLinePresetStore)
        let tileOuterGlowPresetController = TileOuterGlowPresetController(store: tileOuterGlowPresetStore)
        let boardOuterShadowPresetController = BoardOuterShadowPresetController(store: boardOuterShadowPresetStore)
        let tileSatinSheenPresetController = TileSatinSheenPresetController(store: tileSatinSheenPresetStore)
        let boardInnerFramePresetController = BoardInnerFramePresetController(store: boardInnerFramePresetStore)
        let tileInnerGlowPresetController = TileInnerGlowPresetController(store: tileInnerGlowPresetStore)
        let boardSurfaceSheenPresetController = BoardSurfaceSheenPresetController(store: boardSurfaceSheenPresetStore)
        let tileMatteFinishPresetController = TileMatteFinishPresetController(store: tileMatteFinishPresetStore)
        let boardRimGlowPresetController = BoardRimGlowPresetController(store: boardRimGlowPresetStore)
        let tileEdgeGlintPresetController = TileEdgeGlintPresetController(store: tileEdgeGlintPresetStore)
        let boardOuterBevelPresetController = BoardOuterBevelPresetController(store: boardOuterBevelPresetStore)
        let tileCornerTintPresetController = TileCornerTintPresetController(store: tileCornerTintPresetStore)
        let boardSoftBorderPresetController = BoardSoftBorderPresetController(store: boardSoftBorderPresetStore)
        let tileFaceGrainPresetController = TileFaceGrainPresetController(store: tileFaceGrainPresetStore)
        let boardEdgeShadowPresetController = BoardEdgeShadowPresetController(store: boardEdgeShadowPresetStore)
        let tileSubtleRimPresetController = TileSubtleRimPresetController(store: tileSubtleRimPresetStore)
        let boardAccentGlowPresetController = BoardAccentGlowPresetController(store: boardAccentGlowPresetStore)
        let boardMatBorderPresetController = BoardMatBorderPresetController(store: boardMatBorderPresetStore)
        let tileEdgeFadePresetController = TileEdgeFadePresetController(store: tileEdgeFadePresetStore)
        let boardInsetGlowPresetController = BoardInsetGlowPresetController(store: boardInsetGlowPresetStore)
        let tileSurfaceHaloPresetController = TileSurfaceHaloPresetController(store: tileSurfaceHaloPresetStore)
        let tileSoftGlowPresetController = TileSoftGlowPresetController(store: tileSoftGlowPresetStore)
        let tileTopSheenPresetController = TileTopSheenPresetController(store: tileTopSheenPresetStore)
        let boardEdgeSheenPresetController = BoardEdgeSheenPresetController(store: boardEdgeSheenPresetStore)
        let tileInnerTintPresetController = TileInnerTintPresetController(store: tileInnerTintPresetStore)
        let boardOuterTintPresetController = BoardOuterTintPresetController(store: boardOuterTintPresetStore)
        let tileFaceTintPresetController = TileFaceTintPresetController(store: tileFaceTintPresetStore)
        let boardSubtleTintPresetController = BoardSubtleTintPresetController(store: boardSubtleTintPresetStore)
        let tileEdgeTintPresetController = TileEdgeTintPresetController(store: tileEdgeTintPresetStore)
        let boardEdgeTintPresetController = BoardEdgeTintPresetController(store: boardEdgeTintPresetStore)
        let boardTopTintPresetController = BoardTopTintPresetController(store: boardTopTintPresetStore)
        let tileTopTintPresetController = TileTopTintPresetController(store: tileTopTintPresetStore)
        let boardBottomTintPresetController = BoardBottomTintPresetController(store: boardBottomTintPresetStore)
        let tileBottomTintPresetController = TileBottomTintPresetController(store: tileBottomTintPresetStore)
        let boardLeftTintPresetController = BoardLeftTintPresetController(store: boardLeftTintPresetStore)
        let boardRightTintPresetController = BoardRightTintPresetController(store: boardRightTintPresetStore)
        let tileRightTintPresetController = TileRightTintPresetController(store: tileRightTintPresetStore)
        let tileLeftTintPresetController = TileLeftTintPresetController(store: tileLeftTintPresetStore)
        let boardCenterTintPresetController = BoardCenterTintPresetController(store: boardCenterTintPresetStore)
        let tileCenterTintPresetController = TileCenterTintPresetController(store: tileCenterTintPresetStore)
        let boardInnerTintPresetController = BoardInnerTintPresetController(store: boardInnerTintPresetStore)
        let boardBackTintPresetController = BoardBackTintPresetController(store: boardBackTintPresetStore)
        let tileBackTintPresetController = TileBackTintPresetController(store: tileBackTintPresetStore)
        let boardBaseTintPresetController = BoardBaseTintPresetController(store: boardBaseTintPresetStore)
        let tileBaseTintPresetController = TileBaseTintPresetController(store: tileBaseTintPresetStore)
        let boardSurfaceTintPresetController = BoardSurfaceTintPresetController(store: boardSurfaceTintPresetStore)
        let tileSurfaceTintPresetController = TileSurfaceTintPresetController(store: tileSurfaceTintPresetStore)
        let feedbackDispatcher = PuzzleFeedbackDispatcher(onSound: onSound, onHaptic: onHaptic)
        let coordinator = PuzzleGameCoordinator(
            store: gameStore,
            defaultSize: defaultSize,
            generator: generator,
            feedbackDispatcher: feedbackDispatcher,
            settingsProvider: { settingsController.settings },
            dailyStatsController: dailyStatsController,
            achievementStore: achievementStore,
            statisticsStore: statisticsStore
        )

        self.settingsController = settingsController
        self.dailyStatsController = dailyStatsController
        self.achievementStore = achievementStore
        self.statisticsStore = statisticsStore
        self.tileMilestoneStore = tileMilestoneStore
        self.tileMilestoneController = tileMilestoneController
        self.dailyPlayGoalStore = dailyPlayGoalStore
        self.dailyPlayGoalController = dailyPlayGoalController
        self.coinWalletStore = coinWalletStore
        self.coinWalletController = coinWalletController
        self.hintQuotaStore = hintQuotaStore
        self.hintQuotaController = hintQuotaController
        self.powerUpStore = powerUpStore
        self.powerUpController = powerUpController
        self.weeklyLeaderboardStore = weeklyLeaderboardStore
        self.weeklyLeaderboardController = weeklyLeaderboardController
        self.loginStreakStore = loginStreakStore
        self.loginStreakController = loginStreakController
        self.weeklyQuestStore = weeklyQuestStore
        self.weeklyQuestController = weeklyQuestController
        self.boardSkinStore = boardSkinStore
        self.boardSkinController = boardSkinController
        self.soundHapticsProfileStore = soundHapticsProfileStore
        self.soundHapticsProfileController = soundHapticsProfileController
        self.moveUndoQuotaStore = moveUndoQuotaStore
        self.moveUndoQuotaController = moveUndoQuotaController
        self.comboStreakStore = comboStreakStore
        self.comboStreakController = comboStreakController
        self.playtimeSessionStore = playtimeSessionStore
        self.playtimeSessionController = playtimeSessionController
        self.tilePaletteAccessibilityStore = tilePaletteAccessibilityStore
        self.tilePaletteAccessibilityController = tilePaletteAccessibilityController
        self.boardSnapshotGalleryStore = boardSnapshotGalleryStore
        self.boardSnapshotGalleryController = boardSnapshotGalleryController
        self.tileLabelContrastStore = tileLabelContrastStore
        self.tileLabelContrastController = tileLabelContrastController
        self.dailyStreakShieldStore = dailyStreakShieldStore
        self.dailyStreakShieldController = dailyStreakShieldController
        self.moveReplayTimelineStore = moveReplayTimelineStore
        self.moveReplayTimelineController = moveReplayTimelineController
        self.gameOverInsightStore = gameOverInsightStore
        self.gameOverInsightController = gameOverInsightController
        self.swipeSensitivityStore = swipeSensitivityStore
        self.swipeSensitivityController = swipeSensitivityController
        self.quickPauseStore = quickPauseStore
        self.quickPauseController = quickPauseController
        self.tutorialOnboardingStore = tutorialOnboardingStore
        self.tutorialOnboardingController = tutorialOnboardingController
        self.sessionBookmarkStore = sessionBookmarkStore
        self.sessionBookmarkController = sessionBookmarkController
        self.movePaceStore = movePaceStore
        self.movePaceController = movePaceController
        self.focusModeStore = focusModeStore
        self.focusModeController = focusModeController
        self.personalBestArchiveStore = personalBestArchiveStore
        self.personalBestArchiveController = personalBestArchiveController
        self.warmupDrillStore = warmupDrillStore
        self.warmupDrillController = warmupDrillController
        self.cornerAnchorStore = cornerAnchorStore
        self.cornerAnchorController = cornerAnchorController
        self.mergeEfficiencyStore = mergeEfficiencyStore
        self.mergeEfficiencyController = mergeEfficiencyController
        self.tileGoalTargetStore = tileGoalTargetStore
        self.tileGoalTargetController = tileGoalTargetController
        self.restReminderStore = restReminderStore
        self.restReminderController = restReminderController
        self.boardPresetFavoritesStore = boardPresetFavoritesStore
        self.boardPresetFavoritesController = boardPresetFavoritesController
        self.endlessScoreGoalStore = endlessScoreGoalStore
        self.endlessScoreGoalController = endlessScoreGoalController
        self.undoStreakStore = undoStreakStore
        self.undoStreakController = undoStreakController
        self.milestoneCelebrationStore = milestoneCelebrationStore
        self.milestoneCelebrationController = milestoneCelebrationController
        self.tileDiscoveryLogStore = tileDiscoveryLogStore
        self.tileDiscoveryLogController = tileDiscoveryLogController
        self.sessionGoalChecklistStore = sessionGoalChecklistStore
        self.sessionGoalChecklistController = sessionGoalChecklistController
        self.scoreTargetAlertStore = scoreTargetAlertStore
        self.scoreTargetAlertController = scoreTargetAlertController
        self.comboBonusBannerStore = comboBonusBannerStore
        self.comboBonusBannerController = comboBonusBannerController
        self.dailyStreakFreezeStore = dailyStreakFreezeStore
        self.dailyStreakFreezeController = dailyStreakFreezeController
        self.tileThemeFavoritesStore = tileThemeFavoritesStore
        self.tileThemeFavoritesController = tileThemeFavoritesController
        self.milestoneAudioCuePreferencesStore = milestoneAudioCuePreferencesStore
        self.milestoneAudioCuePreferencesController = milestoneAudioCuePreferencesController
        self.boardRotationHintStore = boardRotationHintStore
        self.boardRotationHintController = boardRotationHintController
        self.sessionTimerModeStore = sessionTimerModeStore
        self.sessionTimerModeController = sessionTimerModeController
        self.quickRestartGuardStore = quickRestartGuardStore
        self.quickRestartGuardController = quickRestartGuardController
        self.mergeChainGoalStore = mergeChainGoalStore
        self.mergeChainGoalController = mergeChainGoalController
        self.boardContrastPresetStore = boardContrastPresetStore
        self.boardContrastPresetController = boardContrastPresetController
        self.touchTargetSizePreferenceStore = touchTargetSizePreferenceStore
        self.touchTargetSizePreferenceController = touchTargetSizePreferenceController
        self.scorePopupStyleStore = scorePopupStyleStore
        self.scorePopupStyleController = scorePopupStyleController
        self.autoSaveIntervalPreferenceStore = autoSaveIntervalPreferenceStore
        self.autoSaveIntervalPreferenceController = autoSaveIntervalPreferenceController
        self.keyboardShortcutHintBannerStore = keyboardShortcutHintBannerStore
        self.keyboardShortcutHintBannerController = keyboardShortcutHintBannerController
        self.idleReminderBannerStore = idleReminderBannerStore
        self.idleReminderBannerController = idleReminderBannerController
        self.tileSpawnAnimationPresetStore = tileSpawnAnimationPresetStore
        self.tileSpawnAnimationPresetController = tileSpawnAnimationPresetController
        self.undoConfirmGuardStore = undoConfirmGuardStore
        self.undoConfirmGuardController = undoConfirmGuardController
        self.gridLineOpacityPresetStore = gridLineOpacityPresetStore
        self.gridLineOpacityPresetController = gridLineOpacityPresetController
        self.movePreviewHighlightStore = movePreviewHighlightStore
        self.movePreviewHighlightController = movePreviewHighlightController
        self.cornerBadgeStyleStore = cornerBadgeStyleStore
        self.cornerBadgeStyleController = cornerBadgeStyleController
        self.hapticPatternPresetStore = hapticPatternPresetStore
        self.hapticPatternPresetController = hapticPatternPresetController
        self.highScoreBannerStyleStore = highScoreBannerStyleStore
        self.highScoreBannerStyleController = highScoreBannerStyleController
        self.gestureDeadzonePresetStore = gestureDeadzonePresetStore
        self.gestureDeadzonePresetController = gestureDeadzonePresetController
        self.comboGlowStyleStore = comboGlowStyleStore
        self.comboGlowStyleController = comboGlowStyleController
        self.pauseOverlayStyleStore = pauseOverlayStyleStore
        self.pauseOverlayStyleController = pauseOverlayStyleController
        self.moveHistoryDensityStore = moveHistoryDensityStore
        self.moveHistoryDensityController = moveHistoryDensityController
        self.tileShadowDepthStore = tileShadowDepthStore
        self.tileShadowDepthController = tileShadowDepthController
        self.boardPaddingPresetStore = boardPaddingPresetStore
        self.boardPaddingPresetController = boardPaddingPresetController
        self.tileCornerRadiusPresetStore = tileCornerRadiusPresetStore
        self.tileCornerRadiusPresetController = tileCornerRadiusPresetController
        self.boardBackgroundTexturePresetStore = boardBackgroundTexturePresetStore
        self.boardBackgroundTexturePresetController = boardBackgroundTexturePresetController
        self.moveSoundPitchPresetStore = moveSoundPitchPresetStore
        self.moveSoundPitchPresetController = moveSoundPitchPresetController
        self.tileFontWeightPresetStore = tileFontWeightPresetStore
        self.tileFontWeightPresetController = tileFontWeightPresetController
        self.swipeTrailStylePresetStore = swipeTrailStylePresetStore
        self.swipeTrailStylePresetController = swipeTrailStylePresetController
        self.boardGlowFramePresetStore = boardGlowFramePresetStore
        self.boardGlowFramePresetController = boardGlowFramePresetController
        self.tilePopEffectPresetStore = tilePopEffectPresetStore
        self.tilePopEffectPresetController = tilePopEffectPresetController
        self.victoryConfettiPresetStore = victoryConfettiPresetStore
        self.victoryConfettiPresetController = victoryConfettiPresetController
        self.boardGridStylePresetStore = boardGridStylePresetStore
        self.boardGridStylePresetController = boardGridStylePresetController
        self.scoreMilestoneAlertPresetStore = scoreMilestoneAlertPresetStore
        self.scoreMilestoneAlertPresetController = scoreMilestoneAlertPresetController
        self.turnHintDelayPresetStore = turnHintDelayPresetStore
        self.turnHintDelayPresetController = turnHintDelayPresetController
        self.tileLabelFormatPresetStore = tileLabelFormatPresetStore
        self.tileLabelFormatPresetController = tileLabelFormatPresetController
        self.mergeStreakBannerPresetStore = mergeStreakBannerPresetStore
        self.mergeStreakBannerPresetController = mergeStreakBannerPresetController
        self.gameOverSummaryStylePresetStore = gameOverSummaryStylePresetStore
        self.gameOverSummaryStylePresetController = gameOverSummaryStylePresetController
        self.tileShimmerEffectPresetStore = tileShimmerEffectPresetStore
        self.tileShimmerEffectPresetController = tileShimmerEffectPresetController
        self.boardBorderStylePresetStore = boardBorderStylePresetStore
        self.boardBorderStylePresetController = boardBorderStylePresetController
        self.tileElevationShadowPresetStore = tileElevationShadowPresetStore
        self.tileElevationShadowPresetController = tileElevationShadowPresetController
        self.scoreBadgeLayoutPresetStore = scoreBadgeLayoutPresetStore
        self.scoreBadgeLayoutPresetController = scoreBadgeLayoutPresetController
        self.undoButtonPlacementPresetStore = undoButtonPlacementPresetStore
        self.undoButtonPlacementPresetController = undoButtonPlacementPresetController
        self.moveCounterStylePresetStore = moveCounterStylePresetStore
        self.moveCounterStylePresetController = moveCounterStylePresetController
        self.boardPaddingDensityPresetStore = boardPaddingDensityPresetStore
        self.boardPaddingDensityPresetController = boardPaddingDensityPresetController
        self.boardThemeAccentPresetStore = boardThemeAccentPresetStore
        self.boardThemeAccentPresetController = boardThemeAccentPresetController
        self.boardBackdropBlurPresetStore = boardBackdropBlurPresetStore
        self.boardBackdropBlurPresetController = boardBackdropBlurPresetController
        self.boardGridGapPresetStore = boardGridGapPresetStore
        self.boardGridGapPresetController = boardGridGapPresetController
        self.tileSwipeTrailPresetStore = tileSwipeTrailPresetStore
        self.tileSwipeTrailPresetController = tileSwipeTrailPresetController
        self.tileMergePulsePresetStore = tileMergePulsePresetStore
        self.tileMergePulsePresetController = tileMergePulsePresetController
        self.boardCornerStylePresetStore = boardCornerStylePresetStore
        self.boardCornerStylePresetController = boardCornerStylePresetController
        self.boardDropShadowPresetStore = boardDropShadowPresetStore
        self.boardDropShadowPresetController = boardDropShadowPresetController
        self.boardInnerHighlightPresetStore = boardInnerHighlightPresetStore
        self.boardInnerHighlightPresetController = boardInnerHighlightPresetController
        self.tileLabelWeightPresetStore = tileLabelWeightPresetStore
        self.tileLabelWeightPresetController = tileLabelWeightPresetController
        self.boardSurfaceTexturePresetStore = boardSurfaceTexturePresetStore
        self.boardSurfaceTexturePresetController = boardSurfaceTexturePresetController
        self.boardFrameThicknessPresetStore = boardFrameThicknessPresetStore
        self.boardFrameThicknessPresetController = boardFrameThicknessPresetController
        self.boardCornerAccentPresetStore = boardCornerAccentPresetStore
        self.boardCornerAccentPresetController = boardCornerAccentPresetController
        self.tileBorderGlowPresetStore = tileBorderGlowPresetStore
        self.tileBorderGlowPresetController = tileBorderGlowPresetController
        self.tileInnerBevelPresetStore = tileInnerBevelPresetStore
        self.tileInnerBevelPresetController = tileInnerBevelPresetController
        self.boardBackdropPatternPresetStore = boardBackdropPatternPresetStore
        self.boardBackdropPatternPresetController = boardBackdropPatternPresetController
        self.tileCornerGlossPresetStore = tileCornerGlossPresetStore
        self.tileCornerGlossPresetController = tileCornerGlossPresetController
        self.boardOuterRimPresetStore = boardOuterRimPresetStore
        self.boardOuterRimPresetController = boardOuterRimPresetController
        self.tileEdgeHighlightPresetStore = tileEdgeHighlightPresetStore
        self.tileEdgeHighlightPresetController = tileEdgeHighlightPresetController
        self.boardTintOverlayPresetStore = boardTintOverlayPresetStore
        self.boardTintOverlayPresetController = boardTintOverlayPresetController
        self.tileNumberOutlinePresetStore = tileNumberOutlinePresetStore
        self.tileNumberOutlinePresetController = tileNumberOutlinePresetController
        self.boardInnerBevelPresetStore = boardInnerBevelPresetStore
        self.boardInnerBevelPresetController = boardInnerBevelPresetController
        self.tileGlossAnglePresetStore = tileGlossAnglePresetStore
        self.tileGlossAnglePresetController = tileGlossAnglePresetController
        self.boardCornerGlowPresetStore = boardCornerGlowPresetStore
        self.boardCornerGlowPresetController = boardCornerGlowPresetController
        self.tileCornerShadePresetStore = tileCornerShadePresetStore
        self.tileCornerShadePresetController = tileCornerShadePresetController
        self.boardFrameGlowPresetStore = boardFrameGlowPresetStore
        self.boardFrameGlowPresetController = boardFrameGlowPresetController
        self.tileDropShadowPresetStore = tileDropShadowPresetStore
        self.tileDropShadowPresetController = tileDropShadowPresetController
        self.boardOuterGlowPresetStore = boardOuterGlowPresetStore
        self.boardOuterGlowPresetController = boardOuterGlowPresetController
        self.tileCornerHighlightPresetStore = tileCornerHighlightPresetStore
        self.tileCornerHighlightPresetController = tileCornerHighlightPresetController
        self.tileCornerBorderPresetStore = tileCornerBorderPresetStore
        self.tileCornerBorderPresetController = tileCornerBorderPresetController
        self.boardEdgeGlowPresetStore = boardEdgeGlowPresetStore
        self.boardEdgeGlowPresetController = boardEdgeGlowPresetController
        self.tileRimLightPresetStore = tileRimLightPresetStore
        self.tileRimLightPresetController = tileRimLightPresetController
        self.boardShadowDepthPresetStore = boardShadowDepthPresetStore
        self.boardShadowDepthPresetController = boardShadowDepthPresetController
        self.tileSpecularSheenPresetStore = tileSpecularSheenPresetStore
        self.tileSpecularSheenPresetController = tileSpecularSheenPresetController
        self.boardMatteFinishPresetStore = boardMatteFinishPresetStore
        self.boardMatteFinishPresetController = boardMatteFinishPresetController
        self.tileInnerShadowPresetStore = tileInnerShadowPresetStore
        self.tileInnerShadowPresetController = tileInnerShadowPresetController
        self.boardCornerBevelPresetStore = boardCornerBevelPresetStore
        self.boardCornerBevelPresetController = boardCornerBevelPresetController
        self.boardSurfaceGrainPresetStore = boardSurfaceGrainPresetStore
        self.boardSurfaceGrainPresetController = boardSurfaceGrainPresetController
        self.tileDropBouncePresetStore = tileDropBouncePresetStore
        self.tileDropBouncePresetController = tileDropBouncePresetController
        self.tileBevelEdgePresetStore = tileBevelEdgePresetStore
        self.tileBevelEdgePresetController = tileBevelEdgePresetController
        self.boardAmbientGlowPresetStore = boardAmbientGlowPresetStore
        self.boardAmbientGlowPresetController = boardAmbientGlowPresetController
        self.tileHighlightRingPresetStore = tileHighlightRingPresetStore
        self.tileHighlightRingPresetController = tileHighlightRingPresetController
        self.boardEdgeTrimPresetStore = boardEdgeTrimPresetStore
        self.boardEdgeTrimPresetController = boardEdgeTrimPresetController
        self.boardPanelTintPresetStore = boardPanelTintPresetStore
        self.boardPanelTintPresetController = boardPanelTintPresetController
        self.tileAccentFramePresetStore = tileAccentFramePresetStore
        self.tileAccentFramePresetController = tileAccentFramePresetController
        self.boardDepthRimPresetStore = boardDepthRimPresetStore
        self.boardDepthRimPresetController = boardDepthRimPresetController
        self.boardVignetteEdgePresetStore = boardVignetteEdgePresetStore
        self.boardVignetteEdgePresetController = boardVignetteEdgePresetController
        self.tileFrostTintPresetStore = tileFrostTintPresetStore
        self.tileFrostTintPresetController = tileFrostTintPresetController
        self.boardInlayLinePresetStore = boardInlayLinePresetStore
        self.boardInlayLinePresetController = boardInlayLinePresetController
        self.tileOuterGlowPresetStore = tileOuterGlowPresetStore
        self.tileOuterGlowPresetController = tileOuterGlowPresetController
        self.boardOuterShadowPresetStore = boardOuterShadowPresetStore
        self.boardOuterShadowPresetController = boardOuterShadowPresetController
        self.tileSatinSheenPresetStore = tileSatinSheenPresetStore
        self.tileSatinSheenPresetController = tileSatinSheenPresetController
        self.boardInnerFramePresetStore = boardInnerFramePresetStore
        self.boardInnerFramePresetController = boardInnerFramePresetController
        self.tileInnerGlowPresetStore = tileInnerGlowPresetStore
        self.tileInnerGlowPresetController = tileInnerGlowPresetController
        self.boardSurfaceSheenPresetStore = boardSurfaceSheenPresetStore
        self.boardSurfaceSheenPresetController = boardSurfaceSheenPresetController
        self.tileMatteFinishPresetStore = tileMatteFinishPresetStore
        self.tileMatteFinishPresetController = tileMatteFinishPresetController
        self.boardRimGlowPresetStore = boardRimGlowPresetStore
        self.boardRimGlowPresetController = boardRimGlowPresetController
        self.tileEdgeGlintPresetStore = tileEdgeGlintPresetStore
        self.tileEdgeGlintPresetController = tileEdgeGlintPresetController
        self.boardOuterBevelPresetStore = boardOuterBevelPresetStore
        self.boardOuterBevelPresetController = boardOuterBevelPresetController
        self.tileCornerTintPresetStore = tileCornerTintPresetStore
        self.tileCornerTintPresetController = tileCornerTintPresetController
        self.boardSoftBorderPresetStore = boardSoftBorderPresetStore
        self.boardSoftBorderPresetController = boardSoftBorderPresetController
        self.tileFaceGrainPresetStore = tileFaceGrainPresetStore
        self.tileFaceGrainPresetController = tileFaceGrainPresetController
        self.boardEdgeShadowPresetStore = boardEdgeShadowPresetStore
        self.boardEdgeShadowPresetController = boardEdgeShadowPresetController
        self.tileSubtleRimPresetStore = tileSubtleRimPresetStore
        self.tileSubtleRimPresetController = tileSubtleRimPresetController
        self.boardAccentGlowPresetStore = boardAccentGlowPresetStore
        self.boardAccentGlowPresetController = boardAccentGlowPresetController
        self.boardMatBorderPresetStore = boardMatBorderPresetStore
        self.boardMatBorderPresetController = boardMatBorderPresetController
        self.tileEdgeFadePresetStore = tileEdgeFadePresetStore
        self.tileEdgeFadePresetController = tileEdgeFadePresetController
        self.boardInsetGlowPresetStore = boardInsetGlowPresetStore
        self.boardInsetGlowPresetController = boardInsetGlowPresetController
        self.tileSurfaceHaloPresetStore = tileSurfaceHaloPresetStore
        self.tileSurfaceHaloPresetController = tileSurfaceHaloPresetController
        self.tileSoftGlowPresetStore = tileSoftGlowPresetStore
        self.tileSoftGlowPresetController = tileSoftGlowPresetController
        self.tileTopSheenPresetStore = tileTopSheenPresetStore
        self.tileTopSheenPresetController = tileTopSheenPresetController
        self.boardEdgeSheenPresetStore = boardEdgeSheenPresetStore
        self.boardEdgeSheenPresetController = boardEdgeSheenPresetController
        self.tileInnerTintPresetStore = tileInnerTintPresetStore
        self.tileInnerTintPresetController = tileInnerTintPresetController
        self.boardOuterTintPresetStore = boardOuterTintPresetStore
        self.boardOuterTintPresetController = boardOuterTintPresetController
        self.tileFaceTintPresetStore = tileFaceTintPresetStore
        self.tileFaceTintPresetController = tileFaceTintPresetController
        self.boardSubtleTintPresetStore = boardSubtleTintPresetStore
        self.boardSubtleTintPresetController = boardSubtleTintPresetController
        self.tileEdgeTintPresetStore = tileEdgeTintPresetStore
        self.tileEdgeTintPresetController = tileEdgeTintPresetController
        self.boardEdgeTintPresetStore = boardEdgeTintPresetStore
        self.boardEdgeTintPresetController = boardEdgeTintPresetController
        self.boardTopTintPresetStore = boardTopTintPresetStore
        self.boardTopTintPresetController = boardTopTintPresetController
        self.tileTopTintPresetStore = tileTopTintPresetStore
        self.tileTopTintPresetController = tileTopTintPresetController
        self.boardBottomTintPresetStore = boardBottomTintPresetStore
        self.boardBottomTintPresetController = boardBottomTintPresetController
        self.tileBottomTintPresetStore = tileBottomTintPresetStore
        self.tileBottomTintPresetController = tileBottomTintPresetController
        self.boardLeftTintPresetStore = boardLeftTintPresetStore
        self.boardLeftTintPresetController = boardLeftTintPresetController
        self.boardRightTintPresetStore = boardRightTintPresetStore
        self.boardRightTintPresetController = boardRightTintPresetController
        self.tileRightTintPresetStore = tileRightTintPresetStore
        self.tileRightTintPresetController = tileRightTintPresetController
        self.tileLeftTintPresetStore = tileLeftTintPresetStore
        self.tileLeftTintPresetController = tileLeftTintPresetController
        self.boardCenterTintPresetStore = boardCenterTintPresetStore
        self.boardCenterTintPresetController = boardCenterTintPresetController
        self.tileCenterTintPresetStore = tileCenterTintPresetStore
        self.tileCenterTintPresetController = tileCenterTintPresetController
        self.boardInnerTintPresetStore = boardInnerTintPresetStore
        self.boardInnerTintPresetController = boardInnerTintPresetController
        self.boardBackTintPresetStore = boardBackTintPresetStore
        self.boardBackTintPresetController = boardBackTintPresetController
        self.tileBackTintPresetStore = tileBackTintPresetStore
        self.tileBackTintPresetController = tileBackTintPresetController
        self.boardBaseTintPresetStore = boardBaseTintPresetStore
        self.boardBaseTintPresetController = boardBaseTintPresetController
        self.tileBaseTintPresetStore = tileBaseTintPresetStore
        self.tileBaseTintPresetController = tileBaseTintPresetController
        self.boardSurfaceTintPresetStore = boardSurfaceTintPresetStore
        self.boardSurfaceTintPresetController = boardSurfaceTintPresetController
        self.tileSurfaceTintPresetStore = tileSurfaceTintPresetStore
        self.tileSurfaceTintPresetController = tileSurfaceTintPresetController
        self.feedbackDispatcher = feedbackDispatcher
        self.coordinator = coordinator
        self.settingsViewModel = PuzzleSettingsViewModel(controller: settingsController)
        self.gameViewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            dailyStatsController: dailyStatsController,
            tileMilestoneController: tileMilestoneController,
            dailyPlayGoalController: dailyPlayGoalController,
            coinWalletController: coinWalletController,
            hintQuotaController: hintQuotaController,
            powerUpController: powerUpController,
            weeklyLeaderboardController: weeklyLeaderboardController,
            loginStreakController: loginStreakController,
            weeklyQuestController: weeklyQuestController,
            boardSkinController: boardSkinController,
            soundHapticsProfileController: soundHapticsProfileController,
            moveUndoQuotaController: moveUndoQuotaController,
            comboStreakController: comboStreakController,
            playtimeSessionController: playtimeSessionController,
            tilePaletteAccessibilityController: tilePaletteAccessibilityController,
            boardSnapshotGalleryController: boardSnapshotGalleryController,
            tileLabelContrastController: tileLabelContrastController,
            dailyStreakShieldController: dailyStreakShieldController,
            moveReplayTimelineController: moveReplayTimelineController,
            gameOverInsightController: gameOverInsightController,
            swipeSensitivityController: swipeSensitivityController,
            quickPauseController: quickPauseController,
            tutorialOnboardingController: tutorialOnboardingController,
            sessionBookmarkController: sessionBookmarkController,
            movePaceController: movePaceController,
            focusModeController: focusModeController,
            personalBestArchiveController: personalBestArchiveController,
            warmupDrillController: warmupDrillController,
            cornerAnchorController: cornerAnchorController,
            mergeEfficiencyController: mergeEfficiencyController,
            tileGoalTargetController: tileGoalTargetController,
            restReminderController: restReminderController,
            boardPresetFavoritesController: boardPresetFavoritesController,
            endlessScoreGoalController: endlessScoreGoalController,
            undoStreakController: undoStreakController,
            milestoneCelebrationController: milestoneCelebrationController,
            tileDiscoveryLogController: tileDiscoveryLogController,
            sessionGoalChecklistController: sessionGoalChecklistController,
            scoreTargetAlertController: scoreTargetAlertController,
            comboBonusBannerController: comboBonusBannerController,
            dailyStreakFreezeController: dailyStreakFreezeController,
            tileThemeFavoritesController: tileThemeFavoritesController,
            milestoneAudioCuePreferencesController: milestoneAudioCuePreferencesController,
            boardRotationHintController: boardRotationHintController,
            sessionTimerModeController: sessionTimerModeController,
            quickRestartGuardController: quickRestartGuardController,
            mergeChainGoalController: mergeChainGoalController,
            boardContrastPresetController: boardContrastPresetController,
            touchTargetSizePreferenceController: touchTargetSizePreferenceController,
            scorePopupStyleController: scorePopupStyleController,
            autoSaveIntervalPreferenceController: autoSaveIntervalPreferenceController,
            keyboardShortcutHintBannerController: keyboardShortcutHintBannerController,
            idleReminderBannerController: idleReminderBannerController,
            tileSpawnAnimationPresetController: tileSpawnAnimationPresetController,
            undoConfirmGuardController: undoConfirmGuardController,
            gridLineOpacityPresetController: gridLineOpacityPresetController,
            movePreviewHighlightController: movePreviewHighlightController,
            cornerBadgeStyleController: cornerBadgeStyleController,
            hapticPatternPresetController: hapticPatternPresetController,
            highScoreBannerStyleController: highScoreBannerStyleController,
            gestureDeadzonePresetController: gestureDeadzonePresetController,
            comboGlowStyleController: comboGlowStyleController,
            pauseOverlayStyleController: pauseOverlayStyleController,
            moveHistoryDensityController: moveHistoryDensityController,
            tileShadowDepthController: tileShadowDepthController,
            boardPaddingPresetController: boardPaddingPresetController,
            tileCornerRadiusPresetController: tileCornerRadiusPresetController,
            boardBackgroundTexturePresetController: boardBackgroundTexturePresetController,
            moveSoundPitchPresetController: moveSoundPitchPresetController,
            tileFontWeightPresetController: tileFontWeightPresetController,
            swipeTrailStylePresetController: swipeTrailStylePresetController,
            boardGlowFramePresetController: boardGlowFramePresetController,
            tilePopEffectPresetController: tilePopEffectPresetController,
            victoryConfettiPresetController: victoryConfettiPresetController,
            boardGridStylePresetController: boardGridStylePresetController,
            scoreMilestoneAlertPresetController: scoreMilestoneAlertPresetController,
            turnHintDelayPresetController: turnHintDelayPresetController,
            tileLabelFormatPresetController: tileLabelFormatPresetController,
            mergeStreakBannerPresetController: mergeStreakBannerPresetController,
            gameOverSummaryStylePresetController: gameOverSummaryStylePresetController,
            tileShimmerEffectPresetController: tileShimmerEffectPresetController,
            boardBorderStylePresetController: boardBorderStylePresetController,
            tileElevationShadowPresetController: tileElevationShadowPresetController,
            scoreBadgeLayoutPresetController: scoreBadgeLayoutPresetController,
            undoButtonPlacementPresetController: undoButtonPlacementPresetController,
            moveCounterStylePresetController: moveCounterStylePresetController,
            boardPaddingDensityPresetController: boardPaddingDensityPresetController,
            boardThemeAccentPresetController: boardThemeAccentPresetController,
            boardBackdropBlurPresetController: boardBackdropBlurPresetController,
            boardGridGapPresetController: boardGridGapPresetController,
            tileSwipeTrailPresetController: tileSwipeTrailPresetController,
            tileMergePulsePresetController: tileMergePulsePresetController,
            boardCornerStylePresetController: boardCornerStylePresetController,
            boardDropShadowPresetController: boardDropShadowPresetController,
            boardInnerHighlightPresetController: boardInnerHighlightPresetController,
            tileLabelWeightPresetController: tileLabelWeightPresetController,
            boardSurfaceTexturePresetController: boardSurfaceTexturePresetController,
            boardFrameThicknessPresetController: boardFrameThicknessPresetController,
            boardCornerAccentPresetController: boardCornerAccentPresetController,
            tileBorderGlowPresetController: tileBorderGlowPresetController,
            tileInnerBevelPresetController: tileInnerBevelPresetController,
            boardBackdropPatternPresetController: boardBackdropPatternPresetController,
            tileCornerGlossPresetController: tileCornerGlossPresetController,
            boardOuterRimPresetController: boardOuterRimPresetController,
            tileEdgeHighlightPresetController: tileEdgeHighlightPresetController,
            boardTintOverlayPresetController: boardTintOverlayPresetController,
            tileNumberOutlinePresetController: tileNumberOutlinePresetController,
            boardInnerBevelPresetController: boardInnerBevelPresetController,
            tileGlossAnglePresetController: tileGlossAnglePresetController,
            boardCornerGlowPresetController: boardCornerGlowPresetController,
            tileCornerShadePresetController: tileCornerShadePresetController,
            boardFrameGlowPresetController: boardFrameGlowPresetController,
            tileDropShadowPresetController: tileDropShadowPresetController,
            boardOuterGlowPresetController: boardOuterGlowPresetController,
            tileCornerHighlightPresetController: tileCornerHighlightPresetController,
            tileCornerBorderPresetController: tileCornerBorderPresetController,
            boardEdgeGlowPresetController: boardEdgeGlowPresetController,
            tileRimLightPresetController: tileRimLightPresetController,
            boardShadowDepthPresetController: boardShadowDepthPresetController,
            tileSpecularSheenPresetController: tileSpecularSheenPresetController,
            boardMatteFinishPresetController: boardMatteFinishPresetController,
            tileInnerShadowPresetController: tileInnerShadowPresetController,
            boardCornerBevelPresetController: boardCornerBevelPresetController,
            boardSurfaceGrainPresetController: boardSurfaceGrainPresetController,
            tileDropBouncePresetController: tileDropBouncePresetController,
            tileBevelEdgePresetController: tileBevelEdgePresetController,
            boardAmbientGlowPresetController: boardAmbientGlowPresetController,
            tileHighlightRingPresetController: tileHighlightRingPresetController,
            boardEdgeTrimPresetController: boardEdgeTrimPresetController,
            boardPanelTintPresetController: boardPanelTintPresetController,
            tileAccentFramePresetController: tileAccentFramePresetController,
            boardDepthRimPresetController: boardDepthRimPresetController,
            boardVignetteEdgePresetController: boardVignetteEdgePresetController,
            tileFrostTintPresetController: tileFrostTintPresetController,
            boardInlayLinePresetController: boardInlayLinePresetController,
            tileOuterGlowPresetController: tileOuterGlowPresetController,
            boardOuterShadowPresetController: boardOuterShadowPresetController,
            tileSatinSheenPresetController: tileSatinSheenPresetController,
            boardInnerFramePresetController: boardInnerFramePresetController,
            tileInnerGlowPresetController: tileInnerGlowPresetController,
            boardSurfaceSheenPresetController: boardSurfaceSheenPresetController,
            tileMatteFinishPresetController: tileMatteFinishPresetController,
            boardRimGlowPresetController: boardRimGlowPresetController,
            tileEdgeGlintPresetController: tileEdgeGlintPresetController,
            boardOuterBevelPresetController: boardOuterBevelPresetController,
            tileCornerTintPresetController: tileCornerTintPresetController,
            boardSoftBorderPresetController: boardSoftBorderPresetController,
            tileFaceGrainPresetController: tileFaceGrainPresetController,
            boardEdgeShadowPresetController: boardEdgeShadowPresetController,
            tileSubtleRimPresetController: tileSubtleRimPresetController,
            boardAccentGlowPresetController: boardAccentGlowPresetController,
            boardMatBorderPresetController: boardMatBorderPresetController,
            tileEdgeFadePresetController: tileEdgeFadePresetController,
            boardInsetGlowPresetController: boardInsetGlowPresetController,
            tileSurfaceHaloPresetController: tileSurfaceHaloPresetController,
            tileSoftGlowPresetController: tileSoftGlowPresetController,
            tileTopSheenPresetController: tileTopSheenPresetController,
            boardEdgeSheenPresetController: boardEdgeSheenPresetController,
            tileInnerTintPresetController: tileInnerTintPresetController,
            boardOuterTintPresetController: boardOuterTintPresetController,
            tileFaceTintPresetController: tileFaceTintPresetController,
            boardSubtleTintPresetController: boardSubtleTintPresetController,
            tileEdgeTintPresetController: tileEdgeTintPresetController,
            boardEdgeTintPresetController: boardEdgeTintPresetController,
            boardTopTintPresetController: boardTopTintPresetController,
            tileTopTintPresetController: tileTopTintPresetController,
            boardBottomTintPresetController: boardBottomTintPresetController,
            tileBottomTintPresetController: tileBottomTintPresetController,
            boardLeftTintPresetController: boardLeftTintPresetController,
            boardRightTintPresetController: boardRightTintPresetController,
            tileRightTintPresetController: tileRightTintPresetController,
            tileLeftTintPresetController: tileLeftTintPresetController,
            boardCenterTintPresetController: boardCenterTintPresetController,
            tileCenterTintPresetController: tileCenterTintPresetController,
            boardInnerTintPresetController: boardInnerTintPresetController,
            boardBackTintPresetController: boardBackTintPresetController,
            tileBackTintPresetController: tileBackTintPresetController,
            boardBaseTintPresetController: boardBaseTintPresetController,
            tileBaseTintPresetController: tileBaseTintPresetController,
            boardSurfaceTintPresetController: boardSurfaceTintPresetController,
            tileSurfaceTintPresetController: tileSurfaceTintPresetController
        )
    }

    public static func makeFileBacked(
        directoryURL: URL,
        defaultSize: BoardSizeOption = .fourByFour,
        generator: SeededGenerator,
        fileManager: FileManager = .default,
        gameStateFileName: String = "game-state.json",
        settingsFileName: String = "settings.json",
        dailyStatsFileName: String = "daily-stats.json",
        userDefaults: UserDefaults = .standard,
        achievementsKey: String = "puzzle_game.player_achievements.v1",
        statisticsKey: String = "puzzle_game.statistics.v1",
        tileMilestonesKey: String = "puzzle_game.tile_milestones.v1",
        dailyPlayGoalKey: String = "puzzle_game.daily_play_goal.v1",
        coinWalletKey: String = "puzzle_game.coin_wallet.v1",
        hintQuotaKey: String = "puzzle_game.hint_quota.v1",
        powerUpsKey: String = "puzzle_game.power_ups.v1",
        weeklyLeaderboardKey: String = "puzzle_game.weekly_leaderboard.v1",
        loginStreakKey: String = "puzzle_game.login_streak.v1",
        weeklyQuestKey: String = "puzzle_game.weekly_quests.v1",
        boardSkinKey: String = "puzzle_game.board_skins.v1",
        soundHapticsProfileKey: String = "puzzle_game.sound_haptics_profile.v1",
        moveUndoQuotaKey: String = "puzzle_game.undo_quota.v1",
        comboStreakKey: String = "puzzle_game.combo_streak.v1",
        playtimeSessionKey: String = "puzzle_game.playtime_session.v1",
        tilePaletteAccessibilityKey: String = "puzzle_game.tile_palette_accessibility.v1",
        boardSnapshotGalleryKey: String = "puzzle_game.board_snapshot_gallery.v1",
        tileLabelContrastKey: String = "puzzle_game.tile_label_contrast.v1",
        dailyStreakShieldKey: String = "puzzle_game.daily_streak_shield.v1",
        moveReplayTimelineKey: String = "puzzle_game.move_replay_timeline.v1",
        gameOverInsightKey: String = "puzzle_game.game_over_insight.v1",
        swipeSensitivityKey: String = "puzzle_game.swipe_sensitivity.v1",
        quickPauseKey: String = "puzzle_game.quick_pause.v1",
        tutorialOnboardingKey: String = "puzzle_game.tutorial_onboarding.v1",
        sessionBookmarksKey: String = "puzzle_game.session_bookmarks.v1",
        movePaceKey: String = "puzzle_game.move_pace.v1",
        focusModeKey: String = "puzzle_game.focus_mode.v1",
        personalBestArchiveKey: String = "puzzle_game.personal_best_archive.v1",
        warmupDrillKey: String = "puzzle_game.warmup_drill.v1",
        cornerAnchorKey: String = "puzzle_game.corner_anchor.v1",
        mergeEfficiencyKey: String = "puzzle_game.merge_efficiency.v1",
        tileGoalTargetKey: String = "puzzle_game.tile_goal_target.v1",
        restReminderKey: String = "puzzle_game.rest_reminder.v1",
        boardPresetFavoritesKey: String = "puzzle_game.board_preset_favorites.v1",
        endlessScoreGoalKey: String = "puzzle_game.endless_score_goal.v1",
        undoStreakKey: String = "puzzle_game.undo_streak.v1",
        milestoneCelebrationKey: String = "puzzle_game.milestone_celebration.v1",
        tileDiscoveryLogKey: String = "puzzle_game.tile_discovery_log.v1",
        sessionGoalChecklistKey: String = "puzzle_game.session_goal_checklist.v1",
        scoreTargetAlertKey: String = "puzzle_game.score_target_alert.v1",
        comboBonusBannerKey: String = "puzzle_game.combo_bonus_banner.v1",
        dailyStreakFreezeKey: String = "puzzle_game.daily_streak_freeze.v1",
        tileThemeFavoritesKey: String = "puzzle_game.tile_theme_favorites.v1",
        milestoneAudioCuePreferencesKey: String = "puzzle_game.milestone_audio_cue_preferences.v1",
        boardRotationHintKey: String = "puzzle_game.board_rotation_hint.v1",
        sessionTimerModeKey: String = "puzzle_game.session_timer_mode.v1",
        quickRestartGuardKey: String = "puzzle_game.quick_restart_guard.v1",
        mergeChainGoalKey: String = "puzzle_game.merge_chain_goal.v1",
        boardContrastPresetKey: String = "puzzle_game.board_contrast_preset.v1",
        touchTargetSizePreferenceKey: String = "puzzle_game.touch_target_size_preference.v1",
        scorePopupStyleKey: String = "puzzle_game.score_popup_style.v1",
        autoSaveIntervalPreferenceKey: String = "puzzle_game.auto_save_interval_preference.v1",
        keyboardShortcutHintBannerKey: String = "puzzle_game.keyboard_shortcut_hint_banner.v1",
        idleReminderBannerKey: String = "puzzle_game.idle_reminder_banner.v1",
        tileSpawnAnimationPresetKey: String = "puzzle_game.tile_spawn_animation_preset.v1",
        undoConfirmGuardKey: String = "puzzle_game.undo_confirm_guard.v1",
        gridLineOpacityPresetKey: String = "puzzle_game.grid_line_opacity_preset.v1",
        movePreviewHighlightKey: String = "puzzle_game.move_preview_highlight.v1",
        cornerBadgeStyleKey: String = "puzzle_game.corner_badge_style.v1",
        hapticPatternPresetKey: String = "puzzle_game.haptic_pattern_preset.v1",
        highScoreBannerStyleKey: String = "puzzle_game.high_score_banner_style.v1",
        gestureDeadzonePresetKey: String = "puzzle_game.gesture_deadzone_preset.v1",
        comboGlowStyleKey: String = "puzzle_game.combo_glow_style.v1",
        pauseOverlayStyleKey: String = "puzzle_game.pause_overlay_style.v1",
        moveHistoryDensityKey: String = "puzzle_game.move_history_density.v1",
        tileShadowDepthKey: String = "puzzle_game.tile_shadow_depth.v1",
        boardPaddingPresetKey: String = "puzzle_game.board_padding_preset.v1",
        tileCornerRadiusPresetKey: String = "puzzle_game.tile_corner_radius_preset.v1",
        boardBackgroundTexturePresetKey: String = "puzzle_game.board_background_texture_preset.v1",
        moveSoundPitchPresetKey: String = "puzzle_game.move_sound_pitch_preset.v1",
        tileFontWeightPresetKey: String = "puzzle_game.tile_font_weight_preset.v1",
        swipeTrailStylePresetKey: String = "puzzle_game.swipe_trail_style_preset.v1",
        boardGlowFramePresetKey: String = "puzzle_game.board_glow_frame_preset.v1",
        tilePopEffectPresetKey: String = "puzzle_game.tile_pop_effect_preset.v1",
        victoryConfettiPresetKey: String = "puzzle_game.victory_confetti_preset.v1",
        boardGridStylePresetKey: String = "puzzle_game.board_grid_style_preset.v1",
        scoreMilestoneAlertPresetKey: String = "puzzle_game.score_milestone_alert_preset.v1",
        turnHintDelayPresetKey: String = "puzzle_game.turn_hint_delay_preset.v1",
        tileLabelFormatPresetKey: String = "puzzle_game.tile_label_format_preset.v1",
        mergeStreakBannerPresetKey: String = "puzzle_game.merge_streak_banner_preset.v1",
        gameOverSummaryStylePresetKey: String = "puzzle_game.game_over_summary_style_preset.v1",
        tileShimmerEffectPresetKey: String = "puzzle_game.tile_shimmer_effect_preset.v1",
        boardBorderStylePresetKey: String = "puzzle_game.board_border_style_preset.v1",
        tileElevationShadowPresetKey: String = "puzzle_game.tile_elevation_shadow_preset.v1",
        scoreBadgeLayoutPresetKey: String = "puzzle_game.score_badge_layout_preset.v1",
        undoButtonPlacementPresetKey: String = "puzzle_game.undo_button_placement_preset.v1",
        moveCounterStylePresetKey: String = "puzzle_game.move_counter_style_preset.v1",
        boardPaddingDensityPresetKey: String = "puzzle_game.board_padding_density_preset.v1",
        boardThemeAccentPresetKey: String = "puzzle_game.board_theme_accent_preset.v1",
        boardBackdropBlurPresetKey: String = "puzzle_game.board_backdrop_blur_preset.v1",
        boardGridGapPresetKey: String = "puzzle_game.board_grid_gap_preset.v1",
        tileSwipeTrailPresetKey: String = "puzzle_game.tile_swipe_trail_preset.v1",
        tileMergePulsePresetKey: String = "puzzle_game.tile_merge_pulse_preset.v1",
        boardCornerStylePresetKey: String = "puzzle_game.board_corner_style_preset.v1",
        boardDropShadowPresetKey: String = "puzzle_game.board_drop_shadow_preset.v1",
        boardInnerHighlightPresetKey: String = "puzzle_game.board_inner_highlight_preset.v1",
        tileLabelWeightPresetKey: String = "puzzle_game.tile_label_weight_preset.v1",
        boardSurfaceTexturePresetKey: String = "puzzle_game.board_surface_texture_preset.v1",
        boardFrameThicknessPresetKey: String = "puzzle_game.board_frame_thickness_preset.v1",
        boardCornerAccentPresetKey: String = "puzzle_game.board_corner_accent_preset.v1",
        tileBorderGlowPresetKey: String = "puzzle_game.tile_border_glow_preset.v1",
        tileInnerBevelPresetKey: String = "puzzle_game.tile_inner_bevel_preset.v1",
        boardBackdropPatternPresetKey: String = "puzzle_game.board_backdrop_pattern_preset.v1",
        tileCornerGlossPresetKey: String = "puzzle_game.tile_corner_gloss_preset.v1",
        boardOuterRimPresetKey: String = "puzzle_game.board_outer_rim_preset.v1",
        tileEdgeHighlightPresetKey: String = "puzzle_game.tile_edge_highlight_preset.v1",
        boardTintOverlayPresetKey: String = "puzzle_game.board_tint_overlay_preset.v1",
        tileNumberOutlinePresetKey: String = "puzzle_game.tile_number_outline_preset.v1",
        boardInnerBevelPresetKey: String = "puzzle_game.board_inner_bevel_preset.v1",
        tileGlossAnglePresetKey: String = "puzzle_game.tile_gloss_angle_preset.v1",
        boardCornerGlowPresetKey: String = "puzzle_game.board_corner_glow_preset.v1",
        tileCornerShadePresetKey: String = "puzzle_game.tile_corner_shade_preset.v1",
        boardFrameGlowPresetKey: String = "puzzle_game.board_frame_glow_preset.v1",
        tileDropShadowPresetKey: String = "puzzle_game.tile_drop_shadow_preset.v1",
        boardOuterGlowPresetKey: String = "puzzle_game.board_outer_glow_preset.v1",
        tileCornerHighlightPresetKey: String = "puzzle_game.tile_corner_highlight_preset.v1",
        tileCornerBorderPresetKey: String = "puzzle_game.tile_corner_border_preset.v1",
        boardEdgeGlowPresetKey: String = "puzzle_game.board_edge_glow_preset.v1",
        tileRimLightPresetKey: String = "puzzle_game.tile_rim_light_preset.v1",
        boardShadowDepthPresetKey: String = "puzzle_game.board_shadow_depth_preset.v1",
        tileSpecularSheenPresetKey: String = "puzzle_game.tile_specular_sheen_preset.v1",
        boardMatteFinishPresetKey: String = "puzzle_game.board_matte_finish_preset.v1",
        tileInnerShadowPresetKey: String = "puzzle_game.tile_inner_shadow_preset.v1",
        boardCornerBevelPresetKey: String = "puzzle_game.board_corner_bevel_preset.v1",
        boardSurfaceGrainPresetKey: String = "puzzle_game.board_surface_grain_preset.v1",
        tileDropBouncePresetKey: String = "puzzle_game.tile_drop_bounce_preset.v1",
        tileBevelEdgePresetKey: String = "puzzle_game.tile_bevel_edge_preset.v1",
        boardAmbientGlowPresetKey: String = "puzzle_game.board_ambient_glow_preset.v1",
        tileHighlightRingPresetKey: String = "puzzle_game.tile_highlight_ring_preset.v1",
        boardEdgeTrimPresetKey: String = "puzzle_game.board_edge_trim_preset.v1",
        boardPanelTintPresetKey: String = "puzzle_game.board_panel_tint_preset.v1",
        tileAccentFramePresetKey: String = "puzzle_game.tile_accent_frame_preset.v1",
        boardDepthRimPresetKey: String = "puzzle_game.board_depth_rim_preset.v1",
        boardVignetteEdgePresetKey: String = "puzzle_game.board_vignette_edge_preset.v1",
        tileFrostTintPresetKey: String = "puzzle_game.tile_frost_tint_preset.v1",
        boardInlayLinePresetKey: String = "puzzle_game.board_inlay_line_preset.v1",
        tileOuterGlowPresetKey: String = "puzzle_game.tile_outer_glow_preset.v1",
        boardOuterShadowPresetKey: String = "puzzle_game.board_outer_shadow_preset.v1",
        tileSatinSheenPresetKey: String = "puzzle_game.tile_satin_sheen_preset.v1",
        boardInnerFramePresetKey: String = "puzzle_game.board_inner_frame_preset.v1",
        tileInnerGlowPresetKey: String = "puzzle_game.tile_inner_glow_preset.v1",
        boardSurfaceSheenPresetKey: String = "puzzle_game.board_surface_sheen_preset.v1",
        tileMatteFinishPresetKey: String = "puzzle_game.tile_matte_finish_preset.v1",
        boardRimGlowPresetKey: String = "puzzle_game.board_rim_glow_preset.v1",
        tileEdgeGlintPresetKey: String = "puzzle_game.tile_edge_glint_preset.v1",
        boardOuterBevelPresetKey: String = "puzzle_game.board_outer_bevel_preset.v1",
        tileCornerTintPresetKey: String = "puzzle_game.tile_corner_tint_preset.v1",
        boardSoftBorderPresetKey: String = "puzzle_game.board_soft_border_preset.v1",
        tileFaceGrainPresetKey: String = "puzzle_game.tile_face_grain_preset.v1",
        boardEdgeShadowPresetKey: String = "puzzle_game.board_edge_shadow_preset.v1",
        tileSubtleRimPresetKey: String = "puzzle_game.tile_subtle_rim_preset.v1",
        boardAccentGlowPresetKey: String = "puzzle_game.board_accent_glow_preset.v1",
        boardMatBorderPresetKey: String = "puzzle_game.board_mat_border_preset.v1",
        tileEdgeFadePresetKey: String = "puzzle_game.tile_edge_fade_preset.v1",
        boardInsetGlowPresetKey: String = "puzzle_game.board_inset_glow_preset.v1",
        tileSurfaceHaloPresetKey: String = "puzzle_game.tile_surface_halo_preset.v1",
        tileSoftGlowPresetKey: String = "puzzle_game.tile_soft_glow_preset.v1",
        tileTopSheenPresetKey: String = "puzzle_game.tile_top_sheen_preset.v1",
        boardEdgeSheenPresetKey: String = "puzzle_game.board_edge_sheen_preset.v1",
        tileInnerTintPresetKey: String = "puzzle_game.tile_inner_tint_preset.v1",
        boardOuterTintPresetKey: String = "puzzle_game.board_outer_tint_preset.v1",
        tileFaceTintPresetKey: String = "puzzle_game.tile_face_tint_preset.v1",
        boardSubtleTintPresetKey: String = "puzzle_game.board_subtle_tint_preset.v1",
        tileEdgeTintPresetKey: String = "puzzle_game.tile_edge_tint_preset.v1",
        boardEdgeTintPresetKey: String = "puzzle_game.board_edge_tint_preset.v1",
        boardTopTintPresetKey: String = "puzzle_game.board_top_tint_preset.v1",
        tileTopTintPresetKey: String = "puzzle_game.tile_top_tint_preset.v1",
        boardBottomTintPresetKey: String = "puzzle_game.board_bottom_tint_preset.v1",
        tileBottomTintPresetKey: String = "puzzle_game.tile_bottom_tint_preset.v1",
        boardLeftTintPresetKey: String = "puzzle_game.board_left_tint_preset.v1",
        boardRightTintPresetKey: String = "puzzle_game.board_right_tint_preset.v1",
        tileRightTintPresetKey: String = "puzzle_game.tile_right_tint_preset.v1",
        tileLeftTintPresetKey: String = "puzzle_game.tile_left_tint_preset.v1",
        boardCenterTintPresetKey: String = "puzzle_game.board_center_tint_preset.v1",
        tileCenterTintPresetKey: String = "puzzle_game.tile_center_tint_preset.v1",
        boardInnerTintPresetKey: String = "puzzle_game.board_inner_tint_preset.v1",
        boardBackTintPresetKey: String = "puzzle_game.board_back_tint_preset.v1",
        tileBackTintPresetKey: String = "puzzle_game.tile_back_tint_preset.v1",
        boardBaseTintPresetKey: String = "puzzle_game.board_base_tint_preset.v1",
        tileBaseTintPresetKey: String = "puzzle_game.tile_base_tint_preset.v1",
        boardSurfaceTintPresetKey: String = "puzzle_game.board_surface_tint_preset.v1",
        tileSurfaceTintPresetKey: String = "puzzle_game.tile_surface_tint_preset.v1",
        onSound: ((PuzzleSoundEffect) -> Void)? = nil,
        onHaptic: ((PuzzleHapticStyle) -> Void)? = nil
    ) -> PuzzleGameAppAssembly {
        let gameStore = FileGameStateStore(
            fileURL: directoryURL.appendingPathComponent(gameStateFileName),
            fileManager: fileManager
        )
        let settingsStore = FilePuzzleSettingsStore(
            fileURL: directoryURL.appendingPathComponent(settingsFileName),
            fileManager: fileManager
        )
        let dailyStatsStore = FileDailyChallengeStatsStore(
            fileURL: directoryURL.appendingPathComponent(dailyStatsFileName),
            fileManager: fileManager
        )
        let achievementStore = UserDefaultsPlayerAchievementStore(
            userDefaults: userDefaults,
            key: achievementsKey
        )
        let statisticsStore = UserDefaultsGameStatisticsStore(
            userDefaults: userDefaults,
            key: statisticsKey
        )
        let tileMilestoneStore = UserDefaultsTileMilestoneStore(
            userDefaults: userDefaults,
            key: tileMilestonesKey
        )
        let dailyPlayGoalStore = UserDefaultsDailyPlayGoalStore(
            userDefaults: userDefaults,
            key: dailyPlayGoalKey
        )
        let coinWalletStore = UserDefaultsCoinWalletStore(
            userDefaults: userDefaults,
            key: coinWalletKey
        )
        let hintQuotaStore = UserDefaultsHintQuotaStore(
            userDefaults: userDefaults,
            key: hintQuotaKey
        )
        let powerUpStore = UserDefaultsBoardPowerUpStore(
            userDefaults: userDefaults,
            key: powerUpsKey
        )
        let weeklyLeaderboardStore = UserDefaultsWeeklyLeaderboardStore(
            userDefaults: userDefaults,
            key: weeklyLeaderboardKey
        )
        let loginStreakStore = UserDefaultsLoginStreakRewardStore(
            userDefaults: userDefaults,
            key: loginStreakKey
        )
        let weeklyQuestStore = UserDefaultsWeeklyQuestStore(
            userDefaults: userDefaults,
            key: weeklyQuestKey
        )
        let boardSkinStore = UserDefaultsBoardSkinUnlockStore(
            userDefaults: userDefaults,
            key: boardSkinKey
        )
        let soundHapticsProfileStore = UserDefaultsSoundAndHapticsProfileStore(
            userDefaults: userDefaults,
            key: soundHapticsProfileKey
        )
        let moveUndoQuotaStore = UserDefaultsMoveUndoQuotaStore(
            userDefaults: userDefaults,
            key: moveUndoQuotaKey
        )
        let comboStreakStore = UserDefaultsComboStreakStore(
            userDefaults: userDefaults,
            key: comboStreakKey
        )
        let playtimeSessionStore = UserDefaultsPlaytimeSessionStore(
            userDefaults: userDefaults,
            key: playtimeSessionKey
        )
        let tilePaletteAccessibilityStore = UserDefaultsTilePaletteAccessibilityStore(
            userDefaults: userDefaults,
            key: tilePaletteAccessibilityKey
        )
        let boardSnapshotGalleryStore = UserDefaultsBoardSnapshotGalleryStore(
            userDefaults: userDefaults,
            key: boardSnapshotGalleryKey
        )
        let tileLabelContrastStore = UserDefaultsTileLabelContrastStore(
            userDefaults: userDefaults,
            key: tileLabelContrastKey
        )
        let dailyStreakShieldStore = UserDefaultsDailyStreakShieldStore(
            userDefaults: userDefaults,
            key: dailyStreakShieldKey
        )
        let moveReplayTimelineStore = UserDefaultsMoveReplayTimelineStore(
            userDefaults: userDefaults,
            key: moveReplayTimelineKey
        )
        let gameOverInsightStore = UserDefaultsGameOverInsightStore(
            userDefaults: userDefaults,
            key: gameOverInsightKey
        )
        let swipeSensitivityStore = UserDefaultsSwipeSensitivityStore(
            userDefaults: userDefaults,
            key: swipeSensitivityKey
        )
        let quickPauseStore = UserDefaultsQuickPauseResumeStore(
            userDefaults: userDefaults,
            key: quickPauseKey
        )
        let tutorialOnboardingStore = UserDefaultsTutorialOnboardingStore(
            userDefaults: userDefaults,
            key: tutorialOnboardingKey
        )
        let sessionBookmarkStore = UserDefaultsSessionBookmarkStore(
            userDefaults: userDefaults,
            key: sessionBookmarksKey
        )
        let movePaceStore = UserDefaultsMovePaceStore(
            userDefaults: userDefaults,
            key: movePaceKey
        )
        let focusModeStore = UserDefaultsFocusModeStore(
            userDefaults: userDefaults,
            key: focusModeKey
        )
        let personalBestArchiveStore = UserDefaultsPersonalBestArchiveStore(
            userDefaults: userDefaults,
            key: personalBestArchiveKey
        )
        let warmupDrillStore = UserDefaultsWarmupDrillStore(
            userDefaults: userDefaults,
            key: warmupDrillKey
        )
        let cornerAnchorStore = UserDefaultsCornerAnchorStore(
            userDefaults: userDefaults,
            key: cornerAnchorKey
        )
        let mergeEfficiencyStore = UserDefaultsMergeEfficiencyStore(
            userDefaults: userDefaults,
            key: mergeEfficiencyKey
        )
        let tileGoalTargetStore = UserDefaultsTileGoalTargetStore(
            userDefaults: userDefaults,
            key: tileGoalTargetKey
        )
        let restReminderStore = UserDefaultsRestReminderStore(
            userDefaults: userDefaults,
            key: restReminderKey
        )
        let boardPresetFavoritesStore = UserDefaultsBoardPresetFavoritesStore(
            userDefaults: userDefaults,
            key: boardPresetFavoritesKey
        )
        let endlessScoreGoalStore = UserDefaultsEndlessScoreGoalStore(
            userDefaults: userDefaults,
            key: endlessScoreGoalKey
        )
        let undoStreakStore = UserDefaultsUndoStreakStore(
            userDefaults: userDefaults,
            key: undoStreakKey
        )
        let milestoneCelebrationStore = UserDefaultsMilestoneCelebrationStore(
            userDefaults: userDefaults,
            key: milestoneCelebrationKey
        )
        let tileDiscoveryLogStore = UserDefaultsTileDiscoveryLogStore(
            userDefaults: userDefaults,
            key: tileDiscoveryLogKey
        )
        let sessionGoalChecklistStore = UserDefaultsSessionGoalChecklistStore(
            userDefaults: userDefaults,
            key: sessionGoalChecklistKey
        )
        let scoreTargetAlertStore = UserDefaultsScoreTargetAlertStore(
            userDefaults: userDefaults,
            key: scoreTargetAlertKey
        )
        let comboBonusBannerStore = UserDefaultsComboBonusBannerStore(
            userDefaults: userDefaults,
            key: comboBonusBannerKey
        )
        let dailyStreakFreezeStore = UserDefaultsDailyStreakFreezeStore(
            userDefaults: userDefaults,
            key: dailyStreakFreezeKey
        )
        let tileThemeFavoritesStore = UserDefaultsTileThemeFavoritesStore(
            userDefaults: userDefaults,
            key: tileThemeFavoritesKey
        )
        let milestoneAudioCuePreferencesStore = UserDefaultsMilestoneAudioCuePreferencesStore(
            userDefaults: userDefaults,
            key: milestoneAudioCuePreferencesKey
        )
        let boardRotationHintStore = UserDefaultsBoardRotationHintStore(
            userDefaults: userDefaults,
            key: boardRotationHintKey
        )
        let sessionTimerModeStore = UserDefaultsSessionTimerModeStore(
            userDefaults: userDefaults,
            key: sessionTimerModeKey
        )
        let quickRestartGuardStore = UserDefaultsQuickRestartGuardStore(
            userDefaults: userDefaults,
            key: quickRestartGuardKey
        )
        let mergeChainGoalStore = UserDefaultsMergeChainGoalStore(
            userDefaults: userDefaults,
            key: mergeChainGoalKey
        )
        let boardContrastPresetStore = UserDefaultsBoardContrastPresetStore(
            userDefaults: userDefaults,
            key: boardContrastPresetKey
        )
        let touchTargetSizePreferenceStore = UserDefaultsTouchTargetSizePreferenceStore(
            userDefaults: userDefaults,
            key: touchTargetSizePreferenceKey
        )
        let scorePopupStyleStore = UserDefaultsScorePopupStyleStore(
            userDefaults: userDefaults,
            key: scorePopupStyleKey
        )
        let autoSaveIntervalPreferenceStore = UserDefaultsAutoSaveIntervalPreferenceStore(
            userDefaults: userDefaults,
            key: autoSaveIntervalPreferenceKey
        )
        let keyboardShortcutHintBannerStore = UserDefaultsKeyboardShortcutHintBannerStore(
            userDefaults: userDefaults,
            key: keyboardShortcutHintBannerKey
        )
        let idleReminderBannerStore = UserDefaultsIdleReminderBannerStore(
            userDefaults: userDefaults,
            key: idleReminderBannerKey
        )
        let tileSpawnAnimationPresetStore = UserDefaultsTileSpawnAnimationPresetStore(
            userDefaults: userDefaults,
            key: tileSpawnAnimationPresetKey
        )
        let undoConfirmGuardStore = UserDefaultsUndoConfirmGuardStore(
            userDefaults: userDefaults,
            key: undoConfirmGuardKey
        )
        let gridLineOpacityPresetStore = UserDefaultsGridLineOpacityPresetStore(
            userDefaults: userDefaults,
            key: gridLineOpacityPresetKey
        )
        let movePreviewHighlightStore = UserDefaultsMovePreviewHighlightStore(
            userDefaults: userDefaults,
            key: movePreviewHighlightKey
        )
        let cornerBadgeStyleStore = UserDefaultsCornerBadgeStyleStore(
            userDefaults: userDefaults,
            key: cornerBadgeStyleKey
        )
        let hapticPatternPresetStore = UserDefaultsHapticPatternPresetStore(
            userDefaults: userDefaults,
            key: hapticPatternPresetKey
        )
        let highScoreBannerStyleStore = UserDefaultsHighScoreBannerStyleStore(
            userDefaults: userDefaults,
            key: highScoreBannerStyleKey
        )
        let gestureDeadzonePresetStore = UserDefaultsGestureDeadzonePresetStore(
            userDefaults: userDefaults,
            key: gestureDeadzonePresetKey
        )
        let comboGlowStyleStore = UserDefaultsComboGlowStyleStore(
            userDefaults: userDefaults,
            key: comboGlowStyleKey
        )
        let pauseOverlayStyleStore = UserDefaultsPauseOverlayStyleStore(
            userDefaults: userDefaults,
            key: pauseOverlayStyleKey
        )
        let moveHistoryDensityStore = UserDefaultsMoveHistoryDensityStore(
            userDefaults: userDefaults,
            key: moveHistoryDensityKey
        )
        let tileShadowDepthStore = UserDefaultsTileShadowDepthStore(
            userDefaults: userDefaults,
            key: tileShadowDepthKey
        )
        let boardPaddingPresetStore = UserDefaultsBoardPaddingPresetStore(
            userDefaults: userDefaults,
            key: boardPaddingPresetKey
        )
        let tileCornerRadiusPresetStore = UserDefaultsTileCornerRadiusPresetStore(
            userDefaults: userDefaults,
            key: tileCornerRadiusPresetKey
        )
        let boardBackgroundTexturePresetStore = UserDefaultsBoardBackgroundTexturePresetStore(
            userDefaults: userDefaults,
            key: boardBackgroundTexturePresetKey
        )
        let moveSoundPitchPresetStore = UserDefaultsMoveSoundPitchPresetStore(
            userDefaults: userDefaults,
            key: moveSoundPitchPresetKey
        )
        let tileFontWeightPresetStore = UserDefaultsTileFontWeightPresetStore(
            userDefaults: userDefaults,
            key: tileFontWeightPresetKey
        )
        let swipeTrailStylePresetStore = UserDefaultsSwipeTrailStylePresetStore(
            userDefaults: userDefaults,
            key: swipeTrailStylePresetKey
        )
        let boardGlowFramePresetStore = UserDefaultsBoardGlowFramePresetStore(
            userDefaults: userDefaults,
            key: boardGlowFramePresetKey
        )
        let tilePopEffectPresetStore = UserDefaultsTilePopEffectPresetStore(
            userDefaults: userDefaults,
            key: tilePopEffectPresetKey
        )
        let victoryConfettiPresetStore = UserDefaultsVictoryConfettiPresetStore(
            userDefaults: userDefaults,
            key: victoryConfettiPresetKey
        )
        let boardGridStylePresetStore = UserDefaultsBoardGridStylePresetStore(
            userDefaults: userDefaults,
            key: boardGridStylePresetKey
        )
        let scoreMilestoneAlertPresetStore = UserDefaultsScoreMilestoneAlertPresetStore(
            userDefaults: userDefaults,
            key: scoreMilestoneAlertPresetKey
        )
        let turnHintDelayPresetStore = UserDefaultsTurnHintDelayPresetStore(
            userDefaults: userDefaults,
            key: turnHintDelayPresetKey
        )
        let tileLabelFormatPresetStore = UserDefaultsTileLabelFormatPresetStore(
            userDefaults: userDefaults,
            key: tileLabelFormatPresetKey
        )
        let mergeStreakBannerPresetStore = UserDefaultsMergeStreakBannerPresetStore(
            userDefaults: userDefaults,
            key: mergeStreakBannerPresetKey
        )
        let gameOverSummaryStylePresetStore = UserDefaultsGameOverSummaryStylePresetStore(
            userDefaults: userDefaults,
            key: gameOverSummaryStylePresetKey
        )
        let tileShimmerEffectPresetStore = UserDefaultsTileShimmerEffectPresetStore(
            userDefaults: userDefaults,
            key: tileShimmerEffectPresetKey
        )
        let boardBorderStylePresetStore = UserDefaultsBoardBorderStylePresetStore(
            userDefaults: userDefaults,
            key: boardBorderStylePresetKey
        )
        let tileElevationShadowPresetStore = UserDefaultsTileElevationShadowPresetStore(
            userDefaults: userDefaults,
            key: tileElevationShadowPresetKey
        )
        let scoreBadgeLayoutPresetStore = UserDefaultsScoreBadgeLayoutPresetStore(
            userDefaults: userDefaults,
            key: scoreBadgeLayoutPresetKey
        )
        let undoButtonPlacementPresetStore = UserDefaultsUndoButtonPlacementPresetStore(
            userDefaults: userDefaults,
            key: undoButtonPlacementPresetKey
        )
        let moveCounterStylePresetStore = UserDefaultsMoveCounterStylePresetStore(
            userDefaults: userDefaults,
            key: moveCounterStylePresetKey
        )
        let boardPaddingDensityPresetStore = UserDefaultsBoardPaddingDensityPresetStore(
            userDefaults: userDefaults,
            key: boardPaddingDensityPresetKey
        )
        let boardThemeAccentPresetStore = UserDefaultsBoardThemeAccentPresetStore(
            userDefaults: userDefaults,
            key: boardThemeAccentPresetKey
        )
        let boardBackdropBlurPresetStore = UserDefaultsBoardBackdropBlurPresetStore(
            userDefaults: userDefaults,
            key: boardBackdropBlurPresetKey
        )
        let boardGridGapPresetStore = UserDefaultsBoardGridGapPresetStore(
            userDefaults: userDefaults,
            key: boardGridGapPresetKey
        )
        let tileSwipeTrailPresetStore = UserDefaultsTileSwipeTrailPresetStore(
            userDefaults: userDefaults,
            key: tileSwipeTrailPresetKey
        )
        let tileMergePulsePresetStore = UserDefaultsTileMergePulsePresetStore(
            userDefaults: userDefaults,
            key: tileMergePulsePresetKey
        )
        let boardCornerStylePresetStore = UserDefaultsBoardCornerStylePresetStore(
            userDefaults: userDefaults,
            key: boardCornerStylePresetKey
        )
        let boardDropShadowPresetStore = UserDefaultsBoardDropShadowPresetStore(
            userDefaults: userDefaults,
            key: boardDropShadowPresetKey
        )
        let boardInnerHighlightPresetStore = UserDefaultsBoardInnerHighlightPresetStore(
            userDefaults: userDefaults,
            key: boardInnerHighlightPresetKey
        )
        let tileLabelWeightPresetStore = UserDefaultsTileLabelWeightPresetStore(
            userDefaults: userDefaults,
            key: tileLabelWeightPresetKey
        )
        let boardSurfaceTexturePresetStore = UserDefaultsBoardSurfaceTexturePresetStore(
            userDefaults: userDefaults,
            key: boardSurfaceTexturePresetKey
        )
        let boardFrameThicknessPresetStore = UserDefaultsBoardFrameThicknessPresetStore(
            userDefaults: userDefaults,
            key: boardFrameThicknessPresetKey
        )
        let boardCornerAccentPresetStore = UserDefaultsBoardCornerAccentPresetStore(
            userDefaults: userDefaults,
            key: boardCornerAccentPresetKey
        )
        let tileBorderGlowPresetStore = UserDefaultsTileBorderGlowPresetStore(
            userDefaults: userDefaults,
            key: tileBorderGlowPresetKey
        )
        let tileInnerBevelPresetStore = UserDefaultsTileInnerBevelPresetStore(
            userDefaults: userDefaults,
            key: tileInnerBevelPresetKey
        )
        let boardBackdropPatternPresetStore = UserDefaultsBoardBackdropPatternPresetStore(
            userDefaults: userDefaults,
            key: boardBackdropPatternPresetKey
        )
        let tileCornerGlossPresetStore = UserDefaultsTileCornerGlossPresetStore(
            userDefaults: userDefaults,
            key: tileCornerGlossPresetKey
        )
        let boardOuterRimPresetStore = UserDefaultsBoardOuterRimPresetStore(
            userDefaults: userDefaults,
            key: boardOuterRimPresetKey
        )
        let tileEdgeHighlightPresetStore = UserDefaultsTileEdgeHighlightPresetStore(
            userDefaults: userDefaults,
            key: tileEdgeHighlightPresetKey
        )
        let boardTintOverlayPresetStore = UserDefaultsBoardTintOverlayPresetStore(
            userDefaults: userDefaults,
            key: boardTintOverlayPresetKey
        )
        let tileNumberOutlinePresetStore = UserDefaultsTileNumberOutlinePresetStore(
            userDefaults: userDefaults,
            key: tileNumberOutlinePresetKey
        )
        let boardInnerBevelPresetStore = UserDefaultsBoardInnerBevelPresetStore(
            userDefaults: userDefaults,
            key: boardInnerBevelPresetKey
        )
        let tileGlossAnglePresetStore = UserDefaultsTileGlossAnglePresetStore(
            userDefaults: userDefaults,
            key: tileGlossAnglePresetKey
        )
        let boardCornerGlowPresetStore = UserDefaultsBoardCornerGlowPresetStore(
            userDefaults: userDefaults,
            key: boardCornerGlowPresetKey
        )
        let tileCornerShadePresetStore = UserDefaultsTileCornerShadePresetStore(
            userDefaults: userDefaults,
            key: tileCornerShadePresetKey
        )
        let boardFrameGlowPresetStore = UserDefaultsBoardFrameGlowPresetStore(
            userDefaults: userDefaults,
            key: boardFrameGlowPresetKey
        )
        let tileDropShadowPresetStore = UserDefaultsTileDropShadowPresetStore(
            userDefaults: userDefaults,
            key: tileDropShadowPresetKey
        )
        let boardOuterGlowPresetStore = UserDefaultsBoardOuterGlowPresetStore(
            userDefaults: userDefaults,
            key: boardOuterGlowPresetKey
        )
        let tileCornerHighlightPresetStore = UserDefaultsTileCornerHighlightPresetStore(
            userDefaults: userDefaults,
            key: tileCornerHighlightPresetKey
        )
        let tileCornerBorderPresetStore = UserDefaultsTileCornerBorderPresetStore(
            userDefaults: userDefaults,
            key: tileCornerBorderPresetKey
        )
        let boardEdgeGlowPresetStore = UserDefaultsBoardEdgeGlowPresetStore(
            userDefaults: userDefaults,
            key: boardEdgeGlowPresetKey
        )
        let tileRimLightPresetStore = UserDefaultsTileRimLightPresetStore(
            userDefaults: userDefaults,
            key: tileRimLightPresetKey
        )
        let boardShadowDepthPresetStore = UserDefaultsBoardShadowDepthPresetStore(
            userDefaults: userDefaults,
            key: boardShadowDepthPresetKey
        )
        let tileSpecularSheenPresetStore = UserDefaultsTileSpecularSheenPresetStore(
            userDefaults: userDefaults,
            key: tileSpecularSheenPresetKey
        )
        let boardMatteFinishPresetStore = UserDefaultsBoardMatteFinishPresetStore(
            userDefaults: userDefaults,
            key: boardMatteFinishPresetKey
        )
        let tileInnerShadowPresetStore = UserDefaultsTileInnerShadowPresetStore(
            userDefaults: userDefaults,
            key: tileInnerShadowPresetKey
        )
        let boardCornerBevelPresetStore = UserDefaultsBoardCornerBevelPresetStore(
            userDefaults: userDefaults,
            key: boardCornerBevelPresetKey
        )
        let boardSurfaceGrainPresetStore = UserDefaultsBoardSurfaceGrainPresetStore(
            userDefaults: userDefaults,
            key: boardSurfaceGrainPresetKey
        )
        let tileDropBouncePresetStore = UserDefaultsTileDropBouncePresetStore(
            userDefaults: userDefaults,
            key: tileDropBouncePresetKey
        )
        let tileBevelEdgePresetStore = UserDefaultsTileBevelEdgePresetStore(
            userDefaults: userDefaults,
            key: tileBevelEdgePresetKey
        )
        let boardAmbientGlowPresetStore = UserDefaultsBoardAmbientGlowPresetStore(
            userDefaults: userDefaults,
            key: boardAmbientGlowPresetKey
        )
        let tileHighlightRingPresetStore = UserDefaultsTileHighlightRingPresetStore(
            userDefaults: userDefaults,
            key: tileHighlightRingPresetKey
        )
        let boardEdgeTrimPresetStore = UserDefaultsBoardEdgeTrimPresetStore(
            userDefaults: userDefaults,
            key: boardEdgeTrimPresetKey
        )
        let boardPanelTintPresetStore = UserDefaultsBoardPanelTintPresetStore(
            userDefaults: userDefaults,
            key: boardPanelTintPresetKey
        )
        let tileAccentFramePresetStore = UserDefaultsTileAccentFramePresetStore(
            userDefaults: userDefaults,
            key: tileAccentFramePresetKey
        )
        let boardDepthRimPresetStore = UserDefaultsBoardDepthRimPresetStore(
            userDefaults: userDefaults,
            key: boardDepthRimPresetKey
        )
        let boardVignetteEdgePresetStore = UserDefaultsBoardVignetteEdgePresetStore(
            userDefaults: userDefaults,
            key: boardVignetteEdgePresetKey
        )
        let tileFrostTintPresetStore = UserDefaultsTileFrostTintPresetStore(
            userDefaults: userDefaults,
            key: tileFrostTintPresetKey
        )
        let boardInlayLinePresetStore = UserDefaultsBoardInlayLinePresetStore(
            userDefaults: userDefaults,
            key: boardInlayLinePresetKey
        )
        let tileOuterGlowPresetStore = UserDefaultsTileOuterGlowPresetStore(
            userDefaults: userDefaults,
            key: tileOuterGlowPresetKey
        )
        let boardOuterShadowPresetStore = UserDefaultsBoardOuterShadowPresetStore(
            userDefaults: userDefaults,
            key: boardOuterShadowPresetKey
        )
        let tileSatinSheenPresetStore = UserDefaultsTileSatinSheenPresetStore(
            userDefaults: userDefaults,
            key: tileSatinSheenPresetKey
        )
        let boardInnerFramePresetStore = UserDefaultsBoardInnerFramePresetStore(
            userDefaults: userDefaults,
            key: boardInnerFramePresetKey
        )
        let tileInnerGlowPresetStore = UserDefaultsTileInnerGlowPresetStore(
            userDefaults: userDefaults,
            key: tileInnerGlowPresetKey
        )
        let boardSurfaceSheenPresetStore = UserDefaultsBoardSurfaceSheenPresetStore(
            userDefaults: userDefaults,
            key: boardSurfaceSheenPresetKey
        )
        let tileMatteFinishPresetStore = UserDefaultsTileMatteFinishPresetStore(
            userDefaults: userDefaults,
            key: tileMatteFinishPresetKey
        )
        let boardRimGlowPresetStore = UserDefaultsBoardRimGlowPresetStore(
            userDefaults: userDefaults,
            key: boardRimGlowPresetKey
        )
        let tileEdgeGlintPresetStore = UserDefaultsTileEdgeGlintPresetStore(
            userDefaults: userDefaults,
            key: tileEdgeGlintPresetKey
        )
        let boardOuterBevelPresetStore = UserDefaultsBoardOuterBevelPresetStore(
            userDefaults: userDefaults,
            key: boardOuterBevelPresetKey
        )
        let tileCornerTintPresetStore = UserDefaultsTileCornerTintPresetStore(
            userDefaults: userDefaults,
            key: tileCornerTintPresetKey
        )
        let boardSoftBorderPresetStore = UserDefaultsBoardSoftBorderPresetStore(
            userDefaults: userDefaults,
            key: boardSoftBorderPresetKey
        )
        let tileFaceGrainPresetStore = UserDefaultsTileFaceGrainPresetStore(
            userDefaults: userDefaults,
            key: tileFaceGrainPresetKey
        )
        let boardEdgeShadowPresetStore = UserDefaultsBoardEdgeShadowPresetStore(
            userDefaults: userDefaults,
            key: boardEdgeShadowPresetKey
        )
        let tileSubtleRimPresetStore = UserDefaultsTileSubtleRimPresetStore(
            userDefaults: userDefaults,
            key: tileSubtleRimPresetKey
        )
        let boardAccentGlowPresetStore = UserDefaultsBoardAccentGlowPresetStore(
            userDefaults: userDefaults,
            key: boardAccentGlowPresetKey
        )
        let boardMatBorderPresetStore = UserDefaultsBoardMatBorderPresetStore(
            userDefaults: userDefaults,
            key: boardMatBorderPresetKey
        )
        let tileEdgeFadePresetStore = UserDefaultsTileEdgeFadePresetStore(
            userDefaults: userDefaults,
            key: tileEdgeFadePresetKey
        )
        let boardInsetGlowPresetStore = UserDefaultsBoardInsetGlowPresetStore(
            userDefaults: userDefaults,
            key: boardInsetGlowPresetKey
        )
        let tileSurfaceHaloPresetStore = UserDefaultsTileSurfaceHaloPresetStore(
            userDefaults: userDefaults,
            key: tileSurfaceHaloPresetKey
        )
        let tileSoftGlowPresetStore = UserDefaultsTileSoftGlowPresetStore(
            userDefaults: userDefaults,
            key: tileSoftGlowPresetKey
        )
        let tileTopSheenPresetStore = UserDefaultsTileTopSheenPresetStore(
            userDefaults: userDefaults,
            key: tileTopSheenPresetKey
        )
        let boardEdgeSheenPresetStore = UserDefaultsBoardEdgeSheenPresetStore(
            userDefaults: userDefaults,
            key: boardEdgeSheenPresetKey
        )
        let tileInnerTintPresetStore = UserDefaultsTileInnerTintPresetStore(
            userDefaults: userDefaults,
            key: tileInnerTintPresetKey
        )
        let boardOuterTintPresetStore = UserDefaultsBoardOuterTintPresetStore(
            userDefaults: userDefaults,
            key: boardOuterTintPresetKey
        )
        let tileFaceTintPresetStore = UserDefaultsTileFaceTintPresetStore(
            userDefaults: userDefaults,
            key: tileFaceTintPresetKey
        )
        let boardSubtleTintPresetStore = UserDefaultsBoardSubtleTintPresetStore(
            userDefaults: userDefaults,
            key: boardSubtleTintPresetKey
        )
        let tileEdgeTintPresetStore = UserDefaultsTileEdgeTintPresetStore(
            userDefaults: userDefaults,
            key: tileEdgeTintPresetKey
        )
        let boardEdgeTintPresetStore = UserDefaultsBoardEdgeTintPresetStore(
            userDefaults: userDefaults,
            key: boardEdgeTintPresetKey
        )
        let boardTopTintPresetStore = UserDefaultsBoardTopTintPresetStore(
            userDefaults: userDefaults,
            key: boardTopTintPresetKey
        )
        let tileTopTintPresetStore = UserDefaultsTileTopTintPresetStore(
            userDefaults: userDefaults,
            key: tileTopTintPresetKey
        )
        let boardBottomTintPresetStore = UserDefaultsBoardBottomTintPresetStore(
            userDefaults: userDefaults,
            key: boardBottomTintPresetKey
        )
        let tileBottomTintPresetStore = UserDefaultsTileBottomTintPresetStore(
            userDefaults: userDefaults,
            key: tileBottomTintPresetKey
        )
        let boardLeftTintPresetStore = UserDefaultsBoardLeftTintPresetStore(
            userDefaults: userDefaults,
            key: boardLeftTintPresetKey
        )
        let boardRightTintPresetStore = UserDefaultsBoardRightTintPresetStore(
            userDefaults: userDefaults,
            key: boardRightTintPresetKey
        )
        let tileRightTintPresetStore = UserDefaultsTileRightTintPresetStore(
            userDefaults: userDefaults,
            key: tileRightTintPresetKey
        )
        let tileLeftTintPresetStore = UserDefaultsTileLeftTintPresetStore(
            userDefaults: userDefaults,
            key: tileLeftTintPresetKey
        )
        let boardCenterTintPresetStore = UserDefaultsBoardCenterTintPresetStore(
            userDefaults: userDefaults,
            key: boardCenterTintPresetKey
        )
        let tileCenterTintPresetStore = UserDefaultsTileCenterTintPresetStore(
            userDefaults: userDefaults,
            key: tileCenterTintPresetKey
        )
        let boardInnerTintPresetStore = UserDefaultsBoardInnerTintPresetStore(
            userDefaults: userDefaults,
            key: boardInnerTintPresetKey
        )
        let boardBackTintPresetStore = UserDefaultsBoardBackTintPresetStore(
            userDefaults: userDefaults,
            key: boardBackTintPresetKey
        )
        let tileBackTintPresetStore = UserDefaultsTileBackTintPresetStore(
            userDefaults: userDefaults,
            key: tileBackTintPresetKey
        )
        let boardBaseTintPresetStore = UserDefaultsBoardBaseTintPresetStore(
            userDefaults: userDefaults,
            key: boardBaseTintPresetKey
        )
        let tileBaseTintPresetStore = UserDefaultsTileBaseTintPresetStore(
            userDefaults: userDefaults,
            key: tileBaseTintPresetKey
        )
        let boardSurfaceTintPresetStore = UserDefaultsBoardSurfaceTintPresetStore(
            userDefaults: userDefaults,
            key: boardSurfaceTintPresetKey
        )
        let tileSurfaceTintPresetStore = UserDefaultsTileSurfaceTintPresetStore(
            userDefaults: userDefaults,
            key: tileSurfaceTintPresetKey
        )
        return PuzzleGameAppAssembly(
            gameStore: gameStore,
            settingsStore: settingsStore,
            dailyStatsStore: dailyStatsStore,
            achievementStore: achievementStore,
            statisticsStore: statisticsStore,
            tileMilestoneStore: tileMilestoneStore,
            dailyPlayGoalStore: dailyPlayGoalStore,
            coinWalletStore: coinWalletStore,
            hintQuotaStore: hintQuotaStore,
            powerUpStore: powerUpStore,
            weeklyLeaderboardStore: weeklyLeaderboardStore,
            loginStreakStore: loginStreakStore,
            weeklyQuestStore: weeklyQuestStore,
            boardSkinStore: boardSkinStore,
            soundHapticsProfileStore: soundHapticsProfileStore,
            moveUndoQuotaStore: moveUndoQuotaStore,
            comboStreakStore: comboStreakStore,
            playtimeSessionStore: playtimeSessionStore,
            tilePaletteAccessibilityStore: tilePaletteAccessibilityStore,
            boardSnapshotGalleryStore: boardSnapshotGalleryStore,
            tileLabelContrastStore: tileLabelContrastStore,
            dailyStreakShieldStore: dailyStreakShieldStore,
            moveReplayTimelineStore: moveReplayTimelineStore,
            gameOverInsightStore: gameOverInsightStore,
            swipeSensitivityStore: swipeSensitivityStore,
            quickPauseStore: quickPauseStore,
            tutorialOnboardingStore: tutorialOnboardingStore,
            sessionBookmarkStore: sessionBookmarkStore,
            movePaceStore: movePaceStore,
            focusModeStore: focusModeStore,
            personalBestArchiveStore: personalBestArchiveStore,
            warmupDrillStore: warmupDrillStore,
            cornerAnchorStore: cornerAnchorStore,
            mergeEfficiencyStore: mergeEfficiencyStore,
            tileGoalTargetStore: tileGoalTargetStore,
            restReminderStore: restReminderStore,
            boardPresetFavoritesStore: boardPresetFavoritesStore,
            endlessScoreGoalStore: endlessScoreGoalStore,
            undoStreakStore: undoStreakStore,
            milestoneCelebrationStore: milestoneCelebrationStore,
            tileDiscoveryLogStore: tileDiscoveryLogStore,
            sessionGoalChecklistStore: sessionGoalChecklistStore,
            scoreTargetAlertStore: scoreTargetAlertStore,
            comboBonusBannerStore: comboBonusBannerStore,
            dailyStreakFreezeStore: dailyStreakFreezeStore,
            tileThemeFavoritesStore: tileThemeFavoritesStore,
            milestoneAudioCuePreferencesStore: milestoneAudioCuePreferencesStore,
            boardRotationHintStore: boardRotationHintStore,
            sessionTimerModeStore: sessionTimerModeStore,
            quickRestartGuardStore: quickRestartGuardStore,
            mergeChainGoalStore: mergeChainGoalStore,
            boardContrastPresetStore: boardContrastPresetStore,
            touchTargetSizePreferenceStore: touchTargetSizePreferenceStore,
            scorePopupStyleStore: scorePopupStyleStore,
            autoSaveIntervalPreferenceStore: autoSaveIntervalPreferenceStore,
            keyboardShortcutHintBannerStore: keyboardShortcutHintBannerStore,
            idleReminderBannerStore: idleReminderBannerStore,
            tileSpawnAnimationPresetStore: tileSpawnAnimationPresetStore,
            undoConfirmGuardStore: undoConfirmGuardStore,
            gridLineOpacityPresetStore: gridLineOpacityPresetStore,
            movePreviewHighlightStore: movePreviewHighlightStore,
            cornerBadgeStyleStore: cornerBadgeStyleStore,
            hapticPatternPresetStore: hapticPatternPresetStore,
            highScoreBannerStyleStore: highScoreBannerStyleStore,
            gestureDeadzonePresetStore: gestureDeadzonePresetStore,
            comboGlowStyleStore: comboGlowStyleStore,
            pauseOverlayStyleStore: pauseOverlayStyleStore,
            moveHistoryDensityStore: moveHistoryDensityStore,
            tileShadowDepthStore: tileShadowDepthStore,
            boardPaddingPresetStore: boardPaddingPresetStore,
            tileCornerRadiusPresetStore: tileCornerRadiusPresetStore,
            boardBackgroundTexturePresetStore: boardBackgroundTexturePresetStore,
            moveSoundPitchPresetStore: moveSoundPitchPresetStore,
            tileFontWeightPresetStore: tileFontWeightPresetStore,
            swipeTrailStylePresetStore: swipeTrailStylePresetStore,
            boardGlowFramePresetStore: boardGlowFramePresetStore,
            tilePopEffectPresetStore: tilePopEffectPresetStore,
            victoryConfettiPresetStore: victoryConfettiPresetStore,
            boardGridStylePresetStore: boardGridStylePresetStore,
            scoreMilestoneAlertPresetStore: scoreMilestoneAlertPresetStore,
            turnHintDelayPresetStore: turnHintDelayPresetStore,
            tileLabelFormatPresetStore: tileLabelFormatPresetStore,
            mergeStreakBannerPresetStore: mergeStreakBannerPresetStore,
            gameOverSummaryStylePresetStore: gameOverSummaryStylePresetStore,
            tileShimmerEffectPresetStore: tileShimmerEffectPresetStore,
            boardBorderStylePresetStore: boardBorderStylePresetStore,
            tileElevationShadowPresetStore: tileElevationShadowPresetStore,
            scoreBadgeLayoutPresetStore: scoreBadgeLayoutPresetStore,
            undoButtonPlacementPresetStore: undoButtonPlacementPresetStore,
            moveCounterStylePresetStore: moveCounterStylePresetStore,
            boardPaddingDensityPresetStore: boardPaddingDensityPresetStore,
            boardThemeAccentPresetStore: boardThemeAccentPresetStore,
            boardBackdropBlurPresetStore: boardBackdropBlurPresetStore,
            boardGridGapPresetStore: boardGridGapPresetStore,
            tileSwipeTrailPresetStore: tileSwipeTrailPresetStore,
            tileMergePulsePresetStore: tileMergePulsePresetStore,
            boardCornerStylePresetStore: boardCornerStylePresetStore,
            boardDropShadowPresetStore: boardDropShadowPresetStore,
            boardInnerHighlightPresetStore: boardInnerHighlightPresetStore,
            tileLabelWeightPresetStore: tileLabelWeightPresetStore,
            boardSurfaceTexturePresetStore: boardSurfaceTexturePresetStore,
            boardFrameThicknessPresetStore: boardFrameThicknessPresetStore,
            boardCornerAccentPresetStore: boardCornerAccentPresetStore,
            tileBorderGlowPresetStore: tileBorderGlowPresetStore,
            tileInnerBevelPresetStore: tileInnerBevelPresetStore,
            boardBackdropPatternPresetStore: boardBackdropPatternPresetStore,
            tileCornerGlossPresetStore: tileCornerGlossPresetStore,
            boardOuterRimPresetStore: boardOuterRimPresetStore,
            tileEdgeHighlightPresetStore: tileEdgeHighlightPresetStore,
            boardTintOverlayPresetStore: boardTintOverlayPresetStore,
            tileNumberOutlinePresetStore: tileNumberOutlinePresetStore,
            boardInnerBevelPresetStore: boardInnerBevelPresetStore,
            tileGlossAnglePresetStore: tileGlossAnglePresetStore,
            boardCornerGlowPresetStore: boardCornerGlowPresetStore,
            tileCornerShadePresetStore: tileCornerShadePresetStore,
            boardFrameGlowPresetStore: boardFrameGlowPresetStore,
            tileDropShadowPresetStore: tileDropShadowPresetStore,
            boardOuterGlowPresetStore: boardOuterGlowPresetStore,
            tileCornerHighlightPresetStore: tileCornerHighlightPresetStore,
            tileCornerBorderPresetStore: tileCornerBorderPresetStore,
            boardEdgeGlowPresetStore: boardEdgeGlowPresetStore,
            tileRimLightPresetStore: tileRimLightPresetStore,
            boardShadowDepthPresetStore: boardShadowDepthPresetStore,
            tileSpecularSheenPresetStore: tileSpecularSheenPresetStore,
            boardMatteFinishPresetStore: boardMatteFinishPresetStore,
            tileInnerShadowPresetStore: tileInnerShadowPresetStore,
            boardCornerBevelPresetStore: boardCornerBevelPresetStore,
            boardSurfaceGrainPresetStore: boardSurfaceGrainPresetStore,
            tileDropBouncePresetStore: tileDropBouncePresetStore,
            tileBevelEdgePresetStore: tileBevelEdgePresetStore,
            boardAmbientGlowPresetStore: boardAmbientGlowPresetStore,
            tileHighlightRingPresetStore: tileHighlightRingPresetStore,
            boardEdgeTrimPresetStore: boardEdgeTrimPresetStore,
            boardPanelTintPresetStore: boardPanelTintPresetStore,
            tileAccentFramePresetStore: tileAccentFramePresetStore,
            boardDepthRimPresetStore: boardDepthRimPresetStore,
            boardVignetteEdgePresetStore: boardVignetteEdgePresetStore,
            tileFrostTintPresetStore: tileFrostTintPresetStore,
            boardInlayLinePresetStore: boardInlayLinePresetStore,
            tileOuterGlowPresetStore: tileOuterGlowPresetStore,
            boardOuterShadowPresetStore: boardOuterShadowPresetStore,
            tileSatinSheenPresetStore: tileSatinSheenPresetStore,
            boardInnerFramePresetStore: boardInnerFramePresetStore,
            tileInnerGlowPresetStore: tileInnerGlowPresetStore,
            boardSurfaceSheenPresetStore: boardSurfaceSheenPresetStore,
            tileMatteFinishPresetStore: tileMatteFinishPresetStore,
            boardRimGlowPresetStore: boardRimGlowPresetStore,
            tileEdgeGlintPresetStore: tileEdgeGlintPresetStore,
            boardOuterBevelPresetStore: boardOuterBevelPresetStore,
            tileCornerTintPresetStore: tileCornerTintPresetStore,
            boardSoftBorderPresetStore: boardSoftBorderPresetStore,
            tileFaceGrainPresetStore: tileFaceGrainPresetStore,
            boardEdgeShadowPresetStore: boardEdgeShadowPresetStore,
            tileSubtleRimPresetStore: tileSubtleRimPresetStore,
            boardAccentGlowPresetStore: boardAccentGlowPresetStore,
            boardMatBorderPresetStore: boardMatBorderPresetStore,
            tileEdgeFadePresetStore: tileEdgeFadePresetStore,
            boardInsetGlowPresetStore: boardInsetGlowPresetStore,
            tileSurfaceHaloPresetStore: tileSurfaceHaloPresetStore,
            tileSoftGlowPresetStore: tileSoftGlowPresetStore,
            tileTopSheenPresetStore: tileTopSheenPresetStore,
            boardEdgeSheenPresetStore: boardEdgeSheenPresetStore,
            tileInnerTintPresetStore: tileInnerTintPresetStore,
            boardOuterTintPresetStore: boardOuterTintPresetStore,
            tileFaceTintPresetStore: tileFaceTintPresetStore,
            boardSubtleTintPresetStore: boardSubtleTintPresetStore,
            tileEdgeTintPresetStore: tileEdgeTintPresetStore,
            boardEdgeTintPresetStore: boardEdgeTintPresetStore,
            boardTopTintPresetStore: boardTopTintPresetStore,
            tileTopTintPresetStore: tileTopTintPresetStore,
            boardBottomTintPresetStore: boardBottomTintPresetStore,
            tileBottomTintPresetStore: tileBottomTintPresetStore,
            boardLeftTintPresetStore: boardLeftTintPresetStore,
            boardRightTintPresetStore: boardRightTintPresetStore,
            tileRightTintPresetStore: tileRightTintPresetStore,
            tileLeftTintPresetStore: tileLeftTintPresetStore,
            boardCenterTintPresetStore: boardCenterTintPresetStore,
            tileCenterTintPresetStore: tileCenterTintPresetStore,
            boardInnerTintPresetStore: boardInnerTintPresetStore,
            boardBackTintPresetStore: boardBackTintPresetStore,
            tileBackTintPresetStore: tileBackTintPresetStore,
            boardBaseTintPresetStore: boardBaseTintPresetStore,
            tileBaseTintPresetStore: tileBaseTintPresetStore,
            boardSurfaceTintPresetStore: boardSurfaceTintPresetStore,
            tileSurfaceTintPresetStore: tileSurfaceTintPresetStore,
            defaultSize: defaultSize,
            generator: generator,
            onSound: onSound,
            onHaptic: onHaptic
        )
    }

    public var isMoveHintVisible: Bool {
        settingsViewModel.settings.showMoveHints
    }

    public var currentBoardSummary: GameBoardSummary {
        gameViewModel.currentBoardSummary
    }

    public var isBoardEmpty: Bool {
        gameViewModel.isBoardEmpty
    }

    public var isBoardFull: Bool {
        gameViewModel.isBoardFull
    }

    public var boardFillRatio: Double {
        gameViewModel.boardFillRatio
    }

    public var boardOccupiedCells: Int {
        gameViewModel.boardOccupiedCells
    }

    public var boardEmptyCells: Int {
        gameViewModel.boardEmptyCells
    }

    public var boardTotalCells: Int {
        gameViewModel.boardTotalCells
    }

    public var boardHighestTile: Int {
        gameViewModel.boardHighestTile
    }

    public var boardHasMergeableMove: Bool {
        gameViewModel.boardHasMergeableMove
    }

    public var boardFillPercentage: Int {
        gameViewModel.boardFillPercentage
    }

    public var boardAccessibilityDescription: String {
        gameViewModel.boardAccessibilityDescription
    }

    public var boardSize: Int {
        gameViewModel.boardSize
    }

    public var boardScore: Int {
        gameViewModel.boardScore
    }

    public var boardStatus: GameStatus {
        gameViewModel.boardStatus
    }

    public var isBoardPlaying: Bool {
        gameViewModel.isBoardPlaying
    }

    public var isBoardWon: Bool {
        gameViewModel.isBoardWon
    }

    public var isBoardLost: Bool {
        gameViewModel.isBoardLost
    }

    public var boardSummaryAccessibilityLabel: String {
        currentBoardSummary.accessibilityDescription
    }

    public func mergeScore(for direction: MoveDirection) -> Int {
        gameViewModel.mergeScore(for: direction)
    }

    public var suggestedMoveDirection: MoveDirection? {
        gameViewModel.suggestedMoveDirection
    }

    public var suggestedMoveMergeScore: Int {
        gameViewModel.suggestedMoveMergeScore
    }

    public var hasMergeableSuggestedMove: Bool {
        gameViewModel.hasMergeableSuggestedMove
    }

    public var moveHintAccessibilityLabel: String {
        makeScreen().moveHintAccessibilityLabel
    }

    public var moveHintButtonAccessibilityHint: String {
        makeScreen().moveHintButtonAccessibilityHint
    }

    public func triggerSuggestedMove() {
        makeScreen().triggerSuggestedMove()
    }

    public func toggleMoveHints() {
        settingsViewModel.toggleMoveHints()
    }

    public var achievementSnapshot: PlayerAchievementSnapshot {
        gameViewModel.achievementSnapshot
    }

    public var statisticsSnapshot: GameStatisticsSnapshot {
        gameViewModel.statisticsSnapshot
    }

    public var achievementSummaryText: String {
        gameViewModel.achievementSummaryText
    }

    public var statisticsSummaryText: String {
        gameViewModel.statisticsSummaryText
    }

    public func resetAchievements() {
        gameViewModel.resetAchievements()
    }

    public func resetGameStatistics() {
        gameViewModel.resetGameStatistics()
    }

    public var tileMilestoneSnapshot: TileMilestoneSnapshot? {
        gameViewModel.milestoneSnapshot
    }

    public var tileMilestoneUnlockNotice: TileMilestoneUnlockNotice? {
        gameViewModel.milestoneUnlockNotice
    }

    public var lastTileMilestoneStoreError: TileMilestoneStoreError? {
        gameViewModel.lastMilestoneStoreError
    }

    public var tileMilestoneSummaryText: String {
        let reached = tileMilestoneSnapshot?.reachedCount ?? 0
        let total = tileMilestoneSnapshot?.totalCount ?? TileMilestoneID.allCases.count
        return "\(reached)/\(total) Tile Milestones Reached"
    }

    public func dismissTileMilestoneUnlockNotice() {
        gameViewModel.dismissMilestoneUnlockNotice()
    }

    public func resetTileMilestones() {
        gameViewModel.resetTileMilestones()
    }

    public var dailyPlayGoalSnapshot: DailyPlayGoalSnapshot? {
        gameViewModel.dailyPlayGoalSnapshot
    }

    public var lastDailyPlayGoalStoreError: DailyPlayGoalStoreError? {
        gameViewModel.lastDailyPlayGoalStoreError
    }

    public var dailyPlayGoalSummaryText: String {
        guard let goal = dailyPlayGoalSnapshot else {
            return "Daily Goal Unavailable"
        }
        let percentage = Int((min(1.0, max(0.0, goal.completionRatio)) * 100.0).rounded())
        return goal.currentDay.isCompleted
            ? "Daily Goal Complete (\(goal.currentStreak)d streak)"
            : "Daily Goal \(percentage)% (\(goal.currentStreak)d streak)"
    }

    public func resetDailyPlayGoal() {
        gameViewModel.resetDailyPlayGoal()
    }

    public var coinWalletSnapshot: CoinWalletSnapshot? {
        gameViewModel.coinWalletSnapshot
    }

    public var lastCoinWalletError: CoinWalletError? {
        gameViewModel.lastCoinWalletError
    }

    public func resetCoinWallet() {
        gameViewModel.resetCoinWallet()
    }

    public var hintQuotaSnapshot: HintQuotaSnapshot? {
        gameViewModel.hintQuotaSnapshot
    }

    public var lastHintQuotaError: HintQuotaError? {
        gameViewModel.lastHintQuotaError
    }

    public func resetHintQuota() {
        gameViewModel.resetHintQuota()
    }

    public var powerUpSnapshot: BoardPowerUpInventorySnapshot? {
        gameViewModel.powerUpSnapshot
    }

    public var lastPowerUpStoreError: BoardPowerUpStoreError? {
        gameViewModel.lastPowerUpStoreError
    }

    public var lastPowerUpUsageError: BoardPowerUpUsageError? {
        gameViewModel.lastPowerUpUsageError
    }

    public func resetPowerUps() {
        gameViewModel.resetPowerUps()
    }

    public var weeklyLeaderboardSnapshot: WeeklyLeaderboardSnapshot? {
        gameViewModel.weeklyLeaderboardSnapshot
    }

    public var lastWeeklyLeaderboardStoreError: WeeklyLeaderboardStoreError? {
        gameViewModel.lastWeeklyLeaderboardStoreError
    }

    public func resetWeeklyLeaderboard() {
        gameViewModel.resetWeeklyLeaderboard()
    }

    public var loginStreakSnapshot: LoginStreakRewardSnapshot? {
        gameViewModel.loginStreakSnapshot
    }

    public var lastLoginStreakError: LoginStreakRewardError? {
        gameViewModel.lastLoginStreakError
    }

    @discardableResult
    public func claimLoginStreakReward(on date: Date = Date()) -> LoginStreakRewardTier? {
        gameViewModel.claimLoginStreakReward(on: date)
    }

    public func resetLoginStreak() {
        gameViewModel.resetLoginStreak()
    }

    public var weeklyQuestSnapshot: WeeklyQuestSnapshot? {
        gameViewModel.weeklyQuestSnapshot
    }

    public var lastWeeklyQuestError: WeeklyQuestError? {
        gameViewModel.lastWeeklyQuestError
    }

    @discardableResult
    public func claimWeeklyQuestReward(questID: String, on date: Date = Date()) -> Int? {
        gameViewModel.claimWeeklyQuestReward(questID: questID, on: date)
    }

    public func resetWeeklyQuests(referenceDate: Date = Date()) {
        gameViewModel.resetWeeklyQuests(referenceDate: referenceDate)
    }

    public var boardSkinSnapshot: BoardSkinUnlockSnapshot? {
        gameViewModel.boardSkinSnapshot
    }

    public var lastBoardSkinError: BoardSkinUnlockError? {
        gameViewModel.lastBoardSkinError
    }

    @discardableResult
    public func unlockBoardSkin(_ skin: BoardSkinID, at date: Date = Date()) -> Bool {
        gameViewModel.unlockBoardSkin(skin, at: date)
    }

    @discardableResult
    public func selectBoardSkin(_ skin: BoardSkinID) -> Bool {
        gameViewModel.selectBoardSkin(skin)
    }

    public func resetBoardSkins() {
        gameViewModel.resetBoardSkins()
    }

    public var soundHapticsProfileSnapshot: SoundAndHapticsProfileSnapshot? {
        gameViewModel.soundHapticsProfileSnapshot
    }

    public var lastSoundHapticsProfileError: SoundAndHapticsProfileError? {
        gameViewModel.lastSoundHapticsProfileError
    }

    public func selectFeedbackPreset(_ preset: FeedbackProfilePreset) {
        gameViewModel.selectFeedbackPreset(preset)
    }

    public func toggleFeedbackMute() {
        gameViewModel.toggleFeedbackMute()
    }

    public func resetSoundAndHapticsProfile(to preset: FeedbackProfilePreset = .classic) {
        gameViewModel.resetSoundAndHapticsProfile(to: preset)
    }

    public var moveUndoQuotaSnapshot: MoveUndoQuotaSnapshot? {
        gameViewModel.moveUndoQuotaSnapshot
    }

    public var lastMoveUndoQuotaError: MoveUndoQuotaError? {
        gameViewModel.lastMoveUndoQuotaError
    }

    @discardableResult
    public func consumeUndoCharge() -> Bool {
        gameViewModel.consumeUndoCharge()
    }

    public func grantBonusUndoCharges(_ count: Int) {
        gameViewModel.grantBonusUndoCharges(count)
    }

    public func resetMoveUndoQuota() {
        gameViewModel.resetMoveUndoQuota()
    }

    public var comboStreakSnapshot: ComboStreakSnapshot? {
        gameViewModel.comboStreakSnapshot
    }

    public var lastComboStreakError: ComboStreakError? {
        gameViewModel.lastComboStreakError
    }

    @discardableResult
    public func recordComboStreak(_ comboCount: Int) -> Bool {
        gameViewModel.recordComboStreak(comboCount)
    }

    public func resetComboStreak() {
        gameViewModel.resetComboStreak()
    }

    public var playtimeSessionSnapshot: PlaytimeSessionSnapshot? {
        gameViewModel.playtimeSessionSnapshot
    }

    public var lastPlaytimeSessionError: PlaytimeSessionError? {
        gameViewModel.lastPlaytimeSessionError
    }

    public func startPlaytimeSession(at date: Date = Date()) {
        gameViewModel.startPlaytimeSession(at: date)
    }

    @discardableResult
    public func endPlaytimeSession(at date: Date = Date()) -> Int? {
        gameViewModel.endPlaytimeSession(at: date)
    }

    public func resetPlaytimeSession(referenceDate: Date = Date()) {
        gameViewModel.resetPlaytimeSession(referenceDate: referenceDate)
    }

    public var tilePaletteAccessibilitySnapshot: TilePaletteAccessibilitySnapshot? {
        gameViewModel.tilePaletteAccessibilitySnapshot
    }

    public var lastTilePaletteAccessibilityError: TilePaletteAccessibilityError? {
        gameViewModel.lastTilePaletteAccessibilityError
    }

    public func selectTilePaletteMode(_ mode: TilePaletteMode) {
        gameViewModel.selectTilePaletteMode(mode)
    }

    public func toggleBoldTileLabels() {
        gameViewModel.toggleBoldTileLabels()
    }

    public func toggleReducedTileMotion() {
        gameViewModel.toggleReducedTileMotion()
    }

    public func resetTilePaletteAccessibility() {
        gameViewModel.resetTilePaletteAccessibility()
    }

    public var boardSnapshotGallerySnapshot: BoardSnapshotGallerySnapshot? {
        gameViewModel.boardSnapshotGallerySnapshot
    }

    public var lastBoardSnapshotGalleryError: BoardSnapshotGalleryError? {
        gameViewModel.lastBoardSnapshotGalleryError
    }

    public func recordBoardSnapshot(_ record: BoardSnapshotRecord) {
        gameViewModel.recordBoardSnapshot(record)
    }

    public func resetBoardSnapshotGallery() {
        gameViewModel.resetBoardSnapshotGallery()
    }

    public var tileLabelContrastPreference: TileLabelContrastPreference? {
        gameViewModel.tileLabelContrastPreference
    }

    public var lastTileLabelContrastError: TileLabelContrastError? {
        gameViewModel.lastTileLabelContrastError
    }

    public func selectTileContrastStandard(_ standard: TileContrastStandard) {
        gameViewModel.selectTileContrastStandard(standard)
    }

    public func toggleTileContrastAutoBoost() {
        gameViewModel.toggleTileContrastAutoBoost()
    }

    public func resetTileLabelContrast() {
        gameViewModel.resetTileLabelContrast()
    }

    public var dailyStreakShieldSnapshot: DailyStreakShieldSnapshot? {
        gameViewModel.dailyStreakShieldSnapshot
    }

    public var lastDailyStreakShieldError: DailyStreakShieldError? {
        gameViewModel.lastDailyStreakShieldError
    }

    @discardableResult
    public func earnDailyStreakShield() -> Bool {
        gameViewModel.earnDailyStreakShield()
    }

    @discardableResult
    public func useDailyStreakShield(for dateKey: String) -> Bool {
        gameViewModel.useDailyStreakShield(for: dateKey)
    }

    public func resetDailyStreakShield() {
        gameViewModel.resetDailyStreakShield()
    }

    public var moveReplayTimelineSnapshot: MoveReplayTimelineSnapshot? {
        gameViewModel.moveReplayTimelineSnapshot
    }

    public var lastMoveReplayTimelineError: MoveReplayTimelineError? {
        gameViewModel.lastMoveReplayTimelineError
    }

    public func appendReplayStep(direction: MoveDirection, scoreDelta: Int) {
        gameViewModel.appendReplayStep(direction: direction, scoreDelta: scoreDelta)
    }

    public func stepReplayBackward() {
        gameViewModel.stepReplayBackward()
    }

    public func stepReplayForward() {
        gameViewModel.stepReplayForward()
    }

    public func toggleReplayPlayback() {
        gameViewModel.toggleReplayPlayback()
    }

    public func resetMoveReplayTimeline() {
        gameViewModel.resetMoveReplayTimeline()
    }

    public var gameOverInsightSnapshot: GameOverInsightSnapshot? {
        gameViewModel.gameOverInsightSnapshot
    }

    public var lastGameOverInsightError: GameOverInsightError? {
        gameViewModel.lastGameOverInsightError
    }

    public func recordGameOverInsight(score: Int, highestTile: Int, totalMerges: Int) {
        gameViewModel.recordGameOverInsight(score: score, highestTile: highestTile, totalMerges: totalMerges)
    }

    public func resetGameOverInsights() {
        gameViewModel.resetGameOverInsights()
    }

    public var swipeSensitivitySnapshot: SwipeSensitivitySnapshot? {
        gameViewModel.swipeSensitivitySnapshot
    }

    public var lastSwipeSensitivityError: SwipeSensitivityError? {
        gameViewModel.lastSwipeSensitivityError
    }

    public func selectSwipeSensitivityPreset(_ preset: SwipeSensitivityPreset) {
        gameViewModel.selectSwipeSensitivityPreset(preset)
    }

    public func setSwipeMinimumDistance(_ distance: Double) {
        gameViewModel.setSwipeMinimumDistance(distance)
    }

    public func toggleSwipeDiagonalTolerance() {
        gameViewModel.toggleSwipeDiagonalTolerance()
    }

    public func resetSwipeSensitivity() {
        gameViewModel.resetSwipeSensitivity()
    }

    public var quickPauseSnapshot: QuickPauseResumeSnapshot? {
        gameViewModel.quickPauseSnapshot
    }

    public var lastQuickPauseError: QuickPauseResumeError? {
        gameViewModel.lastQuickPauseError
    }

    @discardableResult
    public func pauseGame(reason: GamePauseReason = .userRequested, at date: Date = Date()) -> Bool {
        gameViewModel.pauseGame(reason: reason, at: date)
    }

    @discardableResult
    public func resumeGame(at date: Date = Date()) -> Int? {
        gameViewModel.resumeGame(at: date)
    }

    public func resetQuickPause() {
        gameViewModel.resetQuickPause()
    }

    public var tutorialOnboardingSnapshot: TutorialOnboardingSnapshot? {
        gameViewModel.tutorialOnboardingSnapshot
    }

    public var lastTutorialOnboardingError: TutorialOnboardingError? {
        gameViewModel.lastTutorialOnboardingError
    }

    @discardableResult
    public func completeTutorialStep(_ step: TutorialOnboardingStep) -> Bool {
        gameViewModel.completeTutorialStep(step)
    }

    public func skipTutorialOnboarding() {
        gameViewModel.skipTutorialOnboarding()
    }

    public func restartTutorialOnboarding() {
        gameViewModel.restartTutorialOnboarding()
    }

    public var sessionBookmarkSnapshot: SessionBookmarkSnapshot? {
        gameViewModel.sessionBookmarkSnapshot
    }

    public var lastSessionBookmarkError: SessionBookmarkError? {
        gameViewModel.lastSessionBookmarkError
    }

    @discardableResult
    public func addSessionBookmark(label: String, score: Int, highestTile: Int, boardSize: Int, savedAt: Date = Date()) -> Bool {
        gameViewModel.addSessionBookmark(label: label, score: score, highestTile: highestTile, boardSize: boardSize, savedAt: savedAt)
    }

    public func resetSessionBookmarks() {
        gameViewModel.resetSessionBookmarks()
    }

    public var movePaceSnapshot: MovePaceSnapshot? {
        gameViewModel.movePaceSnapshot
    }

    public var lastMovePaceError: MovePaceError? {
        gameViewModel.lastMovePaceError
    }

    @discardableResult
    public func recordMovePaceSession(moves: Int, durationSeconds: Double) -> Bool {
        gameViewModel.recordMovePaceSession(moves: moves, durationSeconds: durationSeconds)
    }

    public func resetMovePace() {
        gameViewModel.resetMovePace()
    }

    public var focusModeSnapshot: FocusModeSnapshot? {
        gameViewModel.focusModeSnapshot
    }

    public var lastFocusModeError: FocusModeError? {
        gameViewModel.lastFocusModeError
    }

    @discardableResult
    public func selectFocusModePreset(_ preset: FocusModePreset) -> Bool {
        gameViewModel.selectFocusModePreset(preset)
    }

    public func resetFocusMode() {
        gameViewModel.resetFocusMode()
    }

    public var personalBestArchiveSnapshot: PersonalBestArchiveSnapshot? {
        gameViewModel.personalBestArchiveSnapshot
    }

    public var lastPersonalBestArchiveError: PersonalBestArchiveError? {
        gameViewModel.lastPersonalBestArchiveError
    }

    @discardableResult
    public func recordPersonalBestRun(boardSize: Int, score: Int, highestTile: Int, achievedAt: Date = Date()) -> Bool {
        gameViewModel.recordPersonalBestRun(boardSize: boardSize, score: score, highestTile: highestTile, achievedAt: achievedAt)
    }

    public func resetPersonalBestArchive() {
        gameViewModel.resetPersonalBestArchive()
    }

    public var warmupDrillSnapshot: WarmupDrillSnapshot? {
        gameViewModel.warmupDrillSnapshot
    }

    public var lastWarmupDrillError: WarmupDrillError? {
        gameViewModel.lastWarmupDrillError
    }

    @discardableResult
    public func completeWarmupDrillStep(_ step: WarmupDrillStep, dateIdentifier: String) -> Bool {
        gameViewModel.completeWarmupDrillStep(step, dateIdentifier: dateIdentifier)
    }

    public func resetWarmupDrill() {
        gameViewModel.resetWarmupDrill()
    }

    public var cornerAnchorSnapshot: CornerAnchorSnapshot? {
        gameViewModel.cornerAnchorSnapshot
    }

    public var lastCornerAnchorError: CornerAnchorError? {
        gameViewModel.lastCornerAnchorError
    }

    @discardableResult
    public func selectPreferredCornerAnchor(_ corner: BoardCornerAnchor) -> Bool {
        gameViewModel.selectPreferredCornerAnchor(corner)
    }

    @discardableResult
    public func recordCornerAnchorCheck(isHighestTileAnchored: Bool) -> Bool {
        gameViewModel.recordCornerAnchorCheck(isHighestTileAnchored: isHighestTileAnchored)
    }

    public func resetCornerAnchor() {
        gameViewModel.resetCornerAnchor()
    }

    public var mergeEfficiencySnapshot: MergeEfficiencySnapshot? {
        gameViewModel.mergeEfficiencySnapshot
    }

    public var lastMergeEfficiencyError: MergeEfficiencyError? {
        gameViewModel.lastMergeEfficiencyError
    }

    @discardableResult
    public func recordMergeEfficiencyRun(moves: Int, scoreGained: Int) -> Bool {
        gameViewModel.recordMergeEfficiencyRun(moves: moves, scoreGained: scoreGained)
    }

    public func resetMergeEfficiency() {
        gameViewModel.resetMergeEfficiency()
    }

    public var tileGoalTargetSnapshot: TileGoalTargetSnapshot? {
        gameViewModel.tileGoalTargetSnapshot
    }

    public var lastTileGoalTargetError: TileGoalTargetError? {
        gameViewModel.lastTileGoalTargetError
    }

    @discardableResult
    public func selectTileGoalTarget(_ target: TileGoalOption) -> Bool {
        gameViewModel.selectTileGoalTarget(target)
    }

    @discardableResult
    public func recordTileGoalReachedTile(_ tileValue: Int) -> Bool {
        gameViewModel.recordTileGoalReachedTile(tileValue)
    }

    public func resetTileGoalTarget() {
        gameViewModel.resetTileGoalTarget()
    }

    public var restReminderSnapshot: RestReminderSnapshot? {
        gameViewModel.restReminderSnapshot
    }

    public var lastRestReminderError: RestReminderError? {
        gameViewModel.lastRestReminderError
    }

    @discardableResult
    public func setRestReminderEnabled(_ enabled: Bool) -> Bool {
        gameViewModel.setRestReminderEnabled(enabled)
    }

    @discardableResult
    public func selectRestReminderInterval(_ interval: RestReminderInterval) -> Bool {
        gameViewModel.selectRestReminderInterval(interval)
    }

    @discardableResult
    public func recordRestReminderPlayDuration(_ seconds: Double) -> Bool {
        gameViewModel.recordRestReminderPlayDuration(seconds)
    }

    @discardableResult
    public func acknowledgeRestReminderBreak() -> Bool {
        gameViewModel.acknowledgeRestReminderBreak()
    }

    public func resetRestReminder() {
        gameViewModel.resetRestReminder()
    }

    public var boardPresetFavoritesSnapshot: BoardPresetFavoritesSnapshot? {
        gameViewModel.boardPresetFavoritesSnapshot
    }

    public var lastBoardPresetFavoritesError: BoardPresetFavoritesError? {
        gameViewModel.lastBoardPresetFavoritesError
    }

    @discardableResult
    public func addBoardPresetFavorite(
        name: String,
        boardSize: Int,
        focusPreset: FocusModePreset = .standard
    ) -> Bool {
        gameViewModel.addBoardPresetFavorite(name: name, boardSize: boardSize, focusPreset: focusPreset)
    }

    @discardableResult
    public func removeBoardPresetFavorite(id: String) -> Bool {
        gameViewModel.removeBoardPresetFavorite(id: id)
    }

    public func resetBoardPresetFavorites() {
        gameViewModel.resetBoardPresetFavorites()
    }

    public var endlessScoreGoalSnapshot: EndlessScoreGoalSnapshot? {
        gameViewModel.endlessScoreGoalSnapshot
    }

    public var lastEndlessScoreGoalError: EndlessScoreGoalError? {
        gameViewModel.lastEndlessScoreGoalError
    }

    @discardableResult
    public func selectEndlessScoreGoalTarget(_ target: EndlessScoreTarget) -> Bool {
        gameViewModel.selectEndlessScoreGoalTarget(target)
    }

    @discardableResult
    public func recordEndlessScoreGoal(_ score: Int) -> Bool {
        gameViewModel.recordEndlessScoreGoal(score)
    }

    public func resetEndlessScoreGoal() {
        gameViewModel.resetEndlessScoreGoal()
    }

    public var undoStreakSnapshot: UndoStreakSnapshot? {
        gameViewModel.undoStreakSnapshot
    }

    public var lastUndoStreakError: UndoStreakError? {
        gameViewModel.lastUndoStreakError
    }

    public func resetUndoStreak() {
        gameViewModel.resetUndoStreak()
    }

    public var milestoneCelebrationSnapshot: MilestoneCelebrationSnapshot? {
        gameViewModel.milestoneCelebrationSnapshot
    }

    public var lastMilestoneCelebrationError: MilestoneCelebrationError? {
        gameViewModel.lastMilestoneCelebrationError
    }

    @discardableResult
    public func dismissMilestoneCelebration() -> Bool {
        gameViewModel.dismissMilestoneCelebration()
    }

    public func resetMilestoneCelebration() {
        gameViewModel.resetMilestoneCelebration()
    }

    public var tileDiscoveryLogSnapshot: TileDiscoveryLogSnapshot? {
        gameViewModel.tileDiscoveryLogSnapshot
    }

    public var lastTileDiscoveryLogError: TileDiscoveryLogError? {
        gameViewModel.lastTileDiscoveryLogError
    }

    public func resetTileDiscoveryLog() {
        gameViewModel.resetTileDiscoveryLog()
    }

    public var sessionGoalChecklistSnapshot: SessionGoalChecklistSnapshot? {
        gameViewModel.sessionGoalChecklistSnapshot
    }

    public var lastSessionGoalChecklistError: SessionGoalChecklistError? {
        gameViewModel.lastSessionGoalChecklistError
    }

    public func resetSessionGoalChecklist() {
        gameViewModel.resetSessionGoalChecklist()
    }

    public var scoreTargetAlertSnapshot: ScoreTargetAlertSnapshot? {
        gameViewModel.scoreTargetAlertSnapshot
    }

    public var lastScoreTargetAlertError: ScoreTargetAlertError? {
        gameViewModel.lastScoreTargetAlertError
    }

    @discardableResult
    public func setScoreTarget(_ newTarget: Int) -> Bool {
        gameViewModel.setScoreTarget(newTarget)
    }

    @discardableResult
    public func dismissScoreTargetAlert() -> Bool {
        gameViewModel.dismissScoreTargetAlert()
    }

    public func resetScoreTargetAlert() {
        gameViewModel.resetScoreTargetAlert()
    }

    public var comboBonusBannerSnapshot: ComboBonusBannerSnapshot? {
        gameViewModel.comboBonusBannerSnapshot
    }

    public var lastComboBonusBannerError: ComboBonusBannerError? {
        gameViewModel.lastComboBonusBannerError
    }

    @discardableResult
    public func dismissComboBonusBanner() -> Bool {
        gameViewModel.dismissComboBonusBanner()
    }

    public func resetComboBonusBanner() {
        gameViewModel.resetComboBonusBanner()
    }

    public var dailyStreakFreezeSnapshot: DailyStreakFreezeSnapshot? {
        gameViewModel.dailyStreakFreezeSnapshot
    }

    public var lastDailyStreakFreezeError: DailyStreakFreezeError? {
        gameViewModel.lastDailyStreakFreezeError
    }

    @discardableResult
    public func applyDailyStreakFreeze(dateKey: String) -> Bool {
        gameViewModel.applyDailyStreakFreeze(dateKey: dateKey)
    }

    @discardableResult
    public func grantDailyStreakFreezeCharge() -> Bool {
        gameViewModel.grantDailyStreakFreezeCharge()
    }

    public func resetDailyStreakFreeze() {
        gameViewModel.resetDailyStreakFreeze()
    }

    public var tileThemeFavoritesSnapshot: TileThemeFavoritesSnapshot? {
        gameViewModel.tileThemeFavoritesSnapshot
    }

    public var lastTileThemeFavoritesError: TileThemeFavoritesError? {
        gameViewModel.lastTileThemeFavoritesError
    }

    @discardableResult
    public func toggleFavoriteTileTheme(_ themeID: String) -> Bool {
        gameViewModel.toggleFavoriteTileTheme(themeID)
    }

    @discardableResult
    public func pinFavoriteTileTheme(_ themeID: String) -> Bool {
        gameViewModel.pinFavoriteTileTheme(themeID)
    }

    public func resetTileThemeFavorites() {
        gameViewModel.resetTileThemeFavorites()
    }

    public var milestoneAudioCuePreferencesSnapshot: MilestoneAudioCuePreferencesSnapshot? {
        gameViewModel.milestoneAudioCuePreferencesSnapshot
    }

    public var lastMilestoneAudioCuePreferencesError: MilestoneAudioCuePreferencesError? {
        gameViewModel.lastMilestoneAudioCuePreferencesError
    }

    @discardableResult
    public func setMilestoneAudioCueEnabled(_ isEnabled: Bool) -> Bool {
        gameViewModel.setMilestoneAudioCueEnabled(isEnabled)
    }

    @discardableResult
    public func selectMilestoneAudioCueStyle(_ style: MilestoneAudioCueStyle) -> Bool {
        gameViewModel.selectMilestoneAudioCueStyle(style)
    }

    @discardableResult
    public func setMilestoneAudioCueMinimumTile(_ tileValue: Int) -> Bool {
        gameViewModel.setMilestoneAudioCueMinimumTile(tileValue)
    }

    public func resetMilestoneAudioCuePreferences() {
        gameViewModel.resetMilestoneAudioCuePreferences()
    }

    public var boardRotationHintSnapshot: BoardRotationHintSnapshot? {
        gameViewModel.boardRotationHintSnapshot
    }

    public var lastBoardRotationHintError: BoardRotationHintError? {
        gameViewModel.lastBoardRotationHintError
    }

    @discardableResult
    public func setBoardRotationHintEnabled(_ isEnabled: Bool) -> Bool {
        gameViewModel.setBoardRotationHintEnabled(isEnabled)
    }

    @discardableResult
    public func showBoardRotationHint(direction: BoardRotationDirection? = nil) -> Bool {
        gameViewModel.showBoardRotationHint(direction: direction)
    }

    @discardableResult
    public func dismissBoardRotationHint() -> Bool {
        gameViewModel.dismissBoardRotationHint()
    }

    @discardableResult
    public func selectBoardRotationHintDirection(_ direction: BoardRotationDirection) -> Bool {
        gameViewModel.selectBoardRotationHintDirection(direction)
    }

    public func resetBoardRotationHint() {
        gameViewModel.resetBoardRotationHint()
    }

    public var sessionTimerModeSnapshot: SessionTimerModeSnapshot? {
        gameViewModel.sessionTimerModeSnapshot
    }

    public var lastSessionTimerModeError: SessionTimerModeError? {
        gameViewModel.lastSessionTimerModeError
    }

    @discardableResult
    public func selectSessionTimerStyle(_ style: SessionTimerStyle) -> Bool {
        gameViewModel.selectSessionTimerStyle(style)
    }

    @discardableResult
    public func setSessionTimerCountdownMinutes(_ minutes: Int) -> Bool {
        gameViewModel.setSessionTimerCountdownMinutes(minutes)
    }

    @discardableResult
    public func setSessionTimerShowSeconds(_ showSeconds: Bool) -> Bool {
        gameViewModel.setSessionTimerShowSeconds(showSeconds)
    }

    public func resetSessionTimerMode() {
        gameViewModel.resetSessionTimerMode()
    }

    public var quickRestartGuardSnapshot: QuickRestartGuardSnapshot? {
        gameViewModel.quickRestartGuardSnapshot
    }

    public var lastQuickRestartGuardError: QuickRestartGuardError? {
        gameViewModel.lastQuickRestartGuardError
    }

    @discardableResult
    public func setQuickRestartGuardEnabled(_ isEnabled: Bool) -> Bool {
        gameViewModel.setQuickRestartGuardEnabled(isEnabled)
    }

    @discardableResult
    public func setQuickRestartGuardMinimumScoreThreshold(_ threshold: Int) -> Bool {
        gameViewModel.setQuickRestartGuardMinimumScoreThreshold(threshold)
    }

    @discardableResult
    public func recordPreventedQuickRestart() -> Bool {
        gameViewModel.recordPreventedQuickRestart()
    }

    public func resetQuickRestartGuard() {
        gameViewModel.resetQuickRestartGuard()
    }

    public var mergeChainGoalSnapshot: MergeChainGoalSnapshot? {
        gameViewModel.mergeChainGoalSnapshot
    }

    public var lastMergeChainGoalError: MergeChainGoalError? {
        gameViewModel.lastMergeChainGoalError
    }

    @discardableResult
    public func setMergeChainGoalEnabled(_ isEnabled: Bool) -> Bool {
        gameViewModel.setMergeChainGoalEnabled(isEnabled)
    }

    @discardableResult
    public func setMergeChainGoalTarget(_ target: Int) -> Bool {
        gameViewModel.setMergeChainGoalTarget(target)
    }

    @discardableResult
    public func recordMergeChain(_ length: Int) -> Bool {
        gameViewModel.recordMergeChain(length)
    }

    @discardableResult
    public func resetMergeChainSessionProgress() -> Bool {
        gameViewModel.resetMergeChainSessionProgress()
    }

    public func resetMergeChainGoal() {
        gameViewModel.resetMergeChainGoal()
    }

    public var boardContrastPresetSnapshot: BoardContrastPresetSnapshot? {
        gameViewModel.boardContrastPresetSnapshot
    }

    public var lastBoardContrastPresetError: BoardContrastPresetError? {
        gameViewModel.lastBoardContrastPresetError
    }

    @discardableResult
    public func selectBoardContrastLevel(_ level: BoardContrastLevel) -> Bool {
        gameViewModel.selectBoardContrastLevel(level)
    }

    @discardableResult
    public func setBoardContrastBoldTileLabels(_ bold: Bool) -> Bool {
        gameViewModel.setBoardContrastBoldTileLabels(bold)
    }

    @discardableResult
    public func setBoardContrastOutlineEmptyCells(_ outline: Bool) -> Bool {
        gameViewModel.setBoardContrastOutlineEmptyCells(outline)
    }

    public func resetBoardContrastPreset() {
        gameViewModel.resetBoardContrastPreset()
    }

    public var touchTargetSizePreferenceSnapshot: TouchTargetSizePreferenceSnapshot? {
        gameViewModel.touchTargetSizePreferenceSnapshot
    }

    public var lastTouchTargetSizePreferenceError: TouchTargetSizePreferenceError? {
        gameViewModel.lastTouchTargetSizePreferenceError
    }

    @discardableResult
    public func selectTouchTargetSizeOption(_ option: TouchTargetSizeOption) -> Bool {
        gameViewModel.selectTouchTargetSizeOption(option)
    }

    @discardableResult
    public func setTouchTargetExpandSwipeMargins(_ expand: Bool) -> Bool {
        gameViewModel.setTouchTargetExpandSwipeMargins(expand)
    }

    public func resetTouchTargetSizePreference() {
        gameViewModel.resetTouchTargetSizePreference()
    }

    public var scorePopupStyleSnapshot: ScorePopupStyleSnapshot? {
        gameViewModel.scorePopupStyleSnapshot
    }

    public var lastScorePopupStyleError: ScorePopupStyleError? {
        gameViewModel.lastScorePopupStyleError
    }

    @discardableResult
    public func selectScorePopupStyle(_ style: ScorePopupStyleOption) -> Bool {
        gameViewModel.selectScorePopupStyle(style)
    }

    @discardableResult
    public func setScorePopupMinimumPoints(_ points: Int) -> Bool {
        gameViewModel.setScorePopupMinimumPoints(points)
    }

    @discardableResult
    public func setScorePopupShowPlusSign(_ show: Bool) -> Bool {
        gameViewModel.setScorePopupShowPlusSign(show)
    }

    public func resetScorePopupStyle() {
        gameViewModel.resetScorePopupStyle()
    }

    public var autoSaveIntervalPreferenceSnapshot: AutoSaveIntervalPreferenceSnapshot? {
        gameViewModel.autoSaveIntervalPreferenceSnapshot
    }

    public var lastAutoSaveIntervalPreferenceError: AutoSaveIntervalPreferenceError? {
        gameViewModel.lastAutoSaveIntervalPreferenceError
    }

    @discardableResult
    public func selectAutoSaveInterval(_ interval: AutoSaveIntervalOption) -> Bool {
        gameViewModel.selectAutoSaveInterval(interval)
    }

    @discardableResult
    public func setAutoSaveOnBackground(_ enabled: Bool) -> Bool {
        gameViewModel.setAutoSaveOnBackground(enabled)
    }

    public func resetAutoSaveIntervalPreference() {
        gameViewModel.resetAutoSaveIntervalPreference()
    }

    public var keyboardShortcutHintBannerSnapshot: KeyboardShortcutHintBannerSnapshot? {
        gameViewModel.keyboardShortcutHintBannerSnapshot
    }

    public var lastKeyboardShortcutHintBannerError: KeyboardShortcutHintBannerError? {
        gameViewModel.lastKeyboardShortcutHintBannerError
    }

    @discardableResult
    public func selectKeyboardShortcutHintLayout(_ layout: KeyboardShortcutHintLayout) -> Bool {
        gameViewModel.selectKeyboardShortcutHintLayout(layout)
    }

    @discardableResult
    public func dismissKeyboardShortcutHintBanner() -> Bool {
        gameViewModel.dismissKeyboardShortcutHintBanner()
    }

    @discardableResult
    public func showKeyboardShortcutHintBanner() -> Bool {
        gameViewModel.showKeyboardShortcutHintBanner()
    }

    public func resetKeyboardShortcutHintBanner() {
        gameViewModel.resetKeyboardShortcutHintBanner()
    }

    public var idleReminderBannerSnapshot: IdleReminderBannerSnapshot? {
        gameViewModel.idleReminderBannerSnapshot
    }

    public var lastIdleReminderBannerError: IdleReminderBannerError? {
        gameViewModel.lastIdleReminderBannerError
    }

    @discardableResult
    public func setIdleReminderBannerEnabled(_ isEnabled: Bool) -> Bool {
        gameViewModel.setIdleReminderBannerEnabled(isEnabled)
    }

    @discardableResult
    public func setIdleReminderBannerDelaySeconds(_ seconds: Int) -> Bool {
        gameViewModel.setIdleReminderBannerDelaySeconds(seconds)
    }

    @discardableResult
    public func recordIdleReminderBannerShown() -> Bool {
        gameViewModel.recordIdleReminderBannerShown()
    }

    public func resetIdleReminderBanner() {
        gameViewModel.resetIdleReminderBanner()
    }

    public var tileSpawnAnimationPresetSnapshot: TileSpawnAnimationPresetSnapshot? {
        gameViewModel.tileSpawnAnimationPresetSnapshot
    }

    public var lastTileSpawnAnimationPresetError: TileSpawnAnimationPresetError? {
        gameViewModel.lastTileSpawnAnimationPresetError
    }

    @discardableResult
    public func selectTileSpawnAnimationStyle(_ style: TileSpawnAnimationStyle) -> Bool {
        gameViewModel.selectTileSpawnAnimationStyle(style)
    }

    @discardableResult
    public func selectTileSpawnAnimationDurationMilliseconds(_ duration: Int) -> Bool {
        gameViewModel.selectTileSpawnAnimationDurationMilliseconds(duration)
    }

    @discardableResult
    public func setTileSpawnAnimationReduceMotionOverride(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSpawnAnimationReduceMotionOverride(enabled)
    }

    public func resetTileSpawnAnimationPreset() {
        gameViewModel.resetTileSpawnAnimationPreset()
    }

    public var undoConfirmGuardSnapshot: UndoConfirmGuardSnapshot? {
        gameViewModel.undoConfirmGuardSnapshot
    }

    public var lastUndoConfirmGuardError: UndoConfirmGuardError? {
        gameViewModel.lastUndoConfirmGuardError
    }

    @discardableResult
    public func setUndoConfirmGuardEnabled(_ enabled: Bool) -> Bool {
        gameViewModel.setUndoConfirmGuardEnabled(enabled)
    }

    @discardableResult
    public func selectUndoConfirmGuardThreshold(_ threshold: Int) -> Bool {
        gameViewModel.selectUndoConfirmGuardThreshold(threshold)
    }

    @discardableResult
    public func setUndoConfirmGuardConfirmEvenOnFirstUndo(_ confirm: Bool) -> Bool {
        gameViewModel.setUndoConfirmGuardConfirmEvenOnFirstUndo(confirm)
    }

    public func shouldConfirmUndo(currentScore: Int, undoCountInGame: Int = 0) -> Bool {
        gameViewModel.shouldConfirmUndo(currentScore: currentScore, undoCountInGame: undoCountInGame)
    }

    public func resetUndoConfirmGuard() {
        gameViewModel.resetUndoConfirmGuard()
    }

    public var gridLineOpacityPresetSnapshot: GridLineOpacityPresetSnapshot? {
        gameViewModel.gridLineOpacityPresetSnapshot
    }

    public var lastGridLineOpacityPresetError: GridLineOpacityPresetError? {
        gameViewModel.lastGridLineOpacityPresetError
    }

    @discardableResult
    public func selectGridLineOpacityLevel(_ level: GridLineOpacityLevel) -> Bool {
        gameViewModel.selectGridLineOpacityLevel(level)
    }

    @discardableResult
    public func setGridLineCornerGuideDots(_ show: Bool) -> Bool {
        gameViewModel.setGridLineCornerGuideDots(show)
    }

    @discardableResult
    public func setGridLineThickerOuterBorder(_ thicker: Bool) -> Bool {
        gameViewModel.setGridLineThickerOuterBorder(thicker)
    }

    public func resetGridLineOpacityPreset() {
        gameViewModel.resetGridLineOpacityPreset()
    }

    public var movePreviewHighlightSnapshot: MovePreviewHighlightSnapshot? {
        gameViewModel.movePreviewHighlightSnapshot
    }

    public var lastMovePreviewHighlightError: MovePreviewHighlightError? {
        gameViewModel.lastMovePreviewHighlightError
    }

    @discardableResult
    public func selectMovePreviewIntensity(_ intensity: MovePreviewIntensity) -> Bool {
        gameViewModel.selectMovePreviewIntensity(intensity)
    }

    @discardableResult
    public func setMovePreviewHighlightMergeTargets(_ enabled: Bool) -> Bool {
        gameViewModel.setMovePreviewHighlightMergeTargets(enabled)
    }

    @discardableResult
    public func setMovePreviewHighlightEmptyDestinations(_ enabled: Bool) -> Bool {
        gameViewModel.setMovePreviewHighlightEmptyDestinations(enabled)
    }

    public func resetMovePreviewHighlight() {
        gameViewModel.resetMovePreviewHighlight()
    }

    public var cornerBadgeStyleSnapshot: CornerBadgeStyleSnapshot? {
        gameViewModel.cornerBadgeStyleSnapshot
    }

    public var lastCornerBadgeStyleError: CornerBadgeStyleError? {
        gameViewModel.lastCornerBadgeStyleError
    }

    @discardableResult
    public func selectCornerBadgeVariant(_ variant: CornerBadgeVariant) -> Bool {
        gameViewModel.selectCornerBadgeVariant(variant)
    }

    @discardableResult
    public func setCornerBadgeShowMultiplierText(_ show: Bool) -> Bool {
        gameViewModel.setCornerBadgeShowMultiplierText(show)
    }

    @discardableResult
    public func setCornerBadgePulseOnNewBest(_ enabled: Bool) -> Bool {
        gameViewModel.setCornerBadgePulseOnNewBest(enabled)
    }

    public func resetCornerBadgeStyle() {
        gameViewModel.resetCornerBadgeStyle()
    }

    public var hapticPatternPresetSnapshot: HapticPatternPresetSnapshot? {
        gameViewModel.hapticPatternPresetSnapshot
    }

    public var lastHapticPatternPresetError: HapticPatternPresetError? {
        gameViewModel.lastHapticPatternPresetError
    }

    @discardableResult
    public func selectHapticPatternProfile(_ profile: HapticPatternProfile) -> Bool {
        gameViewModel.selectHapticPatternProfile(profile)
    }

    @discardableResult
    public func setHapticPatternVibrateOnMerge(_ enabled: Bool) -> Bool {
        gameViewModel.setHapticPatternVibrateOnMerge(enabled)
    }

    @discardableResult
    public func setHapticPatternVibrateOnBoundaryBump(_ enabled: Bool) -> Bool {
        gameViewModel.setHapticPatternVibrateOnBoundaryBump(enabled)
    }

    public func resetHapticPatternPreset() {
        gameViewModel.resetHapticPatternPreset()
    }

    public var highScoreBannerStyleSnapshot: HighScoreBannerStyleSnapshot? {
        gameViewModel.highScoreBannerStyleSnapshot
    }

    public var lastHighScoreBannerStyleError: HighScoreBannerStyleError? {
        gameViewModel.lastHighScoreBannerStyleError
    }

    @discardableResult
    public func selectHighScoreBannerVariant(_ variant: HighScoreBannerVariant) -> Bool {
        gameViewModel.selectHighScoreBannerVariant(variant)
    }

    @discardableResult
    public func setHighScoreBannerShowDeltaPoints(_ show: Bool) -> Bool {
        gameViewModel.setHighScoreBannerShowDeltaPoints(show)
    }

    @discardableResult
    public func selectHighScoreBannerAutoDismissSeconds(_ seconds: Int) -> Bool {
        gameViewModel.selectHighScoreBannerAutoDismissSeconds(seconds)
    }

    public func resetHighScoreBannerStyle() {
        gameViewModel.resetHighScoreBannerStyle()
    }

    public var gestureDeadzonePresetSnapshot: GestureDeadzonePresetSnapshot? {
        gameViewModel.gestureDeadzonePresetSnapshot
    }

    public var lastGestureDeadzonePresetError: GestureDeadzonePresetError? {
        gameViewModel.lastGestureDeadzonePresetError
    }

    @discardableResult
    public func selectGestureDeadzoneDistancePoints(_ distance: Int) -> Bool {
        gameViewModel.selectGestureDeadzoneDistancePoints(distance)
    }

    @discardableResult
    public func setGestureDeadzoneDirectionalLock(_ required: Bool) -> Bool {
        gameViewModel.setGestureDeadzoneDirectionalLock(required)
    }

    @discardableResult
    public func setGestureDeadzoneIgnoreEdgeSwipes(_ ignore: Bool) -> Bool {
        gameViewModel.setGestureDeadzoneIgnoreEdgeSwipes(ignore)
    }

    public func shouldAcceptSwipe(deltaX: Double, deltaY: Double, startedNearEdge: Bool = false) -> Bool {
        gameViewModel.shouldAcceptSwipe(deltaX: deltaX, deltaY: deltaY, startedNearEdge: startedNearEdge)
    }

    public func resetGestureDeadzonePreset() {
        gameViewModel.resetGestureDeadzonePreset()
    }

    public var comboGlowStyleSnapshot: ComboGlowStyleSnapshot? {
        gameViewModel.comboGlowStyleSnapshot
    }

    public var lastComboGlowStyleError: ComboGlowStyleError? {
        gameViewModel.lastComboGlowStyleError
    }

    @discardableResult
    public func selectComboGlowMode(_ mode: ComboGlowMode) -> Bool {
        gameViewModel.selectComboGlowMode(mode)
    }

    @discardableResult
    public func selectComboGlowMinimumComboCount(_ count: Int) -> Bool {
        gameViewModel.selectComboGlowMinimumComboCount(count)
    }

    @discardableResult
    public func setComboGlowPulseWithSound(_ enabled: Bool) -> Bool {
        gameViewModel.setComboGlowPulseWithSound(enabled)
    }

    public func shouldGlow(forComboCount comboCount: Int) -> Bool {
        gameViewModel.shouldGlow(forComboCount: comboCount)
    }

    public func resetComboGlowStyle() {
        gameViewModel.resetComboGlowStyle()
    }

    public var pauseOverlayStyleSnapshot: PauseOverlayStyleSnapshot? {
        gameViewModel.pauseOverlayStyleSnapshot
    }

    public var lastPauseOverlayStyleError: PauseOverlayStyleError? {
        gameViewModel.lastPauseOverlayStyleError
    }

    @discardableResult
    public func selectPauseOverlayBackdrop(_ backdrop: PauseOverlayBackdrop) -> Bool {
        gameViewModel.selectPauseOverlayBackdrop(backdrop)
    }

    @discardableResult
    public func setPauseOverlayHideBoardTiles(_ hide: Bool) -> Bool {
        gameViewModel.setPauseOverlayHideBoardTiles(hide)
    }

    @discardableResult
    public func setPauseOverlayShowSessionSummary(_ show: Bool) -> Bool {
        gameViewModel.setPauseOverlayShowSessionSummary(show)
    }

    public func resetPauseOverlayStyle() {
        gameViewModel.resetPauseOverlayStyle()
    }

    public var moveHistoryDensitySnapshot: MoveHistoryDensitySnapshot? {
        gameViewModel.moveHistoryDensitySnapshot
    }

    public var lastMoveHistoryDensityError: MoveHistoryDensityError? {
        gameViewModel.lastMoveHistoryDensityError
    }

    @discardableResult
    public func selectMoveHistoryLayoutMode(_ mode: MoveHistoryLayoutMode) -> Bool {
        gameViewModel.selectMoveHistoryLayoutMode(mode)
    }

    @discardableResult
    public func selectMoveHistoryMaxVisibleEntries(_ count: Int) -> Bool {
        gameViewModel.selectMoveHistoryMaxVisibleEntries(count)
    }

    @discardableResult
    public func setMoveHistoryShowDirectionArrows(_ show: Bool) -> Bool {
        gameViewModel.setMoveHistoryShowDirectionArrows(show)
    }

    public func resetMoveHistoryDensity() {
        gameViewModel.resetMoveHistoryDensity()
    }

    public var tileShadowDepthSnapshot: TileShadowDepthSnapshot? {
        gameViewModel.tileShadowDepthSnapshot
    }

    public var lastTileShadowDepthError: TileShadowDepthError? {
        gameViewModel.lastTileShadowDepthError
    }

    @discardableResult
    public func selectTileShadowLevel(_ level: TileShadowLevel) -> Bool {
        gameViewModel.selectTileShadowLevel(level)
    }

    @discardableResult
    public func setTileShadowBoostHighValueTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileShadowBoostHighValueTiles(enabled)
    }

    @discardableResult
    public func setTileShadowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileShadowSoftenInDarkMode(enabled)
    }

    public func resetTileShadowDepth() {
        gameViewModel.resetTileShadowDepth()
    }

    public var boardPaddingPresetSnapshot: BoardPaddingPresetSnapshot? {
        gameViewModel.boardPaddingPresetSnapshot
    }

    public var lastBoardPaddingPresetError: BoardPaddingPresetError? {
        gameViewModel.lastBoardPaddingPresetError
    }

    @discardableResult
    public func selectBoardPaddingOption(_ option: BoardPaddingOption) -> Bool {
        gameViewModel.selectBoardPaddingOption(option)
    }

    @discardableResult
    public func setBoardPaddingCenterVertically(_ centered: Bool) -> Bool {
        gameViewModel.setBoardPaddingCenterVertically(centered)
    }

    @discardableResult
    public func setBoardPaddingCompactInLandscape(_ compact: Bool) -> Bool {
        gameViewModel.setBoardPaddingCompactInLandscape(compact)
    }

    public func resetBoardPaddingPreset() {
        gameViewModel.resetBoardPaddingPreset()
    }

    public var tileCornerRadiusPresetSnapshot: TileCornerRadiusPresetSnapshot? {
        gameViewModel.tileCornerRadiusPresetSnapshot
    }

    public var lastTileCornerRadiusPresetError: TileCornerRadiusPresetError? {
        gameViewModel.lastTileCornerRadiusPresetError
    }

    @discardableResult
    public func selectTileCornerRadiusOption(_ option: TileCornerRadiusOption) -> Bool {
        gameViewModel.selectTileCornerRadiusOption(option)
    }

    @discardableResult
    public func setTileCornerRadiusScaleWithTileSize(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerRadiusScaleWithTileSize(enabled)
    }

    @discardableResult
    public func setTileCornerRadiusMatchBoardCorner(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerRadiusMatchBoardCorner(enabled)
    }

    public func resetTileCornerRadiusPreset() {
        gameViewModel.resetTileCornerRadiusPreset()
    }

    public var boardBackgroundTexturePresetSnapshot: BoardBackgroundTexturePresetSnapshot? {
        gameViewModel.boardBackgroundTexturePresetSnapshot
    }

    public var lastBoardBackgroundTexturePresetError: BoardBackgroundTexturePresetError? {
        gameViewModel.lastBoardBackgroundTexturePresetError
    }

    @discardableResult
    public func selectBoardBackgroundTexture(_ texture: BoardBackgroundTexture) -> Bool {
        gameViewModel.selectBoardBackgroundTexture(texture)
    }

    @discardableResult
    public func setBoardBackgroundHighContrastSoftening(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBackgroundHighContrastSoftening(enabled)
    }

    @discardableResult
    public func setBoardBackgroundMatchSystemAppearance(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBackgroundMatchSystemAppearance(enabled)
    }

    public func resetBoardBackgroundTexturePreset() {
        gameViewModel.resetBoardBackgroundTexturePreset()
    }

    public var moveSoundPitchPresetSnapshot: MoveSoundPitchPresetSnapshot? {
        gameViewModel.moveSoundPitchPresetSnapshot
    }

    public var lastMoveSoundPitchPresetError: MoveSoundPitchPresetError? {
        gameViewModel.lastMoveSoundPitchPresetError
    }

    @discardableResult
    public func selectMoveSoundPitchScale(_ scale: MoveSoundPitchScale) -> Bool {
        gameViewModel.selectMoveSoundPitchScale(scale)
    }

    @discardableResult
    public func setMoveSoundPitchScaleWithCombo(_ enabled: Bool) -> Bool {
        gameViewModel.setMoveSoundPitchScaleWithCombo(enabled)
    }

    @discardableResult
    public func setMoveSoundPitchRespectSilentMode(_ enabled: Bool) -> Bool {
        gameViewModel.setMoveSoundPitchRespectSilentMode(enabled)
    }

    public func resetMoveSoundPitchPreset() {
        gameViewModel.resetMoveSoundPitchPreset()
    }

    public var tileFontWeightPresetSnapshot: TileFontWeightPresetSnapshot? {
        gameViewModel.tileFontWeightPresetSnapshot
    }

    public var lastTileFontWeightPresetError: TileFontWeightPresetError? {
        gameViewModel.lastTileFontWeightPresetError
    }

    @discardableResult
    public func selectTileFontWeight(_ weight: TileFontWeightOption) -> Bool {
        gameViewModel.selectTileFontWeight(weight)
    }

    @discardableResult
    public func setTileFontWeightAutoShrinkLargeValues(_ enabled: Bool) -> Bool {
        gameViewModel.setTileFontWeightAutoShrinkLargeValues(enabled)
    }

    @discardableResult
    public func setTileFontWeightTabularDigits(_ enabled: Bool) -> Bool {
        gameViewModel.setTileFontWeightTabularDigits(enabled)
    }

    public func resetTileFontWeightPreset() {
        gameViewModel.resetTileFontWeightPreset()
    }

    public var swipeTrailStylePresetSnapshot: SwipeTrailStylePresetSnapshot? {
        gameViewModel.swipeTrailStylePresetSnapshot
    }

    public var lastSwipeTrailStylePresetError: SwipeTrailStylePresetError? {
        gameViewModel.lastSwipeTrailStylePresetError
    }

    @discardableResult
    public func selectSwipeTrailStyle(_ style: SwipeTrailStyleOption) -> Bool {
        gameViewModel.selectSwipeTrailStyle(style)
    }

    @discardableResult
    public func setSwipeTrailScaleWithVelocity(_ enabled: Bool) -> Bool {
        gameViewModel.setSwipeTrailScaleWithVelocity(enabled)
    }

    @discardableResult
    public func setSwipeTrailFadeOnRelease(_ enabled: Bool) -> Bool {
        gameViewModel.setSwipeTrailFadeOnRelease(enabled)
    }

    public func resetSwipeTrailStylePreset() {
        gameViewModel.resetSwipeTrailStylePreset()
    }

    public var boardGlowFramePresetSnapshot: BoardGlowFramePresetSnapshot? {
        gameViewModel.boardGlowFramePresetSnapshot
    }

    public var lastBoardGlowFramePresetError: BoardGlowFramePresetError? {
        gameViewModel.lastBoardGlowFramePresetError
    }

    @discardableResult
    public func selectBoardGlowFrameStyle(_ style: BoardGlowFrameOption) -> Bool {
        gameViewModel.selectBoardGlowFrameStyle(style)
    }

    @discardableResult
    public func setBoardGlowFramePulseOnCombo(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardGlowFramePulseOnCombo(enabled)
    }

    @discardableResult
    public func setBoardGlowFrameDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardGlowFrameDimInLowPowerMode(enabled)
    }

    public func resetBoardGlowFramePreset() {
        gameViewModel.resetBoardGlowFramePreset()
    }

    public var tilePopEffectPresetSnapshot: TilePopEffectPresetSnapshot? {
        gameViewModel.tilePopEffectPresetSnapshot
    }

    public var lastTilePopEffectPresetError: TilePopEffectPresetError? {
        gameViewModel.lastTilePopEffectPresetError
    }

    @discardableResult
    public func selectTilePopEffect(_ effect: TilePopEffectOption) -> Bool {
        gameViewModel.selectTilePopEffect(effect)
    }

    @discardableResult
    public func setTilePopEffectScaleWithCombo(_ enabled: Bool) -> Bool {
        gameViewModel.setTilePopEffectScaleWithCombo(enabled)
    }

    @discardableResult
    public func setTilePopEffectRespectReduceMotion(_ enabled: Bool) -> Bool {
        gameViewModel.setTilePopEffectRespectReduceMotion(enabled)
    }

    public func resetTilePopEffectPreset() {
        gameViewModel.resetTilePopEffectPreset()
    }

    public var victoryConfettiPresetSnapshot: VictoryConfettiPresetSnapshot? {
        gameViewModel.victoryConfettiPresetSnapshot
    }

    public var lastVictoryConfettiPresetError: VictoryConfettiPresetError? {
        gameViewModel.lastVictoryConfettiPresetError
    }

    @discardableResult
    public func selectVictoryConfettiStyle(_ style: VictoryConfettiOption) -> Bool {
        gameViewModel.selectVictoryConfettiStyle(style)
    }

    @discardableResult
    public func setVictoryConfettiReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setVictoryConfettiReduceInLowPowerMode(enabled)
    }

    @discardableResult
    public func setVictoryConfettiRespectReduceMotion(_ enabled: Bool) -> Bool {
        gameViewModel.setVictoryConfettiRespectReduceMotion(enabled)
    }

    public func resetVictoryConfettiPreset() {
        gameViewModel.resetVictoryConfettiPreset()
    }

    public var boardGridStylePresetSnapshot: BoardGridStylePresetSnapshot? {
        gameViewModel.boardGridStylePresetSnapshot
    }

    public var lastBoardGridStylePresetError: BoardGridStylePresetError? {
        gameViewModel.lastBoardGridStylePresetError
    }

    @discardableResult
    public func selectBoardGridStyle(_ style: BoardGridStyleOption) -> Bool {
        gameViewModel.selectBoardGridStyle(style)
    }

    @discardableResult
    public func setBoardGridScaleWithBoardSize(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardGridScaleWithBoardSize(enabled)
    }

    @discardableResult
    public func setBoardGridBoostContrastInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardGridBoostContrastInDarkMode(enabled)
    }

    public func resetBoardGridStylePreset() {
        gameViewModel.resetBoardGridStylePreset()
    }

    public var scoreMilestoneAlertPresetSnapshot: ScoreMilestoneAlertPresetSnapshot? {
        gameViewModel.scoreMilestoneAlertPresetSnapshot
    }

    public var lastScoreMilestoneAlertPresetError: ScoreMilestoneAlertPresetError? {
        gameViewModel.lastScoreMilestoneAlertPresetError
    }

    @discardableResult
    public func selectScoreMilestoneAlertStyle(_ style: ScoreMilestoneAlertOption) -> Bool {
        gameViewModel.selectScoreMilestoneAlertStyle(style)
    }

    @discardableResult
    public func setScoreMilestoneAlertRespectDoNotDisturb(_ enabled: Bool) -> Bool {
        gameViewModel.setScoreMilestoneAlertRespectDoNotDisturb(enabled)
    }

    @discardableResult
    public func setScoreMilestoneAlertBoostHighContrast(_ enabled: Bool) -> Bool {
        gameViewModel.setScoreMilestoneAlertBoostHighContrast(enabled)
    }

    public func resetScoreMilestoneAlertPreset() {
        gameViewModel.resetScoreMilestoneAlertPreset()
    }

    public var turnHintDelayPresetSnapshot: TurnHintDelayPresetSnapshot? {
        gameViewModel.turnHintDelayPresetSnapshot
    }

    public var lastTurnHintDelayPresetError: TurnHintDelayPresetError? {
        gameViewModel.lastTurnHintDelayPresetError
    }

    @discardableResult
    public func selectTurnHintDelayPreset(_ preset: TurnHintDelayOption) -> Bool {
        gameViewModel.selectTurnHintDelayPreset(preset)
    }

    @discardableResult
    public func setTurnHintDelayShortenForBeginners(_ enabled: Bool) -> Bool {
        gameViewModel.setTurnHintDelayShortenForBeginners(enabled)
    }

    @discardableResult
    public func setTurnHintDelayPauseWhenIdleOverLimit(_ enabled: Bool) -> Bool {
        gameViewModel.setTurnHintDelayPauseWhenIdleOverLimit(enabled)
    }

    public func resetTurnHintDelayPreset() {
        gameViewModel.resetTurnHintDelayPreset()
    }

    public var tileLabelFormatPresetSnapshot: TileLabelFormatPresetSnapshot? {
        gameViewModel.tileLabelFormatPresetSnapshot
    }

    public var lastTileLabelFormatPresetError: TileLabelFormatPresetError? {
        gameViewModel.lastTileLabelFormatPresetError
    }

    @discardableResult
    public func selectTileLabelFormat(_ format: TileLabelFormatOption) -> Bool {
        gameViewModel.selectTileLabelFormat(format)
    }

    @discardableResult
    public func setTileLabelFormatUppercaseSuffix(_ enabled: Bool) -> Bool {
        gameViewModel.setTileLabelFormatUppercaseSuffix(enabled)
    }

    @discardableResult
    public func setTileLabelFormatShowBasePrefix(_ enabled: Bool) -> Bool {
        gameViewModel.setTileLabelFormatShowBasePrefix(enabled)
    }

    public func resetTileLabelFormatPreset() {
        gameViewModel.resetTileLabelFormatPreset()
    }

    public var mergeStreakBannerPresetSnapshot: MergeStreakBannerPresetSnapshot? {
        gameViewModel.mergeStreakBannerPresetSnapshot
    }

    public var lastMergeStreakBannerPresetError: MergeStreakBannerPresetError? {
        gameViewModel.lastMergeStreakBannerPresetError
    }

    @discardableResult
    public func selectMergeStreakBannerStyle(_ style: MergeStreakBannerOption) -> Bool {
        gameViewModel.selectMergeStreakBannerStyle(style)
    }

    @discardableResult
    public func setMergeStreakBannerShowMultiplierBadge(_ enabled: Bool) -> Bool {
        gameViewModel.setMergeStreakBannerShowMultiplierBadge(enabled)
    }

    @discardableResult
    public func setMergeStreakBannerKeepVisibleDuringCombo(_ enabled: Bool) -> Bool {
        gameViewModel.setMergeStreakBannerKeepVisibleDuringCombo(enabled)
    }

    public func resetMergeStreakBannerPreset() {
        gameViewModel.resetMergeStreakBannerPreset()
    }

    public var gameOverSummaryStylePresetSnapshot: GameOverSummaryStylePresetSnapshot? {
        gameViewModel.gameOverSummaryStylePresetSnapshot
    }

    public var lastGameOverSummaryStylePresetError: GameOverSummaryStylePresetError? {
        gameViewModel.lastGameOverSummaryStylePresetError
    }

    @discardableResult
    public func selectGameOverSummaryStyle(_ style: GameOverSummaryStyleOption) -> Bool {
        gameViewModel.selectGameOverSummaryStyle(style)
    }

    @discardableResult
    public func setGameOverSummaryBoostHighContrast(_ enabled: Bool) -> Bool {
        gameViewModel.setGameOverSummaryBoostHighContrast(enabled)
    }

    @discardableResult
    public func setGameOverSummaryIncludeShareBadge(_ enabled: Bool) -> Bool {
        gameViewModel.setGameOverSummaryIncludeShareBadge(enabled)
    }

    public func resetGameOverSummaryStylePreset() {
        gameViewModel.resetGameOverSummaryStylePreset()
    }

    public var tileShimmerEffectPresetSnapshot: TileShimmerEffectPresetSnapshot? {
        gameViewModel.tileShimmerEffectPresetSnapshot
    }

    public var lastTileShimmerEffectPresetError: TileShimmerEffectPresetError? {
        gameViewModel.lastTileShimmerEffectPresetError
    }

    @discardableResult
    public func selectTileShimmerEffectStyle(_ style: TileShimmerEffectOption) -> Bool {
        gameViewModel.selectTileShimmerEffectStyle(style)
    }

    @discardableResult
    public func setTileShimmerPauseForReduceMotion(_ enabled: Bool) -> Bool {
        gameViewModel.setTileShimmerPauseForReduceMotion(enabled)
    }

    @discardableResult
    public func setTileShimmerHighlightMergedOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setTileShimmerHighlightMergedOnly(enabled)
    }

    public func resetTileShimmerEffectPreset() {
        gameViewModel.resetTileShimmerEffectPreset()
    }

    public var boardBorderStylePresetSnapshot: BoardBorderStylePresetSnapshot? {
        gameViewModel.boardBorderStylePresetSnapshot
    }

    public var lastBoardBorderStylePresetError: BoardBorderStylePresetError? {
        gameViewModel.lastBoardBorderStylePresetError
    }

    @discardableResult
    public func selectBoardBorderStyle(_ style: BoardBorderStyleOption) -> Bool {
        gameViewModel.selectBoardBorderStyle(style)
    }

    @discardableResult
    public func setBoardBorderAdaptToHighContrast(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBorderAdaptToHighContrast(enabled)
    }

    @discardableResult
    public func setBoardBorderMatchBoardThemeTint(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBorderMatchBoardThemeTint(enabled)
    }

    public func resetBoardBorderStylePreset() {
        gameViewModel.resetBoardBorderStylePreset()
    }

    public var tileElevationShadowPresetSnapshot: TileElevationShadowPresetSnapshot? {
        gameViewModel.tileElevationShadowPresetSnapshot
    }

    public var lastTileElevationShadowPresetError: TileElevationShadowPresetError? {
        gameViewModel.lastTileElevationShadowPresetError
    }

    @discardableResult
    public func selectTileElevationShadowDepth(_ depth: TileElevationShadowOption) -> Bool {
        gameViewModel.selectTileElevationShadowDepth(depth)
    }

    @discardableResult
    public func setTileElevationShadowFlattenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileElevationShadowFlattenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileElevationShadowEmphasizeHighValueTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileElevationShadowEmphasizeHighValueTiles(enabled)
    }

    public func resetTileElevationShadowPreset() {
        gameViewModel.resetTileElevationShadowPreset()
    }

    public var scoreBadgeLayoutPresetSnapshot: ScoreBadgeLayoutPresetSnapshot? {
        gameViewModel.scoreBadgeLayoutPresetSnapshot
    }

    public var lastScoreBadgeLayoutPresetError: ScoreBadgeLayoutPresetError? {
        gameViewModel.lastScoreBadgeLayoutPresetError
    }

    @discardableResult
    public func selectScoreBadgeLayout(_ layout: ScoreBadgeLayoutOption) -> Bool {
        gameViewModel.selectScoreBadgeLayout(layout)
    }

    @discardableResult
    public func setScoreBadgeShowBestDelta(_ enabled: Bool) -> Bool {
        gameViewModel.setScoreBadgeShowBestDelta(enabled)
    }

    @discardableResult
    public func setScoreBadgeAlignNumbersTrailing(_ enabled: Bool) -> Bool {
        gameViewModel.setScoreBadgeAlignNumbersTrailing(enabled)
    }

    public func resetScoreBadgeLayoutPreset() {
        gameViewModel.resetScoreBadgeLayoutPreset()
    }

    public var undoButtonPlacementPresetSnapshot: UndoButtonPlacementPresetSnapshot? {
        gameViewModel.undoButtonPlacementPresetSnapshot
    }

    public var lastUndoButtonPlacementPresetError: UndoButtonPlacementPresetError? {
        gameViewModel.lastUndoButtonPlacementPresetError
    }

    @discardableResult
    public func selectUndoButtonPlacement(_ placement: UndoButtonPlacementOption) -> Bool {
        gameViewModel.selectUndoButtonPlacement(placement)
    }

    @discardableResult
    public func setUndoButtonShowRemainingCountBadge(_ enabled: Bool) -> Bool {
        gameViewModel.setUndoButtonShowRemainingCountBadge(enabled)
    }

    @discardableResult
    public func setUndoButtonConfirmInBottomBar(_ enabled: Bool) -> Bool {
        gameViewModel.setUndoButtonConfirmInBottomBar(enabled)
    }

    public func resetUndoButtonPlacementPreset() {
        gameViewModel.resetUndoButtonPlacementPreset()
    }

    public var moveCounterStylePresetSnapshot: MoveCounterStylePresetSnapshot? {
        gameViewModel.moveCounterStylePresetSnapshot
    }

    public var lastMoveCounterStylePresetError: MoveCounterStylePresetError? {
        gameViewModel.lastMoveCounterStylePresetError
    }

    @discardableResult
    public func selectMoveCounterStyle(_ style: MoveCounterStyleOption) -> Bool {
        gameViewModel.selectMoveCounterStyle(style)
    }

    @discardableResult
    public func setMoveCounterShowMovesPerMinute(_ enabled: Bool) -> Bool {
        gameViewModel.setMoveCounterShowMovesPerMinute(enabled)
    }

    @discardableResult
    public func setMoveCounterHighlightLowMoves(_ enabled: Bool) -> Bool {
        gameViewModel.setMoveCounterHighlightLowMoves(enabled)
    }

    public func resetMoveCounterStylePreset() {
        gameViewModel.resetMoveCounterStylePreset()
    }

    public var boardPaddingDensityPresetSnapshot: BoardPaddingDensityPresetSnapshot? {
        gameViewModel.boardPaddingDensityPresetSnapshot
    }

    public var lastBoardPaddingDensityPresetError: BoardPaddingDensityPresetError? {
        gameViewModel.lastBoardPaddingDensityPresetError
    }

    @discardableResult
    public func selectBoardPaddingDensity(_ density: BoardPaddingDensityOption) -> Bool {
        gameViewModel.selectBoardPaddingDensity(density)
    }

    @discardableResult
    public func setBoardPaddingCompactOnSmallScreens(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardPaddingCompactOnSmallScreens(enabled)
    }

    @discardableResult
    public func setBoardPaddingMirrorInnerSpacing(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardPaddingMirrorInnerSpacing(enabled)
    }

    public func resetBoardPaddingDensityPreset() {
        gameViewModel.resetBoardPaddingDensityPreset()
    }

    public var boardThemeAccentPresetSnapshot: BoardThemeAccentPresetSnapshot? {
        gameViewModel.boardThemeAccentPresetSnapshot
    }

    public var lastBoardThemeAccentPresetError: BoardThemeAccentPresetError? {
        gameViewModel.lastBoardThemeAccentPresetError
    }

    @discardableResult
    public func selectBoardThemeAccent(_ accent: BoardThemeAccentOption) -> Bool {
        gameViewModel.selectBoardThemeAccent(accent)
    }

    @discardableResult
    public func setBoardThemeSyncButtonsWithAccent(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardThemeSyncButtonsWithAccent(enabled)
    }

    @discardableResult
    public func setBoardThemeBoostContrastInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardThemeBoostContrastInDarkMode(enabled)
    }

    public func resetBoardThemeAccentPreset() {
        gameViewModel.resetBoardThemeAccentPreset()
    }

    public var boardBackdropBlurPresetSnapshot: BoardBackdropBlurPresetSnapshot? {
        gameViewModel.boardBackdropBlurPresetSnapshot
    }

    public var lastBoardBackdropBlurPresetError: BoardBackdropBlurPresetError? {
        gameViewModel.lastBoardBackdropBlurPresetError
    }

    @discardableResult
    public func selectBoardBackdropBlurStyle(_ style: BoardBackdropBlurOption) -> Bool {
        gameViewModel.selectBoardBackdropBlurStyle(style)
    }

    @discardableResult
    public func setBoardBackdropBlurRespectReduceTransparency(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBackdropBlurRespectReduceTransparency(enabled)
    }

    @discardableResult
    public func setBoardBackdropBlurTintWithThemeColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBackdropBlurTintWithThemeColor(enabled)
    }

    public func resetBoardBackdropBlurPreset() {
        gameViewModel.resetBoardBackdropBlurPreset()
    }

    public var boardGridGapPresetSnapshot: BoardGridGapPresetSnapshot? {
        gameViewModel.boardGridGapPresetSnapshot
    }

    public var lastBoardGridGapPresetError: BoardGridGapPresetError? {
        gameViewModel.lastBoardGridGapPresetError
    }

    @discardableResult
    public func selectBoardGridGap(_ gap: BoardGridGapOption) -> Bool {
        gameViewModel.selectBoardGridGap(gap)
    }

    @discardableResult
    public func setBoardGridGapScaleForLargeBoards(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardGridGapScaleForLargeBoards(enabled)
    }

    @discardableResult
    public func setBoardGridGapMatchOuterPadding(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardGridGapMatchOuterPadding(enabled)
    }

    public func resetBoardGridGapPreset() {
        gameViewModel.resetBoardGridGapPreset()
    }

    public var tileSwipeTrailPresetSnapshot: TileSwipeTrailPresetSnapshot? {
        gameViewModel.tileSwipeTrailPresetSnapshot
    }

    public var lastTileSwipeTrailPresetError: TileSwipeTrailPresetError? {
        gameViewModel.lastTileSwipeTrailPresetError
    }

    @discardableResult
    public func selectTileSwipeTrailStyle(_ style: TileSwipeTrailOption) -> Bool {
        gameViewModel.selectTileSwipeTrailStyle(style)
    }

    @discardableResult
    public func setTileSwipeTrailRespectReduceMotion(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSwipeTrailRespectReduceMotion(enabled)
    }

    @discardableResult
    public func setTileSwipeTrailFadeOnMerge(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSwipeTrailFadeOnMerge(enabled)
    }

    public func resetTileSwipeTrailPreset() {
        gameViewModel.resetTileSwipeTrailPreset()
    }

    public var tileMergePulsePresetSnapshot: TileMergePulsePresetSnapshot? {
        gameViewModel.tileMergePulsePresetSnapshot
    }

    public var lastTileMergePulsePresetError: TileMergePulsePresetError? {
        gameViewModel.lastTileMergePulsePresetError
    }

    @discardableResult
    public func selectTileMergePulseStyle(_ style: TileMergePulseOption) -> Bool {
        gameViewModel.selectTileMergePulseStyle(style)
    }

    @discardableResult
    public func setTileMergePulseRespectReduceMotion(_ enabled: Bool) -> Bool {
        gameViewModel.setTileMergePulseRespectReduceMotion(enabled)
    }

    @discardableResult
    public func setTileMergePulseEmphasizeHighValueMerges(_ enabled: Bool) -> Bool {
        gameViewModel.setTileMergePulseEmphasizeHighValueMerges(enabled)
    }

    public func resetTileMergePulsePreset() {
        gameViewModel.resetTileMergePulsePreset()
    }

    public var boardCornerStylePresetSnapshot: BoardCornerStylePresetSnapshot? {
        gameViewModel.boardCornerStylePresetSnapshot
    }

    public var lastBoardCornerStylePresetError: BoardCornerStylePresetError? {
        gameViewModel.lastBoardCornerStylePresetError
    }

    @discardableResult
    public func selectBoardCornerStyle(_ style: BoardCornerStyleOption) -> Bool {
        gameViewModel.selectBoardCornerStyle(style)
    }

    @discardableResult
    public func setBoardCornerContinuousCurve(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardCornerContinuousCurve(enabled)
    }

    @discardableResult
    public func setBoardCornerSyncWithTileCorners(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardCornerSyncWithTileCorners(enabled)
    }

    public func resetBoardCornerStylePreset() {
        gameViewModel.resetBoardCornerStylePreset()
    }

    public var boardDropShadowPresetSnapshot: BoardDropShadowPresetSnapshot? {
        gameViewModel.boardDropShadowPresetSnapshot
    }

    public var lastBoardDropShadowPresetError: BoardDropShadowPresetError? {
        gameViewModel.lastBoardDropShadowPresetError
    }

    @discardableResult
    public func selectBoardDropShadowDepth(_ depth: BoardDropShadowOption) -> Bool {
        gameViewModel.selectBoardDropShadowDepth(depth)
    }

    @discardableResult
    public func setBoardDropShadowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardDropShadowSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardDropShadowTintWithBoardTheme(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardDropShadowTintWithBoardTheme(enabled)
    }

    public func resetBoardDropShadowPreset() {
        gameViewModel.resetBoardDropShadowPreset()
    }

    public var boardInnerHighlightPresetSnapshot: BoardInnerHighlightPresetSnapshot? {
        gameViewModel.boardInnerHighlightPresetSnapshot
    }

    public var lastBoardInnerHighlightPresetError: BoardInnerHighlightPresetError? {
        gameViewModel.lastBoardInnerHighlightPresetError
    }

    @discardableResult
    public func selectBoardInnerHighlightStyle(_ style: BoardInnerHighlightOption) -> Bool {
        gameViewModel.selectBoardInnerHighlightStyle(style)
    }

    @discardableResult
    public func setBoardInnerHighlightSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInnerHighlightSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardInnerHighlightTopEdgeOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInnerHighlightTopEdgeOnly(enabled)
    }

    public func resetBoardInnerHighlightPreset() {
        gameViewModel.resetBoardInnerHighlightPreset()
    }

    public var tileLabelWeightPresetSnapshot: TileLabelWeightPresetSnapshot? {
        gameViewModel.tileLabelWeightPresetSnapshot
    }

    public var lastTileLabelWeightPresetError: TileLabelWeightPresetError? {
        gameViewModel.lastTileLabelWeightPresetError
    }

    @discardableResult
    public func selectTileLabelWeight(_ weight: TileLabelWeightOption) -> Bool {
        gameViewModel.selectTileLabelWeight(weight)
    }

    @discardableResult
    public func setTileLabelWeightRespectLegibilitySetting(_ enabled: Bool) -> Bool {
        gameViewModel.setTileLabelWeightRespectLegibilitySetting(enabled)
    }

    @discardableResult
    public func setTileLabelWeightLightenHighValueTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileLabelWeightLightenHighValueTiles(enabled)
    }

    public func resetTileLabelWeightPreset() {
        gameViewModel.resetTileLabelWeightPreset()
    }

    public var boardSurfaceTexturePresetSnapshot: BoardSurfaceTexturePresetSnapshot? {
        gameViewModel.boardSurfaceTexturePresetSnapshot
    }

    public var lastBoardSurfaceTexturePresetError: BoardSurfaceTexturePresetError? {
        gameViewModel.lastBoardSurfaceTexturePresetError
    }

    @discardableResult
    public func selectBoardSurfaceTexture(_ texture: BoardSurfaceTextureOption) -> Bool {
        gameViewModel.selectBoardSurfaceTexture(texture)
    }

    @discardableResult
    public func setBoardSurfaceTextureReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSurfaceTextureReduceInLowPowerMode(enabled)
    }

    @discardableResult
    public func setBoardSurfaceTextureSubtleInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSurfaceTextureSubtleInDarkMode(enabled)
    }

    public func resetBoardSurfaceTexturePreset() {
        gameViewModel.resetBoardSurfaceTexturePreset()
    }

    public var boardFrameThicknessPresetSnapshot: BoardFrameThicknessPresetSnapshot? {
        gameViewModel.boardFrameThicknessPresetSnapshot
    }

    public var lastBoardFrameThicknessPresetError: BoardFrameThicknessPresetError? {
        gameViewModel.lastBoardFrameThicknessPresetError
    }

    @discardableResult
    public func selectBoardFrameThickness(_ thickness: BoardFrameThicknessOption) -> Bool {
        gameViewModel.selectBoardFrameThickness(thickness)
    }

    @discardableResult
    public func setBoardFrameThicknessAdaptForCompactWidth(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardFrameThicknessAdaptForCompactWidth(enabled)
    }

    @discardableResult
    public func setBoardFrameThicknessHighContrastStroke(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardFrameThicknessHighContrastStroke(enabled)
    }

    public func resetBoardFrameThicknessPreset() {
        gameViewModel.resetBoardFrameThicknessPreset()
    }

    public var boardCornerAccentPresetSnapshot: BoardCornerAccentPresetSnapshot? {
        gameViewModel.boardCornerAccentPresetSnapshot
    }

    public var lastBoardCornerAccentPresetError: BoardCornerAccentPresetError? {
        gameViewModel.lastBoardCornerAccentPresetError
    }

    @discardableResult
    public func selectBoardCornerAccentStyle(_ style: BoardCornerAccentStyle) -> Bool {
        gameViewModel.selectBoardCornerAccentStyle(style)
    }

    @discardableResult
    public func setBoardCornerAccentTintWithTheme(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardCornerAccentTintWithTheme(enabled)
    }

    @discardableResult
    public func setBoardCornerAccentEmphasizeOnHighScore(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardCornerAccentEmphasizeOnHighScore(enabled)
    }

    public func resetBoardCornerAccentPreset() {
        gameViewModel.resetBoardCornerAccentPreset()
    }

    public var tileBorderGlowPresetSnapshot: TileBorderGlowPresetSnapshot? {
        gameViewModel.tileBorderGlowPresetSnapshot
    }

    public var lastTileBorderGlowPresetError: TileBorderGlowPresetError? {
        gameViewModel.lastTileBorderGlowPresetError
    }

    @discardableResult
    public func selectTileBorderGlowLevel(_ level: TileBorderGlowLevel) -> Bool {
        gameViewModel.selectTileBorderGlowLevel(level)
    }

    @discardableResult
    public func setTileBorderGlowOnlyHighValueTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileBorderGlowOnlyHighValueTiles(enabled)
    }

    @discardableResult
    public func setTileBorderGlowPulseOnMerge(_ enabled: Bool) -> Bool {
        gameViewModel.setTileBorderGlowPulseOnMerge(enabled)
    }

    public func resetTileBorderGlowPreset() {
        gameViewModel.resetTileBorderGlowPreset()
    }

    public var tileInnerBevelPresetSnapshot: TileInnerBevelPresetSnapshot? {
        gameViewModel.tileInnerBevelPresetSnapshot
    }

    public var lastTileInnerBevelPresetError: TileInnerBevelPresetError? {
        gameViewModel.lastTileInnerBevelPresetError
    }

    @discardableResult
    public func selectTileInnerBevelDepth(_ depth: TileInnerBevelDepth) -> Bool {
        gameViewModel.selectTileInnerBevelDepth(depth)
    }

    @discardableResult
    public func setTileInnerBevelFlipInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileInnerBevelFlipInDarkMode(enabled)
    }

    @discardableResult
    public func setTileInnerBevelSoftenLowValueTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileInnerBevelSoftenLowValueTiles(enabled)
    }

    public func resetTileInnerBevelPreset() {
        gameViewModel.resetTileInnerBevelPreset()
    }

    public var boardBackdropPatternPresetSnapshot: BoardBackdropPatternPresetSnapshot? {
        gameViewModel.boardBackdropPatternPresetSnapshot
    }

    public var lastBoardBackdropPatternPresetError: BoardBackdropPatternPresetError? {
        gameViewModel.lastBoardBackdropPatternPresetError
    }

    @discardableResult
    public func selectBoardBackdropPattern(_ pattern: BoardBackdropPatternStyle) -> Bool {
        gameViewModel.selectBoardBackdropPattern(pattern)
    }

    @discardableResult
    public func setBoardBackdropPatternHideInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBackdropPatternHideInLowPowerMode(enabled)
    }

    @discardableResult
    public func setBoardBackdropPatternDimBehindTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBackdropPatternDimBehindTiles(enabled)
    }

    public func resetBoardBackdropPatternPreset() {
        gameViewModel.resetBoardBackdropPatternPreset()
    }

    public var tileCornerGlossPresetSnapshot: TileCornerGlossPresetSnapshot? {
        gameViewModel.tileCornerGlossPresetSnapshot
    }

    public var lastTileCornerGlossPresetError: TileCornerGlossPresetError? {
        gameViewModel.lastTileCornerGlossPresetError
    }

    @discardableResult
    public func selectTileCornerGlossStyle(_ style: TileCornerGlossStyle) -> Bool {
        gameViewModel.selectTileCornerGlossStyle(style)
    }

    @discardableResult
    public func setTileCornerGlossReduceInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerGlossReduceInDarkMode(enabled)
    }

    @discardableResult
    public func setTileCornerGlossHighlightTopCornerOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerGlossHighlightTopCornerOnly(enabled)
    }

    public func resetTileCornerGlossPreset() {
        gameViewModel.resetTileCornerGlossPreset()
    }

    public var boardOuterRimPresetSnapshot: BoardOuterRimPresetSnapshot? {
        gameViewModel.boardOuterRimPresetSnapshot
    }

    public var lastBoardOuterRimPresetError: BoardOuterRimPresetError? {
        gameViewModel.lastBoardOuterRimPresetError
    }

    @discardableResult
    public func selectBoardOuterRimStyle(_ style: BoardOuterRimStyle) -> Bool {
        gameViewModel.selectBoardOuterRimStyle(style)
    }

    @discardableResult
    public func setBoardOuterRimScaleForCompactWidth(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardOuterRimScaleForCompactWidth(enabled)
    }

    @discardableResult
    public func setBoardOuterRimAccentuateInFocusMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardOuterRimAccentuateInFocusMode(enabled)
    }

    public func resetBoardOuterRimPreset() {
        gameViewModel.resetBoardOuterRimPreset()
    }

    public var tileEdgeHighlightPresetSnapshot: TileEdgeHighlightPresetSnapshot? {
        gameViewModel.tileEdgeHighlightPresetSnapshot
    }

    public var lastTileEdgeHighlightPresetError: TileEdgeHighlightPresetError? {
        gameViewModel.lastTileEdgeHighlightPresetError
    }

    @discardableResult
    public func selectTileEdgeHighlightStyle(_ style: TileEdgeHighlightStyle) -> Bool {
        gameViewModel.selectTileEdgeHighlightStyle(style)
    }

    @discardableResult
    public func setTileEdgeHighlightDimInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileEdgeHighlightDimInDarkMode(enabled)
    }

    @discardableResult
    public func setTileEdgeHighlightTopAndLeadingOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setTileEdgeHighlightTopAndLeadingOnly(enabled)
    }

    public func resetTileEdgeHighlightPreset() {
        gameViewModel.resetTileEdgeHighlightPreset()
    }

    public var boardTintOverlayPresetSnapshot: BoardTintOverlayPresetSnapshot? {
        gameViewModel.boardTintOverlayPresetSnapshot
    }

    public var lastBoardTintOverlayPresetError: BoardTintOverlayPresetError? {
        gameViewModel.lastBoardTintOverlayPresetError
    }

    @discardableResult
    public func selectBoardTintOverlayStrength(_ strength: BoardTintOverlayStrength) -> Bool {
        gameViewModel.selectBoardTintOverlayStrength(strength)
    }

    @discardableResult
    public func setBoardTintOverlayFollowSystemAppearance(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardTintOverlayFollowSystemAppearance(enabled)
    }

    @discardableResult
    public func setBoardTintOverlayPauseWhenGameOver(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardTintOverlayPauseWhenGameOver(enabled)
    }

    public func resetBoardTintOverlayPreset() {
        gameViewModel.resetBoardTintOverlayPreset()
    }

    public var tileNumberOutlinePresetSnapshot: TileNumberOutlinePresetSnapshot? {
        gameViewModel.tileNumberOutlinePresetSnapshot
    }

    public var lastTileNumberOutlinePresetError: TileNumberOutlinePresetError? {
        gameViewModel.lastTileNumberOutlinePresetError
    }

    @discardableResult
    public func selectTileNumberOutlineWidth(_ width: TileNumberOutlineWidth) -> Bool {
        gameViewModel.selectTileNumberOutlineWidth(width)
    }

    @discardableResult
    public func setTileNumberOutlineHighContrastOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setTileNumberOutlineHighContrastOnly(enabled)
    }

    @discardableResult
    public func setTileNumberOutlineDarkModeBoost(_ enabled: Bool) -> Bool {
        gameViewModel.setTileNumberOutlineDarkModeBoost(enabled)
    }

    public func resetTileNumberOutlinePreset() {
        gameViewModel.resetTileNumberOutlinePreset()
    }

    public var boardInnerBevelPresetSnapshot: BoardInnerBevelPresetSnapshot? {
        gameViewModel.boardInnerBevelPresetSnapshot
    }

    public var lastBoardInnerBevelPresetError: BoardInnerBevelPresetError? {
        gameViewModel.lastBoardInnerBevelPresetError
    }

    @discardableResult
    public func selectBoardInnerBevelDepth(_ depth: BoardInnerBevelDepth) -> Bool {
        gameViewModel.selectBoardInnerBevelDepth(depth)
    }

    @discardableResult
    public func setBoardInnerBevelSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInnerBevelSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardInnerBevelMatchBoardCornerRadius(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInnerBevelMatchBoardCornerRadius(enabled)
    }

    public func resetBoardInnerBevelPreset() {
        gameViewModel.resetBoardInnerBevelPreset()
    }

    public var tileGlossAnglePresetSnapshot: TileGlossAnglePresetSnapshot? {
        gameViewModel.tileGlossAnglePresetSnapshot
    }

    public var lastTileGlossAnglePresetError: TileGlossAnglePresetError? {
        gameViewModel.lastTileGlossAnglePresetError
    }

    @discardableResult
    public func selectTileGlossAngle(_ angle: TileGlossAngleOption) -> Bool {
        gameViewModel.selectTileGlossAngle(angle)
    }

    @discardableResult
    public func setTileGlossAngleSoftInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileGlossAngleSoftInDarkMode(enabled)
    }

    @discardableResult
    public func setTileGlossAngleHighTilesOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setTileGlossAngleHighTilesOnly(enabled)
    }

    public func resetTileGlossAnglePreset() {
        gameViewModel.resetTileGlossAnglePreset()
    }

    public var boardCornerGlowPresetSnapshot: BoardCornerGlowPresetSnapshot? {
        gameViewModel.boardCornerGlowPresetSnapshot
    }

    public var lastBoardCornerGlowPresetError: BoardCornerGlowPresetError? {
        gameViewModel.lastBoardCornerGlowPresetError
    }

    @discardableResult
    public func selectBoardCornerGlowIntensity(_ intensity: BoardCornerGlowIntensity) -> Bool {
        gameViewModel.selectBoardCornerGlowIntensity(intensity)
    }

    @discardableResult
    public func setBoardCornerGlowPulseOnNewBest(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardCornerGlowPulseOnNewBest(enabled)
    }

    @discardableResult
    public func setBoardCornerGlowDisableInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardCornerGlowDisableInLowPowerMode(enabled)
    }

    public func resetBoardCornerGlowPreset() {
        gameViewModel.resetBoardCornerGlowPreset()
    }

    public var tileCornerShadePresetSnapshot: TileCornerShadePresetSnapshot? {
        gameViewModel.tileCornerShadePresetSnapshot
    }

    public var lastTileCornerShadePresetError: TileCornerShadePresetError? {
        gameViewModel.lastTileCornerShadePresetError
    }

    @discardableResult
    public func selectTileCornerShadeStrength(_ strength: TileCornerShadeStrength) -> Bool {
        gameViewModel.selectTileCornerShadeStrength(strength)
    }

    @discardableResult
    public func setTileCornerShadeBottomCornersOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerShadeBottomCornersOnly(enabled)
    }

    @discardableResult
    public func setTileCornerShadeReduceInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerShadeReduceInDarkMode(enabled)
    }

    public func resetTileCornerShadePreset() {
        gameViewModel.resetTileCornerShadePreset()
    }

    public var boardFrameGlowPresetSnapshot: BoardFrameGlowPresetSnapshot? {
        gameViewModel.boardFrameGlowPresetSnapshot
    }

    public var lastBoardFrameGlowPresetError: BoardFrameGlowPresetError? {
        gameViewModel.lastBoardFrameGlowPresetError
    }

    @discardableResult
    public func selectBoardFrameGlowLevel(_ level: BoardFrameGlowLevel) -> Bool {
        gameViewModel.selectBoardFrameGlowLevel(level)
    }

    @discardableResult
    public func setBoardFrameGlowTintWithTheme(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardFrameGlowTintWithTheme(enabled)
    }

    @discardableResult
    public func setBoardFrameGlowSuppressInFocusMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardFrameGlowSuppressInFocusMode(enabled)
    }

    public func resetBoardFrameGlowPreset() {
        gameViewModel.resetBoardFrameGlowPreset()
    }

    public var tileDropShadowPresetSnapshot: TileDropShadowPresetSnapshot? {
        gameViewModel.tileDropShadowPresetSnapshot
    }

    public var lastTileDropShadowPresetError: TileDropShadowPresetError? {
        gameViewModel.lastTileDropShadowPresetError
    }

    @discardableResult
    public func selectTileDropShadowDepth(_ depth: TileDropShadowDepth) -> Bool {
        gameViewModel.selectTileDropShadowDepth(depth)
    }

    @discardableResult
    public func setTileDropShadowReduceInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileDropShadowReduceInDarkMode(enabled)
    }

    @discardableResult
    public func setTileDropShadowHighTilesOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setTileDropShadowHighTilesOnly(enabled)
    }

    public func resetTileDropShadowPreset() {
        gameViewModel.resetTileDropShadowPreset()
    }

    public var boardOuterGlowPresetSnapshot: BoardOuterGlowPresetSnapshot? {
        gameViewModel.boardOuterGlowPresetSnapshot
    }

    public var lastBoardOuterGlowPresetError: BoardOuterGlowPresetError? {
        gameViewModel.lastBoardOuterGlowPresetError
    }

    @discardableResult
    public func selectBoardOuterGlowIntensity(_ intensity: BoardOuterGlowIntensity) -> Bool {
        gameViewModel.selectBoardOuterGlowIntensity(intensity)
    }

    @discardableResult
    public func setBoardOuterGlowPulseOnCombo(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardOuterGlowPulseOnCombo(enabled)
    }

    @discardableResult
    public func setBoardOuterGlowDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardOuterGlowDimInLowPowerMode(enabled)
    }

    public func resetBoardOuterGlowPreset() {
        gameViewModel.resetBoardOuterGlowPreset()
    }

    public var tileCornerHighlightPresetSnapshot: TileCornerHighlightPresetSnapshot? {
        gameViewModel.tileCornerHighlightPresetSnapshot
    }

    public var lastTileCornerHighlightPresetError: TileCornerHighlightPresetError? {
        gameViewModel.lastTileCornerHighlightPresetError
    }

    @discardableResult
    public func selectTileCornerHighlightStyle(_ style: TileCornerHighlightStyle) -> Bool {
        gameViewModel.selectTileCornerHighlightStyle(style)
    }

    @discardableResult
    public func setTileCornerHighlightTopLeadingOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerHighlightTopLeadingOnly(enabled)
    }

    @discardableResult
    public func setTileCornerHighlightSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerHighlightSoftenInDarkMode(enabled)
    }

    public func resetTileCornerHighlightPreset() {
        gameViewModel.resetTileCornerHighlightPreset()
    }

    public var tileCornerBorderPresetSnapshot: TileCornerBorderPresetSnapshot? {
        gameViewModel.tileCornerBorderPresetSnapshot
    }

    public var lastTileCornerBorderPresetError: TileCornerBorderPresetError? {
        gameViewModel.lastTileCornerBorderPresetError
    }

    @discardableResult
    public func selectTileCornerBorderStyle(_ style: TileCornerBorderStyle) -> Bool {
        gameViewModel.selectTileCornerBorderStyle(style)
    }

    @discardableResult
    public func setTileCornerBorderHighTilesOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerBorderHighTilesOnly(enabled)
    }

    @discardableResult
    public func setTileCornerBorderMuteInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerBorderMuteInDarkMode(enabled)
    }

    public func resetTileCornerBorderPreset() {
        gameViewModel.resetTileCornerBorderPreset()
    }

    public var boardEdgeGlowPresetSnapshot: BoardEdgeGlowPresetSnapshot? {
        gameViewModel.boardEdgeGlowPresetSnapshot
    }

    public var lastBoardEdgeGlowPresetError: BoardEdgeGlowPresetError? {
        gameViewModel.lastBoardEdgeGlowPresetError
    }

    @discardableResult
    public func selectBoardEdgeGlowLevel(_ level: BoardEdgeGlowLevel) -> Bool {
        gameViewModel.selectBoardEdgeGlowLevel(level)
    }

    @discardableResult
    public func setBoardEdgeGlowPulseOnBestScore(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardEdgeGlowPulseOnBestScore(enabled)
    }

    @discardableResult
    public func setBoardEdgeGlowDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardEdgeGlowDimInLowPowerMode(enabled)
    }

    public func resetBoardEdgeGlowPreset() {
        gameViewModel.resetBoardEdgeGlowPreset()
    }

    public var tileRimLightPresetSnapshot: TileRimLightPresetSnapshot? {
        gameViewModel.tileRimLightPresetSnapshot
    }

    public var lastTileRimLightPresetError: TileRimLightPresetError? {
        gameViewModel.lastTileRimLightPresetError
    }

    @discardableResult
    public func selectTileRimLightIntensity(_ intensity: TileRimLightIntensity) -> Bool {
        gameViewModel.selectTileRimLightIntensity(intensity)
    }

    @discardableResult
    public func setTileRimLightTopEdgeFocus(_ enabled: Bool) -> Bool {
        gameViewModel.setTileRimLightTopEdgeFocus(enabled)
    }

    @discardableResult
    public func setTileRimLightDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileRimLightDimInLowPowerMode(enabled)
    }

    public func resetTileRimLightPreset() {
        gameViewModel.resetTileRimLightPreset()
    }

    public var boardShadowDepthPresetSnapshot: BoardShadowDepthPresetSnapshot? {
        gameViewModel.boardShadowDepthPresetSnapshot
    }

    public var lastBoardShadowDepthPresetError: BoardShadowDepthPresetError? {
        gameViewModel.lastBoardShadowDepthPresetError
    }

    @discardableResult
    public func selectBoardShadowDepth(_ depth: BoardShadowDepthOption) -> Bool {
        gameViewModel.selectBoardShadowDepth(depth)
    }

    @discardableResult
    public func setBoardShadowDepthSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardShadowDepthSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardShadowDepthFlattenInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardShadowDepthFlattenInLowPowerMode(enabled)
    }

    public func resetBoardShadowDepthPreset() {
        gameViewModel.resetBoardShadowDepthPreset()
    }

    public var tileSpecularSheenPresetSnapshot: TileSpecularSheenPresetSnapshot? {
        gameViewModel.tileSpecularSheenPresetSnapshot
    }

    public var lastTileSpecularSheenPresetError: TileSpecularSheenPresetError? {
        gameViewModel.lastTileSpecularSheenPresetError
    }

    @discardableResult
    public func selectTileSpecularSheenStyle(_ style: TileSpecularSheenStyle) -> Bool {
        gameViewModel.selectTileSpecularSheenStyle(style)
    }

    @discardableResult
    public func setTileSpecularSheenFollowTileValue(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSpecularSheenFollowTileValue(enabled)
    }

    @discardableResult
    public func setTileSpecularSheenSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSpecularSheenSoftenInDarkMode(enabled)
    }

    public func resetTileSpecularSheenPreset() {
        gameViewModel.resetTileSpecularSheenPreset()
    }

    public var boardMatteFinishPresetSnapshot: BoardMatteFinishPresetSnapshot? {
        gameViewModel.boardMatteFinishPresetSnapshot
    }

    public var lastBoardMatteFinishPresetError: BoardMatteFinishPresetError? {
        gameViewModel.lastBoardMatteFinishPresetError
    }

    @discardableResult
    public func selectBoardMatteFinishLevel(_ level: BoardMatteFinishLevel) -> Bool {
        gameViewModel.selectBoardMatteFinishLevel(level)
    }

    @discardableResult
    public func setBoardMatteFinishWarmInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardMatteFinishWarmInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardMatteFinishReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardMatteFinishReduceInLowPowerMode(enabled)
    }

    public func resetBoardMatteFinishPreset() {
        gameViewModel.resetBoardMatteFinishPreset()
    }

    public var tileInnerShadowPresetSnapshot: TileInnerShadowPresetSnapshot? {
        gameViewModel.tileInnerShadowPresetSnapshot
    }

    public var lastTileInnerShadowPresetError: TileInnerShadowPresetError? {
        gameViewModel.lastTileInnerShadowPresetError
    }

    @discardableResult
    public func selectTileInnerShadowDepth(_ depth: TileInnerShadowDepth) -> Bool {
        gameViewModel.selectTileInnerShadowDepth(depth)
    }

    @discardableResult
    public func setTileInnerShadowBottomEdgeOnly(_ enabled: Bool) -> Bool {
        gameViewModel.setTileInnerShadowBottomEdgeOnly(enabled)
    }

    @discardableResult
    public func setTileInnerShadowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileInnerShadowSoftenInDarkMode(enabled)
    }

    public func resetTileInnerShadowPreset() {
        gameViewModel.resetTileInnerShadowPreset()
    }

    public var boardCornerBevelPresetSnapshot: BoardCornerBevelPresetSnapshot? {
        gameViewModel.boardCornerBevelPresetSnapshot
    }

    public var lastBoardCornerBevelPresetError: BoardCornerBevelPresetError? {
        gameViewModel.lastBoardCornerBevelPresetError
    }

    @discardableResult
    public func selectBoardCornerBevelStyle(_ style: BoardCornerBevelStyle) -> Bool {
        gameViewModel.selectBoardCornerBevelStyle(style)
    }

    @discardableResult
    public func setBoardCornerBevelMatchBoardTheme(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardCornerBevelMatchBoardTheme(enabled)
    }

    @discardableResult
    public func setBoardCornerBevelSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardCornerBevelSoftenInDarkMode(enabled)
    }

    public func resetBoardCornerBevelPreset() {
        gameViewModel.resetBoardCornerBevelPreset()
    }

    public var boardSurfaceGrainPresetSnapshot: BoardSurfaceGrainPresetSnapshot? {
        gameViewModel.boardSurfaceGrainPresetSnapshot
    }

    public var lastBoardSurfaceGrainPresetError: BoardSurfaceGrainPresetError? {
        gameViewModel.lastBoardSurfaceGrainPresetError
    }

    @discardableResult
    public func selectBoardSurfaceGrainStyle(_ style: BoardSurfaceGrainStyle) -> Bool {
        gameViewModel.selectBoardSurfaceGrainStyle(style)
    }

    @discardableResult
    public func setBoardSurfaceGrainMatchBoardTheme(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSurfaceGrainMatchBoardTheme(enabled)
    }

    @discardableResult
    public func setBoardSurfaceGrainSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSurfaceGrainSoftenInDarkMode(enabled)
    }

    public func resetBoardSurfaceGrainPreset() {
        gameViewModel.resetBoardSurfaceGrainPreset()
    }

    public var tileDropBouncePresetSnapshot: TileDropBouncePresetSnapshot? {
        gameViewModel.tileDropBouncePresetSnapshot
    }

    public var lastTileDropBouncePresetError: TileDropBouncePresetError? {
        gameViewModel.lastTileDropBouncePresetError
    }

    @discardableResult
    public func selectTileDropBounceStyle(_ style: TileDropBounceStyle) -> Bool {
        gameViewModel.selectTileDropBounceStyle(style)
    }

    @discardableResult
    public func setTileDropBounceScaleWithTileValue(_ enabled: Bool) -> Bool {
        gameViewModel.setTileDropBounceScaleWithTileValue(enabled)
    }

    @discardableResult
    public func setTileDropBounceReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileDropBounceReduceInLowPowerMode(enabled)
    }

    public func resetTileDropBouncePreset() {
        gameViewModel.resetTileDropBouncePreset()
    }

    public var tileBevelEdgePresetSnapshot: TileBevelEdgePresetSnapshot? {
        gameViewModel.tileBevelEdgePresetSnapshot
    }

    public var lastTileBevelEdgePresetError: TileBevelEdgePresetError? {
        gameViewModel.lastTileBevelEdgePresetError
    }

    @discardableResult
    public func selectTileBevelEdgeStyle(_ style: TileBevelEdgeStyle) -> Bool {
        gameViewModel.selectTileBevelEdgeStyle(style)
    }

    @discardableResult
    public func setTileBevelEdgeHighlightTopEdge(_ enabled: Bool) -> Bool {
        gameViewModel.setTileBevelEdgeHighlightTopEdge(enabled)
    }

    @discardableResult
    public func setTileBevelEdgeSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileBevelEdgeSoftenInDarkMode(enabled)
    }

    public func resetTileBevelEdgePreset() {
        gameViewModel.resetTileBevelEdgePreset()
    }

    public var boardAmbientGlowPresetSnapshot: BoardAmbientGlowPresetSnapshot? {
        gameViewModel.boardAmbientGlowPresetSnapshot
    }

    public var lastBoardAmbientGlowPresetError: BoardAmbientGlowPresetError? {
        gameViewModel.lastBoardAmbientGlowPresetError
    }

    @discardableResult
    public func selectBoardAmbientGlowStyle(_ style: BoardAmbientGlowStyle) -> Bool {
        gameViewModel.selectBoardAmbientGlowStyle(style)
    }

    @discardableResult
    public func setBoardAmbientGlowFollowScoreTier(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardAmbientGlowFollowScoreTier(enabled)
    }

    @discardableResult
    public func setBoardAmbientGlowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardAmbientGlowSoftenInDarkMode(enabled)
    }

    public func resetBoardAmbientGlowPreset() {
        gameViewModel.resetBoardAmbientGlowPreset()
    }

    public var tileHighlightRingPresetSnapshot: TileHighlightRingPresetSnapshot? {
        gameViewModel.tileHighlightRingPresetSnapshot
    }

    public var lastTileHighlightRingPresetError: TileHighlightRingPresetError? {
        gameViewModel.lastTileHighlightRingPresetError
    }

    @discardableResult
    public func selectTileHighlightRingStyle(_ style: TileHighlightRingStyle) -> Bool {
        gameViewModel.selectTileHighlightRingStyle(style)
    }

    @discardableResult
    public func setTileHighlightRingEmphasizeHighTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileHighlightRingEmphasizeHighTiles(enabled)
    }

    @discardableResult
    public func setTileHighlightRingSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileHighlightRingSoftenInDarkMode(enabled)
    }

    public func resetTileHighlightRingPreset() {
        gameViewModel.resetTileHighlightRingPreset()
    }

    public var boardEdgeTrimPresetSnapshot: BoardEdgeTrimPresetSnapshot? {
        gameViewModel.boardEdgeTrimPresetSnapshot
    }

    public var lastBoardEdgeTrimPresetError: BoardEdgeTrimPresetError? {
        gameViewModel.lastBoardEdgeTrimPresetError
    }

    @discardableResult
    public func selectBoardEdgeTrimStyle(_ style: BoardEdgeTrimStyle) -> Bool {
        gameViewModel.selectBoardEdgeTrimStyle(style)
    }

    @discardableResult
    public func setBoardEdgeTrimMatchBoardTheme(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardEdgeTrimMatchBoardTheme(enabled)
    }

    @discardableResult
    public func setBoardEdgeTrimDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardEdgeTrimDimInLowPowerMode(enabled)
    }

    public func resetBoardEdgeTrimPreset() {
        gameViewModel.resetBoardEdgeTrimPreset()
    }

    public var boardPanelTintPresetSnapshot: BoardPanelTintPresetSnapshot? {
        gameViewModel.boardPanelTintPresetSnapshot
    }

    public var lastBoardPanelTintPresetError: BoardPanelTintPresetError? {
        gameViewModel.lastBoardPanelTintPresetError
    }

    @discardableResult
    public func selectBoardPanelTintStyle(_ style: BoardPanelTintStyle) -> Bool {
        gameViewModel.selectBoardPanelTintStyle(style)
    }

    @discardableResult
    public func setBoardPanelTintMatchBoardTheme(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardPanelTintMatchBoardTheme(enabled)
    }

    @discardableResult
    public func setBoardPanelTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardPanelTintSoftenInDarkMode(enabled)
    }

    public func resetBoardPanelTintPreset() {
        gameViewModel.resetBoardPanelTintPreset()
    }

    public var tileAccentFramePresetSnapshot: TileAccentFramePresetSnapshot? {
        gameViewModel.tileAccentFramePresetSnapshot
    }

    public var lastTileAccentFramePresetError: TileAccentFramePresetError? {
        gameViewModel.lastTileAccentFramePresetError
    }

    @discardableResult
    public func selectTileAccentFrameStyle(_ style: TileAccentFrameStyle) -> Bool {
        gameViewModel.selectTileAccentFrameStyle(style)
    }

    @discardableResult
    public func setTileAccentFrameEmphasizeHighTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileAccentFrameEmphasizeHighTiles(enabled)
    }

    @discardableResult
    public func setTileAccentFrameSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileAccentFrameSoftenInDarkMode(enabled)
    }

    public func resetTileAccentFramePreset() {
        gameViewModel.resetTileAccentFramePreset()
    }

    public var boardDepthRimPresetSnapshot: BoardDepthRimPresetSnapshot? {
        gameViewModel.boardDepthRimPresetSnapshot
    }

    public var lastBoardDepthRimPresetError: BoardDepthRimPresetError? {
        gameViewModel.lastBoardDepthRimPresetError
    }

    @discardableResult
    public func selectBoardDepthRimStyle(_ style: BoardDepthRimStyle) -> Bool {
        gameViewModel.selectBoardDepthRimStyle(style)
    }

    @discardableResult
    public func setBoardDepthRimFollowScoreTier(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardDepthRimFollowScoreTier(enabled)
    }

    @discardableResult
    public func setBoardDepthRimDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardDepthRimDimInLowPowerMode(enabled)
    }

    public func resetBoardDepthRimPreset() {
        gameViewModel.resetBoardDepthRimPreset()
    }

    public var boardVignetteEdgePresetSnapshot: BoardVignetteEdgePresetSnapshot? {
        gameViewModel.boardVignetteEdgePresetSnapshot
    }

    public var lastBoardVignetteEdgePresetError: BoardVignetteEdgePresetError? {
        gameViewModel.lastBoardVignetteEdgePresetError
    }

    @discardableResult
    public func selectBoardVignetteEdgeStyle(_ style: BoardVignetteEdgeStyle) -> Bool {
        gameViewModel.selectBoardVignetteEdgeStyle(style)
    }

    @discardableResult
    public func setBoardVignetteEdgeMatchBoardTheme(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardVignetteEdgeMatchBoardTheme(enabled)
    }

    @discardableResult
    public func setBoardVignetteEdgeSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardVignetteEdgeSoftenInDarkMode(enabled)
    }

    public func resetBoardVignetteEdgePreset() {
        gameViewModel.resetBoardVignetteEdgePreset()
    }

    public var tileFrostTintPresetSnapshot: TileFrostTintPresetSnapshot? {
        gameViewModel.tileFrostTintPresetSnapshot
    }

    public var lastTileFrostTintPresetError: TileFrostTintPresetError? {
        gameViewModel.lastTileFrostTintPresetError
    }

    @discardableResult
    public func selectTileFrostTintStyle(_ style: TileFrostTintStyle) -> Bool {
        gameViewModel.selectTileFrostTintStyle(style)
    }

    @discardableResult
    public func setTileFrostTintEmphasizeHighTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileFrostTintEmphasizeHighTiles(enabled)
    }

    @discardableResult
    public func setTileFrostTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileFrostTintSoftenInDarkMode(enabled)
    }

    public func resetTileFrostTintPreset() {
        gameViewModel.resetTileFrostTintPreset()
    }

    public var boardInlayLinePresetSnapshot: BoardInlayLinePresetSnapshot? {
        gameViewModel.boardInlayLinePresetSnapshot
    }

    public var lastBoardInlayLinePresetError: BoardInlayLinePresetError? {
        gameViewModel.lastBoardInlayLinePresetError
    }

    @discardableResult
    public func selectBoardInlayLineStyle(_ style: BoardInlayLineStyle) -> Bool {
        gameViewModel.selectBoardInlayLineStyle(style)
    }

    @discardableResult
    public func setBoardInlayLineFollowScoreTier(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInlayLineFollowScoreTier(enabled)
    }

    @discardableResult
    public func setBoardInlayLineDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInlayLineDimInLowPowerMode(enabled)
    }

    public func resetBoardInlayLinePreset() {
        gameViewModel.resetBoardInlayLinePreset()
    }

    public var tileOuterGlowPresetSnapshot: TileOuterGlowPresetSnapshot? {
        gameViewModel.tileOuterGlowPresetSnapshot
    }

    public var lastTileOuterGlowPresetError: TileOuterGlowPresetError? {
        gameViewModel.lastTileOuterGlowPresetError
    }

    @discardableResult
    public func selectTileOuterGlowStyle(_ style: TileOuterGlowStyle) -> Bool {
        gameViewModel.selectTileOuterGlowStyle(style)
    }

    @discardableResult
    public func setTileOuterGlowEmphasizeHighTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileOuterGlowEmphasizeHighTiles(enabled)
    }

    @discardableResult
    public func setTileOuterGlowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileOuterGlowSoftenInDarkMode(enabled)
    }

    public func resetTileOuterGlowPreset() {
        gameViewModel.resetTileOuterGlowPreset()
    }

    public var boardOuterShadowPresetSnapshot: BoardOuterShadowPresetSnapshot? {
        gameViewModel.boardOuterShadowPresetSnapshot
    }

    public var lastBoardOuterShadowPresetError: BoardOuterShadowPresetError? {
        gameViewModel.lastBoardOuterShadowPresetError
    }

    @discardableResult
    public func selectBoardOuterShadowStyle(_ style: BoardOuterShadowStyle) -> Bool {
        gameViewModel.selectBoardOuterShadowStyle(style)
    }

    @discardableResult
    public func setBoardOuterShadowLiftOnActiveMove(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardOuterShadowLiftOnActiveMove(enabled)
    }

    @discardableResult
    public func setBoardOuterShadowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardOuterShadowSoftenInDarkMode(enabled)
    }

    public func resetBoardOuterShadowPreset() {
        gameViewModel.resetBoardOuterShadowPreset()
    }

    public var tileSatinSheenPresetSnapshot: TileSatinSheenPresetSnapshot? {
        gameViewModel.tileSatinSheenPresetSnapshot
    }

    public var lastTileSatinSheenPresetError: TileSatinSheenPresetError? {
        gameViewModel.lastTileSatinSheenPresetError
    }

    @discardableResult
    public func selectTileSatinSheenStyle(_ style: TileSatinSheenStyle) -> Bool {
        gameViewModel.selectTileSatinSheenStyle(style)
    }

    @discardableResult
    public func setTileSatinSheenBoostOnHighTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSatinSheenBoostOnHighTiles(enabled)
    }

    @discardableResult
    public func setTileSatinSheenMuteInReducedMotion(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSatinSheenMuteInReducedMotion(enabled)
    }

    public func resetTileSatinSheenPreset() {
        gameViewModel.resetTileSatinSheenPreset()
    }

    public var boardInnerFramePresetSnapshot: BoardInnerFramePresetSnapshot? {
        gameViewModel.boardInnerFramePresetSnapshot
    }

    public var lastBoardInnerFramePresetError: BoardInnerFramePresetError? {
        gameViewModel.lastBoardInnerFramePresetError
    }

    @discardableResult
    public func selectBoardInnerFrameStyle(_ style: BoardInnerFrameStyle) -> Bool {
        gameViewModel.selectBoardInnerFrameStyle(style)
    }

    @discardableResult
    public func setBoardInnerFrameEmphasizeOnHighScore(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInnerFrameEmphasizeOnHighScore(enabled)
    }

    @discardableResult
    public func setBoardInnerFrameDimWhenPaused(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInnerFrameDimWhenPaused(enabled)
    }

    public func resetBoardInnerFramePreset() {
        gameViewModel.resetBoardInnerFramePreset()
    }

    public var tileInnerGlowPresetSnapshot: TileInnerGlowPresetSnapshot? {
        gameViewModel.tileInnerGlowPresetSnapshot
    }

    public var lastTileInnerGlowPresetError: TileInnerGlowPresetError? {
        gameViewModel.lastTileInnerGlowPresetError
    }

    @discardableResult
    public func selectTileInnerGlowStyle(_ style: TileInnerGlowStyle) -> Bool {
        gameViewModel.selectTileInnerGlowStyle(style)
    }

    @discardableResult
    public func setTileInnerGlowBoostOnMergeChain(_ enabled: Bool) -> Bool {
        gameViewModel.setTileInnerGlowBoostOnMergeChain(enabled)
    }

    @discardableResult
    public func setTileInnerGlowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileInnerGlowSoftenInDarkMode(enabled)
    }

    public func resetTileInnerGlowPreset() {
        gameViewModel.resetTileInnerGlowPreset()
    }

    public var boardSurfaceSheenPresetSnapshot: BoardSurfaceSheenPresetSnapshot? {
        gameViewModel.boardSurfaceSheenPresetSnapshot
    }

    public var lastBoardSurfaceSheenPresetError: BoardSurfaceSheenPresetError? {
        gameViewModel.lastBoardSurfaceSheenPresetError
    }

    @discardableResult
    public func selectBoardSurfaceSheenStyle(_ style: BoardSurfaceSheenStyle) -> Bool {
        gameViewModel.selectBoardSurfaceSheenStyle(style)
    }

    @discardableResult
    public func setBoardSurfaceSheenShiftWithTheme(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSurfaceSheenShiftWithTheme(enabled)
    }

    @discardableResult
    public func setBoardSurfaceSheenDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSurfaceSheenDimInLowPowerMode(enabled)
    }

    public func resetBoardSurfaceSheenPreset() {
        gameViewModel.resetBoardSurfaceSheenPreset()
    }

    public var tileMatteFinishPresetSnapshot: TileMatteFinishPresetSnapshot? {
        gameViewModel.tileMatteFinishPresetSnapshot
    }

    public var lastTileMatteFinishPresetError: TileMatteFinishPresetError? {
        gameViewModel.lastTileMatteFinishPresetError
    }

    @discardableResult
    public func selectTileMatteFinishStyle(_ style: TileMatteFinishStyle) -> Bool {
        gameViewModel.selectTileMatteFinishStyle(style)
    }

    @discardableResult
    public func setTileMatteFinishEnhanceLowTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileMatteFinishEnhanceLowTiles(enabled)
    }

    @discardableResult
    public func setTileMatteFinishReduceWhenPaused(_ enabled: Bool) -> Bool {
        gameViewModel.setTileMatteFinishReduceWhenPaused(enabled)
    }

    public func resetTileMatteFinishPreset() {
        gameViewModel.resetTileMatteFinishPreset()
    }

    public var boardRimGlowPresetSnapshot: BoardRimGlowPresetSnapshot? {
        gameViewModel.boardRimGlowPresetSnapshot
    }

    public var lastBoardRimGlowPresetError: BoardRimGlowPresetError? {
        gameViewModel.lastBoardRimGlowPresetError
    }

    @discardableResult
    public func selectBoardRimGlowStyle(_ style: BoardRimGlowStyle) -> Bool {
        gameViewModel.selectBoardRimGlowStyle(style)
    }

    @discardableResult
    public func setBoardRimGlowPulseOnHighScore(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardRimGlowPulseOnHighScore(enabled)
    }

    @discardableResult
    public func setBoardRimGlowDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardRimGlowDimInLowPowerMode(enabled)
    }

    public func resetBoardRimGlowPreset() {
        gameViewModel.resetBoardRimGlowPreset()
    }

    public var tileEdgeGlintPresetSnapshot: TileEdgeGlintPresetSnapshot? {
        gameViewModel.tileEdgeGlintPresetSnapshot
    }

    public var lastTileEdgeGlintPresetError: TileEdgeGlintPresetError? {
        gameViewModel.lastTileEdgeGlintPresetError
    }

    @discardableResult
    public func selectTileEdgeGlintStyle(_ style: TileEdgeGlintStyle) -> Bool {
        gameViewModel.selectTileEdgeGlintStyle(style)
    }

    @discardableResult
    public func setTileEdgeGlintBoostOnHighTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileEdgeGlintBoostOnHighTiles(enabled)
    }

    @discardableResult
    public func setTileEdgeGlintMuteInReducedMotion(_ enabled: Bool) -> Bool {
        gameViewModel.setTileEdgeGlintMuteInReducedMotion(enabled)
    }

    public func resetTileEdgeGlintPreset() {
        gameViewModel.resetTileEdgeGlintPreset()
    }

    public var boardOuterBevelPresetSnapshot: BoardOuterBevelPresetSnapshot? {
        gameViewModel.boardOuterBevelPresetSnapshot
    }

    public var lastBoardOuterBevelPresetError: BoardOuterBevelPresetError? {
        gameViewModel.lastBoardOuterBevelPresetError
    }

    @discardableResult
    public func selectBoardOuterBevelStyle(_ style: BoardOuterBevelStyle) -> Bool {
        gameViewModel.selectBoardOuterBevelStyle(style)
    }

    @discardableResult
    public func setBoardOuterBevelEmphasizeInFocusMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardOuterBevelEmphasizeInFocusMode(enabled)
    }

    @discardableResult
    public func setBoardOuterBevelSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardOuterBevelSoftenInDarkMode(enabled)
    }

    public func resetBoardOuterBevelPreset() {
        gameViewModel.resetBoardOuterBevelPreset()
    }

    public var tileCornerTintPresetSnapshot: TileCornerTintPresetSnapshot? {
        gameViewModel.tileCornerTintPresetSnapshot
    }

    public var lastTileCornerTintPresetError: TileCornerTintPresetError? {
        gameViewModel.lastTileCornerTintPresetError
    }

    @discardableResult
    public func selectTileCornerTintStyle(_ style: TileCornerTintStyle) -> Bool {
        gameViewModel.selectTileCornerTintStyle(style)
    }

    @discardableResult
    public func setTileCornerTintAccentHighTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerTintAccentHighTiles(enabled)
    }

    @discardableResult
    public func setTileCornerTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCornerTintSoftenInDarkMode(enabled)
    }

    public func resetTileCornerTintPreset() {
        gameViewModel.resetTileCornerTintPreset()
    }

    public var boardSoftBorderPresetSnapshot: BoardSoftBorderPresetSnapshot? {
        gameViewModel.boardSoftBorderPresetSnapshot
    }

    public var lastBoardSoftBorderPresetError: BoardSoftBorderPresetError? {
        gameViewModel.lastBoardSoftBorderPresetError
    }

    @discardableResult
    public func selectBoardSoftBorderStyle(_ style: BoardSoftBorderStyle) -> Bool {
        gameViewModel.selectBoardSoftBorderStyle(style)
    }

    @discardableResult
    public func setBoardSoftBorderHighlightActiveBoard(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSoftBorderHighlightActiveBoard(enabled)
    }

    @discardableResult
    public func setBoardSoftBorderDimWhenPaused(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSoftBorderDimWhenPaused(enabled)
    }

    public func resetBoardSoftBorderPreset() {
        gameViewModel.resetBoardSoftBorderPreset()
    }

    public var tileFaceGrainPresetSnapshot: TileFaceGrainPresetSnapshot? {
        gameViewModel.tileFaceGrainPresetSnapshot
    }

    public var lastTileFaceGrainPresetError: TileFaceGrainPresetError? {
        gameViewModel.lastTileFaceGrainPresetError
    }

    @discardableResult
    public func selectTileFaceGrainStyle(_ style: TileFaceGrainStyle) -> Bool {
        gameViewModel.selectTileFaceGrainStyle(style)
    }

    @discardableResult
    public func setTileFaceGrainDeepenOnWarmTheme(_ enabled: Bool) -> Bool {
        gameViewModel.setTileFaceGrainDeepenOnWarmTheme(enabled)
    }

    @discardableResult
    public func setTileFaceGrainReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileFaceGrainReduceInLowPowerMode(enabled)
    }

    public func resetTileFaceGrainPreset() {
        gameViewModel.resetTileFaceGrainPreset()
    }

    public var boardEdgeShadowPresetSnapshot: BoardEdgeShadowPresetSnapshot? {
        gameViewModel.boardEdgeShadowPresetSnapshot
    }

    public var lastBoardEdgeShadowPresetError: BoardEdgeShadowPresetError? {
        gameViewModel.lastBoardEdgeShadowPresetError
    }

    @discardableResult
    public func selectBoardEdgeShadowStyle(_ style: BoardEdgeShadowStyle) -> Bool {
        gameViewModel.selectBoardEdgeShadowStyle(style)
    }

    @discardableResult
    public func setBoardEdgeShadowExpandOnMove(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardEdgeShadowExpandOnMove(enabled)
    }

    @discardableResult
    public func setBoardEdgeShadowSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardEdgeShadowSoftenInDarkMode(enabled)
    }

    public func resetBoardEdgeShadowPreset() {
        gameViewModel.resetBoardEdgeShadowPreset()
    }

    public var tileSubtleRimPresetSnapshot: TileSubtleRimPresetSnapshot? {
        gameViewModel.tileSubtleRimPresetSnapshot
    }

    public var lastTileSubtleRimPresetError: TileSubtleRimPresetError? {
        gameViewModel.lastTileSubtleRimPresetError
    }

    @discardableResult
    public func selectTileSubtleRimStyle(_ style: TileSubtleRimStyle) -> Bool {
        gameViewModel.selectTileSubtleRimStyle(style)
    }

    @discardableResult
    public func setTileSubtleRimBrightenHighTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSubtleRimBrightenHighTiles(enabled)
    }

    @discardableResult
    public func setTileSubtleRimMuteWhenPaused(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSubtleRimMuteWhenPaused(enabled)
    }

    public func resetTileSubtleRimPreset() {
        gameViewModel.resetTileSubtleRimPreset()
    }

    public var boardAccentGlowPresetSnapshot: BoardAccentGlowPresetSnapshot? {
        gameViewModel.boardAccentGlowPresetSnapshot
    }

    public var lastBoardAccentGlowPresetError: BoardAccentGlowPresetError? {
        gameViewModel.lastBoardAccentGlowPresetError
    }

    @discardableResult
    public func selectBoardAccentGlowStyle(_ style: BoardAccentGlowStyle) -> Bool {
        gameViewModel.selectBoardAccentGlowStyle(style)
    }

    @discardableResult
    public func setBoardAccentGlowReactToNewBest(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardAccentGlowReactToNewBest(enabled)
    }

    @discardableResult
    public func setBoardAccentGlowDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardAccentGlowDimInLowPowerMode(enabled)
    }

    public func resetBoardAccentGlowPreset() {
        gameViewModel.resetBoardAccentGlowPreset()
    }

    public var boardMatBorderPresetSnapshot: BoardMatBorderPresetSnapshot? {
        gameViewModel.boardMatBorderPresetSnapshot
    }

    public var lastBoardMatBorderPresetError: BoardMatBorderPresetError? {
        gameViewModel.lastBoardMatBorderPresetError
    }

    @discardableResult
    public func selectBoardMatBorderStyle(_ style: BoardMatBorderStyle) -> Bool {
        gameViewModel.selectBoardMatBorderStyle(style)
    }

    @discardableResult
    public func setBoardMatBorderExpandOnLargeBoard(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardMatBorderExpandOnLargeBoard(enabled)
    }

    @discardableResult
    public func setBoardMatBorderMuteInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardMatBorderMuteInDarkMode(enabled)
    }

    public func resetBoardMatBorderPreset() {
        gameViewModel.resetBoardMatBorderPreset()
    }

    public var tileEdgeFadePresetSnapshot: TileEdgeFadePresetSnapshot? {
        gameViewModel.tileEdgeFadePresetSnapshot
    }

    public var lastTileEdgeFadePresetError: TileEdgeFadePresetError? {
        gameViewModel.lastTileEdgeFadePresetError
    }

    @discardableResult
    public func selectTileEdgeFadeStyle(_ style: TileEdgeFadeStyle) -> Bool {
        gameViewModel.selectTileEdgeFadeStyle(style)
    }

    @discardableResult
    public func setTileEdgeFadeSoftenLowTiles(_ enabled: Bool) -> Bool {
        gameViewModel.setTileEdgeFadeSoftenLowTiles(enabled)
    }

    @discardableResult
    public func setTileEdgeFadeReduceWhenPaused(_ enabled: Bool) -> Bool {
        gameViewModel.setTileEdgeFadeReduceWhenPaused(enabled)
    }

    public func resetTileEdgeFadePreset() {
        gameViewModel.resetTileEdgeFadePreset()
    }

    public var boardInsetGlowPresetSnapshot: BoardInsetGlowPresetSnapshot? {
        gameViewModel.boardInsetGlowPresetSnapshot
    }

    public var lastBoardInsetGlowPresetError: BoardInsetGlowPresetError? {
        gameViewModel.lastBoardInsetGlowPresetError
    }

    @discardableResult
    public func selectBoardInsetGlowStyle(_ style: BoardInsetGlowStyle) -> Bool {
        gameViewModel.selectBoardInsetGlowStyle(style)
    }

    @discardableResult
    public func setBoardInsetGlowBoostOnStreak(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInsetGlowBoostOnStreak(enabled)
    }

    @discardableResult
    public func setBoardInsetGlowDimInLowPowerMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInsetGlowDimInLowPowerMode(enabled)
    }

    public func resetBoardInsetGlowPreset() {
        gameViewModel.resetBoardInsetGlowPreset()
    }

    public var tileSurfaceHaloPresetSnapshot: TileSurfaceHaloPresetSnapshot? {
        gameViewModel.tileSurfaceHaloPresetSnapshot
    }

    public var lastTileSurfaceHaloPresetError: TileSurfaceHaloPresetError? {
        gameViewModel.lastTileSurfaceHaloPresetError
    }

    @discardableResult
    public func selectTileSurfaceHaloStyle(_ style: TileSurfaceHaloStyle) -> Bool {
        gameViewModel.selectTileSurfaceHaloStyle(style)
    }

    @discardableResult
    public func setTileSurfaceHaloAmplifyOnMerge(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSurfaceHaloAmplifyOnMerge(enabled)
    }

    @discardableResult
    public func setTileSurfaceHaloSoftenInReducedMotion(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSurfaceHaloSoftenInReducedMotion(enabled)
    }

    public func resetTileSurfaceHaloPreset() {
        gameViewModel.resetTileSurfaceHaloPreset()
    }

    public var tileSoftGlowPresetSnapshot: TileSoftGlowPresetSnapshot? {
        gameViewModel.tileSoftGlowPresetSnapshot
    }

    public var lastTileSoftGlowPresetError: TileSoftGlowPresetError? {
        gameViewModel.lastTileSoftGlowPresetError
    }

    @discardableResult
    public func selectTileSoftGlowStyle(_ style: TileSoftGlowStyle) -> Bool {
        gameViewModel.selectTileSoftGlowStyle(style)
    }

    @discardableResult
    public func setTileSoftGlowBoostOnHighTile(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSoftGlowBoostOnHighTile(enabled)
    }

    @discardableResult
    public func setTileSoftGlowSoftenInNightMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSoftGlowSoftenInNightMode(enabled)
    }

    public func resetTileSoftGlowPreset() {
        gameViewModel.resetTileSoftGlowPreset()
    }

    public var tileTopSheenPresetSnapshot: TileTopSheenPresetSnapshot? {
        gameViewModel.tileTopSheenPresetSnapshot
    }

    public var lastTileTopSheenPresetError: TileTopSheenPresetError? {
        gameViewModel.lastTileTopSheenPresetError
    }

    @discardableResult
    public func selectTileTopSheenStyle(_ style: TileTopSheenStyle) -> Bool {
        gameViewModel.selectTileTopSheenStyle(style)
    }

    @discardableResult
    public func setTileTopSheenTiltWithDeviceAngle(_ enabled: Bool) -> Bool {
        gameViewModel.setTileTopSheenTiltWithDeviceAngle(enabled)
    }

    @discardableResult
    public func setTileTopSheenSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileTopSheenSoftenInDarkMode(enabled)
    }

    public func resetTileTopSheenPreset() {
        gameViewModel.resetTileTopSheenPreset()
    }

    public var boardEdgeSheenPresetSnapshot: BoardEdgeSheenPresetSnapshot? {
        gameViewModel.boardEdgeSheenPresetSnapshot
    }

    public var lastBoardEdgeSheenPresetError: BoardEdgeSheenPresetError? {
        gameViewModel.lastBoardEdgeSheenPresetError
    }

    @discardableResult
    public func selectBoardEdgeSheenStyle(_ style: BoardEdgeSheenStyle) -> Bool {
        gameViewModel.selectBoardEdgeSheenStyle(style)
    }

    @discardableResult
    public func setBoardEdgeSheenSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardEdgeSheenSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardEdgeSheenBoostOnCombo(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardEdgeSheenBoostOnCombo(enabled)
    }

    public func resetBoardEdgeSheenPreset() {
        gameViewModel.resetBoardEdgeSheenPreset()
    }

    public var tileInnerTintPresetSnapshot: TileInnerTintPresetSnapshot? {
        gameViewModel.tileInnerTintPresetSnapshot
    }

    public var lastTileInnerTintPresetError: TileInnerTintPresetError? {
        gameViewModel.lastTileInnerTintPresetError
    }

    @discardableResult
    public func selectTileInnerTintStyle(_ style: TileInnerTintStyle) -> Bool {
        gameViewModel.selectTileInnerTintStyle(style)
    }

    @discardableResult
    public func setTileInnerTintBoostOnMerge(_ enabled: Bool) -> Bool {
        gameViewModel.setTileInnerTintBoostOnMerge(enabled)
    }

    @discardableResult
    public func setTileInnerTintSoftenInLightMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileInnerTintSoftenInLightMode(enabled)
    }

    public func resetTileInnerTintPreset() {
        gameViewModel.resetTileInnerTintPreset()
    }

    public var boardOuterTintPresetSnapshot: BoardOuterTintPresetSnapshot? {
        gameViewModel.boardOuterTintPresetSnapshot
    }

    public var lastBoardOuterTintPresetError: BoardOuterTintPresetError? {
        gameViewModel.lastBoardOuterTintPresetError
    }

    @discardableResult
    public func selectBoardOuterTintStyle(_ style: BoardOuterTintStyle) -> Bool {
        gameViewModel.selectBoardOuterTintStyle(style)
    }

    @discardableResult
    public func setBoardOuterTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardOuterTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardOuterTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardOuterTintMatchAccentColor(enabled)
    }

    public func resetBoardOuterTintPreset() {
        gameViewModel.resetBoardOuterTintPreset()
    }

    public var tileFaceTintPresetSnapshot: TileFaceTintPresetSnapshot? {
        gameViewModel.tileFaceTintPresetSnapshot
    }

    public var lastTileFaceTintPresetError: TileFaceTintPresetError? {
        gameViewModel.lastTileFaceTintPresetError
    }

    @discardableResult
    public func selectTileFaceTintStyle(_ style: TileFaceTintStyle) -> Bool {
        gameViewModel.selectTileFaceTintStyle(style)
    }

    @discardableResult
    public func setTileFaceTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileFaceTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileFaceTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setTileFaceTintMatchAccentColor(enabled)
    }

    public func resetTileFaceTintPreset() {
        gameViewModel.resetTileFaceTintPreset()
    }

    public var boardSubtleTintPresetSnapshot: BoardSubtleTintPresetSnapshot? {
        gameViewModel.boardSubtleTintPresetSnapshot
    }

    public var lastBoardSubtleTintPresetError: BoardSubtleTintPresetError? {
        gameViewModel.lastBoardSubtleTintPresetError
    }

    @discardableResult
    public func selectBoardSubtleTintStyle(_ style: BoardSubtleTintStyle) -> Bool {
        gameViewModel.selectBoardSubtleTintStyle(style)
    }

    @discardableResult
    public func setBoardSubtleTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSubtleTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardSubtleTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSubtleTintMatchAccentColor(enabled)
    }

    public func resetBoardSubtleTintPreset() {
        gameViewModel.resetBoardSubtleTintPreset()
    }

    public var tileEdgeTintPresetSnapshot: TileEdgeTintPresetSnapshot? {
        gameViewModel.tileEdgeTintPresetSnapshot
    }

    public var lastTileEdgeTintPresetError: TileEdgeTintPresetError? {
        gameViewModel.lastTileEdgeTintPresetError
    }

    @discardableResult
    public func selectTileEdgeTintStyle(_ style: TileEdgeTintStyle) -> Bool {
        gameViewModel.selectTileEdgeTintStyle(style)
    }

    @discardableResult
    public func setTileEdgeTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileEdgeTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileEdgeTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setTileEdgeTintMatchAccentColor(enabled)
    }

    public func resetTileEdgeTintPreset() {
        gameViewModel.resetTileEdgeTintPreset()
    }

    public var boardEdgeTintPresetSnapshot: BoardEdgeTintPresetSnapshot? {
        gameViewModel.boardEdgeTintPresetSnapshot
    }

    public var lastBoardEdgeTintPresetError: BoardEdgeTintPresetError? {
        gameViewModel.lastBoardEdgeTintPresetError
    }

    @discardableResult
    public func selectBoardEdgeTintStyle(_ style: BoardEdgeTintStyle) -> Bool {
        gameViewModel.selectBoardEdgeTintStyle(style)
    }

    @discardableResult
    public func setBoardEdgeTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardEdgeTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardEdgeTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardEdgeTintMatchAccentColor(enabled)
    }

    public func resetBoardEdgeTintPreset() {
        gameViewModel.resetBoardEdgeTintPreset()
    }

    public var boardTopTintPresetSnapshot: BoardTopTintPresetSnapshot? {
        gameViewModel.boardTopTintPresetSnapshot
    }

    public var lastBoardTopTintPresetError: BoardTopTintPresetError? {
        gameViewModel.lastBoardTopTintPresetError
    }

    @discardableResult
    public func selectBoardTopTintStyle(_ style: BoardTopTintStyle) -> Bool {
        gameViewModel.selectBoardTopTintStyle(style)
    }

    @discardableResult
    public func setBoardTopTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardTopTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardTopTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardTopTintMatchAccentColor(enabled)
    }

    public func resetBoardTopTintPreset() {
        gameViewModel.resetBoardTopTintPreset()
    }

    public var tileTopTintPresetSnapshot: TileTopTintPresetSnapshot? {
        gameViewModel.tileTopTintPresetSnapshot
    }

    public var lastTileTopTintPresetError: TileTopTintPresetError? {
        gameViewModel.lastTileTopTintPresetError
    }

    @discardableResult
    public func selectTileTopTintStyle(_ style: TileTopTintStyle) -> Bool {
        gameViewModel.selectTileTopTintStyle(style)
    }

    @discardableResult
    public func setTileTopTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileTopTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileTopTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setTileTopTintMatchAccentColor(enabled)
    }

    public func resetTileTopTintPreset() {
        gameViewModel.resetTileTopTintPreset()
    }

    public var boardBottomTintPresetSnapshot: BoardBottomTintPresetSnapshot? {
        gameViewModel.boardBottomTintPresetSnapshot
    }

    public var lastBoardBottomTintPresetError: BoardBottomTintPresetError? {
        gameViewModel.lastBoardBottomTintPresetError
    }

    @discardableResult
    public func selectBoardBottomTintStyle(_ style: BoardBottomTintStyle) -> Bool {
        gameViewModel.selectBoardBottomTintStyle(style)
    }

    @discardableResult
    public func setBoardBottomTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBottomTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardBottomTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBottomTintMatchAccentColor(enabled)
    }

    public func resetBoardBottomTintPreset() {
        gameViewModel.resetBoardBottomTintPreset()
    }

    public var tileBottomTintPresetSnapshot: TileBottomTintPresetSnapshot? {
        gameViewModel.tileBottomTintPresetSnapshot
    }

    public var lastTileBottomTintPresetError: TileBottomTintPresetError? {
        gameViewModel.lastTileBottomTintPresetError
    }

    @discardableResult
    public func selectTileBottomTintStyle(_ style: TileBottomTintStyle) -> Bool {
        gameViewModel.selectTileBottomTintStyle(style)
    }

    @discardableResult
    public func setTileBottomTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileBottomTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileBottomTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setTileBottomTintMatchAccentColor(enabled)
    }

    public func resetTileBottomTintPreset() {
        gameViewModel.resetTileBottomTintPreset()
    }

    public var boardLeftTintPresetSnapshot: BoardLeftTintPresetSnapshot? {
        gameViewModel.boardLeftTintPresetSnapshot
    }

    public var lastBoardLeftTintPresetError: BoardLeftTintPresetError? {
        gameViewModel.lastBoardLeftTintPresetError
    }

    @discardableResult
    public func selectBoardLeftTintStyle(_ style: BoardLeftTintStyle) -> Bool {
        gameViewModel.selectBoardLeftTintStyle(style)
    }

    @discardableResult
    public func setBoardLeftTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardLeftTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardLeftTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardLeftTintMatchAccentColor(enabled)
    }

    public func resetBoardLeftTintPreset() {
        gameViewModel.resetBoardLeftTintPreset()
    }

    public var boardRightTintPresetSnapshot: BoardRightTintPresetSnapshot? {
        gameViewModel.boardRightTintPresetSnapshot
    }

    public var lastBoardRightTintPresetError: BoardRightTintPresetError? {
        gameViewModel.lastBoardRightTintPresetError
    }

    @discardableResult
    public func selectBoardRightTintStyle(_ style: BoardRightTintStyle) -> Bool {
        gameViewModel.selectBoardRightTintStyle(style)
    }

    @discardableResult
    public func setBoardRightTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardRightTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardRightTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardRightTintMatchAccentColor(enabled)
    }

    public func resetBoardRightTintPreset() {
        gameViewModel.resetBoardRightTintPreset()
    }

    public var tileRightTintPresetSnapshot: TileRightTintPresetSnapshot? {
        gameViewModel.tileRightTintPresetSnapshot
    }

    public var lastTileRightTintPresetError: TileRightTintPresetError? {
        gameViewModel.lastTileRightTintPresetError
    }

    @discardableResult
    public func selectTileRightTintStyle(_ style: TileRightTintStyle) -> Bool {
        gameViewModel.selectTileRightTintStyle(style)
    }

    @discardableResult
    public func setTileRightTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileRightTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileRightTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setTileRightTintMatchAccentColor(enabled)
    }

    public func resetTileRightTintPreset() {
        gameViewModel.resetTileRightTintPreset()
    }

    public var tileLeftTintPresetSnapshot: TileLeftTintPresetSnapshot? {
        gameViewModel.tileLeftTintPresetSnapshot
    }

    public var lastTileLeftTintPresetError: TileLeftTintPresetError? {
        gameViewModel.lastTileLeftTintPresetError
    }

    @discardableResult
    public func selectTileLeftTintStyle(_ style: TileLeftTintStyle) -> Bool {
        gameViewModel.selectTileLeftTintStyle(style)
    }

    @discardableResult
    public func setTileLeftTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileLeftTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileLeftTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setTileLeftTintMatchAccentColor(enabled)
    }

    public func resetTileLeftTintPreset() {
        gameViewModel.resetTileLeftTintPreset()
    }

    public var boardCenterTintPresetSnapshot: BoardCenterTintPresetSnapshot? {
        gameViewModel.boardCenterTintPresetSnapshot
    }

    public var lastBoardCenterTintPresetError: BoardCenterTintPresetError? {
        gameViewModel.lastBoardCenterTintPresetError
    }

    @discardableResult
    public func selectBoardCenterTintStyle(_ style: BoardCenterTintStyle) -> Bool {
        gameViewModel.selectBoardCenterTintStyle(style)
    }

    @discardableResult
    public func setBoardCenterTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardCenterTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardCenterTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardCenterTintMatchAccentColor(enabled)
    }

    public func resetBoardCenterTintPreset() {
        gameViewModel.resetBoardCenterTintPreset()
    }

    public var tileCenterTintPresetSnapshot: TileCenterTintPresetSnapshot? {
        gameViewModel.tileCenterTintPresetSnapshot
    }

    public var lastTileCenterTintPresetError: TileCenterTintPresetError? {
        gameViewModel.lastTileCenterTintPresetError
    }

    @discardableResult
    public func selectTileCenterTintStyle(_ style: TileCenterTintStyle) -> Bool {
        gameViewModel.selectTileCenterTintStyle(style)
    }

    @discardableResult
    public func setTileCenterTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCenterTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileCenterTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setTileCenterTintMatchAccentColor(enabled)
    }

    public func resetTileCenterTintPreset() {
        gameViewModel.resetTileCenterTintPreset()
    }

    public var boardInnerTintPresetSnapshot: BoardInnerTintPresetSnapshot? {
        gameViewModel.boardInnerTintPresetSnapshot
    }

    public var lastBoardInnerTintPresetError: BoardInnerTintPresetError? {
        gameViewModel.lastBoardInnerTintPresetError
    }

    @discardableResult
    public func selectBoardInnerTintStyle(_ style: BoardInnerTintStyle) -> Bool {
        gameViewModel.selectBoardInnerTintStyle(style)
    }

    @discardableResult
    public func setBoardInnerTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInnerTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardInnerTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardInnerTintMatchAccentColor(enabled)
    }

    public func resetBoardInnerTintPreset() {
        gameViewModel.resetBoardInnerTintPreset()
    }

    public var boardBackTintPresetSnapshot: BoardBackTintPresetSnapshot? {
        gameViewModel.boardBackTintPresetSnapshot
    }

    public var lastBoardBackTintPresetError: BoardBackTintPresetError? {
        gameViewModel.lastBoardBackTintPresetError
    }

    @discardableResult
    public func selectBoardBackTintStyle(_ style: BoardBackTintStyle) -> Bool {
        gameViewModel.selectBoardBackTintStyle(style)
    }

    @discardableResult
    public func setBoardBackTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBackTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardBackTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBackTintMatchAccentColor(enabled)
    }

    public func resetBoardBackTintPreset() {
        gameViewModel.resetBoardBackTintPreset()
    }

    public var tileBackTintPresetSnapshot: TileBackTintPresetSnapshot? {
        gameViewModel.tileBackTintPresetSnapshot
    }

    public var lastTileBackTintPresetError: TileBackTintPresetError? {
        gameViewModel.lastTileBackTintPresetError
    }

    @discardableResult
    public func selectTileBackTintStyle(_ style: TileBackTintStyle) -> Bool {
        gameViewModel.selectTileBackTintStyle(style)
    }

    @discardableResult
    public func setTileBackTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileBackTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileBackTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setTileBackTintMatchAccentColor(enabled)
    }

    public func resetTileBackTintPreset() {
        gameViewModel.resetTileBackTintPreset()
    }

    public var boardBaseTintPresetSnapshot: BoardBaseTintPresetSnapshot? {
        gameViewModel.boardBaseTintPresetSnapshot
    }

    public var lastBoardBaseTintPresetError: BoardBaseTintPresetError? {
        gameViewModel.lastBoardBaseTintPresetError
    }

    @discardableResult
    public func selectBoardBaseTintStyle(_ style: BoardBaseTintStyle) -> Bool {
        gameViewModel.selectBoardBaseTintStyle(style)
    }

    @discardableResult
    public func setBoardBaseTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBaseTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardBaseTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardBaseTintMatchAccentColor(enabled)
    }

    public func resetBoardBaseTintPreset() {
        gameViewModel.resetBoardBaseTintPreset()
    }

    public var tileBaseTintPresetSnapshot: TileBaseTintPresetSnapshot? {
        gameViewModel.tileBaseTintPresetSnapshot
    }

    public var lastTileBaseTintPresetError: TileBaseTintPresetError? {
        gameViewModel.lastTileBaseTintPresetError
    }

    @discardableResult
    public func selectTileBaseTintStyle(_ style: TileBaseTintStyle) -> Bool {
        gameViewModel.selectTileBaseTintStyle(style)
    }

    @discardableResult
    public func setTileBaseTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileBaseTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileBaseTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setTileBaseTintMatchAccentColor(enabled)
    }

    public func resetTileBaseTintPreset() {
        gameViewModel.resetTileBaseTintPreset()
    }

    public var boardSurfaceTintPresetSnapshot: BoardSurfaceTintPresetSnapshot? {
        gameViewModel.boardSurfaceTintPresetSnapshot
    }

    public var lastBoardSurfaceTintPresetError: BoardSurfaceTintPresetError? {
        gameViewModel.lastBoardSurfaceTintPresetError
    }

    @discardableResult
    public func selectBoardSurfaceTintStyle(_ style: BoardSurfaceTintStyle) -> Bool {
        gameViewModel.selectBoardSurfaceTintStyle(style)
    }

    @discardableResult
    public func setBoardSurfaceTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSurfaceTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setBoardSurfaceTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setBoardSurfaceTintMatchAccentColor(enabled)
    }

    public func resetBoardSurfaceTintPreset() {
        gameViewModel.resetBoardSurfaceTintPreset()
    }

    public var tileSurfaceTintPresetSnapshot: TileSurfaceTintPresetSnapshot? {
        gameViewModel.tileSurfaceTintPresetSnapshot
    }

    public var lastTileSurfaceTintPresetError: TileSurfaceTintPresetError? {
        gameViewModel.lastTileSurfaceTintPresetError
    }

    @discardableResult
    public func selectTileSurfaceTintStyle(_ style: TileSurfaceTintStyle) -> Bool {
        gameViewModel.selectTileSurfaceTintStyle(style)
    }

    @discardableResult
    public func setTileSurfaceTintSoftenInDarkMode(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSurfaceTintSoftenInDarkMode(enabled)
    }

    @discardableResult
    public func setTileSurfaceTintMatchAccentColor(_ enabled: Bool) -> Bool {
        gameViewModel.setTileSurfaceTintMatchAccentColor(enabled)
    }

    public func resetTileSurfaceTintPreset() {
        gameViewModel.resetTileSurfaceTintPreset()
    }

    public func resetAllPlayerProgress() {
        gameViewModel.send(.startNewGame)
        gameViewModel.resetAchievements()
        gameViewModel.resetGameStatistics()
        gameViewModel.resetDailyChallengeStats()
        gameViewModel.resetTileMilestones()
        gameViewModel.resetDailyPlayGoal()
        gameViewModel.resetCoinWallet()
        gameViewModel.resetHintQuota()
        gameViewModel.resetPowerUps()
        gameViewModel.resetWeeklyLeaderboard()
        gameViewModel.resetLoginStreak()
        gameViewModel.resetWeeklyQuests()
        gameViewModel.resetBoardSkins()
        gameViewModel.resetSoundAndHapticsProfile()
        gameViewModel.resetMoveUndoQuota()
        gameViewModel.resetComboStreak()
        gameViewModel.resetPlaytimeSession()
        gameViewModel.resetTilePaletteAccessibility()
        gameViewModel.resetQuickPause()
        gameViewModel.restartTutorialOnboarding()
        gameViewModel.resetBoardSnapshotGallery()
        gameViewModel.resetTileLabelContrast()
        gameViewModel.resetDailyStreakShield()
        gameViewModel.resetMoveReplayTimeline()
        gameViewModel.resetGameOverInsights()
        gameViewModel.resetSwipeSensitivity()
        gameViewModel.resetSessionBookmarks()
        gameViewModel.resetMovePace()
        gameViewModel.resetFocusMode()
        gameViewModel.resetPersonalBestArchive()
        gameViewModel.resetWarmupDrill()
        gameViewModel.resetCornerAnchor()
        gameViewModel.resetMergeEfficiency()
        gameViewModel.resetTileGoalTarget()
        gameViewModel.resetRestReminder()
        gameViewModel.resetBoardPresetFavorites()
        gameViewModel.resetEndlessScoreGoal()
        gameViewModel.resetUndoStreak()
        gameViewModel.resetMilestoneCelebration()
        gameViewModel.resetTileDiscoveryLog()
        gameViewModel.resetSessionGoalChecklist()
        gameViewModel.resetScoreTargetAlert()
        gameViewModel.resetComboBonusBanner()
        gameViewModel.resetDailyStreakFreeze()
        gameViewModel.resetTileThemeFavorites()
        gameViewModel.resetMilestoneAudioCuePreferences()
        gameViewModel.resetBoardRotationHint()
        gameViewModel.resetSessionTimerMode()
        gameViewModel.resetQuickRestartGuard()
        gameViewModel.resetMergeChainGoal()
        gameViewModel.resetBoardContrastPreset()
        gameViewModel.resetTouchTargetSizePreference()
        gameViewModel.resetScorePopupStyle()
        gameViewModel.resetAutoSaveIntervalPreference()
        gameViewModel.resetKeyboardShortcutHintBanner()
        gameViewModel.resetIdleReminderBanner()
        gameViewModel.resetTileSpawnAnimationPreset()
        gameViewModel.resetUndoConfirmGuard()
        gameViewModel.resetGridLineOpacityPreset()
        gameViewModel.resetMovePreviewHighlight()
        gameViewModel.resetCornerBadgeStyle()
        gameViewModel.resetHapticPatternPreset()
        gameViewModel.resetHighScoreBannerStyle()
        gameViewModel.resetGestureDeadzonePreset()
        gameViewModel.resetComboGlowStyle()
        gameViewModel.resetPauseOverlayStyle()
        gameViewModel.resetMoveHistoryDensity()
        gameViewModel.resetTileShadowDepth()
        gameViewModel.resetBoardPaddingPreset()
        gameViewModel.resetTileCornerRadiusPreset()
        gameViewModel.resetBoardBackgroundTexturePreset()
        gameViewModel.resetMoveSoundPitchPreset()
        gameViewModel.resetTileFontWeightPreset()
        gameViewModel.resetSwipeTrailStylePreset()
        gameViewModel.resetBoardGlowFramePreset()
        gameViewModel.resetTilePopEffectPreset()
        gameViewModel.resetVictoryConfettiPreset()
        gameViewModel.resetBoardGridStylePreset()
        gameViewModel.resetScoreMilestoneAlertPreset()
        gameViewModel.resetTurnHintDelayPreset()
        gameViewModel.resetTileLabelFormatPreset()
        gameViewModel.resetMergeStreakBannerPreset()
        gameViewModel.resetGameOverSummaryStylePreset()
        gameViewModel.resetTileShimmerEffectPreset()
        gameViewModel.resetBoardBorderStylePreset()
        gameViewModel.resetTileElevationShadowPreset()
        gameViewModel.resetScoreBadgeLayoutPreset()
        gameViewModel.resetUndoButtonPlacementPreset()
        gameViewModel.resetMoveCounterStylePreset()
        gameViewModel.resetBoardPaddingDensityPreset()
        gameViewModel.resetBoardThemeAccentPreset()
        gameViewModel.resetBoardBackdropBlurPreset()
        gameViewModel.resetBoardGridGapPreset()
        gameViewModel.resetTileSwipeTrailPreset()
        gameViewModel.resetTileMergePulsePreset()
        gameViewModel.resetBoardCornerStylePreset()
        gameViewModel.resetBoardDropShadowPreset()
        gameViewModel.resetBoardInnerHighlightPreset()
        gameViewModel.resetTileLabelWeightPreset()
        gameViewModel.resetBoardSurfaceTexturePreset()
        gameViewModel.resetBoardFrameThicknessPreset()
        gameViewModel.resetBoardCornerAccentPreset()
        gameViewModel.resetTileBorderGlowPreset()
        gameViewModel.resetTileInnerBevelPreset()
        gameViewModel.resetBoardBackdropPatternPreset()
        gameViewModel.resetTileCornerGlossPreset()
        gameViewModel.resetBoardOuterRimPreset()
        gameViewModel.resetTileEdgeHighlightPreset()
        gameViewModel.resetBoardTintOverlayPreset()
        gameViewModel.resetTileNumberOutlinePreset()
        gameViewModel.resetBoardInnerBevelPreset()
        gameViewModel.resetTileGlossAnglePreset()
        gameViewModel.resetBoardCornerGlowPreset()
        gameViewModel.resetTileCornerShadePreset()
        gameViewModel.resetBoardFrameGlowPreset()
        gameViewModel.resetTileDropShadowPreset()
        gameViewModel.resetBoardOuterGlowPreset()
        gameViewModel.resetTileCornerHighlightPreset()
        gameViewModel.resetTileCornerBorderPreset()
        gameViewModel.resetBoardEdgeGlowPreset()
        gameViewModel.resetTileRimLightPreset()
        gameViewModel.resetBoardShadowDepthPreset()
        gameViewModel.resetTileSpecularSheenPreset()
        gameViewModel.resetBoardMatteFinishPreset()
        gameViewModel.resetTileInnerShadowPreset()
        gameViewModel.resetBoardCornerBevelPreset()
        gameViewModel.resetBoardSurfaceGrainPreset()
        gameViewModel.resetTileDropBouncePreset()
        gameViewModel.resetTileBevelEdgePreset()
        gameViewModel.resetBoardAmbientGlowPreset()
        gameViewModel.resetTileHighlightRingPreset()
        gameViewModel.resetBoardEdgeTrimPreset()
        gameViewModel.resetBoardPanelTintPreset()
        gameViewModel.resetTileAccentFramePreset()
        gameViewModel.resetBoardDepthRimPreset()
        gameViewModel.resetBoardVignetteEdgePreset()
        gameViewModel.resetTileFrostTintPreset()
        gameViewModel.resetBoardInlayLinePreset()
        gameViewModel.resetTileOuterGlowPreset()
        gameViewModel.resetBoardOuterShadowPreset()
        gameViewModel.resetTileSatinSheenPreset()
        gameViewModel.resetBoardInnerFramePreset()
        gameViewModel.resetTileInnerGlowPreset()
        gameViewModel.resetBoardSurfaceSheenPreset()
        gameViewModel.resetTileMatteFinishPreset()
        gameViewModel.resetBoardRimGlowPreset()
        gameViewModel.resetTileEdgeGlintPreset()
        gameViewModel.resetBoardOuterBevelPreset()
        gameViewModel.resetTileCornerTintPreset()
        gameViewModel.resetBoardSoftBorderPreset()
        gameViewModel.resetTileFaceGrainPreset()
        gameViewModel.resetBoardEdgeShadowPreset()
        gameViewModel.resetTileSubtleRimPreset()
        gameViewModel.resetBoardAccentGlowPreset()
        gameViewModel.resetBoardMatBorderPreset()
        gameViewModel.resetTileEdgeFadePreset()
        gameViewModel.resetBoardInsetGlowPreset()
        gameViewModel.resetTileSurfaceHaloPreset()
        gameViewModel.resetTileSoftGlowPreset()
        gameViewModel.resetTileTopSheenPreset()
        gameViewModel.resetBoardEdgeSheenPreset()
        gameViewModel.resetTileInnerTintPreset()
        gameViewModel.resetBoardOuterTintPreset()
        gameViewModel.resetTileFaceTintPreset()
        gameViewModel.resetBoardSubtleTintPreset()
        gameViewModel.resetTileEdgeTintPreset()
        gameViewModel.resetBoardEdgeTintPreset()
        gameViewModel.resetBoardTopTintPreset()
        gameViewModel.resetTileTopTintPreset()
        gameViewModel.resetBoardBottomTintPreset()
        gameViewModel.resetTileBottomTintPreset()
        gameViewModel.resetBoardLeftTintPreset()
        gameViewModel.resetBoardRightTintPreset()
        gameViewModel.resetTileRightTintPreset()
        gameViewModel.resetTileLeftTintPreset()
        gameViewModel.resetBoardCenterTintPreset()
        gameViewModel.resetTileCenterTintPreset()
        gameViewModel.resetBoardInnerTintPreset()
        gameViewModel.resetBoardBackTintPreset()
        gameViewModel.resetTileBackTintPreset()
        gameViewModel.resetBoardBaseTintPreset()
        gameViewModel.resetTileBaseTintPreset()
        gameViewModel.resetBoardSurfaceTintPreset()
        gameViewModel.resetTileSurfaceTintPreset()
    }

    public var dailyBadgeSummary: DailyChallengeBadgeSummary? {
        gameViewModel.dailyBadgeSummary
    }

    public func makeScreen(dailyReferenceDate: Date = Date()) -> PuzzleGameScreen {
        PuzzleGameScreen(
            viewModel: gameViewModel,
            settingsViewModel: settingsViewModel,
            dailyReferenceDate: dailyReferenceDate
        )
    }
}
#endif
