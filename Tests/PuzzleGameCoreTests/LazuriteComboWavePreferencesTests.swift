import XCTest
@testable import PuzzleGameCore

final class LazuriteComboWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LazuriteComboWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LazuriteComboWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LazuriteComboWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LazuriteComboWaveSettings())

        let custom = LazuriteComboWaveSettings(
            isEnabled: true,
            style: .cobalt,
            durationSeconds: 1.22,
            waveWidth: 9.2,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LazuriteComboWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LazuriteComboWaveSettings(
            durationSeconds: .infinity,
            waveWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, LazuriteComboWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.waveWidth, LazuriteComboWaveSettings.minWaveWidth)
        XCTAssertEqual(extreme.waveWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, LazuriteComboWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, LazuriteComboWaveSettings.maxAllowedComboCount)

        let nanValues = LazuriteComboWaveSettings(
            durationSeconds: .nan,
            waveWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, LazuriteComboWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.waveWidth, LazuriteComboWaveSettings.defaultWaveWidth)
        XCTAssertEqual(nanValues.opacity, LazuriteComboWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, LazuriteComboWaveSettings.minAllowedComboCount)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = LazuriteComboWaveSettings(isEnabled: false, style: .wave)
        XCTAssertFalse(disabled.resolvedWave(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LazuriteComboWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LazuriteComboWaveSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedWave(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.waveWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = LazuriteComboWaveSettings(
            isEnabled: true,
            style: .cobalt,
            durationSeconds: 1.28,
            waveWidth: 8.6,
            opacity: 0.92,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.waveWidth, 8.6)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = LazuriteComboWaveSettings(
            isEnabled: true,
            style: .wave,
            durationSeconds: 0.57,
            waveWidth: 6.2,
            opacity: 0.89,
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
        defaults.set(Data("corrupt".utf8), forKey: LazuriteComboWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), LazuriteComboWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"wave","durationSeconds":25,"waveWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LazuriteComboWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .wave)
        XCTAssertEqual(loaded.durationSeconds, LazuriteComboWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.waveWidth, LazuriteComboWaveSettings.minWaveWidth)
        XCTAssertEqual(loaded.opacity, LazuriteComboWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, LazuriteComboWaveSettings.minAllowedComboCount)
    }
}
