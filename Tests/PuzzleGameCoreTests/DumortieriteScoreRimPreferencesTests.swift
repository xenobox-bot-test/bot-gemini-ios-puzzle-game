import XCTest
@testable import PuzzleGameCore

final class DumortieriteScoreRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: DumortieriteScoreRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "DumortieriteScoreRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = DumortieriteScoreRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), DumortieriteScoreRimSettings())

        let custom = DumortieriteScoreRimSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.9,
            rimWidthPoints: 6.0,
            opacity: 0.94,
            minScoreDelta: 100,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), DumortieriteScoreRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = DumortieriteScoreRimSettings(
            durationSeconds: .infinity,
            rimWidthPoints: -0.0,
            opacity: -.infinity,
            minScoreDelta: 9999
        )
        XCTAssertEqual(extreme.durationSeconds, DumortieriteScoreRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimWidthPoints, DumortieriteScoreRimSettings.minRimWidthPoints)
        XCTAssertEqual(extreme.rimWidthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, DumortieriteScoreRimSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, DumortieriteScoreRimSettings.maxAllowedScoreDelta)

        let nanValues = DumortieriteScoreRimSettings(
            durationSeconds: .nan,
            rimWidthPoints: .nan,
            opacity: .nan,
            minScoreDelta: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, DumortieriteScoreRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimWidthPoints, DumortieriteScoreRimSettings.defaultRimWidthPoints)
        XCTAssertEqual(nanValues.opacity, DumortieriteScoreRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, DumortieriteScoreRimSettings.minAllowedScoreDelta)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = DumortieriteScoreRimSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedRim(scoreDelta: 100, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = DumortieriteScoreRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(scoreDelta: 100, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = DumortieriteScoreRimSettings(isEnabled: true, style: .thin, minScoreDelta: 120)
        let belowPlan = settings.resolvedRim(scoreDelta: 40, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = DumortieriteScoreRimSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.72,
            rimWidthPoints: 5.0,
            opacity: 0.86,
            minScoreDelta: 50,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(scoreDelta: 100, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimWidthPoints, 0.0)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = DumortieriteScoreRimSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.48,
            rimWidthPoints: 4.0,
            opacity: 0.82,
            minScoreDelta: 50,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(scoreDelta: 100, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimWidthPoints, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(scoreDelta: 100, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimWidthPoints, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(scoreDelta: 100, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimWidthPoints, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(scoreDelta: 100, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimWidthPoints, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: DumortieriteScoreRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), DumortieriteScoreRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":99,"rimWidthPoints":-10,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: DumortieriteScoreRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, DumortieriteScoreRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimWidthPoints, DumortieriteScoreRimSettings.minRimWidthPoints)
        XCTAssertEqual(loaded.opacity, DumortieriteScoreRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, DumortieriteScoreRimSettings.minAllowedScoreDelta)
    }
}
