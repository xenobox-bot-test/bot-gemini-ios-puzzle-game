import XCTest
@testable import PuzzleGameCore

final class SmithsoniteHintWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SmithsoniteHintWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SmithsoniteHintWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SmithsoniteHintWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SmithsoniteHintWaveSettings())

        let custom = SmithsoniteHintWaveSettings(
            isEnabled: true,
            style: .teal,
            durationSeconds: 1.22,
            waveWidth: 9.6,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SmithsoniteHintWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SmithsoniteHintWaveSettings(
            durationSeconds: .infinity,
            waveWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SmithsoniteHintWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.waveWidth, SmithsoniteHintWaveSettings.minWaveWidth)
        XCTAssertEqual(extreme.waveWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, SmithsoniteHintWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SmithsoniteHintWaveSettings.maxAllowedComboCount)

        let nanValues = SmithsoniteHintWaveSettings(
            durationSeconds: .nan,
            waveWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SmithsoniteHintWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.waveWidth, SmithsoniteHintWaveSettings.defaultWaveWidth)
        XCTAssertEqual(nanValues.opacity, SmithsoniteHintWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SmithsoniteHintWaveSettings.minAllowedComboCount)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = SmithsoniteHintWaveSettings(isEnabled: false, style: .wave)
        XCTAssertFalse(disabled.resolvedWave(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SmithsoniteHintWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SmithsoniteHintWaveSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedWave(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.waveWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = SmithsoniteHintWaveSettings(
            isEnabled: true,
            style: .teal,
            durationSeconds: 1.25,
            waveWidth: 8.8,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.waveWidth, 8.8)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SmithsoniteHintWaveSettings(
            isEnabled: true,
            style: .wave,
            durationSeconds: 0.6,
            waveWidth: 6.2,
            opacity: 0.87,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.waveWidth, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.waveWidth, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.waveWidth, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.waveWidth, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SmithsoniteHintWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), SmithsoniteHintWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"wave","durationSeconds":25,"waveWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SmithsoniteHintWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .wave)
        XCTAssertEqual(loaded.durationSeconds, SmithsoniteHintWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.waveWidth, SmithsoniteHintWaveSettings.minWaveWidth)
        XCTAssertEqual(loaded.opacity, SmithsoniteHintWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SmithsoniteHintWaveSettings.minAllowedComboCount)
    }
}
