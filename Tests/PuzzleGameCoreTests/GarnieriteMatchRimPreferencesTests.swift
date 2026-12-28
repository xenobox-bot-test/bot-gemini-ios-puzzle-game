import XCTest
@testable import PuzzleGameCore

final class GarnieriteMatchRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GarnieriteMatchRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GarnieriteMatchRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GarnieriteMatchRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GarnieriteMatchRimSettings())

        let custom = GarnieriteMatchRimSettings(
            isEnabled: true,
            style: .jade,
            durationSeconds: 1.08,
            rimWidth: 8.6,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GarnieriteMatchRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GarnieriteMatchRimSettings(
            durationSeconds: .infinity,
            rimWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, GarnieriteMatchRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimWidth, GarnieriteMatchRimSettings.minRimWidth)
        XCTAssertEqual(extreme.rimWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, GarnieriteMatchRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, GarnieriteMatchRimSettings.maxAllowedComboCount)

        let nanValues = GarnieriteMatchRimSettings(
            durationSeconds: .nan,
            rimWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, GarnieriteMatchRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimWidth, GarnieriteMatchRimSettings.defaultRimWidth)
        XCTAssertEqual(nanValues.opacity, GarnieriteMatchRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, GarnieriteMatchRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = GarnieriteMatchRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GarnieriteMatchRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GarnieriteMatchRimSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = GarnieriteMatchRimSettings(
            isEnabled: true,
            style: .jade,
            durationSeconds: 1.12,
            rimWidth: 7.4,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimWidth, 7.4)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GarnieriteMatchRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.50,
            rimWidth: 5.6,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimWidth, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimWidth, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimWidth, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimWidth, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: GarnieriteMatchRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), GarnieriteMatchRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GarnieriteMatchRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, GarnieriteMatchRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimWidth, GarnieriteMatchRimSettings.minRimWidth)
        XCTAssertEqual(loaded.opacity, GarnieriteMatchRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, GarnieriteMatchRimSettings.minAllowedComboCount)
    }
}
