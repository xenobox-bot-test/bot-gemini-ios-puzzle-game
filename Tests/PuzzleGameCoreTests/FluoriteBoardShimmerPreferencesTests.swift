import XCTest
@testable import PuzzleGameCore

final class FluoriteBoardShimmerPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: FluoriteBoardShimmerPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "FluoriteBoardShimmerPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = FluoriteBoardShimmerPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), FluoriteBoardShimmerSettings())

        let custom = FluoriteBoardShimmerSettings(
            isEnabled: true,
            style: .radial,
            sweepDurationSeconds: 1.4,
            bandWidthPoints: 64.0,
            intensity: 0.72,
            minCascadeCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), FluoriteBoardShimmerSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = FluoriteBoardShimmerSettings(
            sweepDurationSeconds: .infinity,
            bandWidthPoints: -0.0,
            intensity: -.infinity,
            minCascadeCount: 99
        )
        XCTAssertEqual(extreme.sweepDurationSeconds, FluoriteBoardShimmerSettings.maxSweepDurationSeconds)
        XCTAssertEqual(extreme.bandWidthPoints, FluoriteBoardShimmerSettings.minBandWidthPoints)
        XCTAssertEqual(extreme.bandWidthPoints.sign, .plus)
        XCTAssertEqual(extreme.intensity, FluoriteBoardShimmerSettings.minIntensity)
        XCTAssertEqual(extreme.minCascadeCount, FluoriteBoardShimmerSettings.maxAllowedCascadeCount)

        let nanValues = FluoriteBoardShimmerSettings(
            sweepDurationSeconds: .nan,
            bandWidthPoints: .nan,
            intensity: .nan,
            minCascadeCount: -3
        )
        XCTAssertEqual(nanValues.sweepDurationSeconds, FluoriteBoardShimmerSettings.defaultSweepDurationSeconds)
        XCTAssertEqual(nanValues.bandWidthPoints, FluoriteBoardShimmerSettings.defaultBandWidthPoints)
        XCTAssertEqual(nanValues.intensity, FluoriteBoardShimmerSettings.defaultIntensity)
        XCTAssertEqual(nanValues.minCascadeCount, FluoriteBoardShimmerSettings.minAllowedCascadeCount)
    }

    func testResolvedShimmerWhenDisabledOffOrBelowThreshold() {
        let disabled = FluoriteBoardShimmerSettings(isEnabled: false, style: .diagonal)
        XCTAssertFalse(disabled.resolvedShimmer(cascadeCount: 5, speedMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = FluoriteBoardShimmerSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedShimmer(cascadeCount: 5, speedMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = FluoriteBoardShimmerSettings(isEnabled: true, style: .diagonal, minCascadeCount: 3)
        let belowPlan = settings.resolvedShimmer(cascadeCount: 2, speedMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.sweepDurationSeconds.sign, .plus)
    }

    func testResolvedShimmerAdaptsToReduceMotion() {
        let settings = FluoriteBoardShimmerSettings(
            isEnabled: true,
            style: .diagonal,
            sweepDurationSeconds: 1.2,
            bandWidthPoints: 48.0,
            intensity: 0.6,
            minCascadeCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedShimmer(cascadeCount: 3, speedMultiplier: 1.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .horizon)
        XCTAssertEqual(plan.sweepDurationSeconds, 0.0)
        XCTAssertEqual(plan.intensity, 0.3, accuracy: 0.001)
    }

    func testResolvedShimmerHandlesNonFiniteAndNegativeZeroMultiplier() {
        let settings = FluoriteBoardShimmerSettings(
            isEnabled: true,
            style: .radial,
            sweepDurationSeconds: 1.0,
            bandWidthPoints: 40.0,
            intensity: 0.5,
            minCascadeCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedShimmer(cascadeCount: 3, speedMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sweepDurationSeconds, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedShimmer(cascadeCount: 3, speedMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sweepDurationSeconds, 1.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedShimmer(cascadeCount: 3, speedMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sweepDurationSeconds, 0.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: FluoriteBoardShimmerPreferences.storageKey)
        XCTAssertEqual(preferences.load(), FluoriteBoardShimmerSettings())

        let outOfRange = #"{"isEnabled":true,"style":"radial","sweepDurationSeconds":99,"bandWidthPoints":-20,"intensity":5,"minCascadeCount":-10,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: FluoriteBoardShimmerPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .radial)
        XCTAssertEqual(loaded.sweepDurationSeconds, FluoriteBoardShimmerSettings.maxSweepDurationSeconds)
        XCTAssertEqual(loaded.bandWidthPoints, FluoriteBoardShimmerSettings.minBandWidthPoints)
        XCTAssertEqual(loaded.intensity, FluoriteBoardShimmerSettings.maxIntensity)
        XCTAssertEqual(loaded.minCascadeCount, FluoriteBoardShimmerSettings.minAllowedCascadeCount)
    }
}
