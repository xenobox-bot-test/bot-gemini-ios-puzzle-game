import XCTest
@testable import PuzzleGameCore

final class TourmalineScoreWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TourmalineScoreWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TourmalineScoreWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TourmalineScoreWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TourmalineScoreWaveSettings())

        let custom = TourmalineScoreWaveSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.25,
            amplitudePoints: 18.0,
            opacity: 0.92,
            minScoreDelta: 120,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TourmalineScoreWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TourmalineScoreWaveSettings(
            durationSeconds: .infinity,
            amplitudePoints: -0.0,
            opacity: -.infinity,
            minScoreDelta: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, TourmalineScoreWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.amplitudePoints, TourmalineScoreWaveSettings.minAmplitudePoints)
        XCTAssertEqual(extreme.amplitudePoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, TourmalineScoreWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, TourmalineScoreWaveSettings.maxAllowedScoreDelta)

        let nanValues = TourmalineScoreWaveSettings(
            durationSeconds: .nan,
            amplitudePoints: .nan,
            opacity: .nan,
            minScoreDelta: -20
        )
        XCTAssertEqual(nanValues.durationSeconds, TourmalineScoreWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.amplitudePoints, TourmalineScoreWaveSettings.defaultAmplitudePoints)
        XCTAssertEqual(nanValues.opacity, TourmalineScoreWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, TourmalineScoreWaveSettings.minAllowedScoreDelta)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = TourmalineScoreWaveSettings(isEnabled: false, style: .prism)
        XCTAssertFalse(disabled.resolvedWave(scoreDelta: 200, amplitudeScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TourmalineScoreWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(scoreDelta: 200, amplitudeScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = TourmalineScoreWaveSettings(isEnabled: true, style: .ripple, minScoreDelta: 300)
        let belowPlan = settings.resolvedWave(scoreDelta: 100, amplitudeScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = TourmalineScoreWaveSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.0,
            amplitudePoints: 16.0,
            opacity: 0.9,
            minScoreDelta: 50,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(scoreDelta: 100, amplitudeScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ripple)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.amplitudePoints, 0.0)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = TourmalineScoreWaveSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.68,
            amplitudePoints: 10.0,
            opacity: 0.85,
            minScoreDelta: 50,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(scoreDelta: 80, amplitudeScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.amplitudePoints, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedWave(scoreDelta: 80, amplitudeScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.amplitudePoints, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(scoreDelta: 80, amplitudeScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.amplitudePoints, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(scoreDelta: 80, amplitudeScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.amplitudePoints, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: TourmalineScoreWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), TourmalineScoreWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"prism","durationSeconds":99,"amplitudePoints":-5,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TourmalineScoreWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .prism)
        XCTAssertEqual(loaded.durationSeconds, TourmalineScoreWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.amplitudePoints, TourmalineScoreWaveSettings.minAmplitudePoints)
        XCTAssertEqual(loaded.opacity, TourmalineScoreWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, TourmalineScoreWaveSettings.minAllowedScoreDelta)
    }
}
