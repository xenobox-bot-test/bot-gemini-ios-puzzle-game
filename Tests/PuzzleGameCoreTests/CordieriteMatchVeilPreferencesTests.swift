import XCTest
@testable import PuzzleGameCore

final class CordieriteMatchVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CordieriteMatchVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CordieriteMatchVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CordieriteMatchVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CordieriteMatchVeilSettings())

        let custom = CordieriteMatchVeilSettings(
            isEnabled: true,
            style: .indigo,
            durationSeconds: 1.06,
            veilRadius: 8.2,
            opacity: 0.88,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CordieriteMatchVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CordieriteMatchVeilSettings(
            durationSeconds: .infinity,
            veilRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CordieriteMatchVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilRadius, CordieriteMatchVeilSettings.minVeilRadius)
        XCTAssertEqual(extreme.veilRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, CordieriteMatchVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CordieriteMatchVeilSettings.maxAllowedComboCount)

        let nanValues = CordieriteMatchVeilSettings(
            durationSeconds: .nan,
            veilRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CordieriteMatchVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilRadius, CordieriteMatchVeilSettings.defaultVeilRadius)
        XCTAssertEqual(nanValues.opacity, CordieriteMatchVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CordieriteMatchVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = CordieriteMatchVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CordieriteMatchVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CordieriteMatchVeilSettings(isEnabled: true, style: .mist, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = CordieriteMatchVeilSettings(
            isEnabled: true,
            style: .indigo,
            durationSeconds: 1.1,
            veilRadius: 7.2,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mist)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilRadius, 7.2)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CordieriteMatchVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.50,
            veilRadius: 5.6,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilRadius, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilRadius, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilRadius, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilRadius, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CordieriteMatchVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CordieriteMatchVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CordieriteMatchVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, CordieriteMatchVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilRadius, CordieriteMatchVeilSettings.minVeilRadius)
        XCTAssertEqual(loaded.opacity, CordieriteMatchVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CordieriteMatchVeilSettings.minAllowedComboCount)
    }
}
