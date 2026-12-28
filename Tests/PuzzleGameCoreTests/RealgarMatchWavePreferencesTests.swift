import XCTest
@testable import PuzzleGameCore

final class RealgarMatchWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: RealgarMatchWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "RealgarMatchWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = RealgarMatchWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), RealgarMatchWaveSettings())

        let custom = RealgarMatchWaveSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 0.96,
            waveHeightPoints: 18.0,
            opacity: 0.88,
            minMatchSize: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), RealgarMatchWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = RealgarMatchWaveSettings(
            durationSeconds: .infinity,
            waveHeightPoints: -0.0,
            opacity: -.infinity,
            minMatchSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, RealgarMatchWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.waveHeightPoints, RealgarMatchWaveSettings.minWaveHeightPoints)
        XCTAssertEqual(extreme.waveHeightPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, RealgarMatchWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchSize, RealgarMatchWaveSettings.maxAllowedMatchSize)

        let nanValues = RealgarMatchWaveSettings(
            durationSeconds: .nan,
            waveHeightPoints: .nan,
            opacity: .nan,
            minMatchSize: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, RealgarMatchWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.waveHeightPoints, RealgarMatchWaveSettings.defaultWaveHeightPoints)
        XCTAssertEqual(nanValues.opacity, RealgarMatchWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchSize, RealgarMatchWaveSettings.minAllowedMatchSize)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = RealgarMatchWaveSettings(isEnabled: false, style: .crest)
        XCTAssertFalse(disabled.resolvedWave(matchSize: 4, heightScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = RealgarMatchWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(matchSize: 4, heightScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = RealgarMatchWaveSettings(isEnabled: true, style: .ripple, minMatchSize: 5)
        let belowPlan = settings.resolvedWave(matchSize: 3, heightScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = RealgarMatchWaveSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 0.72,
            waveHeightPoints: 16.0,
            opacity: 0.84,
            minMatchSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(matchSize: 4, heightScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ripple)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.waveHeightPoints, 0.0)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = RealgarMatchWaveSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 0.56,
            waveHeightPoints: 10.0,
            opacity: 0.76,
            minMatchSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(matchSize: 4, heightScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.waveHeightPoints, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedWave(matchSize: 4, heightScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.waveHeightPoints, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(matchSize: 4, heightScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.waveHeightPoints, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(matchSize: 4, heightScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.waveHeightPoints, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: RealgarMatchWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), RealgarMatchWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crest","durationSeconds":99,"waveHeightPoints":-10,"opacity":4,"minMatchSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: RealgarMatchWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crest)
        XCTAssertEqual(loaded.durationSeconds, RealgarMatchWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.waveHeightPoints, RealgarMatchWaveSettings.minWaveHeightPoints)
        XCTAssertEqual(loaded.opacity, RealgarMatchWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchSize, RealgarMatchWaveSettings.minAllowedMatchSize)
    }
}
