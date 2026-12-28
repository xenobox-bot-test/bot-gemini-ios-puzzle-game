import XCTest
@testable import PuzzleGameCore

final class MimetiteScorePulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MimetiteScorePulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MimetiteScorePulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MimetiteScorePulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MimetiteScorePulseSettings())

        let custom = MimetiteScorePulseSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.1,
            pulseDepth: 8.6,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MimetiteScorePulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MimetiteScorePulseSettings(
            durationSeconds: .infinity,
            pulseDepth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, MimetiteScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseDepth, MimetiteScorePulseSettings.minPulseDepth)
        XCTAssertEqual(extreme.pulseDepth.sign, .plus)
        XCTAssertEqual(extreme.opacity, MimetiteScorePulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, MimetiteScorePulseSettings.maxAllowedComboCount)

        let nanValues = MimetiteScorePulseSettings(
            durationSeconds: .nan,
            pulseDepth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MimetiteScorePulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseDepth, MimetiteScorePulseSettings.defaultPulseDepth)
        XCTAssertEqual(nanValues.opacity, MimetiteScorePulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, MimetiteScorePulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = MimetiteScorePulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MimetiteScorePulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MimetiteScorePulseSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseDepth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = MimetiteScorePulseSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.14,
            pulseDepth: 7.6,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseDepth, 7.6)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MimetiteScorePulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.52,
            pulseDepth: 5.8,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseDepth, 11.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseDepth, 2.9, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseDepth, 5.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseDepth, 2.9, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: MimetiteScorePulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), MimetiteScorePulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseDepth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MimetiteScorePulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, MimetiteScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseDepth, MimetiteScorePulseSettings.minPulseDepth)
        XCTAssertEqual(loaded.opacity, MimetiteScorePulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, MimetiteScorePulseSettings.minAllowedComboCount)
    }
}
