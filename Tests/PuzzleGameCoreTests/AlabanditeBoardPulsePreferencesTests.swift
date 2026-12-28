import XCTest
@testable import PuzzleGameCore

final class AlabanditeBoardPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AlabanditeBoardPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AlabanditeBoardPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AlabanditeBoardPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AlabanditeBoardPulseSettings())

        let custom = AlabanditeBoardPulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.4,
            pulseScale: 1.25,
            opacity: 0.9,
            minScoreDelta: 120,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AlabanditeBoardPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AlabanditeBoardPulseSettings(
            durationSeconds: .infinity,
            pulseScale: -0.0,
            opacity: -.infinity,
            minScoreDelta: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, AlabanditeBoardPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseScale, AlabanditeBoardPulseSettings.minPulseScale)
        XCTAssertEqual(extreme.pulseScale.sign, .plus)
        XCTAssertEqual(extreme.opacity, AlabanditeBoardPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, AlabanditeBoardPulseSettings.maxAllowedScoreDelta)

        let nanValues = AlabanditeBoardPulseSettings(
            durationSeconds: .nan,
            pulseScale: .nan,
            opacity: .nan,
            minScoreDelta: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, AlabanditeBoardPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseScale, AlabanditeBoardPulseSettings.defaultPulseScale)
        XCTAssertEqual(nanValues.opacity, AlabanditeBoardPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, AlabanditeBoardPulseSettings.minAllowedScoreDelta)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = AlabanditeBoardPulseSettings(isEnabled: false, style: .beat)
        XCTAssertFalse(disabled.resolvedPulse(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AlabanditeBoardPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AlabanditeBoardPulseSettings(isEnabled: true, style: .calm, minScoreDelta: 100)
        let belowPlan = settings.resolvedPulse(scoreDelta: 40, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = AlabanditeBoardPulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.5,
            pulseScale: 1.3,
            opacity: 0.85,
            minScoreDelta: 20,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(scoreDelta: 150, scaleMultiplier: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseScale, 1.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AlabanditeBoardPulseSettings(
            isEnabled: true,
            style: .beat,
            durationSeconds: 0.66,
            pulseScale: 1.2,
            opacity: 0.72,
            minScoreDelta: 20,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(scoreDelta: 100, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseScale, 1.5, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(scoreDelta: 100, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseScale, 1.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(scoreDelta: 100, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseScale, 1.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(scoreDelta: 100, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseScale, 1.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AlabanditeBoardPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), AlabanditeBoardPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"beat","durationSeconds":25,"pulseScale":0.5,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AlabanditeBoardPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .beat)
        XCTAssertEqual(loaded.durationSeconds, AlabanditeBoardPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseScale, AlabanditeBoardPulseSettings.minPulseScale)
        XCTAssertEqual(loaded.opacity, AlabanditeBoardPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, AlabanditeBoardPulseSettings.minAllowedScoreDelta)
    }
}
