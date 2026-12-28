import XCTest
@testable import PuzzleGameCore

final class HauyneTileSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HauyneTileSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HauyneTileSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HauyneTileSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HauyneTileSparkSettings())

        let custom = HauyneTileSparkSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.72,
            sparkIntensity: 0.88,
            opacity: 0.92,
            minTileTier: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HauyneTileSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HauyneTileSparkSettings(
            durationSeconds: .infinity,
            sparkIntensity: -0.0,
            opacity: -.infinity,
            minTileTier: 99
        )
        XCTAssertEqual(extreme.durationSeconds, HauyneTileSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sparkIntensity, HauyneTileSparkSettings.minSparkIntensity)
        XCTAssertEqual(extreme.sparkIntensity.sign, .plus)
        XCTAssertEqual(extreme.opacity, HauyneTileSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minTileTier, HauyneTileSparkSettings.maxAllowedTileTier)

        let nanValues = HauyneTileSparkSettings(
            durationSeconds: .nan,
            sparkIntensity: .nan,
            opacity: .nan,
            minTileTier: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, HauyneTileSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sparkIntensity, HauyneTileSparkSettings.defaultSparkIntensity)
        XCTAssertEqual(nanValues.opacity, HauyneTileSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileTier, HauyneTileSparkSettings.minAllowedTileTier)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = HauyneTileSparkSettings(isEnabled: false, style: .star)
        XCTAssertFalse(disabled.resolvedSpark(tileTier: 4, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HauyneTileSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(tileTier: 4, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HauyneTileSparkSettings(isEnabled: true, style: .cobalt, minTileTier: 6)
        let belowPlan = settings.resolvedSpark(tileTier: 3, intensityScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = HauyneTileSparkSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.65,
            sparkIntensity: 0.85,
            opacity: 0.88,
            minTileTier: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(tileTier: 4, intensityScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .cobalt)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sparkIntensity, 0.0)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HauyneTileSparkSettings(
            isEnabled: true,
            style: .star,
            durationSeconds: 0.38,
            sparkIntensity: 0.4,
            opacity: 0.8,
            minTileTier: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(tileTier: 3, intensityScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sparkIntensity, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(tileTier: 3, intensityScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sparkIntensity, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(tileTier: 3, intensityScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sparkIntensity, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(tileTier: 3, intensityScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sparkIntensity, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: HauyneTileSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HauyneTileSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"star","durationSeconds":99,"sparkIntensity":-1,"opacity":4,"minTileTier":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HauyneTileSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .star)
        XCTAssertEqual(loaded.durationSeconds, HauyneTileSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sparkIntensity, HauyneTileSparkSettings.minSparkIntensity)
        XCTAssertEqual(loaded.opacity, HauyneTileSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileTier, HauyneTileSparkSettings.minAllowedTileTier)
    }
}
