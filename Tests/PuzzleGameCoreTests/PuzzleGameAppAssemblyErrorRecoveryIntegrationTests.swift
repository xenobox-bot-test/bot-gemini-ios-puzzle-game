import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameAppAssemblyErrorRecoveryIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-error-recovery-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> (UserDefaults, String) {
        let suiteName = "puzzle.error.recovery.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return (defaults, suiteName)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedSurfacesCorruptedStoresAndClearsAfterResetAll() throws {
        let tempDir = try makeTempDirectory()
        let (defaults, _) = makeIsolatedDefaults()
        let corrupted = Data("corrupted-json".utf8)
        let keys = [
            "puzzle_game.tile_milestones.v1",
            "puzzle_game.daily_play_goal.v1",
            "puzzle_game.coin_wallet.v1",
            "puzzle_game.hint_quota.v1",
            "puzzle_game.power_ups.v1",
            "puzzle_game.weekly_leaderboard.v1",
            "puzzle_game.login_streak.v1",
            "puzzle_game.weekly_quests.v1",
            "puzzle_game.board_skins.v1",
            "puzzle_game.sound_haptics_profile.v1",
            "puzzle_game.undo_quota.v1",
            "puzzle_game.combo_streak.v1",
            "puzzle_game.playtime_session.v1",
            "puzzle_game.tile_palette_accessibility.v1",
            "puzzle_game.board_snapshot_gallery.v1",
            "puzzle_game.tile_label_contrast.v1",
            "puzzle_game.daily_streak_shield.v1",
            "puzzle_game.move_replay_timeline.v1",
            "puzzle_game.game_over_insight.v1",
            "puzzle_game.swipe_sensitivity.v1",
            "puzzle_game.quick_pause.v1",
            "puzzle_game.tutorial_onboarding.v1",
            "puzzle_game.session_bookmarks.v1",
            "puzzle_game.move_pace.v1",
            "puzzle_game.focus_mode.v1",
            "puzzle_game.personal_best_archive.v1",
            "puzzle_game.warmup_drill.v1",
            "puzzle_game.corner_anchor.v1",
            "puzzle_game.merge_efficiency.v1",
            "puzzle_game.tile_goal_target.v1",
            "puzzle_game.rest_reminder.v1",
            "puzzle_game.board_preset_favorites.v1",
            "puzzle_game.endless_score_goal.v1",
            "puzzle_game.undo_streak.v1",
            "puzzle_game.milestone_celebration.v1",
            "puzzle_game.tile_discovery_log.v1",
            "puzzle_game.session_goal_checklist.v1",
            "puzzle_game.score_target_alert.v1",
            "puzzle_game.combo_bonus_banner.v1",
            "puzzle_game.daily_streak_freeze.v1",
            "puzzle_game.tile_theme_favorites.v1",
            "puzzle_game.milestone_audio_cue_preferences.v1",
            "puzzle_game.board_rotation_hint.v1",
            "puzzle_game.session_timer_mode.v1",
            "puzzle_game.quick_restart_guard.v1",
            "puzzle_game.merge_chain_goal.v1",
            "puzzle_game.board_contrast_preset.v1",
            "puzzle_game.touch_target_size_preference.v1",
            "puzzle_game.score_popup_style.v1",
            "puzzle_game.auto_save_interval_preference.v1",
            "puzzle_game.keyboard_shortcut_hint_banner.v1",
            "puzzle_game.idle_reminder_banner.v1",
            "puzzle_game.tile_spawn_animation_preset.v1",
            "puzzle_game.undo_confirm_guard.v1",
            "puzzle_game.grid_line_opacity_preset.v1",
            "puzzle_game.move_preview_highlight.v1",
            "puzzle_game.corner_badge_style.v1",
            "puzzle_game.haptic_pattern_preset.v1",
            "puzzle_game.high_score_banner_style.v1",
            "puzzle_game.gesture_deadzone_preset.v1",
            "puzzle_game.combo_glow_style.v1",
            "puzzle_game.pause_overlay_style.v1",
            "puzzle_game.move_history_density.v1",
            "puzzle_game.tile_shadow_depth.v1",
            "puzzle_game.board_padding_preset.v1",
            "puzzle_game.tile_corner_radius_preset.v1",
            "puzzle_game.board_background_texture_preset.v1",
            "puzzle_game.move_sound_pitch_preset.v1",
            "puzzle_game.tile_font_weight_preset.v1",
            "puzzle_game.swipe_trail_style_preset.v1",
            "puzzle_game.board_glow_frame_preset.v1",
            "puzzle_game.tile_pop_effect_preset.v1",
            "puzzle_game.victory_confetti_preset.v1",
            "puzzle_game.board_grid_style_preset.v1",
            "puzzle_game.score_milestone_alert_preset.v1",
            "puzzle_game.turn_hint_delay_preset.v1",
            "puzzle_game.tile_label_format_preset.v1",
            "puzzle_game.merge_streak_banner_preset.v1",
            "puzzle_game.game_over_summary_style_preset.v1",
            "puzzle_game.tile_shimmer_effect_preset.v1",
            "puzzle_game.board_border_style_preset.v1",
            "puzzle_game.tile_elevation_shadow_preset.v1",
            "puzzle_game.score_badge_layout_preset.v1",
            "puzzle_game.undo_button_placement_preset.v1",
            "puzzle_game.move_counter_style_preset.v1",
            "puzzle_game.board_padding_density_preset.v1",
            "puzzle_game.board_theme_accent_preset.v1",
            "puzzle_game.board_backdrop_blur_preset.v1",
            "puzzle_game.board_grid_gap_preset.v1",
            "puzzle_game.tile_swipe_trail_preset.v1",
            "puzzle_game.tile_merge_pulse_preset.v1",
            "puzzle_game.board_corner_style_preset.v1",
            "puzzle_game.board_drop_shadow_preset.v1",
            "puzzle_game.board_inner_highlight_preset.v1",
            "puzzle_game.tile_label_weight_preset.v1",
            "puzzle_game.board_surface_texture_preset.v1",
            "puzzle_game.board_frame_thickness_preset.v1",
            "puzzle_game.board_corner_accent_preset.v1",
            "puzzle_game.tile_border_glow_preset.v1",
            "puzzle_game.tile_inner_bevel_preset.v1",
            "puzzle_game.board_backdrop_pattern_preset.v1",
            "puzzle_game.tile_corner_gloss_preset.v1",
            "puzzle_game.board_outer_rim_preset.v1",
            "puzzle_game.tile_edge_highlight_preset.v1",
            "puzzle_game.board_tint_overlay_preset.v1",
            "puzzle_game.tile_number_outline_preset.v1",
            "puzzle_game.board_inner_bevel_preset.v1",
            "puzzle_game.tile_gloss_angle_preset.v1",
            "puzzle_game.board_corner_glow_preset.v1",
            "puzzle_game.tile_corner_shade_preset.v1",
            "puzzle_game.board_frame_glow_preset.v1",
            "puzzle_game.tile_drop_shadow_preset.v1",
            "puzzle_game.board_outer_glow_preset.v1",
            "puzzle_game.tile_corner_highlight_preset.v1",
            "puzzle_game.tile_corner_border_preset.v1",
            "puzzle_game.board_edge_glow_preset.v1",
            "puzzle_game.tile_rim_light_preset.v1",
            "puzzle_game.board_shadow_depth_preset.v1",
            "puzzle_game.tile_specular_sheen_preset.v1",
            "puzzle_game.board_matte_finish_preset.v1",
            "puzzle_game.tile_inner_shadow_preset.v1",
            "puzzle_game.board_corner_bevel_preset.v1",
            "puzzle_game.board_surface_grain_preset.v1",
            "puzzle_game.tile_drop_bounce_preset.v1",
            "puzzle_game.tile_bevel_edge_preset.v1",
            "puzzle_game.board_ambient_glow_preset.v1",
            "puzzle_game.tile_highlight_ring_preset.v1",
            "puzzle_game.board_edge_trim_preset.v1",
            "puzzle_game.board_panel_tint_preset.v1",
            "puzzle_game.tile_accent_frame_preset.v1",
            "puzzle_game.board_depth_rim_preset.v1",
            "puzzle_game.board_vignette_edge_preset.v1",
            "puzzle_game.tile_frost_tint_preset.v1",
            "puzzle_game.board_inlay_line_preset.v1",
            "puzzle_game.tile_outer_glow_preset.v1",
            "puzzle_game.board_outer_shadow_preset.v1",
            "puzzle_game.tile_satin_sheen_preset.v1",
            "puzzle_game.board_inner_frame_preset.v1",
            "puzzle_game.tile_inner_glow_preset.v1",
            "puzzle_game.board_surface_sheen_preset.v1",
            "puzzle_game.tile_matte_finish_preset.v1",
            "puzzle_game.board_rim_glow_preset.v1",
            "puzzle_game.tile_edge_glint_preset.v1",
            "puzzle_game.board_outer_bevel_preset.v1",
            "puzzle_game.tile_corner_tint_preset.v1",
            "puzzle_game.board_soft_border_preset.v1",
            "puzzle_game.tile_face_grain_preset.v1",
            "puzzle_game.board_edge_shadow_preset.v1",
            "puzzle_game.tile_subtle_rim_preset.v1",
            "puzzle_game.board_accent_glow_preset.v1",
            "puzzle_game.board_mat_border_preset.v1",
            "puzzle_game.tile_edge_fade_preset.v1",
            "puzzle_game.board_inset_glow_preset.v1",
            "puzzle_game.tile_surface_halo_preset.v1",
            "puzzle_game.tile_soft_glow_preset.v1",
            "puzzle_game.tile_top_sheen_preset.v1",
            "puzzle_game.board_edge_sheen_preset.v1",
            "puzzle_game.tile_inner_tint_preset.v1",
            "puzzle_game.board_outer_tint_preset.v1",
            "puzzle_game.tile_face_tint_preset.v1",
            "puzzle_game.board_subtle_tint_preset.v1",
            "puzzle_game.tile_edge_tint_preset.v1",
            "puzzle_game.board_edge_tint_preset.v1",
            "puzzle_game.board_top_tint_preset.v1",
            "puzzle_game.tile_top_tint_preset.v1",
            "puzzle_game.board_bottom_tint_preset.v1",
            "puzzle_game.tile_bottom_tint_preset.v1",
            "puzzle_game.board_left_tint_preset.v1",
            "puzzle_game.board_right_tint_preset.v1",
            "puzzle_game.tile_right_tint_preset.v1",
            "puzzle_game.tile_left_tint_preset.v1",
            "puzzle_game.board_center_tint_preset.v1",
            "puzzle_game.tile_center_tint_preset.v1",
            "puzzle_game.board_inner_tint_preset.v1",
            "puzzle_game.board_back_tint_preset.v1",
            "puzzle_game.tile_back_tint_preset.v1",
            "puzzle_game.board_base_tint_preset.v1",
            "puzzle_game.tile_base_tint_preset.v1",
            "puzzle_game.board_surface_tint_preset.v1",
            "puzzle_game.tile_surface_tint_preset.v1"
        ]
        for key in keys {
            defaults.set(corrupted, forKey: key)
        }

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 4242),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()

        XCTAssertEqual(rootView.activeStoreErrorCount, 180)
        XCTAssertTrue(rootView.hasActiveStoreErrors)
        XCTAssertEqual(rootView.storeErrorRecoverySeverity, .multiple)
        XCTAssertEqual(rootView.storeErrorRecoverySummary, "180 features need attention")
        XCTAssertEqual(rootView.storeErrorRecoveryHint, "Review the highlighted error banners below to reset or retry.")

        assembly.resetAllPlayerProgress()
        let recoveredRootView = assembly.makeScreen().makeRootView()

        XCTAssertEqual(recoveredRootView.activeStoreErrorCount, 0)
        XCTAssertFalse(recoveredRootView.hasActiveStoreErrors)
        XCTAssertEqual(recoveredRootView.storeErrorRecoverySeverity, .none)
        XCTAssertNil(recoveredRootView.storeErrorRecoverySummary)
        XCTAssertNil(recoveredRootView.storeErrorRecoveryHint)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedSingleCorruptedStoreClearsViaRootViewResetCallback() throws {
        let tempDir = try makeTempDirectory()
        let (defaults, _) = makeIsolatedDefaults()
        defaults.set(Data("corrupted-json".utf8), forKey: "puzzle_game.weekly_leaderboard.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 4243),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()

        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertTrue(rootView.hasActiveStoreErrors)
        XCTAssertEqual(rootView.storeErrorRecoverySeverity, .single)
        XCTAssertEqual(rootView.storeErrorRecoverySummary, "1 feature needs attention")
        XCTAssertEqual(rootView.storeErrorRecoveryHint, "Review the highlighted error banner below to reset or retry.")
        XCTAssertNotNil(rootView.onResetWeeklyLeaderboard)

        rootView.onResetWeeklyLeaderboard?()
        let recoveredRootView = assembly.makeScreen().makeRootView()

        XCTAssertEqual(recoveredRootView.activeStoreErrorCount, 0)
        XCTAssertFalse(recoveredRootView.hasActiveStoreErrors)
        XCTAssertEqual(recoveredRootView.storeErrorRecoverySeverity, .none)
        XCTAssertNil(recoveredRootView.storeErrorRecoverySummary)
        XCTAssertNil(recoveredRootView.storeErrorRecoveryHint)
    }
    #endif
}
