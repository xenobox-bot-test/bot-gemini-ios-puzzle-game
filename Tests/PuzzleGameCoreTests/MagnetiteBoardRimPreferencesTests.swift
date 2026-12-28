import XCTest
@testable import PuzzleGameCore

final class MagnetiteBoardRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MagnetiteBoardRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MagnetiteBoardRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MagnetiteBoardRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MagnetiteBoardRimSettings())

        let custom = MagnetiteBoardRimSettings(
            isEnabled: true,
            style: .iron,
            durationSeconds: 1.02,
            rimSpread: 8.0,
            opacity: 0.88,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MagnetiteBoardRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MagnetiteBoardRimSettings(
            durationSeconds: .infinity,
            rimSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, MagnetiteBoardRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimSpread, MagnetiteBoardRimSettings.minRimSpread)
        XCTAssertEqual(extreme.rimSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, MagnetiteBoardRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, MagnetiteBoardRimSettings.maxAllowedComboCount)

        let nanValues = MagnetiteBoardRimSettings(
            durationSeconds: .nan,
            rimSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MagnetiteBoardRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimSpread, MagnetiteBoardRimSettings.defaultRimSpread)
        XCTAssertEqual(nanValues.opacity, MagnetiteBoardRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, MagnetiteBoardRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = MagnetiteBoardRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MagnetiteBoardRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MagnetiteBoardRimSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = MagnetiteBoardRimSettings(
            isEnabled: true,
            style: .iron,
            durationSeconds: 1.06,
            rimSpread: 7.0,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimSpread, 7.0)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MagnetiteBoardRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.48,
            rimSpread: 5.2,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimSpread, 10.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimSpread, 2.6, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimSpread, 5.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimSpread, 2.6, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: MagnetiteBoardRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MagnetiteBoardRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MagnetiteBoardRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, MagnetiteBoardRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimSpread, MagnetiteBoardRimSettings.minRimSpread)
        XCTAssertEqual(loaded.opacity, MagnetiteBoardRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, MagnetiteBoardRimSettings.minAllowedComboCount)
    }
}
