import XCTest
@testable import PuzzleGameCore

final class BoraciteTileRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BoraciteTileRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BoraciteTileRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BoraciteTileRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BoraciteTileRimSettings())

        let custom = BoraciteTileRimSettings(
            isEnabled: true,
            style: .chalk,
            durationSeconds: 1.08,
            rimWidth: 7.6,
            opacity: 0.94,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BoraciteTileRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BoraciteTileRimSettings(
            durationSeconds: .infinity,
            rimWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BoraciteTileRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimWidth, BoraciteTileRimSettings.minRimWidth)
        XCTAssertEqual(extreme.rimWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, BoraciteTileRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BoraciteTileRimSettings.maxAllowedComboCount)

        let nanValues = BoraciteTileRimSettings(
            durationSeconds: .nan,
            rimWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BoraciteTileRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimWidth, BoraciteTileRimSettings.defaultRimWidth)
        XCTAssertEqual(nanValues.opacity, BoraciteTileRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BoraciteTileRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = BoraciteTileRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BoraciteTileRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BoraciteTileRimSettings(isEnabled: true, style: .fine, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = BoraciteTileRimSettings(
            isEnabled: true,
            style: .chalk,
            durationSeconds: 1.1,
            rimWidth: 6.8,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .fine)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimWidth, 6.8)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BoraciteTileRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.46,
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
        defaults.set(Data("corrupt".utf8), forKey: BoraciteTileRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BoraciteTileRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BoraciteTileRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, BoraciteTileRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimWidth, BoraciteTileRimSettings.minRimWidth)
        XCTAssertEqual(loaded.opacity, BoraciteTileRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BoraciteTileRimSettings.minAllowedComboCount)
    }
}
