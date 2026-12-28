import XCTest
@testable import PuzzleGameCore

final class ArsenopyriteBoardGlazePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ArsenopyriteBoardGlazePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ArsenopyriteBoardGlazePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ArsenopyriteBoardGlazePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ArsenopyriteBoardGlazeSettings())

        let custom = ArsenopyriteBoardGlazeSettings(
            isEnabled: true,
            style: .polished,
            durationSeconds: 1.15,
            glazeThickness: 8.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ArsenopyriteBoardGlazeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ArsenopyriteBoardGlazeSettings(
            durationSeconds: .infinity,
            glazeThickness: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ArsenopyriteBoardGlazeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glazeThickness, ArsenopyriteBoardGlazeSettings.minGlazeThickness)
        XCTAssertEqual(extreme.glazeThickness.sign, .plus)
        XCTAssertEqual(extreme.opacity, ArsenopyriteBoardGlazeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ArsenopyriteBoardGlazeSettings.maxAllowedComboCount)

        let nanValues = ArsenopyriteBoardGlazeSettings(
            durationSeconds: .nan,
            glazeThickness: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ArsenopyriteBoardGlazeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glazeThickness, ArsenopyriteBoardGlazeSettings.defaultGlazeThickness)
        XCTAssertEqual(nanValues.opacity, ArsenopyriteBoardGlazeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ArsenopyriteBoardGlazeSettings.minAllowedComboCount)
    }

    func testResolvedGlazeWhenDisabledOffOrBelowThreshold() {
        let disabled = ArsenopyriteBoardGlazeSettings(isEnabled: false, style: .glaze)
        XCTAssertFalse(disabled.resolvedGlaze(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ArsenopyriteBoardGlazeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlaze(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ArsenopyriteBoardGlazeSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlaze(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glazeThickness.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlazeAdaptsToReduceMotion() {
        let settings = ArsenopyriteBoardGlazeSettings(
            isEnabled: true,
            style: .polished,
            durationSeconds: 1.2,
            glazeThickness: 7.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlaze(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glazeThickness, 7.0)
    }

    func testResolvedGlazeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ArsenopyriteBoardGlazeSettings(
            isEnabled: true,
            style: .glaze,
            durationSeconds: 0.58,
            glazeThickness: 6.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlaze(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glazeThickness, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlaze(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glazeThickness, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlaze(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glazeThickness, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlaze(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glazeThickness, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ArsenopyriteBoardGlazePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ArsenopyriteBoardGlazeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glaze","durationSeconds":25,"glazeThickness":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ArsenopyriteBoardGlazePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glaze)
        XCTAssertEqual(loaded.durationSeconds, ArsenopyriteBoardGlazeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glazeThickness, ArsenopyriteBoardGlazeSettings.minGlazeThickness)
        XCTAssertEqual(loaded.opacity, ArsenopyriteBoardGlazeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ArsenopyriteBoardGlazeSettings.minAllowedComboCount)
    }
}
