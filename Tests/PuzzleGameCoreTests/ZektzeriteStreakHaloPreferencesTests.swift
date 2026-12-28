import XCTest
@testable import PuzzleGameCore

final class ZektzeriteStreakHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ZektzeriteStreakHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ZektzeriteStreakHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ZektzeriteStreakHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ZektzeriteStreakHaloSettings())

        let custom = ZektzeriteStreakHaloSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.35,
            haloRadius: 12.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ZektzeriteStreakHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ZektzeriteStreakHaloSettings(
            durationSeconds: .infinity,
            haloRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ZektzeriteStreakHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.haloRadius, ZektzeriteStreakHaloSettings.minHaloRadius)
        XCTAssertEqual(extreme.haloRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, ZektzeriteStreakHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ZektzeriteStreakHaloSettings.maxAllowedComboCount)

        let nanValues = ZektzeriteStreakHaloSettings(
            durationSeconds: .nan,
            haloRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ZektzeriteStreakHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.haloRadius, ZektzeriteStreakHaloSettings.defaultHaloRadius)
        XCTAssertEqual(nanValues.opacity, ZektzeriteStreakHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ZektzeriteStreakHaloSettings.minAllowedComboCount)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = ZektzeriteStreakHaloSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ZektzeriteStreakHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ZektzeriteStreakHaloSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedHalo(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.haloRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = ZektzeriteStreakHaloSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.3,
            haloRadius: 10.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.haloRadius, 10.5)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ZektzeriteStreakHaloSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.7,
            haloRadius: 10.0,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.haloRadius, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.haloRadius, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.haloRadius, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.haloRadius, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ZektzeriteStreakHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ZektzeriteStreakHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":25,"haloRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ZektzeriteStreakHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, ZektzeriteStreakHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.haloRadius, ZektzeriteStreakHaloSettings.minHaloRadius)
        XCTAssertEqual(loaded.opacity, ZektzeriteStreakHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ZektzeriteStreakHaloSettings.minAllowedComboCount)
    }
}
