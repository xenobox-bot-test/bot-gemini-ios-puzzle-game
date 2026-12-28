import XCTest
@testable import PuzzleGameCore

final class OligoclaseHintRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: OligoclaseHintRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "OligoclaseHintRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = OligoclaseHintRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), OligoclaseHintRimSettings())

        let custom = OligoclaseHintRimSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 1.14,
            rimWidth: 8.8,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), OligoclaseHintRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = OligoclaseHintRimSettings(
            durationSeconds: .infinity,
            rimWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, OligoclaseHintRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimWidth, OligoclaseHintRimSettings.minRimWidth)
        XCTAssertEqual(extreme.rimWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, OligoclaseHintRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, OligoclaseHintRimSettings.maxAllowedComboCount)

        let nanValues = OligoclaseHintRimSettings(
            durationSeconds: .nan,
            rimWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, OligoclaseHintRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimWidth, OligoclaseHintRimSettings.defaultRimWidth)
        XCTAssertEqual(nanValues.opacity, OligoclaseHintRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, OligoclaseHintRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = OligoclaseHintRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = OligoclaseHintRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = OligoclaseHintRimSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = OligoclaseHintRimSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 1.18,
            rimWidth: 7.8,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimWidth, 7.8)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = OligoclaseHintRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.54,
            rimWidth: 6.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: OligoclaseHintRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), OligoclaseHintRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: OligoclaseHintRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, OligoclaseHintRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimWidth, OligoclaseHintRimSettings.minRimWidth)
        XCTAssertEqual(loaded.opacity, OligoclaseHintRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, OligoclaseHintRimSettings.minAllowedComboCount)
    }
}
