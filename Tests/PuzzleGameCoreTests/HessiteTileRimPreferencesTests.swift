import XCTest
@testable import PuzzleGameCore

final class HessiteTileRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HessiteTileRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HessiteTileRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HessiteTileRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HessiteTileRimSettings())

        let custom = HessiteTileRimSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 1.4,
            rimWidth: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HessiteTileRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HessiteTileRimSettings(
            durationSeconds: .infinity,
            rimWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, HessiteTileRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimWidth, HessiteTileRimSettings.minRimWidth)
        XCTAssertEqual(extreme.rimWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, HessiteTileRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, HessiteTileRimSettings.maxAllowedComboCount)

        let nanValues = HessiteTileRimSettings(
            durationSeconds: .nan,
            rimWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, HessiteTileRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimWidth, HessiteTileRimSettings.defaultRimWidth)
        XCTAssertEqual(nanValues.opacity, HessiteTileRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, HessiteTileRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = HessiteTileRimSettings(isEnabled: false, style: .medium)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HessiteTileRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HessiteTileRimSettings(isEnabled: true, style: .hairline, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = HessiteTileRimSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 1.2,
            rimWidth: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .hairline)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimWidth, 4.0)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HessiteTileRimSettings(
            isEnabled: true,
            style: .medium,
            durationSeconds: 0.68,
            rimWidth: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: HessiteTileRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HessiteTileRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"medium","durationSeconds":25,"rimWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HessiteTileRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .medium)
        XCTAssertEqual(loaded.durationSeconds, HessiteTileRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimWidth, HessiteTileRimSettings.minRimWidth)
        XCTAssertEqual(loaded.opacity, HessiteTileRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, HessiteTileRimSettings.minAllowedComboCount)
    }
}
