import XCTest
@testable import PuzzleGameCore

final class RhodoliteComboArcPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: RhodoliteComboArcPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "RhodoliteComboArcPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = RhodoliteComboArcPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), RhodoliteComboArcSettings())

        let custom = RhodoliteComboArcSettings(
            isEnabled: true,
            style: .segmented,
            sweepAngleDegrees: 300.0,
            strokeWidthPoints: 6.5,
            fadeDurationSeconds: 1.2,
            minComboStep: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), RhodoliteComboArcSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = RhodoliteComboArcSettings(
            sweepAngleDegrees: .infinity,
            strokeWidthPoints: -0.0,
            fadeDurationSeconds: -.infinity,
            minComboStep: 200
        )
        XCTAssertEqual(extreme.sweepAngleDegrees, RhodoliteComboArcSettings.maxSweepAngleDegrees)
        XCTAssertEqual(extreme.strokeWidthPoints, RhodoliteComboArcSettings.minStrokeWidthPoints)
        XCTAssertEqual(extreme.strokeWidthPoints.sign, .plus)
        XCTAssertEqual(extreme.fadeDurationSeconds, RhodoliteComboArcSettings.minFadeDurationSeconds)
        XCTAssertEqual(extreme.minComboStep, RhodoliteComboArcSettings.maxAllowedComboStep)

        let nanValues = RhodoliteComboArcSettings(
            sweepAngleDegrees: .nan,
            strokeWidthPoints: .nan,
            fadeDurationSeconds: .nan,
            minComboStep: -10
        )
        XCTAssertEqual(nanValues.sweepAngleDegrees, RhodoliteComboArcSettings.defaultSweepAngleDegrees)
        XCTAssertEqual(nanValues.strokeWidthPoints, RhodoliteComboArcSettings.defaultStrokeWidthPoints)
        XCTAssertEqual(nanValues.fadeDurationSeconds, RhodoliteComboArcSettings.defaultFadeDurationSeconds)
        XCTAssertEqual(nanValues.minComboStep, RhodoliteComboArcSettings.minAllowedComboStep)
    }

    func testResolvedArcWhenDisabledOffOrBelowThreshold() {
        let disabled = RhodoliteComboArcSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedArc(comboStep: 5, progress: 0.5, isReduceMotionEnabled: false).isVisible)

        let offStyle = RhodoliteComboArcSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedArc(comboStep: 5, progress: 0.5, isReduceMotionEnabled: false).isVisible)

        let settings = RhodoliteComboArcSettings(isEnabled: true, style: .thin, minComboStep: 3)
        let belowPlan = settings.resolvedArc(comboStep: 2, progress: 0.5, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.activeAngleDegrees.sign, .plus)
    }

    func testResolvedArcAdaptsToReduceMotion() {
        let settings = RhodoliteComboArcSettings(
            isEnabled: true,
            style: .glow,
            sweepAngleDegrees: 240.0,
            strokeWidthPoints: 5.0,
            fadeDurationSeconds: 1.0,
            minComboStep: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedArc(comboStep: 4, progress: 0.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.activeAngleDegrees, 120.0, accuracy: 0.001)
        XCTAssertEqual(plan.fadeDurationSeconds, 0.0)
    }

    func testResolvedArcHandlesNonFiniteAndNegativeZeroProgress() {
        let settings = RhodoliteComboArcSettings(
            isEnabled: true,
            style: .segmented,
            sweepAngleDegrees: 200.0,
            strokeWidthPoints: 4.0,
            fadeDurationSeconds: 0.8,
            minComboStep: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedArc(comboStep: 3, progress: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.activeAngleDegrees, 200.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedArc(comboStep: 3, progress: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.activeAngleDegrees, 0.0)
        XCTAssertEqual(negInfPlan.activeAngleDegrees.sign, .plus)

        let nanPlan = settings.resolvedArc(comboStep: 3, progress: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.activeAngleDegrees, 0.0)

        let negZeroPlan = settings.resolvedArc(comboStep: 3, progress: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.activeAngleDegrees, 0.0)
        XCTAssertEqual(negZeroPlan.activeAngleDegrees.sign, .plus)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: RhodoliteComboArcPreferences.storageKey)
        XCTAssertEqual(preferences.load(), RhodoliteComboArcSettings())

        let outOfRange = #"{"isEnabled":true,"style":"segmented","sweepAngleDegrees":999,"strokeWidthPoints":-5,"fadeDurationSeconds":25,"minComboStep":-1,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: RhodoliteComboArcPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .segmented)
        XCTAssertEqual(loaded.sweepAngleDegrees, RhodoliteComboArcSettings.maxSweepAngleDegrees)
        XCTAssertEqual(loaded.strokeWidthPoints, RhodoliteComboArcSettings.minStrokeWidthPoints)
        XCTAssertEqual(loaded.fadeDurationSeconds, RhodoliteComboArcSettings.maxFadeDurationSeconds)
        XCTAssertEqual(loaded.minComboStep, RhodoliteComboArcSettings.minAllowedComboStep)
    }
}
