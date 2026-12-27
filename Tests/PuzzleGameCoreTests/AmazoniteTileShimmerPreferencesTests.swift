import XCTest
@testable import PuzzleGameCore

final class AmazoniteTileShimmerPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AmazoniteTileShimmerPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AmazoniteTileShimmerPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AmazoniteTileShimmerPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AmazoniteTileShimmerSettings())

        let custom = AmazoniteTileShimmerSettings(
            isEnabled: true,
            style: .sparkle,
            durationSeconds: 1.0,
            bandPoints: 36.0,
            opacity: 0.72,
            minTileValue: 6,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AmazoniteTileShimmerSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AmazoniteTileShimmerSettings(
            durationSeconds: .infinity,
            bandPoints: -0.0,
            opacity: -.infinity,
            minTileValue: 99
        )
        XCTAssertEqual(extreme.durationSeconds, AmazoniteTileShimmerSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.bandPoints, AmazoniteTileShimmerSettings.minBandPoints)
        XCTAssertEqual(extreme.bandPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, AmazoniteTileShimmerSettings.minOpacity)
        XCTAssertEqual(extreme.minTileValue, AmazoniteTileShimmerSettings.maxAllowedTileValue)

        let nanValues = AmazoniteTileShimmerSettings(
            durationSeconds: .nan,
            bandPoints: .nan,
            opacity: .nan,
            minTileValue: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AmazoniteTileShimmerSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.bandPoints, AmazoniteTileShimmerSettings.defaultBandPoints)
        XCTAssertEqual(nanValues.opacity, AmazoniteTileShimmerSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileValue, AmazoniteTileShimmerSettings.minAllowedTileValue)
    }

    func testResolvedShimmerWhenDisabledOffOrBelowThreshold() {
        let disabled = AmazoniteTileShimmerSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedShimmer(tileValue: 8, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AmazoniteTileShimmerSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedShimmer(tileValue: 8, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AmazoniteTileShimmerSettings(isEnabled: true, style: .diagonal, minTileValue: 6)
        let belowPlan = settings.resolvedShimmer(tileValue: 3, durationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedShimmerAdaptsToReduceMotion() {
        let settings = AmazoniteTileShimmerSettings(
            isEnabled: true,
            style: .sparkle,
            durationSeconds: 0.8,
            bandPoints: 28.0,
            opacity: 0.6,
            minTileValue: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedShimmer(tileValue: 6, durationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .sheen)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.bandPoints, 28.0, accuracy: 0.001)
    }

    func testResolvedShimmerHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AmazoniteTileShimmerSettings(
            isEnabled: true,
            style: .diagonal,
            durationSeconds: 0.6,
            bandPoints: 26.0,
            opacity: 0.52,
            minTileValue: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedShimmer(tileValue: 5, durationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.durationSeconds, 1.2, accuracy: 0.001)

        let nanPlan = settings.resolvedShimmer(tileValue: 5, durationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.durationSeconds, 0.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedShimmer(tileValue: 5, durationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.durationSeconds, 0.3, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: AmazoniteTileShimmerPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AmazoniteTileShimmerSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sparkle","durationSeconds":99,"bandPoints":-5,"opacity":4,"minTileValue":-2,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AmazoniteTileShimmerPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sparkle)
        XCTAssertEqual(loaded.durationSeconds, AmazoniteTileShimmerSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.bandPoints, AmazoniteTileShimmerSettings.minBandPoints)
        XCTAssertEqual(loaded.opacity, AmazoniteTileShimmerSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileValue, AmazoniteTileShimmerSettings.minAllowedTileValue)
    }
}
