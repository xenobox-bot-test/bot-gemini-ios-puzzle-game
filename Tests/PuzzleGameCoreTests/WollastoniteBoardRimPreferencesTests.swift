import XCTest
@testable import PuzzleGameCore

final class WollastoniteBoardRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: WollastoniteBoardRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "WollastoniteBoardRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = WollastoniteBoardRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), WollastoniteBoardRimSettings())

        let custom = WollastoniteBoardRimSettings(
            isEnabled: true,
            style: .chalk,
            durationSeconds: 1.08,
            rimWidth: 8.4,
            opacity: 0.93,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), WollastoniteBoardRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = WollastoniteBoardRimSettings(
            durationSeconds: .infinity,
            rimWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, WollastoniteBoardRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimWidth, WollastoniteBoardRimSettings.minRimWidth)
        XCTAssertEqual(extreme.rimWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, WollastoniteBoardRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, WollastoniteBoardRimSettings.maxAllowedComboCount)

        let nanValues = WollastoniteBoardRimSettings(
            durationSeconds: .nan,
            rimWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, WollastoniteBoardRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimWidth, WollastoniteBoardRimSettings.defaultRimWidth)
        XCTAssertEqual(nanValues.opacity, WollastoniteBoardRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, WollastoniteBoardRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = WollastoniteBoardRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = WollastoniteBoardRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = WollastoniteBoardRimSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = WollastoniteBoardRimSettings(
            isEnabled: true,
            style: .chalk,
            durationSeconds: 1.1,
            rimWidth: 7.4,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimWidth, 7.4)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = WollastoniteBoardRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.5,
            rimWidth: 5.4,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimWidth, 10.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimWidth, 2.7, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimWidth, 5.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimWidth, 2.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: WollastoniteBoardRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), WollastoniteBoardRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: WollastoniteBoardRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, WollastoniteBoardRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimWidth, WollastoniteBoardRimSettings.minRimWidth)
        XCTAssertEqual(loaded.opacity, WollastoniteBoardRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, WollastoniteBoardRimSettings.minAllowedComboCount)
    }
}
