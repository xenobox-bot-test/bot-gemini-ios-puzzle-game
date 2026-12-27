import XCTest
@testable import PuzzleGameCore

final class CoralTileShatterPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CoralTileShatterPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CoralTileShatterPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CoralTileShatterPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CoralTileShatterSettings())

        let custom = CoralTileShatterSettings(
            isEnabled: true,
            style: .glass,
            fragmentCount: 12,
            spreadRadiusPoints: 60.0,
            fadeDurationMs: 360.0,
            spinDegreesPerSecond: 320.0,
            respectsReduceMotion: false,
            scaleWithCombo: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CoralTileShatterSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CoralTileShatterSettings(
            fragmentCount: 99,
            spreadRadiusPoints: .infinity,
            fadeDurationMs: -.infinity,
            spinDegreesPerSecond: -0.0
        )
        XCTAssertEqual(extreme.fragmentCount, CoralTileShatterSettings.maxFragmentCount)
        XCTAssertEqual(extreme.spreadRadiusPoints, CoralTileShatterSettings.maxSpreadRadiusPoints)
        XCTAssertEqual(extreme.fadeDurationMs, CoralTileShatterSettings.minFadeDurationMs)
        XCTAssertEqual(extreme.spinDegreesPerSecond, 0.0)
        XCTAssertEqual(extreme.spinDegreesPerSecond.sign, .plus)

        let nanValues = CoralTileShatterSettings(
            fragmentCount: 0,
            spreadRadiusPoints: .nan,
            fadeDurationMs: .nan,
            spinDegreesPerSecond: .nan
        )
        XCTAssertEqual(nanValues.fragmentCount, CoralTileShatterSettings.minFragmentCount)
        XCTAssertEqual(nanValues.spreadRadiusPoints, CoralTileShatterSettings.defaultSpreadRadiusPoints)
        XCTAssertEqual(nanValues.fadeDurationMs, CoralTileShatterSettings.defaultFadeDurationMs)
        XCTAssertEqual(nanValues.spinDegreesPerSecond, CoralTileShatterSettings.defaultSpinDegreesPerSecond)
    }

    func testResolvedBurstWhenDisabledOrOff() {
        let disabled = CoralTileShatterSettings(isEnabled: false, style: .confetti)
        let disabledPlan = disabled.resolvedBurst(comboMultiplier: 2.0, isReduceMotionEnabled: false)
        XCTAssertFalse(disabledPlan.isVisible)
        XCTAssertEqual(disabledPlan.style, .off)
        XCTAssertEqual(disabledPlan.fadeDurationMs.sign, .plus)

        let offStyle = CoralTileShatterSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBurst(comboMultiplier: 3.0, isReduceMotionEnabled: false).isVisible)
    }

    func testResolvedBurstAdaptsToReduceMotion() {
        let settings = CoralTileShatterSettings(
            isEnabled: true,
            style: .confetti,
            fragmentCount: 14,
            spreadRadiusPoints: 80.0,
            fadeDurationMs: 420.0,
            spinDegreesPerSecond: 500.0,
            respectsReduceMotion: true,
            scaleWithCombo: true
        )
        let plan = settings.resolvedBurst(comboMultiplier: 3.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .crisp)
        XCTAssertEqual(plan.fragmentCount, CoralTileShatterSettings.minFragmentCount)
        XCTAssertEqual(plan.spreadRadiusPoints, CoralTileShatterSettings.minSpreadRadiusPoints)
        XCTAssertEqual(plan.fadeDurationMs, 140.0)
        XCTAssertEqual(plan.spinDegreesPerSecond, 0.0)
    }

    func testResolvedBurstHandlesComboEdgeCases() {
        let settings = CoralTileShatterSettings(
            isEnabled: true,
            style: .glass,
            fragmentCount: 8,
            spreadRadiusPoints: 40.0,
            fadeDurationMs: 280.0,
            spinDegreesPerSecond: 200.0,
            respectsReduceMotion: false,
            scaleWithCombo: true
        )
        let infPlan = settings.resolvedBurst(comboMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.fragmentCount, 14)
        XCTAssertEqual(infPlan.spreadRadiusPoints, 61.6, accuracy: 0.001)
        XCTAssertEqual(infPlan.spinDegreesPerSecond, 290.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBurst(comboMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.fragmentCount, 8)
        XCTAssertEqual(negInfPlan.spreadRadiusPoints, 40.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBurst(comboMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.fragmentCount, 8)
        XCTAssertEqual(nanPlan.spreadRadiusPoints, 40.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBurst(comboMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.fragmentCount, 8)
        XCTAssertEqual(negZeroPlan.spreadRadiusPoints, 40.0, accuracy: 0.001)
    }
}
