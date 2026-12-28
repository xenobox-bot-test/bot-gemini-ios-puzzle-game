import XCTest
@testable import PuzzleGameCore

final class RammelsbergiteBoardHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: RammelsbergiteBoardHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "RammelsbergiteBoardHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = RammelsbergiteBoardHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), RammelsbergiteBoardHaloSettings())

        let custom = RammelsbergiteBoardHaloSettings(
            isEnabled: true,
            style: .intense,
            durationSeconds: 1.5,
            haloRadius: 16.0,
            opacity: 0.9,
            minComboCount: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), RammelsbergiteBoardHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = RammelsbergiteBoardHaloSettings(
            durationSeconds: .infinity,
            haloRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, RammelsbergiteBoardHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.haloRadius, RammelsbergiteBoardHaloSettings.minHaloRadius)
        XCTAssertEqual(extreme.haloRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, RammelsbergiteBoardHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, RammelsbergiteBoardHaloSettings.maxAllowedComboCount)

        let nanValues = RammelsbergiteBoardHaloSettings(
            durationSeconds: .nan,
            haloRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, RammelsbergiteBoardHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.haloRadius, RammelsbergiteBoardHaloSettings.defaultHaloRadius)
        XCTAssertEqual(nanValues.opacity, RammelsbergiteBoardHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, RammelsbergiteBoardHaloSettings.minAllowedComboCount)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = RammelsbergiteBoardHaloSettings(isEnabled: false, style: .radiant)
        XCTAssertFalse(disabled.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = RammelsbergiteBoardHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = RammelsbergiteBoardHaloSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedHalo(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.haloRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = RammelsbergiteBoardHaloSettings(
            isEnabled: true,
            style: .intense,
            durationSeconds: 1.2,
            haloRadius: 12.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.haloRadius, 12.0)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = RammelsbergiteBoardHaloSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.85,
            haloRadius: 12.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.haloRadius, 24.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.haloRadius, 6.0, accuracy: 0.001)

        let nanPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.haloRadius, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.haloRadius, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: RammelsbergiteBoardHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), RammelsbergiteBoardHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"radiant","durationSeconds":25,"haloRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: RammelsbergiteBoardHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .radiant)
        XCTAssertEqual(loaded.durationSeconds, RammelsbergiteBoardHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.haloRadius, RammelsbergiteBoardHaloSettings.minHaloRadius)
        XCTAssertEqual(loaded.opacity, RammelsbergiteBoardHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, RammelsbergiteBoardHaloSettings.minAllowedComboCount)
    }
}
