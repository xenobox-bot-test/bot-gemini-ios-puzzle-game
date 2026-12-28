import XCTest
@testable import PuzzleGameCore

final class JarositeMatchSweepPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: JarositeMatchSweepPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "JarositeMatchSweepPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = JarositeMatchSweepPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), JarositeMatchSweepSettings())

        let custom = JarositeMatchSweepSettings(
            isEnabled: true,
            style: .glide,
            durationSeconds: 0.75,
            sweepWidth: 0.62,
            opacity: 0.88,
            minMatchLength: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), JarositeMatchSweepSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = JarositeMatchSweepSettings(
            durationSeconds: .infinity,
            sweepWidth: -0.0,
            opacity: -.infinity,
            minMatchLength: 99
        )
        XCTAssertEqual(extreme.durationSeconds, JarositeMatchSweepSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sweepWidth, JarositeMatchSweepSettings.minSweepWidth)
        XCTAssertEqual(extreme.sweepWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, JarositeMatchSweepSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchLength, JarositeMatchSweepSettings.maxAllowedMatchLength)

        let nanValues = JarositeMatchSweepSettings(
            durationSeconds: .nan,
            sweepWidth: .nan,
            opacity: .nan,
            minMatchLength: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, JarositeMatchSweepSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sweepWidth, JarositeMatchSweepSettings.defaultSweepWidth)
        XCTAssertEqual(nanValues.opacity, JarositeMatchSweepSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchLength, JarositeMatchSweepSettings.minAllowedMatchLength)
    }

    func testResolvedSweepWhenDisabledOffOrBelowThreshold() {
        let disabled = JarositeMatchSweepSettings(isEnabled: false, style: .shimmer)
        XCTAssertFalse(disabled.resolvedSweep(matchLength: 4, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = JarositeMatchSweepSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSweep(matchLength: 4, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = JarositeMatchSweepSettings(isEnabled: true, style: .band, minMatchLength: 5)
        let belowPlan = settings.resolvedSweep(matchLength: 3, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sweepWidth.sign, .plus)
    }

    func testResolvedSweepAdaptsToReduceMotion() {
        let settings = JarositeMatchSweepSettings(
            isEnabled: true,
            style: .glide,
            durationSeconds: 0.85,
            sweepWidth: 0.4,
            opacity: 0.8,
            minMatchLength: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSweep(matchLength: 4, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .band)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sweepWidth, 0.4, accuracy: 0.001)
    }

    func testResolvedSweepHandlesNonFiniteAndNegativeZeroScale() {
        let settings = JarositeMatchSweepSettings(
            isEnabled: true,
            style: .shimmer,
            durationSeconds: 0.44,
            sweepWidth: 0.4,
            opacity: 0.72,
            minMatchLength: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSweep(matchLength: 4, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sweepWidth, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedSweep(matchLength: 4, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sweepWidth, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedSweep(matchLength: 4, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sweepWidth, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSweep(matchLength: 4, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sweepWidth, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("not-json".utf8), forKey: JarositeMatchSweepPreferences.storageKey)
        XCTAssertEqual(preferences.load(), JarositeMatchSweepSettings())

        let outOfRange = #"{"isEnabled":true,"style":"shimmer","durationSeconds":42,"sweepWidth":-3,"opacity":5,"minMatchLength":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: JarositeMatchSweepPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .shimmer)
        XCTAssertEqual(loaded.durationSeconds, JarositeMatchSweepSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sweepWidth, JarositeMatchSweepSettings.minSweepWidth)
        XCTAssertEqual(loaded.opacity, JarositeMatchSweepSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchLength, JarositeMatchSweepSettings.minAllowedMatchLength)
    }
}
