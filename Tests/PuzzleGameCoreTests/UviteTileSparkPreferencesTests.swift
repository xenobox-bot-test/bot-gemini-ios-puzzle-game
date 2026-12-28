import XCTest
@testable import PuzzleGameCore

final class UviteTileSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: UviteTileSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "UviteTileSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = UviteTileSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), UviteTileSparkSettings())

        let custom = UviteTileSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.0,
            sparkRadius: 18.0,
            opacity: 0.9,
            minMatchedTiles: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), UviteTileSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = UviteTileSparkSettings(
            durationSeconds: .infinity,
            sparkRadius: -0.0,
            opacity: -.infinity,
            minMatchedTiles: 999
        )
        XCTAssertEqual(extreme.durationSeconds, UviteTileSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sparkRadius, UviteTileSparkSettings.minSparkRadius)
        XCTAssertEqual(extreme.sparkRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, UviteTileSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchedTiles, UviteTileSparkSettings.maxAllowedMatchedTiles)

        let nanValues = UviteTileSparkSettings(
            durationSeconds: .nan,
            sparkRadius: .nan,
            opacity: .nan,
            minMatchedTiles: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, UviteTileSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sparkRadius, UviteTileSparkSettings.defaultSparkRadius)
        XCTAssertEqual(nanValues.opacity, UviteTileSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchedTiles, UviteTileSparkSettings.minAllowedMatchedTiles)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = UviteTileSparkSettings(isEnabled: false, style: .glint)
        XCTAssertFalse(disabled.resolvedSpark(matchedTiles: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = UviteTileSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(matchedTiles: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = UviteTileSparkSettings(isEnabled: true, style: .faint, minMatchedTiles: 4)
        let belowPlan = settings.resolvedSpark(matchedTiles: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sparkRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = UviteTileSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.2,
            sparkRadius: 16.0,
            opacity: 0.85,
            minMatchedTiles: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(matchedTiles: 5, scaleMultiplier: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .faint)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sparkRadius, 16.0)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = UviteTileSparkSettings(
            isEnabled: true,
            style: .glint,
            durationSeconds: 0.46,
            sparkRadius: 12.0,
            opacity: 0.78,
            minMatchedTiles: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(matchedTiles: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sparkRadius, 24.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(matchedTiles: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sparkRadius, 6.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(matchedTiles: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sparkRadius, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(matchedTiles: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sparkRadius, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: UviteTileSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), UviteTileSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glint","durationSeconds":20,"sparkRadius":0.5,"opacity":4,"minMatchedTiles":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: UviteTileSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glint)
        XCTAssertEqual(loaded.durationSeconds, UviteTileSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sparkRadius, UviteTileSparkSettings.minSparkRadius)
        XCTAssertEqual(loaded.opacity, UviteTileSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchedTiles, UviteTileSparkSettings.minAllowedMatchedTiles)
    }
}
