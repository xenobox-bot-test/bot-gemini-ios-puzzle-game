import XCTest
@testable import PuzzleGameCore

final class ChrysoliteScoreHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChrysoliteScoreHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChrysoliteScoreHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChrysoliteScoreHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChrysoliteScoreHaloSettings())

        let custom = ChrysoliteScoreHaloSettings(
            isEnabled: true,
            style: .doubleRing,
            durationSeconds: 1.1,
            radiusPoints: 40.0,
            opacity: 0.88,
            minScoreDelta: 250,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChrysoliteScoreHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChrysoliteScoreHaloSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minScoreDelta: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, ChrysoliteScoreHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, ChrysoliteScoreHaloSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChrysoliteScoreHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, ChrysoliteScoreHaloSettings.maxAllowedScoreDelta)

        let nanValues = ChrysoliteScoreHaloSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minScoreDelta: -20
        )
        XCTAssertEqual(nanValues.durationSeconds, ChrysoliteScoreHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, ChrysoliteScoreHaloSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, ChrysoliteScoreHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, ChrysoliteScoreHaloSettings.minAllowedScoreDelta)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = ChrysoliteScoreHaloSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedHalo(scoreDelta: 500, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChrysoliteScoreHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(scoreDelta: 500, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChrysoliteScoreHaloSettings(isEnabled: true, style: .soft, minScoreDelta: 200)
        let belowPlan = settings.resolvedHalo(scoreDelta: 120, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = ChrysoliteScoreHaloSettings(
            isEnabled: true,
            style: .doubleRing,
            durationSeconds: 0.9,
            radiusPoints: 32.0,
            opacity: 0.8,
            minScoreDelta: 100,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(scoreDelta: 300, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 32.0, accuracy: 0.001)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChrysoliteScoreHaloSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.7,
            radiusPoints: 24.0,
            opacity: 0.75,
            minScoreDelta: 50,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedHalo(scoreDelta: 200, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 48.0, accuracy: 0.001)

        let nanPlan = settings.resolvedHalo(scoreDelta: 200, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedHalo(scoreDelta: 200, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ChrysoliteScoreHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChrysoliteScoreHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":99,"radiusPoints":-10,"opacity":5,"minScoreDelta":-50,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChrysoliteScoreHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, ChrysoliteScoreHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, ChrysoliteScoreHaloSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, ChrysoliteScoreHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, ChrysoliteScoreHaloSettings.minAllowedScoreDelta)
    }
}
