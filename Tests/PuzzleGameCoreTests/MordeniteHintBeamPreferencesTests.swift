import XCTest
@testable import PuzzleGameCore

final class MordeniteHintBeamPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MordeniteHintBeamPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MordeniteHintBeamPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MordeniteHintBeamPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MordeniteHintBeamSettings())

        let custom = MordeniteHintBeamSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.4,
            beamWidth: 20.0,
            opacity: 0.9,
            minIdleSeconds: 10,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MordeniteHintBeamSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MordeniteHintBeamSettings(
            durationSeconds: .infinity,
            beamWidth: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, MordeniteHintBeamSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.beamWidth, MordeniteHintBeamSettings.minBeamWidth)
        XCTAssertEqual(extreme.beamWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, MordeniteHintBeamSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, MordeniteHintBeamSettings.maxAllowedIdleSeconds)

        let nanValues = MordeniteHintBeamSettings(
            durationSeconds: .nan,
            beamWidth: .nan,
            opacity: .nan,
            minIdleSeconds: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, MordeniteHintBeamSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.beamWidth, MordeniteHintBeamSettings.defaultBeamWidth)
        XCTAssertEqual(nanValues.opacity, MordeniteHintBeamSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, MordeniteHintBeamSettings.minAllowedIdleSeconds)
    }

    func testResolvedBeamWhenDisabledOffOrBelowThreshold() {
        let disabled = MordeniteHintBeamSettings(isEnabled: false, style: .wide)
        XCTAssertFalse(disabled.resolvedBeam(idleSeconds: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MordeniteHintBeamSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBeam(idleSeconds: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MordeniteHintBeamSettings(isEnabled: true, style: .narrow, minIdleSeconds: 9)
        let belowPlan = settings.resolvedBeam(idleSeconds: 3, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.beamWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBeamAdaptsToReduceMotion() {
        let settings = MordeniteHintBeamSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.6,
            beamWidth: 18.0,
            opacity: 0.85,
            minIdleSeconds: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBeam(idleSeconds: 8, scaleMultiplier: 1.8, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .narrow)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.beamWidth, 18.0)
    }

    func testResolvedBeamHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MordeniteHintBeamSettings(
            isEnabled: true,
            style: .wide,
            durationSeconds: 0.8,
            beamWidth: 14.0,
            opacity: 0.68,
            minIdleSeconds: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBeam(idleSeconds: 6, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.beamWidth, 28.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBeam(idleSeconds: 6, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.beamWidth, 7.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBeam(idleSeconds: 6, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.beamWidth, 14.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBeam(idleSeconds: 6, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.beamWidth, 7.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: MordeniteHintBeamPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MordeniteHintBeamSettings())

        let outOfRange = #"{"isEnabled":true,"style":"wide","durationSeconds":40,"beamWidth":0.4,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MordeniteHintBeamPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .wide)
        XCTAssertEqual(loaded.durationSeconds, MordeniteHintBeamSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.beamWidth, MordeniteHintBeamSettings.minBeamWidth)
        XCTAssertEqual(loaded.opacity, MordeniteHintBeamSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, MordeniteHintBeamSettings.minAllowedIdleSeconds)
    }
}
