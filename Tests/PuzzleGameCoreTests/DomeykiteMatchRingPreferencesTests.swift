import XCTest
@testable import PuzzleGameCore

final class DomeykiteMatchRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: DomeykiteMatchRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "DomeykiteMatchRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = DomeykiteMatchRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), DomeykiteMatchRingSettings())

        let custom = DomeykiteMatchRingSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 1.4,
            ringWidth: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), DomeykiteMatchRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = DomeykiteMatchRingSettings(
            durationSeconds: .infinity,
            ringWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, DomeykiteMatchRingSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.ringWidth, DomeykiteMatchRingSettings.minRingWidth)
        XCTAssertEqual(extreme.ringWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, DomeykiteMatchRingSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, DomeykiteMatchRingSettings.maxAllowedComboCount)

        let nanValues = DomeykiteMatchRingSettings(
            durationSeconds: .nan,
            ringWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, DomeykiteMatchRingSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.ringWidth, DomeykiteMatchRingSettings.defaultRingWidth)
        XCTAssertEqual(nanValues.opacity, DomeykiteMatchRingSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, DomeykiteMatchRingSettings.minAllowedComboCount)
    }

    func testResolvedRingWhenDisabledOffOrBelowThreshold() {
        let disabled = DomeykiteMatchRingSettings(isEnabled: false, style: .bold)
        XCTAssertFalse(disabled.resolvedRing(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = DomeykiteMatchRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = DomeykiteMatchRingSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedRing(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.ringWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotion() {
        let settings = DomeykiteMatchRingSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 1.2,
            ringWidth: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.ringWidth, 4.0)
    }

    func testResolvedRingHandlesNonFiniteAndNegativeZeroScale() {
        let settings = DomeykiteMatchRingSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 0.68,
            ringWidth: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.ringWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRing(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.ringWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRing(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.ringWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.ringWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: DomeykiteMatchRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), DomeykiteMatchRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bold","durationSeconds":25,"ringWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: DomeykiteMatchRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bold)
        XCTAssertEqual(loaded.durationSeconds, DomeykiteMatchRingSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.ringWidth, DomeykiteMatchRingSettings.minRingWidth)
        XCTAssertEqual(loaded.opacity, DomeykiteMatchRingSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, DomeykiteMatchRingSettings.minAllowedComboCount)
    }
}
