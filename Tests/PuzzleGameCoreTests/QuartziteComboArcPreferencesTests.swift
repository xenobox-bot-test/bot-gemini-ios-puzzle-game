import XCTest
@testable import PuzzleGameCore

final class QuartziteComboArcPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: QuartziteComboArcPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "QuartziteComboArcPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = QuartziteComboArcPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), QuartziteComboArcSettings())

        let custom = QuartziteComboArcSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.1,
            sweepDegrees: 180.0,
            opacity: 0.9,
            minComboCount: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), QuartziteComboArcSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = QuartziteComboArcSettings(
            durationSeconds: .infinity,
            sweepDegrees: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, QuartziteComboArcSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sweepDegrees, QuartziteComboArcSettings.minSweepDegrees)
        XCTAssertEqual(extreme.sweepDegrees.sign, .plus)
        XCTAssertEqual(extreme.opacity, QuartziteComboArcSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, QuartziteComboArcSettings.maxAllowedComboCount)

        let nanValues = QuartziteComboArcSettings(
            durationSeconds: .nan,
            sweepDegrees: .nan,
            opacity: .nan,
            minComboCount: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, QuartziteComboArcSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sweepDegrees, QuartziteComboArcSettings.defaultSweepDegrees)
        XCTAssertEqual(nanValues.opacity, QuartziteComboArcSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, QuartziteComboArcSettings.minAllowedComboCount)
    }

    func testResolvedArcWhenDisabledOffOrBelowThreshold() {
        let disabled = QuartziteComboArcSettings(isEnabled: false, style: .ribbon)
        XCTAssertFalse(disabled.resolvedArc(comboCount: 4, sweepScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = QuartziteComboArcSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedArc(comboCount: 4, sweepScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = QuartziteComboArcSettings(isEnabled: true, style: .crescent, minComboCount: 7)
        let belowPlan = settings.resolvedArc(comboCount: 3, sweepScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedArcAdaptsToReduceMotion() {
        let settings = QuartziteComboArcSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.9,
            sweepDegrees: 140.0,
            opacity: 0.88,
            minComboCount: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedArc(comboCount: 5, sweepScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .crescent)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sweepDegrees, 0.0)
    }

    func testResolvedArcHandlesNonFiniteAndNegativeZeroScale() {
        let settings = QuartziteComboArcSettings(
            isEnabled: true,
            style: .ribbon,
            durationSeconds: 0.56,
            sweepDegrees: 80.0,
            opacity: 0.82,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedArc(comboCount: 4, sweepScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sweepDegrees, 160.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedArc(comboCount: 4, sweepScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sweepDegrees, 80.0, accuracy: 0.001)

        let nanPlan = settings.resolvedArc(comboCount: 4, sweepScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sweepDegrees, 80.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedArc(comboCount: 4, sweepScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sweepDegrees, 40.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: QuartziteComboArcPreferences.storageKey)
        XCTAssertEqual(preferences.load(), QuartziteComboArcSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ribbon","durationSeconds":99,"sweepDegrees":-15,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: QuartziteComboArcPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ribbon)
        XCTAssertEqual(loaded.durationSeconds, QuartziteComboArcSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sweepDegrees, QuartziteComboArcSettings.minSweepDegrees)
        XCTAssertEqual(loaded.opacity, QuartziteComboArcSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, QuartziteComboArcSettings.minAllowedComboCount)
    }
}
