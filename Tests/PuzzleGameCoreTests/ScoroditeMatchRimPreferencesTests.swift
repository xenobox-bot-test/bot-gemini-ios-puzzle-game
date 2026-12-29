import XCTest
@testable import PuzzleGameCore

final class ScoroditeMatchRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ScoroditeMatchRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ScoroditeMatchRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ScoroditeMatchRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ScoroditeMatchRimSettings())

        let custom = ScoroditeMatchRimSettings(
            isEnabled: true,
            style: .moss,
            durationSeconds: 1.08,
            rimWidth: 7.6,
            opacity: 0.93,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ScoroditeMatchRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ScoroditeMatchRimSettings(
            durationSeconds: .infinity,
            rimWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ScoroditeMatchRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimWidth, ScoroditeMatchRimSettings.minRimWidth)
        XCTAssertEqual(extreme.rimWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, ScoroditeMatchRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ScoroditeMatchRimSettings.maxAllowedComboCount)

        let nanValues = ScoroditeMatchRimSettings(
            durationSeconds: .nan,
            rimWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ScoroditeMatchRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimWidth, ScoroditeMatchRimSettings.defaultRimWidth)
        XCTAssertEqual(nanValues.opacity, ScoroditeMatchRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ScoroditeMatchRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = ScoroditeMatchRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ScoroditeMatchRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ScoroditeMatchRimSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = ScoroditeMatchRimSettings(
            isEnabled: true,
            style: .moss,
            durationSeconds: 1.12,
            rimWidth: 7.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimWidth, 7.2)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ScoroditeMatchRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.49,
            rimWidth: 5.2,
            opacity: 0.87,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimWidth, 10.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimWidth, 2.6, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimWidth, 5.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimWidth, 2.6, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ScoroditeMatchRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ScoroditeMatchRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ScoroditeMatchRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, ScoroditeMatchRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimWidth, ScoroditeMatchRimSettings.minRimWidth)
        XCTAssertEqual(loaded.opacity, ScoroditeMatchRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ScoroditeMatchRimSettings.minAllowedComboCount)
    }
}
