import XCTest
@testable import PuzzleGameCore

final class BabingtoniteComboRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BabingtoniteComboRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BabingtoniteComboRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BabingtoniteComboRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BabingtoniteComboRimSettings())

        let custom = BabingtoniteComboRimSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.05,
            rimThickness: 7.0,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BabingtoniteComboRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BabingtoniteComboRimSettings(
            durationSeconds: .infinity,
            rimThickness: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BabingtoniteComboRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimThickness, BabingtoniteComboRimSettings.minRimThickness)
        XCTAssertEqual(extreme.rimThickness.sign, .plus)
        XCTAssertEqual(extreme.opacity, BabingtoniteComboRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BabingtoniteComboRimSettings.maxAllowedComboCount)

        let nanValues = BabingtoniteComboRimSettings(
            durationSeconds: .nan,
            rimThickness: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BabingtoniteComboRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimThickness, BabingtoniteComboRimSettings.defaultRimThickness)
        XCTAssertEqual(nanValues.opacity, BabingtoniteComboRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BabingtoniteComboRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = BabingtoniteComboRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BabingtoniteComboRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BabingtoniteComboRimSettings(isEnabled: true, style: .faint, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimThickness.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = BabingtoniteComboRimSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.1,
            rimThickness: 6.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .faint)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimThickness, 6.5)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BabingtoniteComboRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.5,
            rimThickness: 6.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimThickness, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimThickness, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimThickness, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimThickness, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BabingtoniteComboRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BabingtoniteComboRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimThickness":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BabingtoniteComboRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, BabingtoniteComboRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimThickness, BabingtoniteComboRimSettings.minRimThickness)
        XCTAssertEqual(loaded.opacity, BabingtoniteComboRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BabingtoniteComboRimSettings.minAllowedComboCount)
    }
}
