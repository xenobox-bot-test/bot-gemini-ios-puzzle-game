import XCTest
@testable import PuzzleGameCore

final class TanzaniteMergeWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TanzaniteMergeWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TanzaniteMergeWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TanzaniteMergeWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TanzaniteMergeWaveSettings())

        let custom = TanzaniteMergeWaveSettings(
            isEnabled: true,
            style: .concentric,
            maxRadiusPoints: 80.0,
            ringCount: 3,
            durationMs: 420.0,
            opacity: 0.7,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TanzaniteMergeWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TanzaniteMergeWaveSettings(
            maxRadiusPoints: .infinity,
            ringCount: 10,
            durationMs: -.infinity,
            opacity: -0.0
        )
        XCTAssertEqual(extreme.maxRadiusPoints, TanzaniteMergeWaveSettings.maxAllowedRadiusPoints)
        XCTAssertEqual(extreme.ringCount, TanzaniteMergeWaveSettings.maxRingCount)
        XCTAssertEqual(extreme.durationMs, TanzaniteMergeWaveSettings.minDurationMs)
        XCTAssertEqual(extreme.opacity, TanzaniteMergeWaveSettings.minOpacity)
        XCTAssertEqual(extreme.opacity.sign, .plus)

        let nanValues = TanzaniteMergeWaveSettings(
            maxRadiusPoints: .nan,
            ringCount: 0,
            durationMs: .nan,
            opacity: .nan
        )
        XCTAssertEqual(nanValues.maxRadiusPoints, TanzaniteMergeWaveSettings.defaultMaxRadiusPoints)
        XCTAssertEqual(nanValues.ringCount, TanzaniteMergeWaveSettings.minRingCount)
        XCTAssertEqual(nanValues.durationMs, TanzaniteMergeWaveSettings.defaultDurationMs)
        XCTAssertEqual(nanValues.opacity, TanzaniteMergeWaveSettings.defaultOpacity)
    }

    func testResolvedWaveWhenDisabledOrOff() {
        let disabled = TanzaniteMergeWaveSettings(isEnabled: false, style: .concentric)
        XCTAssertFalse(disabled.resolvedWave(mergeTier: 2.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TanzaniteMergeWaveSettings(isEnabled: true, style: .off)
        let offPlan = offStyle.resolvedWave(mergeTier: 2.0, isReduceMotionEnabled: false)
        XCTAssertFalse(offPlan.isVisible)
        XCTAssertEqual(offPlan.maxRadiusPoints.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = TanzaniteMergeWaveSettings(
            isEnabled: true,
            style: .concentric,
            maxRadiusPoints: 90.0,
            ringCount: 4,
            durationMs: 400.0,
            opacity: 0.8,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(mergeTier: 3.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .softRipple)
        XCTAssertEqual(plan.maxRadiusPoints, TanzaniteMergeWaveSettings.minMaxRadiusPoints)
        XCTAssertEqual(plan.ringCount, 1)
        XCTAssertEqual(plan.durationMs, 160.0)
        XCTAssertEqual(plan.opacity, 0.35)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroTier() {
        let settings = TanzaniteMergeWaveSettings(
            isEnabled: true,
            style: .concentric,
            maxRadiusPoints: 60.0,
            ringCount: 3,
            durationMs: 300.0,
            opacity: 0.6,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(mergeTier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.maxRadiusPoints, 96.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.ringCount, 3)

        let nanPlan = settings.resolvedWave(mergeTier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.maxRadiusPoints, 60.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(mergeTier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.maxRadiusPoints, 60.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: TanzaniteMergeWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), TanzaniteMergeWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"concentric","maxRadiusPoints":999,"ringCount":99,"durationMs":-10,"opacity":5,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TanzaniteMergeWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .concentric)
        XCTAssertEqual(loaded.maxRadiusPoints, TanzaniteMergeWaveSettings.maxAllowedRadiusPoints)
        XCTAssertEqual(loaded.ringCount, TanzaniteMergeWaveSettings.maxRingCount)
        XCTAssertEqual(loaded.durationMs, TanzaniteMergeWaveSettings.minDurationMs)
        XCTAssertEqual(loaded.opacity, TanzaniteMergeWaveSettings.maxOpacity)
    }
}
