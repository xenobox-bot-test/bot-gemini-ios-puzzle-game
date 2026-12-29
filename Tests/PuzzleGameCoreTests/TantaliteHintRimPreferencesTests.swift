import XCTest
@testable import PuzzleGameCore

final class TantaliteHintRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TantaliteHintRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TantaliteHintRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TantaliteHintRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TantaliteHintRimSettings())

        let custom = TantaliteHintRimSettings(
            isEnabled: true,
            style: .iron,
            durationSeconds: 1.04,
            rimWidth: 8.2,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TantaliteHintRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TantaliteHintRimSettings(
            durationSeconds: .infinity,
            rimWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, TantaliteHintRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimWidth, TantaliteHintRimSettings.minRimWidth)
        XCTAssertEqual(extreme.rimWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, TantaliteHintRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, TantaliteHintRimSettings.maxAllowedComboCount)

        let nanValues = TantaliteHintRimSettings(
            durationSeconds: .nan,
            rimWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, TantaliteHintRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimWidth, TantaliteHintRimSettings.defaultRimWidth)
        XCTAssertEqual(nanValues.opacity, TantaliteHintRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, TantaliteHintRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = TantaliteHintRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TantaliteHintRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = TantaliteHintRimSettings(isEnabled: true, style: .crisp, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = TantaliteHintRimSettings(
            isEnabled: true,
            style: .iron,
            durationSeconds: 1.1,
            rimWidth: 7.4,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .crisp)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimWidth, 7.4)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = TantaliteHintRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.46,
            rimWidth: 5.4,
            opacity: 0.88,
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
        defaults.set(Data("corrupt".utf8), forKey: TantaliteHintRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), TantaliteHintRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TantaliteHintRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, TantaliteHintRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimWidth, TantaliteHintRimSettings.minRimWidth)
        XCTAssertEqual(loaded.opacity, TantaliteHintRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, TantaliteHintRimSettings.minAllowedComboCount)
    }
}
