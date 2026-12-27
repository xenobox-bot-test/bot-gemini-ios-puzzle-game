import XCTest
@testable import PuzzleGameCore

final class MorganiteHintBeaconPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MorganiteHintBeaconPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MorganiteHintBeaconPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MorganiteHintBeaconPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MorganiteHintBeaconSettings())

        let custom = MorganiteHintBeaconSettings(
            isEnabled: true,
            style: .gentlePulse,
            delaySeconds: 8.0,
            pulseIntervalMs: 1500.0,
            haloRadiusPoints: 28.0,
            opacity: 0.75,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MorganiteHintBeaconSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MorganiteHintBeaconSettings(
            delaySeconds: .infinity,
            pulseIntervalMs: -.infinity,
            haloRadiusPoints: -0.0,
            opacity: .infinity
        )
        XCTAssertEqual(extreme.delaySeconds, MorganiteHintBeaconSettings.maxDelaySeconds)
        XCTAssertEqual(extreme.pulseIntervalMs, MorganiteHintBeaconSettings.minPulseIntervalMs)
        XCTAssertEqual(extreme.haloRadiusPoints, MorganiteHintBeaconSettings.minHaloRadiusPoints)
        XCTAssertEqual(extreme.haloRadiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, MorganiteHintBeaconSettings.maxOpacity)

        let nanValues = MorganiteHintBeaconSettings(
            delaySeconds: .nan,
            pulseIntervalMs: .nan,
            haloRadiusPoints: .nan,
            opacity: .nan
        )
        XCTAssertEqual(nanValues.delaySeconds, MorganiteHintBeaconSettings.defaultDelaySeconds)
        XCTAssertEqual(nanValues.pulseIntervalMs, MorganiteHintBeaconSettings.defaultPulseIntervalMs)
        XCTAssertEqual(nanValues.haloRadiusPoints, MorganiteHintBeaconSettings.defaultHaloRadiusPoints)
        XCTAssertEqual(nanValues.opacity, MorganiteHintBeaconSettings.defaultOpacity)
    }

    func testResolvedBeaconWhenDisabledOffOrBeforeDelay() {
        let disabled = MorganiteHintBeaconSettings(isEnabled: false, style: .halo)
        XCTAssertFalse(disabled.resolvedBeacon(idleSeconds: 20.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MorganiteHintBeaconSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBeacon(idleSeconds: 20.0, isReduceMotionEnabled: false).isVisible)

        let settings = MorganiteHintBeaconSettings(isEnabled: true, style: .halo, delaySeconds: 6.0)
        let beforePlan = settings.resolvedBeacon(idleSeconds: 5.9, isReduceMotionEnabled: false)
        XCTAssertFalse(beforePlan.isVisible)
        XCTAssertEqual(beforePlan.haloRadiusPoints.sign, .plus)
    }

    func testResolvedBeaconAdaptsToReduceMotion() {
        let settings = MorganiteHintBeaconSettings(
            isEnabled: true,
            style: .gentlePulse,
            delaySeconds: 4.0,
            pulseIntervalMs: 900.0,
            haloRadiusPoints: 26.0,
            opacity: 0.9,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBeacon(idleSeconds: 10.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .dot)
        XCTAssertTrue(plan.isStatic)
        XCTAssertEqual(plan.pulseIntervalMs, 0.0)
        XCTAssertEqual(plan.haloRadiusPoints, MorganiteHintBeaconSettings.minHaloRadiusPoints)
        XCTAssertEqual(plan.opacity, 0.7)
    }

    func testResolvedBeaconHandlesNonFiniteIdleSeconds() {
        let settings = MorganiteHintBeaconSettings(
            isEnabled: true,
            style: .halo,
            delaySeconds: 6.0,
            pulseIntervalMs: 1200.0,
            haloRadiusPoints: 20.0,
            opacity: 0.6,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBeacon(idleSeconds: .infinity, isReduceMotionEnabled: false)
        XCTAssertTrue(infPlan.isVisible)
        XCTAssertEqual(infPlan.haloRadiusPoints, 22.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.opacity, 0.6, accuracy: 0.001)

        XCTAssertFalse(settings.resolvedBeacon(idleSeconds: -.infinity, isReduceMotionEnabled: false).isVisible)
        XCTAssertFalse(settings.resolvedBeacon(idleSeconds: .nan, isReduceMotionEnabled: false).isVisible)
        XCTAssertFalse(settings.resolvedBeacon(idleSeconds: -0.0, isReduceMotionEnabled: false).isVisible)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: MorganiteHintBeaconPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MorganiteHintBeaconSettings())

        let outOfRange = #"{"isEnabled":true,"style":"gentlePulse","delaySeconds":999,"pulseIntervalMs":10,"haloRadiusPoints":999,"opacity":-5,"respectsReduceMotion":true}"#
        defaults.set(Data(outOfRange.utf8), forKey: MorganiteHintBeaconPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .gentlePulse)
        XCTAssertEqual(loaded.delaySeconds, MorganiteHintBeaconSettings.maxDelaySeconds)
        XCTAssertEqual(loaded.pulseIntervalMs, MorganiteHintBeaconSettings.minPulseIntervalMs)
        XCTAssertEqual(loaded.haloRadiusPoints, MorganiteHintBeaconSettings.maxHaloRadiusPoints)
        XCTAssertEqual(loaded.opacity, MorganiteHintBeaconSettings.minOpacity)
    }
}
