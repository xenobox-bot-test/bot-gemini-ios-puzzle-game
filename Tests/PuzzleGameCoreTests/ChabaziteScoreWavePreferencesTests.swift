import XCTest
@testable import PuzzleGameCore

final class ChabaziteScoreWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChabaziteScoreWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChabaziteScoreWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChabaziteScoreWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChabaziteScoreWaveSettings())

        let custom = ChabaziteScoreWaveSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.3,
            waveHeight: 11.0,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChabaziteScoreWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChabaziteScoreWaveSettings(
            durationSeconds: .infinity,
            waveHeight: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ChabaziteScoreWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.waveHeight, ChabaziteScoreWaveSettings.minWaveHeight)
        XCTAssertEqual(extreme.waveHeight.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChabaziteScoreWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ChabaziteScoreWaveSettings.maxAllowedComboCount)

        let nanValues = ChabaziteScoreWaveSettings(
            durationSeconds: .nan,
            waveHeight: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ChabaziteScoreWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.waveHeight, ChabaziteScoreWaveSettings.defaultWaveHeight)
        XCTAssertEqual(nanValues.opacity, ChabaziteScoreWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ChabaziteScoreWaveSettings.minAllowedComboCount)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = ChabaziteScoreWaveSettings(isEnabled: false, style: .wave)
        XCTAssertFalse(disabled.resolvedWave(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChabaziteScoreWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChabaziteScoreWaveSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedWave(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.waveHeight.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = ChabaziteScoreWaveSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.25,
            waveHeight: 8.5,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.waveHeight, 8.5)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChabaziteScoreWaveSettings(
            isEnabled: true,
            style: .wave,
            durationSeconds: 0.66,
            waveHeight: 6.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.waveHeight, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.waveHeight, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.waveHeight, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.waveHeight, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ChabaziteScoreWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChabaziteScoreWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"wave","durationSeconds":25,"waveHeight":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChabaziteScoreWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .wave)
        XCTAssertEqual(loaded.durationSeconds, ChabaziteScoreWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.waveHeight, ChabaziteScoreWaveSettings.minWaveHeight)
        XCTAssertEqual(loaded.opacity, ChabaziteScoreWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ChabaziteScoreWaveSettings.minAllowedComboCount)
    }
}
