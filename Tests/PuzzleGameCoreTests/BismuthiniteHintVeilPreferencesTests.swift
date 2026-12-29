import XCTest
@testable import PuzzleGameCore

final class BismuthiniteHintVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BismuthiniteHintVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BismuthiniteHintVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BismuthiniteHintVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BismuthiniteHintVeilSettings())

        let custom = BismuthiniteHintVeilSettings(
            isEnabled: true,
            style: .pewter,
            durationSeconds: 1.12,
            veilWidth: 8.4,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BismuthiniteHintVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BismuthiniteHintVeilSettings(
            durationSeconds: .infinity,
            veilWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BismuthiniteHintVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilWidth, BismuthiniteHintVeilSettings.minVeilWidth)
        XCTAssertEqual(extreme.veilWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, BismuthiniteHintVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BismuthiniteHintVeilSettings.maxAllowedComboCount)

        let nanValues = BismuthiniteHintVeilSettings(
            durationSeconds: .nan,
            veilWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BismuthiniteHintVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilWidth, BismuthiniteHintVeilSettings.defaultVeilWidth)
        XCTAssertEqual(nanValues.opacity, BismuthiniteHintVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BismuthiniteHintVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = BismuthiniteHintVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BismuthiniteHintVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BismuthiniteHintVeilSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = BismuthiniteHintVeilSettings(
            isEnabled: true,
            style: .pewter,
            durationSeconds: 1.2,
            veilWidth: 7.4,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilWidth, 7.4)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BismuthiniteHintVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.48,
            veilWidth: 5.4,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilWidth, 10.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilWidth, 2.7, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilWidth, 5.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilWidth, 2.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BismuthiniteHintVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BismuthiniteHintVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BismuthiniteHintVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, BismuthiniteHintVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilWidth, BismuthiniteHintVeilSettings.minVeilWidth)
        XCTAssertEqual(loaded.opacity, BismuthiniteHintVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BismuthiniteHintVeilSettings.minAllowedComboCount)
    }
}
