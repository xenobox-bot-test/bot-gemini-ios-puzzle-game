import XCTest
@testable import PuzzleGameCore

final class KaoliniteTileSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KaoliniteTileSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KaoliniteTileSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KaoliniteTileSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KaoliniteTileSheenSettings())

        let custom = KaoliniteTileSheenSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 0.95,
            sheenWidth: 0.55,
            opacity: 0.85,
            minSpawnCount: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KaoliniteTileSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KaoliniteTileSheenSettings(
            durationSeconds: .infinity,
            sheenWidth: -0.0,
            opacity: -.infinity,
            minSpawnCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, KaoliniteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenWidth, KaoliniteTileSheenSettings.minSheenWidth)
        XCTAssertEqual(extreme.sheenWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, KaoliniteTileSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minSpawnCount, KaoliniteTileSheenSettings.maxAllowedSpawnCount)

        let nanValues = KaoliniteTileSheenSettings(
            durationSeconds: .nan,
            sheenWidth: .nan,
            opacity: .nan,
            minSpawnCount: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, KaoliniteTileSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenWidth, KaoliniteTileSheenSettings.defaultSheenWidth)
        XCTAssertEqual(nanValues.opacity, KaoliniteTileSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minSpawnCount, KaoliniteTileSheenSettings.minAllowedSpawnCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = KaoliniteTileSheenSettings(isEnabled: false, style: .glide)
        XCTAssertFalse(disabled.resolvedSheen(spawnCount: 3, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = KaoliniteTileSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(spawnCount: 3, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = KaoliniteTileSheenSettings(isEnabled: true, style: .matte, minSpawnCount: 6)
        let belowPlan = settings.resolvedSheen(spawnCount: 2, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenWidth.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = KaoliniteTileSheenSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 0.9,
            sheenWidth: 0.4,
            opacity: 0.8,
            minSpawnCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(spawnCount: 4, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .matte)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenWidth, 0.4, accuracy: 0.001)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = KaoliniteTileSheenSettings(
            isEnabled: true,
            style: .glide,
            durationSeconds: 0.5,
            sheenWidth: 0.4,
            opacity: 0.7,
            minSpawnCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(spawnCount: 2, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenWidth, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(spawnCount: 2, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenWidth, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(spawnCount: 2, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenWidth, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(spawnCount: 2, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenWidth, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("broken".utf8), forKey: KaoliniteTileSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), KaoliniteTileSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glide","durationSeconds":40,"sheenWidth":-2,"opacity":4,"minSpawnCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: KaoliniteTileSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glide)
        XCTAssertEqual(loaded.durationSeconds, KaoliniteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenWidth, KaoliniteTileSheenSettings.minSheenWidth)
        XCTAssertEqual(loaded.opacity, KaoliniteTileSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minSpawnCount, KaoliniteTileSheenSettings.minAllowedSpawnCount)
    }
}
