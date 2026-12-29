import XCTest
@testable import PuzzleGameCore

final class AugiteMatchWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AugiteMatchWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AugiteMatchWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AugiteMatchWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AugiteMatchWaveSettings())

        let custom = AugiteMatchWaveSettings(
            isEnabled: true,
            style: .basalt,
            durationSeconds: 1.12,
            waveRadius: 8.6,
            opacity: 0.91,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AugiteMatchWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AugiteMatchWaveSettings(
            durationSeconds: .infinity,
            waveRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AugiteMatchWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.waveRadius, AugiteMatchWaveSettings.minWaveRadius)
        XCTAssertEqual(extreme.waveRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, AugiteMatchWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AugiteMatchWaveSettings.maxAllowedComboCount)

        let nanValues = AugiteMatchWaveSettings(
            durationSeconds: .nan,
            waveRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AugiteMatchWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.waveRadius, AugiteMatchWaveSettings.defaultWaveRadius)
        XCTAssertEqual(nanValues.opacity, AugiteMatchWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AugiteMatchWaveSettings.minAllowedComboCount)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = AugiteMatchWaveSettings(isEnabled: false, style: .wave)
        XCTAssertFalse(disabled.resolvedWave(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AugiteMatchWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AugiteMatchWaveSettings(isEnabled: true, style: .gentle, minComboCount: 4)
        let belowPlan = settings.resolvedWave(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.waveRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = AugiteMatchWaveSettings(
            isEnabled: true,
            style: .basalt,
            durationSeconds: 1.2,
            waveRadius: 7.4,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.waveRadius, 7.4)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AugiteMatchWaveSettings(
            isEnabled: true,
            style: .wave,
            durationSeconds: 0.52,
            waveRadius: 5.6,
            opacity: 0.83,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.waveRadius, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.waveRadius, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.waveRadius, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.waveRadius, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AugiteMatchWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), AugiteMatchWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"wave","durationSeconds":25,"waveRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AugiteMatchWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .wave)
        XCTAssertEqual(loaded.durationSeconds, AugiteMatchWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.waveRadius, AugiteMatchWaveSettings.minWaveRadius)
        XCTAssertEqual(loaded.opacity, AugiteMatchWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AugiteMatchWaveSettings.minAllowedComboCount)
    }
}
