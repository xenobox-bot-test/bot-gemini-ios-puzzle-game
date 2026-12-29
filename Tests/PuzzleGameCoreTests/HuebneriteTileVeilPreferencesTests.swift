import XCTest
@testable import PuzzleGameCore

final class HuebneriteTileVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HuebneriteTileVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HuebneriteTileVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HuebneriteTileVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HuebneriteTileVeilSettings())

        let custom = HuebneriteTileVeilSettings(
            isEnabled: true,
            style: .umber,
            durationSeconds: 1.09,
            veilRadius: 7.8,
            opacity: 0.91,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HuebneriteTileVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HuebneriteTileVeilSettings(
            durationSeconds: .infinity,
            veilRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, HuebneriteTileVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilRadius, HuebneriteTileVeilSettings.minVeilRadius)
        XCTAssertEqual(extreme.veilRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, HuebneriteTileVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, HuebneriteTileVeilSettings.maxAllowedComboCount)

        let nanValues = HuebneriteTileVeilSettings(
            durationSeconds: .nan,
            veilRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, HuebneriteTileVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilRadius, HuebneriteTileVeilSettings.defaultVeilRadius)
        XCTAssertEqual(nanValues.opacity, HuebneriteTileVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, HuebneriteTileVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = HuebneriteTileVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HuebneriteTileVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HuebneriteTileVeilSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = HuebneriteTileVeilSettings(
            isEnabled: true,
            style: .umber,
            durationSeconds: 1.12,
            veilRadius: 7.2,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilRadius, 7.2)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HuebneriteTileVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.47,
            veilRadius: 5.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilRadius, 10.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilRadius, 2.5, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilRadius, 5.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilRadius, 2.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: HuebneriteTileVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HuebneriteTileVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HuebneriteTileVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, HuebneriteTileVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilRadius, HuebneriteTileVeilSettings.minVeilRadius)
        XCTAssertEqual(loaded.opacity, HuebneriteTileVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, HuebneriteTileVeilSettings.minAllowedComboCount)
    }
}
