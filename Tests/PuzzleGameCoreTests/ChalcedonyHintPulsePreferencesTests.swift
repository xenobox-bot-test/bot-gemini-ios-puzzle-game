import XCTest
@testable import PuzzleGameCore

final class ChalcedonyHintPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChalcedonyHintPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChalcedonyHintPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChalcedonyHintPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChalcedonyHintPulseSettings())

        let custom = ChalcedonyHintPulseSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.4,
            pulseScale: 1.32,
            opacity: 0.9,
            minIdleSeconds: 10,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChalcedonyHintPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChalcedonyHintPulseSettings(
            durationSeconds: .infinity,
            pulseScale: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ChalcedonyHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseScale, ChalcedonyHintPulseSettings.minPulseScale)
        XCTAssertEqual(extreme.pulseScale.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChalcedonyHintPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, ChalcedonyHintPulseSettings.maxAllowedIdleSeconds)

        let nanValues = ChalcedonyHintPulseSettings(
            durationSeconds: .nan,
            pulseScale: .nan,
            opacity: .nan,
            minIdleSeconds: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, ChalcedonyHintPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseScale, ChalcedonyHintPulseSettings.defaultPulseScale)
        XCTAssertEqual(nanValues.opacity, ChalcedonyHintPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, ChalcedonyHintPulseSettings.minAllowedIdleSeconds)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = ChalcedonyHintPulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(idleSeconds: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChalcedonyHintPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(idleSeconds: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChalcedonyHintPulseSettings(isEnabled: true, style: .calm, minIdleSeconds: 9)
        let belowPlan = settings.resolvedPulse(idleSeconds: 3, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = ChalcedonyHintPulseSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.6,
            pulseScale: 1.4,
            opacity: 0.85,
            minIdleSeconds: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(idleSeconds: 8, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseScale, 1.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChalcedonyHintPulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.78,
            pulseScale: 1.2,
            opacity: 0.78,
            minIdleSeconds: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(idleSeconds: 6, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseScale, 1.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(idleSeconds: 6, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseScale, 1.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(idleSeconds: 6, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseScale, 1.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(idleSeconds: 6, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseScale, 1.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ChalcedonyHintPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChalcedonyHintPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":40,"pulseScale":0.4,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChalcedonyHintPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, ChalcedonyHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseScale, ChalcedonyHintPulseSettings.minPulseScale)
        XCTAssertEqual(loaded.opacity, ChalcedonyHintPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, ChalcedonyHintPulseSettings.minAllowedIdleSeconds)
    }
}
