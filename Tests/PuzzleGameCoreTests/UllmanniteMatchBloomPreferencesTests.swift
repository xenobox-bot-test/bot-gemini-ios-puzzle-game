import XCTest
@testable import PuzzleGameCore

final class UllmanniteMatchBloomPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: UllmanniteMatchBloomPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "UllmanniteMatchBloomPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = UllmanniteMatchBloomPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), UllmanniteMatchBloomSettings())

        let custom = UllmanniteMatchBloomSettings(
            isEnabled: true,
            style: .full,
            durationSeconds: 1.4,
            bloomSpread: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), UllmanniteMatchBloomSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = UllmanniteMatchBloomSettings(
            durationSeconds: .infinity,
            bloomSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, UllmanniteMatchBloomSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.bloomSpread, UllmanniteMatchBloomSettings.minBloomSpread)
        XCTAssertEqual(extreme.bloomSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, UllmanniteMatchBloomSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, UllmanniteMatchBloomSettings.maxAllowedComboCount)

        let nanValues = UllmanniteMatchBloomSettings(
            durationSeconds: .nan,
            bloomSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, UllmanniteMatchBloomSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.bloomSpread, UllmanniteMatchBloomSettings.defaultBloomSpread)
        XCTAssertEqual(nanValues.opacity, UllmanniteMatchBloomSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, UllmanniteMatchBloomSettings.minAllowedComboCount)
    }

    func testResolvedBloomWhenDisabledOffOrBelowThreshold() {
        let disabled = UllmanniteMatchBloomSettings(isEnabled: false, style: .warm)
        XCTAssertFalse(disabled.resolvedBloom(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = UllmanniteMatchBloomSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBloom(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = UllmanniteMatchBloomSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedBloom(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.bloomSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBloomAdaptsToReduceMotion() {
        let settings = UllmanniteMatchBloomSettings(
            isEnabled: true,
            style: .full,
            durationSeconds: 1.2,
            bloomSpread: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBloom(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.bloomSpread, 4.0)
    }

    func testResolvedBloomHandlesNonFiniteAndNegativeZeroScale() {
        let settings = UllmanniteMatchBloomSettings(
            isEnabled: true,
            style: .warm,
            durationSeconds: 0.68,
            bloomSpread: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBloom(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.bloomSpread, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBloom(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.bloomSpread, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBloom(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.bloomSpread, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBloom(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.bloomSpread, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: UllmanniteMatchBloomPreferences.storageKey)
        XCTAssertEqual(preferences.load(), UllmanniteMatchBloomSettings())

        let outOfRange = #"{"isEnabled":true,"style":"warm","durationSeconds":25,"bloomSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: UllmanniteMatchBloomPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .warm)
        XCTAssertEqual(loaded.durationSeconds, UllmanniteMatchBloomSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.bloomSpread, UllmanniteMatchBloomSettings.minBloomSpread)
        XCTAssertEqual(loaded.opacity, UllmanniteMatchBloomSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, UllmanniteMatchBloomSettings.minAllowedComboCount)
    }
}
