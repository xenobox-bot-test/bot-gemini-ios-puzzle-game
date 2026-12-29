import XCTest
@testable import PuzzleGameCore

final class CrocoiteBoardRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CrocoiteBoardRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CrocoiteBoardRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CrocoiteBoardRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CrocoiteBoardRimSettings())

        let custom = CrocoiteBoardRimSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.14,
            rimSpread: 8.6,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CrocoiteBoardRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CrocoiteBoardRimSettings(
            durationSeconds: .infinity,
            rimSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CrocoiteBoardRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimSpread, CrocoiteBoardRimSettings.minRimSpread)
        XCTAssertEqual(extreme.rimSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, CrocoiteBoardRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CrocoiteBoardRimSettings.maxAllowedComboCount)

        let nanValues = CrocoiteBoardRimSettings(
            durationSeconds: .nan,
            rimSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CrocoiteBoardRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimSpread, CrocoiteBoardRimSettings.defaultRimSpread)
        XCTAssertEqual(nanValues.opacity, CrocoiteBoardRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CrocoiteBoardRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = CrocoiteBoardRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CrocoiteBoardRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CrocoiteBoardRimSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = CrocoiteBoardRimSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.2,
            rimSpread: 7.4,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimSpread, 7.4)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CrocoiteBoardRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.51,
            rimSpread: 5.6,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimSpread, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimSpread, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimSpread, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimSpread, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CrocoiteBoardRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CrocoiteBoardRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CrocoiteBoardRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, CrocoiteBoardRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimSpread, CrocoiteBoardRimSettings.minRimSpread)
        XCTAssertEqual(loaded.opacity, CrocoiteBoardRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CrocoiteBoardRimSettings.minAllowedComboCount)
    }
}
