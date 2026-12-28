import XCTest
@testable import PuzzleGameCore

final class JadeiteLevelBannerPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: JadeiteLevelBannerPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "JadeiteLevelBannerPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = JadeiteLevelBannerPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), JadeiteLevelBannerSettings())

        let custom = JadeiteLevelBannerSettings(
            isEnabled: true,
            style: .shimmer,
            durationSeconds: 2.2,
            elevationPoints: 24.0,
            opacity: 0.96,
            minLevelNumber: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), JadeiteLevelBannerSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = JadeiteLevelBannerSettings(
            durationSeconds: .infinity,
            elevationPoints: -0.0,
            opacity: -.infinity,
            minLevelNumber: 500
        )
        XCTAssertEqual(extreme.durationSeconds, JadeiteLevelBannerSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.elevationPoints, JadeiteLevelBannerSettings.minElevationPoints)
        XCTAssertEqual(extreme.elevationPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, JadeiteLevelBannerSettings.minOpacity)
        XCTAssertEqual(extreme.minLevelNumber, JadeiteLevelBannerSettings.maxAllowedLevelNumber)

        let nanValues = JadeiteLevelBannerSettings(
            durationSeconds: .nan,
            elevationPoints: .nan,
            opacity: .nan,
            minLevelNumber: -10
        )
        XCTAssertEqual(nanValues.durationSeconds, JadeiteLevelBannerSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.elevationPoints, JadeiteLevelBannerSettings.defaultElevationPoints)
        XCTAssertEqual(nanValues.opacity, JadeiteLevelBannerSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minLevelNumber, JadeiteLevelBannerSettings.minAllowedLevelNumber)
    }

    func testResolvedBannerWhenDisabledOffOrBelowThreshold() {
        let disabled = JadeiteLevelBannerSettings(isEnabled: false, style: .crest)
        XCTAssertFalse(disabled.resolvedBanner(levelNumber: 5, elevationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = JadeiteLevelBannerSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBanner(levelNumber: 5, elevationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = JadeiteLevelBannerSettings(isEnabled: true, style: .slide, minLevelNumber: 10)
        let belowPlan = settings.resolvedBanner(levelNumber: 3, elevationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedBannerAdaptsToReduceMotion() {
        let settings = JadeiteLevelBannerSettings(
            isEnabled: true,
            style: .shimmer,
            durationSeconds: 1.8,
            elevationPoints: 22.0,
            opacity: 0.9,
            minLevelNumber: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBanner(levelNumber: 4, elevationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .slide)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.elevationPoints, 0.0)
    }

    func testResolvedBannerHandlesNonFiniteAndNegativeZeroScale() {
        let settings = JadeiteLevelBannerSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 1.4,
            elevationPoints: 16.0,
            opacity: 0.92,
            minLevelNumber: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBanner(levelNumber: 2, elevationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.elevationPoints, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBanner(levelNumber: 2, elevationScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.elevationPoints, 16.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBanner(levelNumber: 2, elevationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.elevationPoints, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBanner(levelNumber: 2, elevationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.elevationPoints, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: JadeiteLevelBannerPreferences.storageKey)
        XCTAssertEqual(preferences.load(), JadeiteLevelBannerSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crest","durationSeconds":99,"elevationPoints":-4,"opacity":4,"minLevelNumber":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: JadeiteLevelBannerPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crest)
        XCTAssertEqual(loaded.durationSeconds, JadeiteLevelBannerSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.elevationPoints, JadeiteLevelBannerSettings.minElevationPoints)
        XCTAssertEqual(loaded.opacity, JadeiteLevelBannerSettings.maxOpacity)
        XCTAssertEqual(loaded.minLevelNumber, JadeiteLevelBannerSettings.minAllowedLevelNumber)
    }
}
