import XCTest
@testable import PuzzleGameCore

final class ClinohumiteHintWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ClinohumiteHintWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ClinohumiteHintWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ClinohumiteHintWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ClinohumiteHintWaveSettings())

        let custom = ClinohumiteHintWaveSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 0.9,
            waveRadiusPoints: 30.0,
            opacity: 0.88,
            minIdleSeconds: 7,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ClinohumiteHintWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ClinohumiteHintWaveSettings(
            durationSeconds: .infinity,
            waveRadiusPoints: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ClinohumiteHintWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.waveRadiusPoints, ClinohumiteHintWaveSettings.minWaveRadiusPoints)
        XCTAssertEqual(extreme.waveRadiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, ClinohumiteHintWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, ClinohumiteHintWaveSettings.maxAllowedIdleSeconds)

        let nanValues = ClinohumiteHintWaveSettings(
            durationSeconds: .nan,
            waveRadiusPoints: .nan,
            opacity: .nan,
            minIdleSeconds: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, ClinohumiteHintWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.waveRadiusPoints, ClinohumiteHintWaveSettings.defaultWaveRadiusPoints)
        XCTAssertEqual(nanValues.opacity, ClinohumiteHintWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, ClinohumiteHintWaveSettings.minAllowedIdleSeconds)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = ClinohumiteHintWaveSettings(isEnabled: false, style: .ripple)
        XCTAssertFalse(disabled.resolvedWave(idleSeconds: 6, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ClinohumiteHintWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(idleSeconds: 6, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ClinohumiteHintWaveSettings(isEnabled: true, style: .gentle, minIdleSeconds: 8)
        let belowPlan = settings.resolvedWave(idleSeconds: 3, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = ClinohumiteHintWaveSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 0.72,
            waveRadiusPoints: 24.0,
            opacity: 0.84,
            minIdleSeconds: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(idleSeconds: 6, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.waveRadiusPoints, 0.0)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ClinohumiteHintWaveSettings(
            isEnabled: true,
            style: .ripple,
            durationSeconds: 0.56,
            waveRadiusPoints: 18.0,
            opacity: 0.74,
            minIdleSeconds: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(idleSeconds: 6, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.waveRadiusPoints, 36.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedWave(idleSeconds: 6, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.waveRadiusPoints, 18.0, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(idleSeconds: 6, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.waveRadiusPoints, 18.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(idleSeconds: 6, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.waveRadiusPoints, 9.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ClinohumiteHintWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ClinohumiteHintWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ripple","durationSeconds":99,"waveRadiusPoints":-10,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ClinohumiteHintWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ripple)
        XCTAssertEqual(loaded.durationSeconds, ClinohumiteHintWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.waveRadiusPoints, ClinohumiteHintWaveSettings.minWaveRadiusPoints)
        XCTAssertEqual(loaded.opacity, ClinohumiteHintWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, ClinohumiteHintWaveSettings.minAllowedIdleSeconds)
    }
}
