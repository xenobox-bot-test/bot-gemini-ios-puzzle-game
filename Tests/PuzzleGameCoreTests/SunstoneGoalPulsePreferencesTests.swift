import XCTest
@testable import PuzzleGameCore

final class SunstoneGoalPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SunstoneGoalPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SunstoneGoalPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SunstoneGoalPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SunstoneGoalPulseSettings())

        let custom = SunstoneGoalPulseSettings(
            isEnabled: true,
            style: .shimmer,
            triggerRatio: 0.75,
            durationMs: 700.0,
            brightnessBoost: 0.35,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SunstoneGoalPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SunstoneGoalPulseSettings(
            triggerRatio: .infinity,
            durationMs: -.infinity,
            brightnessBoost: -0.0
        )
        XCTAssertEqual(extreme.triggerRatio, SunstoneGoalPulseSettings.maxTriggerRatio)
        XCTAssertEqual(extreme.durationMs, SunstoneGoalPulseSettings.minDurationMs)
        XCTAssertEqual(extreme.brightnessBoost, SunstoneGoalPulseSettings.minBrightnessBoost)
        XCTAssertEqual(extreme.brightnessBoost.sign, .plus)

        let nanValues = SunstoneGoalPulseSettings(
            triggerRatio: .nan,
            durationMs: .nan,
            brightnessBoost: .nan
        )
        XCTAssertEqual(nanValues.triggerRatio, SunstoneGoalPulseSettings.defaultTriggerRatio)
        XCTAssertEqual(nanValues.durationMs, SunstoneGoalPulseSettings.defaultDurationMs)
        XCTAssertEqual(nanValues.brightnessBoost, SunstoneGoalPulseSettings.defaultBrightnessBoost)
    }

    func testResolvedGoalPulseWhenDisabledOffOrBelowTrigger() {
        let disabled = SunstoneGoalPulseSettings(isEnabled: false, style: .shimmer)
        XCTAssertFalse(disabled.resolvedGoalPulse(progressRatio: 0.95, isReduceMotionEnabled: false).isActive)

        let offStyle = SunstoneGoalPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGoalPulse(progressRatio: 0.95, isReduceMotionEnabled: false).isActive)

        let settings = SunstoneGoalPulseSettings(isEnabled: true, style: .progressBar, triggerRatio: 0.8)
        let belowPlan = settings.resolvedGoalPulse(progressRatio: 0.79, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isActive)
        XCTAssertEqual(belowPlan.durationMs.sign, .plus)
    }

    func testResolvedGoalPulseAdaptsToReduceMotion() {
        let settings = SunstoneGoalPulseSettings(
            isEnabled: true,
            style: .shimmer,
            triggerRatio: 0.7,
            durationMs: 600.0,
            brightnessBoost: 0.4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGoalPulse(progressRatio: 0.95, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isActive)
        XCTAssertEqual(plan.style, .badge)
        XCTAssertTrue(plan.isStatic)
        XCTAssertEqual(plan.durationMs, 0.0)
        XCTAssertEqual(plan.brightnessBoost, 0.2)
    }

    func testResolvedGoalPulseHandlesNonFiniteProgress() {
        let settings = SunstoneGoalPulseSettings(
            isEnabled: true,
            style: .progressBar,
            triggerRatio: 0.8,
            durationMs: 600.0,
            brightnessBoost: 0.25,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGoalPulse(progressRatio: .infinity, isReduceMotionEnabled: false)
        XCTAssertTrue(infPlan.isActive)
        XCTAssertEqual(infPlan.durationMs, 450.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.brightnessBoost, 0.3, accuracy: 0.001)

        XCTAssertFalse(settings.resolvedGoalPulse(progressRatio: -.infinity, isReduceMotionEnabled: false).isActive)
        XCTAssertFalse(settings.resolvedGoalPulse(progressRatio: .nan, isReduceMotionEnabled: false).isActive)
        XCTAssertFalse(settings.resolvedGoalPulse(progressRatio: -0.0, isReduceMotionEnabled: false).isActive)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: SunstoneGoalPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), SunstoneGoalPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"shimmer","triggerRatio":5,"durationMs":9999,"brightnessBoost":-1,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SunstoneGoalPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .shimmer)
        XCTAssertEqual(loaded.triggerRatio, SunstoneGoalPulseSettings.maxTriggerRatio)
        XCTAssertEqual(loaded.durationMs, SunstoneGoalPulseSettings.maxDurationMs)
        XCTAssertEqual(loaded.brightnessBoost, SunstoneGoalPulseSettings.minBrightnessBoost)
    }
}
