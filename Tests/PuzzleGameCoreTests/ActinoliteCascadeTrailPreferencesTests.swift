import XCTest
@testable import PuzzleGameCore

final class ActinoliteCascadeTrailPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ActinoliteCascadeTrailPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ActinoliteCascadeTrailPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ActinoliteCascadeTrailPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ActinoliteCascadeTrailSettings())

        let custom = ActinoliteCascadeTrailSettings(
            isEnabled: true,
            style: .ribbon,
            durationSeconds: 0.9,
            trailLength: 40.0,
            opacity: 0.85,
            minCascadeCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ActinoliteCascadeTrailSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ActinoliteCascadeTrailSettings(
            durationSeconds: .infinity,
            trailLength: -0.0,
            opacity: -.infinity,
            minCascadeCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ActinoliteCascadeTrailSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.trailLength, ActinoliteCascadeTrailSettings.minTrailLength)
        XCTAssertEqual(extreme.trailLength.sign, .plus)
        XCTAssertEqual(extreme.opacity, ActinoliteCascadeTrailSettings.minOpacity)
        XCTAssertEqual(extreme.minCascadeCount, ActinoliteCascadeTrailSettings.maxAllowedCascadeCount)

        let nanValues = ActinoliteCascadeTrailSettings(
            durationSeconds: .nan,
            trailLength: .nan,
            opacity: .nan,
            minCascadeCount: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, ActinoliteCascadeTrailSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.trailLength, ActinoliteCascadeTrailSettings.defaultTrailLength)
        XCTAssertEqual(nanValues.opacity, ActinoliteCascadeTrailSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minCascadeCount, ActinoliteCascadeTrailSettings.minAllowedCascadeCount)
    }

    func testResolvedTrailWhenDisabledOffOrBelowThreshold() {
        let disabled = ActinoliteCascadeTrailSettings(isEnabled: false, style: .streak)
        XCTAssertFalse(disabled.resolvedTrail(cascadeCount: 3, lengthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ActinoliteCascadeTrailSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTrail(cascadeCount: 3, lengthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ActinoliteCascadeTrailSettings(isEnabled: true, style: .faint, minCascadeCount: 5)
        let belowPlan = settings.resolvedTrail(cascadeCount: 2, lengthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.trailLength.sign, .plus)
    }

    func testResolvedTrailAdaptsToReduceMotion() {
        let settings = ActinoliteCascadeTrailSettings(
            isEnabled: true,
            style: .ribbon,
            durationSeconds: 0.85,
            trailLength: 30.0,
            opacity: 0.8,
            minCascadeCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTrail(cascadeCount: 4, lengthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .faint)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.trailLength, 30.0, accuracy: 0.001)
    }

    func testResolvedTrailHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ActinoliteCascadeTrailSettings(
            isEnabled: true,
            style: .streak,
            durationSeconds: 0.48,
            trailLength: 24.0,
            opacity: 0.72,
            minCascadeCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTrail(cascadeCount: 2, lengthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.trailLength, 48.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTrail(cascadeCount: 2, lengthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.trailLength, 12.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTrail(cascadeCount: 2, lengthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.trailLength, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTrail(cascadeCount: 2, lengthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.trailLength, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("broken".utf8), forKey: ActinoliteCascadeTrailPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ActinoliteCascadeTrailSettings())

        let outOfRange = #"{"isEnabled":true,"style":"streak","durationSeconds":40,"trailLength":-6,"opacity":3,"minCascadeCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ActinoliteCascadeTrailPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .streak)
        XCTAssertEqual(loaded.durationSeconds, ActinoliteCascadeTrailSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.trailLength, ActinoliteCascadeTrailSettings.minTrailLength)
        XCTAssertEqual(loaded.opacity, ActinoliteCascadeTrailSettings.maxOpacity)
        XCTAssertEqual(loaded.minCascadeCount, ActinoliteCascadeTrailSettings.minAllowedCascadeCount)
    }
}
