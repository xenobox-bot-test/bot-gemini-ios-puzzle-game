import XCTest
@testable import PuzzleGameCore

final class GehleniteComboWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GehleniteComboWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GehleniteComboWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GehleniteComboWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GehleniteComboWaveSettings())

        let custom = GehleniteComboWaveSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 0.9,
            amplitudePoints: 16.0,
            opacity: 0.88,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GehleniteComboWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GehleniteComboWaveSettings(
            durationSeconds: .infinity,
            amplitudePoints: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, GehleniteComboWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.amplitudePoints, GehleniteComboWaveSettings.minAmplitudePoints)
        XCTAssertEqual(extreme.amplitudePoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, GehleniteComboWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, GehleniteComboWaveSettings.maxAllowedComboCount)

        let nanValues = GehleniteComboWaveSettings(
            durationSeconds: .nan,
            amplitudePoints: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, GehleniteComboWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.amplitudePoints, GehleniteComboWaveSettings.defaultAmplitudePoints)
        XCTAssertEqual(nanValues.opacity, GehleniteComboWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, GehleniteComboWaveSettings.minAllowedComboCount)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = GehleniteComboWaveSettings(isEnabled: false, style: .ripple)
        XCTAssertFalse(disabled.resolvedWave(comboCount: 5, amplitudeScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GehleniteComboWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(comboCount: 5, amplitudeScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GehleniteComboWaveSettings(isEnabled: true, style: .gentle, minComboCount: 6)
        let belowPlan = settings.resolvedWave(comboCount: 3, amplitudeScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = GehleniteComboWaveSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 0.8,
            amplitudePoints: 14.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(comboCount: 4, amplitudeScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.amplitudePoints, 0.0)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GehleniteComboWaveSettings(
            isEnabled: true,
            style: .ripple,
            durationSeconds: 0.58,
            amplitudePoints: 10.0,
            opacity: 0.75,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(comboCount: 4, amplitudeScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.amplitudePoints, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedWave(comboCount: 4, amplitudeScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.amplitudePoints, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(comboCount: 4, amplitudeScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.amplitudePoints, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(comboCount: 4, amplitudeScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.amplitudePoints, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: GehleniteComboWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), GehleniteComboWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ripple","durationSeconds":99,"amplitudePoints":-10,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GehleniteComboWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ripple)
        XCTAssertEqual(loaded.durationSeconds, GehleniteComboWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.amplitudePoints, GehleniteComboWaveSettings.minAmplitudePoints)
        XCTAssertEqual(loaded.opacity, GehleniteComboWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, GehleniteComboWaveSettings.minAllowedComboCount)
    }
}
