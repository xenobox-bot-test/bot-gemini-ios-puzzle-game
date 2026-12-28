import XCTest
@testable import PuzzleGameCore

final class SanidineComboRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SanidineComboRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SanidineComboRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SanidineComboRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SanidineComboRimSettings())

        let custom = SanidineComboRimSettings(
            isEnabled: true,
            style: .quartz,
            durationSeconds: 1.14,
            rimRadius: 8.8,
            opacity: 0.91,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SanidineComboRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SanidineComboRimSettings(
            durationSeconds: .infinity,
            rimRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SanidineComboRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimRadius, SanidineComboRimSettings.minRimRadius)
        XCTAssertEqual(extreme.rimRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, SanidineComboRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SanidineComboRimSettings.maxAllowedComboCount)

        let nanValues = SanidineComboRimSettings(
            durationSeconds: .nan,
            rimRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SanidineComboRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimRadius, SanidineComboRimSettings.defaultRimRadius)
        XCTAssertEqual(nanValues.opacity, SanidineComboRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SanidineComboRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = SanidineComboRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SanidineComboRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SanidineComboRimSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = SanidineComboRimSettings(
            isEnabled: true,
            style: .quartz,
            durationSeconds: 1.2,
            rimRadius: 7.8,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimRadius, 7.8)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SanidineComboRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.54,
            rimRadius: 5.8,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimRadius, 11.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimRadius, 2.9, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimRadius, 5.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimRadius, 2.9, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SanidineComboRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SanidineComboRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SanidineComboRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, SanidineComboRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimRadius, SanidineComboRimSettings.minRimRadius)
        XCTAssertEqual(loaded.opacity, SanidineComboRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SanidineComboRimSettings.minAllowedComboCount)
    }
}
