import XCTest
@testable import PuzzleGameCore

final class PrehniteHintPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PrehniteHintPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PrehniteHintPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PrehniteHintPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PrehniteHintPulseSettings())

        let custom = PrehniteHintPulseSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.2,
            radiusPoints: 34.0,
            opacity: 0.9,
            idleSecondsThreshold: 10,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PrehniteHintPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PrehniteHintPulseSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            idleSecondsThreshold: 99
        )
        XCTAssertEqual(extreme.durationSeconds, PrehniteHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, PrehniteHintPulseSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, PrehniteHintPulseSettings.minOpacity)
        XCTAssertEqual(extreme.idleSecondsThreshold, PrehniteHintPulseSettings.maxAllowedIdleSecondsThreshold)

        let nanValues = PrehniteHintPulseSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            idleSecondsThreshold: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, PrehniteHintPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, PrehniteHintPulseSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, PrehniteHintPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.idleSecondsThreshold, PrehniteHintPulseSettings.minAllowedIdleSecondsThreshold)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = PrehniteHintPulseSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedPulse(idleSeconds: 10, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PrehniteHintPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(idleSeconds: 10, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PrehniteHintPulseSettings(isEnabled: true, style: .breath, idleSecondsThreshold: 8)
        let belowPlan = settings.resolvedPulse(idleSeconds: 5, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = PrehniteHintPulseSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.0,
            radiusPoints: 26.0,
            opacity: 0.82,
            idleSecondsThreshold: 6,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(idleSeconds: 8, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .breath)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 26.0, accuracy: 0.001)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PrehniteHintPulseSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.72,
            radiusPoints: 20.0,
            opacity: 0.74,
            idleSecondsThreshold: 6,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(idleSeconds: 8, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 40.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(idleSeconds: 8, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(idleSeconds: 8, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: PrehniteHintPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), PrehniteHintPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":99,"radiusPoints":-5,"opacity":4,"idleSecondsThreshold":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PrehniteHintPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, PrehniteHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, PrehniteHintPulseSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, PrehniteHintPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.idleSecondsThreshold, PrehniteHintPulseSettings.minAllowedIdleSecondsThreshold)
    }
}
