import XCTest
@testable import PuzzleGameCore

final class OmphaciteBoardWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: OmphaciteBoardWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "OmphaciteBoardWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = OmphaciteBoardWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), OmphaciteBoardWaveSettings())

        let custom = OmphaciteBoardWaveSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.3,
            waveAmplitude: 14.0,
            opacity: 0.85,
            minClearedTiles: 8,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), OmphaciteBoardWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = OmphaciteBoardWaveSettings(
            durationSeconds: .infinity,
            waveAmplitude: -0.0,
            opacity: -.infinity,
            minClearedTiles: 999
        )
        XCTAssertEqual(extreme.durationSeconds, OmphaciteBoardWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.waveAmplitude, OmphaciteBoardWaveSettings.minWaveAmplitude)
        XCTAssertEqual(extreme.waveAmplitude.sign, .plus)
        XCTAssertEqual(extreme.opacity, OmphaciteBoardWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minClearedTiles, OmphaciteBoardWaveSettings.maxAllowedClearedTiles)

        let nanValues = OmphaciteBoardWaveSettings(
            durationSeconds: .nan,
            waveAmplitude: .nan,
            opacity: .nan,
            minClearedTiles: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, OmphaciteBoardWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.waveAmplitude, OmphaciteBoardWaveSettings.defaultWaveAmplitude)
        XCTAssertEqual(nanValues.opacity, OmphaciteBoardWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minClearedTiles, OmphaciteBoardWaveSettings.minAllowedClearedTiles)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = OmphaciteBoardWaveSettings(isEnabled: false, style: .wave)
        XCTAssertFalse(disabled.resolvedWave(clearedTiles: 8, amplitudeScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = OmphaciteBoardWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(clearedTiles: 8, amplitudeScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = OmphaciteBoardWaveSettings(isEnabled: true, style: .calm, minClearedTiles: 9)
        let belowPlan = settings.resolvedWave(clearedTiles: 4, amplitudeScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.waveAmplitude.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = OmphaciteBoardWaveSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.4,
            waveAmplitude: 12.0,
            opacity: 0.8,
            minClearedTiles: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(clearedTiles: 7, amplitudeScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.waveAmplitude, 0.0)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = OmphaciteBoardWaveSettings(
            isEnabled: true,
            style: .wave,
            durationSeconds: 0.65,
            waveAmplitude: 8.0,
            opacity: 0.7,
            minClearedTiles: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(clearedTiles: 6, amplitudeScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.waveAmplitude, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedWave(clearedTiles: 6, amplitudeScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.waveAmplitude, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(clearedTiles: 6, amplitudeScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.waveAmplitude, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(clearedTiles: 6, amplitudeScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.waveAmplitude, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("broken".utf8), forKey: OmphaciteBoardWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), OmphaciteBoardWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"wave","durationSeconds":50,"waveAmplitude":-5,"opacity":4,"minClearedTiles":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: OmphaciteBoardWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .wave)
        XCTAssertEqual(loaded.durationSeconds, OmphaciteBoardWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.waveAmplitude, OmphaciteBoardWaveSettings.minWaveAmplitude)
        XCTAssertEqual(loaded.opacity, OmphaciteBoardWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minClearedTiles, OmphaciteBoardWaveSettings.minAllowedClearedTiles)
    }
}
