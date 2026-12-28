import XCTest
@testable import PuzzleGameCore

final class NagyagiteTileFlarePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: NagyagiteTileFlarePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "NagyagiteTileFlarePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = NagyagiteTileFlarePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), NagyagiteTileFlareSettings())

        let custom = NagyagiteTileFlareSettings(
            isEnabled: true,
            style: .nova,
            durationSeconds: 1.4,
            flareRadius: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), NagyagiteTileFlareSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = NagyagiteTileFlareSettings(
            durationSeconds: .infinity,
            flareRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, NagyagiteTileFlareSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.flareRadius, NagyagiteTileFlareSettings.minFlareRadius)
        XCTAssertEqual(extreme.flareRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, NagyagiteTileFlareSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, NagyagiteTileFlareSettings.maxAllowedComboCount)

        let nanValues = NagyagiteTileFlareSettings(
            durationSeconds: .nan,
            flareRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, NagyagiteTileFlareSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.flareRadius, NagyagiteTileFlareSettings.defaultFlareRadius)
        XCTAssertEqual(nanValues.opacity, NagyagiteTileFlareSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, NagyagiteTileFlareSettings.minAllowedComboCount)
    }

    func testResolvedFlareWhenDisabledOffOrBelowThreshold() {
        let disabled = NagyagiteTileFlareSettings(isEnabled: false, style: .flash)
        XCTAssertFalse(disabled.resolvedFlare(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = NagyagiteTileFlareSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlare(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = NagyagiteTileFlareSettings(isEnabled: true, style: .ember, minComboCount: 4)
        let belowPlan = settings.resolvedFlare(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.flareRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFlareAdaptsToReduceMotion() {
        let settings = NagyagiteTileFlareSettings(
            isEnabled: true,
            style: .nova,
            durationSeconds: 1.2,
            flareRadius: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlare(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ember)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.flareRadius, 4.0)
    }

    func testResolvedFlareHandlesNonFiniteAndNegativeZeroScale() {
        let settings = NagyagiteTileFlareSettings(
            isEnabled: true,
            style: .flash,
            durationSeconds: 0.68,
            flareRadius: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.flareRadius, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.flareRadius, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.flareRadius, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.flareRadius, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: NagyagiteTileFlarePreferences.storageKey)
        XCTAssertEqual(preferences.load(), NagyagiteTileFlareSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flash","durationSeconds":25,"flareRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: NagyagiteTileFlarePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flash)
        XCTAssertEqual(loaded.durationSeconds, NagyagiteTileFlareSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.flareRadius, NagyagiteTileFlareSettings.minFlareRadius)
        XCTAssertEqual(loaded.opacity, NagyagiteTileFlareSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, NagyagiteTileFlareSettings.minAllowedComboCount)
    }
}
