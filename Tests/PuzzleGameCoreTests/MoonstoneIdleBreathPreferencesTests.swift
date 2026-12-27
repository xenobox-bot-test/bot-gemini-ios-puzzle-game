import XCTest
@testable import PuzzleGameCore

final class MoonstoneIdleBreathPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MoonstoneIdleBreathPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MoonstoneIdleBreathPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MoonstoneIdleBreathPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MoonstoneIdleBreathSettings())

        let custom = MoonstoneIdleBreathSettings(
            isEnabled: true,
            style: .combined,
            cycleSeconds: 3.5,
            amplitude: 0.06,
            idleDelaySeconds: 5.0,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MoonstoneIdleBreathSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MoonstoneIdleBreathSettings(
            cycleSeconds: .infinity,
            amplitude: -.infinity,
            idleDelaySeconds: -0.0
        )
        XCTAssertEqual(extreme.cycleSeconds, MoonstoneIdleBreathSettings.maxCycleSeconds)
        XCTAssertEqual(extreme.amplitude, MoonstoneIdleBreathSettings.minAmplitude)
        XCTAssertEqual(extreme.idleDelaySeconds, MoonstoneIdleBreathSettings.minIdleDelaySeconds)
        XCTAssertEqual(extreme.idleDelaySeconds.sign, .plus)

        let nanValues = MoonstoneIdleBreathSettings(
            cycleSeconds: .nan,
            amplitude: .nan,
            idleDelaySeconds: .nan
        )
        XCTAssertEqual(nanValues.cycleSeconds, MoonstoneIdleBreathSettings.defaultCycleSeconds)
        XCTAssertEqual(nanValues.amplitude, MoonstoneIdleBreathSettings.defaultAmplitude)
        XCTAssertEqual(nanValues.idleDelaySeconds, MoonstoneIdleBreathSettings.defaultIdleDelaySeconds)
    }

    func testResolvedBreathWhenDisabledOffOrBeforeDelay() {
        let disabled = MoonstoneIdleBreathSettings(isEnabled: false, style: .scale)
        XCTAssertFalse(disabled.resolvedBreath(idleSeconds: 10.0, isReduceMotionEnabled: false).isActive)

        let offStyle = MoonstoneIdleBreathSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBreath(idleSeconds: 10.0, isReduceMotionEnabled: false).isActive)

        let settings = MoonstoneIdleBreathSettings(isEnabled: true, style: .glow, idleDelaySeconds: 4.0)
        let beforePlan = settings.resolvedBreath(idleSeconds: 3.9, isReduceMotionEnabled: false)
        XCTAssertFalse(beforePlan.isActive)
        XCTAssertEqual(beforePlan.amplitude.sign, .plus)
    }

    func testResolvedBreathRespectsReduceMotion() {
        let settings = MoonstoneIdleBreathSettings(
            isEnabled: true,
            style: .combined,
            cycleSeconds: 2.5,
            amplitude: 0.05,
            idleDelaySeconds: 2.0,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBreath(idleSeconds: 10.0, isReduceMotionEnabled: true)
        XCTAssertFalse(plan.isActive)
        XCTAssertEqual(plan.style, .off)
    }

    func testResolvedBreathHandlesNonFiniteIdleSeconds() {
        let settings = MoonstoneIdleBreathSettings(
            isEnabled: true,
            style: .scale,
            cycleSeconds: 3.0,
            amplitude: 0.06,
            idleDelaySeconds: 4.0,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBreath(idleSeconds: .infinity, isReduceMotionEnabled: false)
        XCTAssertTrue(infPlan.isActive)
        XCTAssertEqual(infPlan.cycleSeconds, 3.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.amplitude, 0.06, accuracy: 0.001)

        XCTAssertFalse(settings.resolvedBreath(idleSeconds: -.infinity, isReduceMotionEnabled: false).isActive)
        XCTAssertFalse(settings.resolvedBreath(idleSeconds: .nan, isReduceMotionEnabled: false).isActive)
        XCTAssertFalse(settings.resolvedBreath(idleSeconds: -0.0, isReduceMotionEnabled: false).isActive)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: MoonstoneIdleBreathPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MoonstoneIdleBreathSettings())

        let outOfRange = #"{"isEnabled":true,"style":"combined","cycleSeconds":99,"amplitude":-1,"idleDelaySeconds":99,"respectsReduceMotion":true}"#
        defaults.set(Data(outOfRange.utf8), forKey: MoonstoneIdleBreathPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .combined)
        XCTAssertEqual(loaded.cycleSeconds, MoonstoneIdleBreathSettings.maxCycleSeconds)
        XCTAssertEqual(loaded.amplitude, MoonstoneIdleBreathSettings.minAmplitude)
        XCTAssertEqual(loaded.idleDelaySeconds, MoonstoneIdleBreathSettings.maxIdleDelaySeconds)
    }
}
