import XCTest
@testable import PuzzleGameCore

final class SideriteMatchRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SideriteMatchRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SideriteMatchRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SideriteMatchRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SideriteMatchRingSettings())

        let custom = SideriteMatchRingSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.12,
            ringRadius: 8.6,
            opacity: 0.91,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SideriteMatchRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SideriteMatchRingSettings(
            durationSeconds: .infinity,
            ringRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SideriteMatchRingSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.ringRadius, SideriteMatchRingSettings.minRingRadius)
        XCTAssertEqual(extreme.ringRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, SideriteMatchRingSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SideriteMatchRingSettings.maxAllowedComboCount)

        let nanValues = SideriteMatchRingSettings(
            durationSeconds: .nan,
            ringRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SideriteMatchRingSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.ringRadius, SideriteMatchRingSettings.defaultRingRadius)
        XCTAssertEqual(nanValues.opacity, SideriteMatchRingSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SideriteMatchRingSettings.minAllowedComboCount)
    }

    func testResolvedRingWhenDisabledOffOrBelowThreshold() {
        let disabled = SideriteMatchRingSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedRing(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SideriteMatchRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SideriteMatchRingSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedRing(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.ringRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotion() {
        let settings = SideriteMatchRingSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.2,
            ringRadius: 7.6,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.ringRadius, 7.6)
    }

    func testResolvedRingHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SideriteMatchRingSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.52,
            ringRadius: 5.4,
            opacity: 0.83,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.ringRadius, 10.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedRing(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.ringRadius, 2.7, accuracy: 0.001)

        let nanPlan = settings.resolvedRing(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.ringRadius, 5.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.ringRadius, 2.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SideriteMatchRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SideriteMatchRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":25,"ringRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SideriteMatchRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, SideriteMatchRingSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.ringRadius, SideriteMatchRingSettings.minRingRadius)
        XCTAssertEqual(loaded.opacity, SideriteMatchRingSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SideriteMatchRingSettings.minAllowedComboCount)
    }
}
