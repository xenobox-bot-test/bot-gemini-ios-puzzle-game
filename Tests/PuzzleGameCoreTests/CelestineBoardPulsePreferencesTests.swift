import XCTest
@testable import PuzzleGameCore

final class CelestineBoardPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CelestineBoardPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CelestineBoardPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CelestineBoardPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CelestineBoardPulseSettings())

        let custom = CelestineBoardPulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.35,
            pulseScale: 1.24,
            opacity: 0.9,
            minScoreDelta: 150,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CelestineBoardPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CelestineBoardPulseSettings(
            durationSeconds: .infinity,
            pulseScale: -0.0,
            opacity: -.infinity,
            minScoreDelta: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, CelestineBoardPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseScale, CelestineBoardPulseSettings.minPulseScale)
        XCTAssertEqual(extreme.pulseScale.sign, .plus)
        XCTAssertEqual(extreme.opacity, CelestineBoardPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, CelestineBoardPulseSettings.maxAllowedScoreDelta)

        let nanValues = CelestineBoardPulseSettings(
            durationSeconds: .nan,
            pulseScale: .nan,
            opacity: .nan,
            minScoreDelta: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, CelestineBoardPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseScale, CelestineBoardPulseSettings.defaultPulseScale)
        XCTAssertEqual(nanValues.opacity, CelestineBoardPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, CelestineBoardPulseSettings.minAllowedScoreDelta)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = CelestineBoardPulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CelestineBoardPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CelestineBoardPulseSettings(isEnabled: true, style: .calm, minScoreDelta: 120)
        let belowPlan = settings.resolvedPulse(scoreDelta: 40, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = CelestineBoardPulseSettings(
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
        let settings = CelestineBoardPulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.68,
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
        defaults.set(Data("corrupt".utf8), forKey: CelestineBoardPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), CelestineBoardPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseScale":0.5,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CelestineBoardPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, CelestineBoardPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseScale, CelestineBoardPulseSettings.minPulseScale)
        XCTAssertEqual(loaded.opacity, CelestineBoardPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, CelestineBoardPulseSettings.minAllowedScoreDelta)
    }
}
