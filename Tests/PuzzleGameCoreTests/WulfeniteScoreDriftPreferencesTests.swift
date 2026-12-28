import XCTest
@testable import PuzzleGameCore

final class WulfeniteScoreDriftPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: WulfeniteScoreDriftPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "WulfeniteScoreDriftPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = WulfeniteScoreDriftPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), WulfeniteScoreDriftSettings())

        let custom = WulfeniteScoreDriftSettings(
            isEnabled: true,
            style: .rise,
            durationSeconds: 1.0,
            distancePoints: 44.0,
            opacity: 0.92,
            minScoreGain: 32,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), WulfeniteScoreDriftSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = WulfeniteScoreDriftSettings(
            durationSeconds: .infinity,
            distancePoints: -0.0,
            opacity: -.infinity,
            minScoreGain: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, WulfeniteScoreDriftSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.distancePoints, WulfeniteScoreDriftSettings.minDistancePoints)
        XCTAssertEqual(extreme.distancePoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, WulfeniteScoreDriftSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreGain, WulfeniteScoreDriftSettings.maxAllowedScoreGain)

        let nanValues = WulfeniteScoreDriftSettings(
            durationSeconds: .nan,
            distancePoints: .nan,
            opacity: .nan,
            minScoreGain: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, WulfeniteScoreDriftSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.distancePoints, WulfeniteScoreDriftSettings.defaultDistancePoints)
        XCTAssertEqual(nanValues.opacity, WulfeniteScoreDriftSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreGain, WulfeniteScoreDriftSettings.minAllowedScoreGain)
    }

    func testResolvedDriftWhenDisabledOffOrBelowThreshold() {
        let disabled = WulfeniteScoreDriftSettings(isEnabled: false, style: .glide)
        XCTAssertFalse(disabled.resolvedDrift(scoreGain: 64, distanceScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = WulfeniteScoreDriftSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedDrift(scoreGain: 64, distanceScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = WulfeniteScoreDriftSettings(isEnabled: true, style: .float, minScoreGain: 16)
        let belowPlan = settings.resolvedDrift(scoreGain: 8, distanceScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedDriftAdaptsToReduceMotion() {
        let settings = WulfeniteScoreDriftSettings(
            isEnabled: true,
            style: .rise,
            durationSeconds: 0.9,
            distancePoints: 32.0,
            opacity: 0.85,
            minScoreGain: 8,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedDrift(scoreGain: 32, distanceScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .float)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.distancePoints, 32.0, accuracy: 0.001)
    }

    func testResolvedDriftHandlesNonFiniteAndNegativeZeroScale() {
        let settings = WulfeniteScoreDriftSettings(
            isEnabled: true,
            style: .glide,
            durationSeconds: 0.62,
            distancePoints: 24.0,
            opacity: 0.84,
            minScoreGain: 8,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedDrift(scoreGain: 16, distanceScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.distancePoints, 48.0, accuracy: 0.001)

        let nanPlan = settings.resolvedDrift(scoreGain: 16, distanceScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.distancePoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedDrift(scoreGain: 16, distanceScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.distancePoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: WulfeniteScoreDriftPreferences.storageKey)
        XCTAssertEqual(preferences.load(), WulfeniteScoreDriftSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glide","durationSeconds":99,"distancePoints":-5,"opacity":4,"minScoreGain":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: WulfeniteScoreDriftPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glide)
        XCTAssertEqual(loaded.durationSeconds, WulfeniteScoreDriftSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.distancePoints, WulfeniteScoreDriftSettings.minDistancePoints)
        XCTAssertEqual(loaded.opacity, WulfeniteScoreDriftSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreGain, WulfeniteScoreDriftSettings.minAllowedScoreGain)
    }
}
