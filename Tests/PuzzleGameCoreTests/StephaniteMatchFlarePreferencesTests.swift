import XCTest
@testable import PuzzleGameCore

final class StephaniteMatchFlarePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: StephaniteMatchFlarePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "StephaniteMatchFlarePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = StephaniteMatchFlarePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), StephaniteMatchFlareSettings())

        let custom = StephaniteMatchFlareSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.15,
            flareSpan: 11.0,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), StephaniteMatchFlareSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = StephaniteMatchFlareSettings(
            durationSeconds: .infinity,
            flareSpan: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, StephaniteMatchFlareSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.flareSpan, StephaniteMatchFlareSettings.minFlareSpan)
        XCTAssertEqual(extreme.flareSpan.sign, .plus)
        XCTAssertEqual(extreme.opacity, StephaniteMatchFlareSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, StephaniteMatchFlareSettings.maxAllowedComboCount)

        let nanValues = StephaniteMatchFlareSettings(
            durationSeconds: .nan,
            flareSpan: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, StephaniteMatchFlareSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.flareSpan, StephaniteMatchFlareSettings.defaultFlareSpan)
        XCTAssertEqual(nanValues.opacity, StephaniteMatchFlareSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, StephaniteMatchFlareSettings.minAllowedComboCount)
    }

    func testResolvedFlareWhenDisabledOffOrBelowThreshold() {
        let disabled = StephaniteMatchFlareSettings(isEnabled: false, style: .spark)
        XCTAssertFalse(disabled.resolvedFlare(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = StephaniteMatchFlareSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlare(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = StephaniteMatchFlareSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedFlare(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.flareSpan.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFlareAdaptsToReduceMotion() {
        let settings = StephaniteMatchFlareSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.2,
            flareSpan: 10.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlare(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.flareSpan, 10.0)
    }

    func testResolvedFlareHandlesNonFiniteAndNegativeZeroScale() {
        let settings = StephaniteMatchFlareSettings(
            isEnabled: true,
            style: .spark,
            durationSeconds: 0.62,
            flareSpan: 10.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.flareSpan, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.flareSpan, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.flareSpan, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.flareSpan, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: StephaniteMatchFlarePreferences.storageKey)
        XCTAssertEqual(preferences.load(), StephaniteMatchFlareSettings())

        let outOfRange = #"{"isEnabled":true,"style":"spark","durationSeconds":25,"flareSpan":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: StephaniteMatchFlarePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .spark)
        XCTAssertEqual(loaded.durationSeconds, StephaniteMatchFlareSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.flareSpan, StephaniteMatchFlareSettings.minFlareSpan)
        XCTAssertEqual(loaded.opacity, StephaniteMatchFlareSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, StephaniteMatchFlareSettings.minAllowedComboCount)
    }
}
