import XCTest
@testable import PuzzleGameCore

final class AnglesiteTileFlarePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AnglesiteTileFlarePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AnglesiteTileFlarePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AnglesiteTileFlarePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AnglesiteTileFlareSettings())

        let custom = AnglesiteTileFlareSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.3,
            flareRadius: 12.5,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AnglesiteTileFlareSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AnglesiteTileFlareSettings(
            durationSeconds: .infinity,
            flareRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AnglesiteTileFlareSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.flareRadius, AnglesiteTileFlareSettings.minFlareRadius)
        XCTAssertEqual(extreme.flareRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, AnglesiteTileFlareSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AnglesiteTileFlareSettings.maxAllowedComboCount)

        let nanValues = AnglesiteTileFlareSettings(
            durationSeconds: .nan,
            flareRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AnglesiteTileFlareSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.flareRadius, AnglesiteTileFlareSettings.defaultFlareRadius)
        XCTAssertEqual(nanValues.opacity, AnglesiteTileFlareSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AnglesiteTileFlareSettings.minAllowedComboCount)
    }

    func testResolvedFlareWhenDisabledOffOrBelowThreshold() {
        let disabled = AnglesiteTileFlareSettings(isEnabled: false, style: .flare)
        XCTAssertFalse(disabled.resolvedFlare(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AnglesiteTileFlareSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlare(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AnglesiteTileFlareSettings(isEnabled: true, style: .subtle, minComboCount: 5)
        let belowPlan = settings.resolvedFlare(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.flareRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFlareAdaptsToReduceMotion() {
        let settings = AnglesiteTileFlareSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.25,
            flareRadius: 11.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlare(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.flareRadius, 11.0)
    }

    func testResolvedFlareHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AnglesiteTileFlareSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.66,
            flareRadius: 10.0,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.flareRadius, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.flareRadius, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.flareRadius, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.flareRadius, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AnglesiteTileFlarePreferences.storageKey)
        XCTAssertEqual(preferences.load(), AnglesiteTileFlareSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flare","durationSeconds":25,"flareRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AnglesiteTileFlarePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flare)
        XCTAssertEqual(loaded.durationSeconds, AnglesiteTileFlareSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.flareRadius, AnglesiteTileFlareSettings.minFlareRadius)
        XCTAssertEqual(loaded.opacity, AnglesiteTileFlareSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AnglesiteTileFlareSettings.minAllowedComboCount)
    }
}
