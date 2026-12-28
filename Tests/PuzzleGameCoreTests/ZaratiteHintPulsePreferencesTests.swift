import XCTest
@testable import PuzzleGameCore

final class ZaratiteHintPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ZaratiteHintPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ZaratiteHintPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ZaratiteHintPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ZaratiteHintPulseSettings())

        let custom = ZaratiteHintPulseSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.0,
            amplitudeScale: 1.24,
            opacity: 0.9,
            minIdleSeconds: 8,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ZaratiteHintPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ZaratiteHintPulseSettings(
            durationSeconds: .infinity,
            amplitudeScale: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ZaratiteHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.amplitudeScale, ZaratiteHintPulseSettings.minAmplitudeScale)
        XCTAssertEqual(extreme.amplitudeScale.sign, .plus)
        XCTAssertEqual(extreme.opacity, ZaratiteHintPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, ZaratiteHintPulseSettings.maxAllowedIdleSeconds)

        let nanValues = ZaratiteHintPulseSettings(
            durationSeconds: .nan,
            amplitudeScale: .nan,
            opacity: .nan,
            minIdleSeconds: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ZaratiteHintPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.amplitudeScale, ZaratiteHintPulseSettings.defaultAmplitudeScale)
        XCTAssertEqual(nanValues.opacity, ZaratiteHintPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, ZaratiteHintPulseSettings.minAllowedIdleSeconds)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = ZaratiteHintPulseSettings(isEnabled: false, style: .echo)
        XCTAssertFalse(disabled.resolvedPulse(idleSeconds: 6, pulseBoost: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ZaratiteHintPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(idleSeconds: 6, pulseBoost: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ZaratiteHintPulseSettings(isEnabled: true, style: .steady, minIdleSeconds: 10)
        let belowPlan = settings.resolvedPulse(idleSeconds: 3, pulseBoost: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = ZaratiteHintPulseSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 0.8,
            amplitudeScale: 1.2,
            opacity: 0.82,
            minIdleSeconds: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(idleSeconds: 6, pulseBoost: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .steady)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.amplitudeScale, 1.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroBoost() {
        let settings = ZaratiteHintPulseSettings(
            isEnabled: true,
            style: .echo,
            durationSeconds: 0.6,
            amplitudeScale: 1.2,
            opacity: 0.74,
            minIdleSeconds: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(idleSeconds: 6, pulseBoost: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.amplitudeScale, 1.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(idleSeconds: 6, pulseBoost: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.amplitudeScale, 1.2, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(idleSeconds: 6, pulseBoost: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.amplitudeScale, 1.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(idleSeconds: 6, pulseBoost: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.amplitudeScale, 1.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ZaratiteHintPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ZaratiteHintPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"echo","durationSeconds":99,"amplitudeScale":0.1,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ZaratiteHintPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .echo)
        XCTAssertEqual(loaded.durationSeconds, ZaratiteHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.amplitudeScale, ZaratiteHintPulseSettings.minAmplitudeScale)
        XCTAssertEqual(loaded.opacity, ZaratiteHintPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, ZaratiteHintPulseSettings.minAllowedIdleSeconds)
    }
}
