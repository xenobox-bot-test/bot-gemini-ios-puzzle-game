import XCTest
@testable import PuzzleGameCore

final class PectoliteScoreSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PectoliteScoreSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PectoliteScoreSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PectoliteScoreSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PectoliteScoreSparkSettings())

        let custom = PectoliteScoreSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.88,
            spreadPoints: 34.0,
            opacity: 0.92,
            minScoreDelta: 100,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PectoliteScoreSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PectoliteScoreSparkSettings(
            durationSeconds: .infinity,
            spreadPoints: -0.0,
            opacity: -.infinity,
            minScoreDelta: 9999
        )
        XCTAssertEqual(extreme.durationSeconds, PectoliteScoreSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadPoints, PectoliteScoreSparkSettings.minSpreadPoints)
        XCTAssertEqual(extreme.spreadPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, PectoliteScoreSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, PectoliteScoreSparkSettings.maxAllowedScoreDelta)

        let nanValues = PectoliteScoreSparkSettings(
            durationSeconds: .nan,
            spreadPoints: .nan,
            opacity: .nan,
            minScoreDelta: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, PectoliteScoreSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadPoints, PectoliteScoreSparkSettings.defaultSpreadPoints)
        XCTAssertEqual(nanValues.opacity, PectoliteScoreSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, PectoliteScoreSparkSettings.minAllowedScoreDelta)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = PectoliteScoreSparkSettings(isEnabled: false, style: .flash)
        XCTAssertFalse(disabled.resolvedSpark(scoreDelta: 100, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PectoliteScoreSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(scoreDelta: 100, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PectoliteScoreSparkSettings(isEnabled: true, style: .gentle, minScoreDelta: 120)
        let belowPlan = settings.resolvedSpark(scoreDelta: 40, spreadScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = PectoliteScoreSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.72,
            spreadPoints: 24.0,
            opacity: 0.85,
            minScoreDelta: 50,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(scoreDelta: 100, spreadScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadPoints, 0.0)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PectoliteScoreSparkSettings(
            isEnabled: true,
            style: .flash,
            durationSeconds: 0.44,
            spreadPoints: 18.0,
            opacity: 0.8,
            minScoreDelta: 50,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(scoreDelta: 100, spreadScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadPoints, 36.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(scoreDelta: 100, spreadScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.spreadPoints, 18.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(scoreDelta: 100, spreadScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadPoints, 18.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(scoreDelta: 100, spreadScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadPoints, 9.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: PectoliteScoreSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PectoliteScoreSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flash","durationSeconds":99,"spreadPoints":-10,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PectoliteScoreSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flash)
        XCTAssertEqual(loaded.durationSeconds, PectoliteScoreSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadPoints, PectoliteScoreSparkSettings.minSpreadPoints)
        XCTAssertEqual(loaded.opacity, PectoliteScoreSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, PectoliteScoreSparkSettings.minAllowedScoreDelta)
    }
}
