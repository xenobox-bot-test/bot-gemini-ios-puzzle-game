import XCTest
@testable import PuzzleGameCore

final class ApophylliteBoardWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ApophylliteBoardWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ApophylliteBoardWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ApophylliteBoardWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ApophylliteBoardWaveSettings())

        let custom = ApophylliteBoardWaveSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.25,
            waveAmplitude: 9.0,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ApophylliteBoardWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ApophylliteBoardWaveSettings(
            durationSeconds: .infinity,
            waveAmplitude: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ApophylliteBoardWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.waveAmplitude, ApophylliteBoardWaveSettings.minWaveAmplitude)
        XCTAssertEqual(extreme.waveAmplitude.sign, .plus)
        XCTAssertEqual(extreme.opacity, ApophylliteBoardWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ApophylliteBoardWaveSettings.maxAllowedComboCount)

        let nanValues = ApophylliteBoardWaveSettings(
            durationSeconds: .nan,
            waveAmplitude: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ApophylliteBoardWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.waveAmplitude, ApophylliteBoardWaveSettings.defaultWaveAmplitude)
        XCTAssertEqual(nanValues.opacity, ApophylliteBoardWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ApophylliteBoardWaveSettings.minAllowedComboCount)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = ApophylliteBoardWaveSettings(isEnabled: false, style: .ripple)
        XCTAssertFalse(disabled.resolvedWave(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ApophylliteBoardWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ApophylliteBoardWaveSettings(isEnabled: true, style: .gentle, minComboCount: 4)
        let belowPlan = settings.resolvedWave(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.waveAmplitude.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = ApophylliteBoardWaveSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.2,
            waveAmplitude: 8.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.waveAmplitude, 8.0)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ApophylliteBoardWaveSettings(
            isEnabled: true,
            style: .ripple,
            durationSeconds: 0.62,
            waveAmplitude: 6.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.waveAmplitude, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.waveAmplitude, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.waveAmplitude, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.waveAmplitude, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ApophylliteBoardWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ApophylliteBoardWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ripple","durationSeconds":25,"waveAmplitude":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ApophylliteBoardWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ripple)
        XCTAssertEqual(loaded.durationSeconds, ApophylliteBoardWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.waveAmplitude, ApophylliteBoardWaveSettings.minWaveAmplitude)
        XCTAssertEqual(loaded.opacity, ApophylliteBoardWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ApophylliteBoardWaveSettings.minAllowedComboCount)
    }
}
