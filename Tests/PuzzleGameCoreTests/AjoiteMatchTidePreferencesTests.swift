import XCTest
@testable import PuzzleGameCore

final class AjoiteMatchTidePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AjoiteMatchTidePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AjoiteMatchTidePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AjoiteMatchTidePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AjoiteMatchTideSettings())

        let custom = AjoiteMatchTideSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 1.2,
            tideReach: 12.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AjoiteMatchTideSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AjoiteMatchTideSettings(
            durationSeconds: .infinity,
            tideReach: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AjoiteMatchTideSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tideReach, AjoiteMatchTideSettings.minTideReach)
        XCTAssertEqual(extreme.tideReach.sign, .plus)
        XCTAssertEqual(extreme.opacity, AjoiteMatchTideSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AjoiteMatchTideSettings.maxAllowedComboCount)

        let nanValues = AjoiteMatchTideSettings(
            durationSeconds: .nan,
            tideReach: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AjoiteMatchTideSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tideReach, AjoiteMatchTideSettings.defaultTideReach)
        XCTAssertEqual(nanValues.opacity, AjoiteMatchTideSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AjoiteMatchTideSettings.minAllowedComboCount)
    }

    func testResolvedTideWhenDisabledOffOrBelowThreshold() {
        let disabled = AjoiteMatchTideSettings(isEnabled: false, style: .tide)
        XCTAssertFalse(disabled.resolvedTide(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AjoiteMatchTideSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTide(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AjoiteMatchTideSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedTide(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tideReach.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTideAdaptsToReduceMotion() {
        let settings = AjoiteMatchTideSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 1.25,
            tideReach: 10.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTide(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tideReach, 10.5)
    }

    func testResolvedTideHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AjoiteMatchTideSettings(
            isEnabled: true,
            style: .tide,
            durationSeconds: 0.64,
            tideReach: 10.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTide(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tideReach, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTide(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tideReach, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTide(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tideReach, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTide(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tideReach, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AjoiteMatchTidePreferences.storageKey)
        XCTAssertEqual(preferences.load(), AjoiteMatchTideSettings())

        let outOfRange = #"{"isEnabled":true,"style":"tide","durationSeconds":25,"tideReach":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AjoiteMatchTidePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .tide)
        XCTAssertEqual(loaded.durationSeconds, AjoiteMatchTideSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tideReach, AjoiteMatchTideSettings.minTideReach)
        XCTAssertEqual(loaded.opacity, AjoiteMatchTideSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AjoiteMatchTideSettings.minAllowedComboCount)
    }
}
