import XCTest
@testable import PuzzleGameCore

final class CavansiteMatchRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CavansiteMatchRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CavansiteMatchRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CavansiteMatchRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CavansiteMatchRimSettings())

        let custom = CavansiteMatchRimSettings(
            isEnabled: true,
            style: .azure,
            durationSeconds: 1.38,
            rimThickness: 7.2,
            opacity: 0.93,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CavansiteMatchRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CavansiteMatchRimSettings(
            durationSeconds: .infinity,
            rimThickness: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CavansiteMatchRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimThickness, CavansiteMatchRimSettings.minRimThickness)
        XCTAssertEqual(extreme.rimThickness.sign, .plus)
        XCTAssertEqual(extreme.opacity, CavansiteMatchRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CavansiteMatchRimSettings.maxAllowedComboCount)

        let nanValues = CavansiteMatchRimSettings(
            durationSeconds: .nan,
            rimThickness: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CavansiteMatchRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimThickness, CavansiteMatchRimSettings.defaultRimThickness)
        XCTAssertEqual(nanValues.opacity, CavansiteMatchRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CavansiteMatchRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = CavansiteMatchRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CavansiteMatchRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CavansiteMatchRimSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimThickness.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = CavansiteMatchRimSettings(
            isEnabled: true,
            style: .azure,
            durationSeconds: 1.4,
            rimThickness: 6.4,
            opacity: 0.91,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimThickness, 6.4)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CavansiteMatchRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.56,
            rimThickness: 5.4,
            opacity: 0.87,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimThickness, 10.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimThickness, 2.7, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimThickness, 5.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimThickness, 2.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CavansiteMatchRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CavansiteMatchRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimThickness":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CavansiteMatchRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, CavansiteMatchRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimThickness, CavansiteMatchRimSettings.minRimThickness)
        XCTAssertEqual(loaded.opacity, CavansiteMatchRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CavansiteMatchRimSettings.minAllowedComboCount)
    }
}
