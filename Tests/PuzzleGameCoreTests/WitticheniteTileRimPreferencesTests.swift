import XCTest
@testable import PuzzleGameCore

final class WitticheniteTileRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: WitticheniteTileRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "WitticheniteTileRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = WitticheniteTileRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), WitticheniteTileRimSettings())

        let custom = WitticheniteTileRimSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 1.05,
            rimThickness: 6.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), WitticheniteTileRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = WitticheniteTileRimSettings(
            durationSeconds: .infinity,
            rimThickness: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, WitticheniteTileRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimThickness, WitticheniteTileRimSettings.minRimThickness)
        XCTAssertEqual(extreme.rimThickness.sign, .plus)
        XCTAssertEqual(extreme.opacity, WitticheniteTileRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, WitticheniteTileRimSettings.maxAllowedComboCount)

        let nanValues = WitticheniteTileRimSettings(
            durationSeconds: .nan,
            rimThickness: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, WitticheniteTileRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimThickness, WitticheniteTileRimSettings.defaultRimThickness)
        XCTAssertEqual(nanValues.opacity, WitticheniteTileRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, WitticheniteTileRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = WitticheniteTileRimSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = WitticheniteTileRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = WitticheniteTileRimSettings(isEnabled: true, style: .subtle, minComboCount: 5)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimThickness.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = WitticheniteTileRimSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 1.15,
            rimThickness: 6.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimThickness, 6.0)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = WitticheniteTileRimSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.54,
            rimThickness: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimThickness, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimThickness, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimThickness, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimThickness, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: WitticheniteTileRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), WitticheniteTileRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":25,"rimThickness":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: WitticheniteTileRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, WitticheniteTileRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimThickness, WitticheniteTileRimSettings.minRimThickness)
        XCTAssertEqual(loaded.opacity, WitticheniteTileRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, WitticheniteTileRimSettings.minAllowedComboCount)
    }
}
