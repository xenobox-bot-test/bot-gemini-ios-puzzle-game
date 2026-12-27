import XCTest
@testable import PuzzleGameCore

final class ZoisiteTileSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ZoisiteTileSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ZoisiteTileSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ZoisiteTileSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ZoisiteTileSheenSettings())

        let custom = ZoisiteTileSheenSettings(
            isEnabled: true,
            style: .gleam,
            durationSeconds: 0.9,
            sweepAngleDegrees: 50.0,
            opacity: 0.84,
            minTileTier: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ZoisiteTileSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ZoisiteTileSheenSettings(
            durationSeconds: .infinity,
            sweepAngleDegrees: -0.0,
            opacity: -.infinity,
            minTileTier: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ZoisiteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sweepAngleDegrees, ZoisiteTileSheenSettings.minSweepAngleDegrees)
        XCTAssertEqual(extreme.sweepAngleDegrees.sign, .plus)
        XCTAssertEqual(extreme.opacity, ZoisiteTileSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minTileTier, ZoisiteTileSheenSettings.maxAllowedTileTier)

        let nanValues = ZoisiteTileSheenSettings(
            durationSeconds: .nan,
            sweepAngleDegrees: .nan,
            opacity: .nan,
            minTileTier: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ZoisiteTileSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sweepAngleDegrees, ZoisiteTileSheenSettings.defaultSweepAngleDegrees)
        XCTAssertEqual(nanValues.opacity, ZoisiteTileSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileTier, ZoisiteTileSheenSettings.minAllowedTileTier)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = ZoisiteTileSheenSettings(isEnabled: false, style: .glaze)
        XCTAssertFalse(disabled.resolvedSheen(tileTier: 4, angleScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ZoisiteTileSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(tileTier: 4, angleScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ZoisiteTileSheenSettings(isEnabled: true, style: .satin, minTileTier: 5)
        let belowPlan = settings.resolvedSheen(tileTier: 2, angleScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = ZoisiteTileSheenSettings(
            isEnabled: true,
            style: .gleam,
            durationSeconds: 0.75,
            sweepAngleDegrees: 40.0,
            opacity: 0.8,
            minTileTier: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(tileTier: 4, angleScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .satin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sweepAngleDegrees, 0.0)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ZoisiteTileSheenSettings(
            isEnabled: true,
            style: .glaze,
            durationSeconds: 0.5,
            sweepAngleDegrees: 30.0,
            opacity: 0.68,
            minTileTier: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(tileTier: 4, angleScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sweepAngleDegrees, 60.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(tileTier: 4, angleScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sweepAngleDegrees, 30.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(tileTier: 4, angleScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sweepAngleDegrees, 15.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ZoisiteTileSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ZoisiteTileSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glaze","durationSeconds":99,"sweepAngleDegrees":-10,"opacity":4,"minTileTier":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ZoisiteTileSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glaze)
        XCTAssertEqual(loaded.durationSeconds, ZoisiteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sweepAngleDegrees, ZoisiteTileSheenSettings.minSweepAngleDegrees)
        XCTAssertEqual(loaded.opacity, ZoisiteTileSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileTier, ZoisiteTileSheenSettings.minAllowedTileTier)
    }
}
