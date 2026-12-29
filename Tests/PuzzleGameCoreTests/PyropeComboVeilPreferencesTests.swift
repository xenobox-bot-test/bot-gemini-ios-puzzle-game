import XCTest
@testable import PuzzleGameCore

final class PyropeComboVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PyropeComboVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PyropeComboVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PyropeComboVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PyropeComboVeilSettings())

        let custom = PyropeComboVeilSettings(
            isEnabled: true,
            style: .garnet,
            durationSeconds: 1.08,
            veilWidth: 7.6,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PyropeComboVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PyropeComboVeilSettings(
            durationSeconds: .infinity,
            veilWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PyropeComboVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilWidth, PyropeComboVeilSettings.minVeilWidth)
        XCTAssertEqual(extreme.veilWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, PyropeComboVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PyropeComboVeilSettings.maxAllowedComboCount)

        let nanValues = PyropeComboVeilSettings(
            durationSeconds: .nan,
            veilWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PyropeComboVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilWidth, PyropeComboVeilSettings.defaultVeilWidth)
        XCTAssertEqual(nanValues.opacity, PyropeComboVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PyropeComboVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = PyropeComboVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PyropeComboVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PyropeComboVeilSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = PyropeComboVeilSettings(
            isEnabled: true,
            style: .garnet,
            durationSeconds: 1.12,
            veilWidth: 7.2,
            opacity: 0.92,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilWidth, 7.2)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PyropeComboVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.49,
            veilWidth: 5.6,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilWidth, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilWidth, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilWidth, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilWidth, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PyropeComboVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PyropeComboVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PyropeComboVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, PyropeComboVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilWidth, PyropeComboVeilSettings.minVeilWidth)
        XCTAssertEqual(loaded.opacity, PyropeComboVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PyropeComboVeilSettings.minAllowedComboCount)
    }
}
