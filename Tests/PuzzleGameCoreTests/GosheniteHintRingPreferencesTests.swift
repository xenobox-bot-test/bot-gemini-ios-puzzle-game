import XCTest
@testable import PuzzleGameCore

final class GosheniteHintRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GosheniteHintRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GosheniteHintRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GosheniteHintRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GosheniteHintRingSettings())

        let custom = GosheniteHintRingSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 1.1,
            radiusPoints: 36.0,
            opacity: 0.9,
            idleSecondsThreshold: 10,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GosheniteHintRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GosheniteHintRingSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            idleSecondsThreshold: 99
        )
        XCTAssertEqual(extreme.durationSeconds, GosheniteHintRingSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, GosheniteHintRingSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, GosheniteHintRingSettings.minOpacity)
        XCTAssertEqual(extreme.idleSecondsThreshold, GosheniteHintRingSettings.maxAllowedIdleSecondsThreshold)

        let nanValues = GosheniteHintRingSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            idleSecondsThreshold: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, GosheniteHintRingSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, GosheniteHintRingSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, GosheniteHintRingSettings.defaultOpacity)
        XCTAssertEqual(nanValues.idleSecondsThreshold, GosheniteHintRingSettings.minAllowedIdleSecondsThreshold)
    }

    func testResolvedRingWhenDisabledOffOrBelowThreshold() {
        let disabled = GosheniteHintRingSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedRing(idleSeconds: 10, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GosheniteHintRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(idleSeconds: 10, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GosheniteHintRingSettings(isEnabled: true, style: .thin, idleSecondsThreshold: 8)
        let belowPlan = settings.resolvedRing(idleSeconds: 5, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotion() {
        let settings = GosheniteHintRingSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.9,
            radiusPoints: 26.0,
            opacity: 0.82,
            idleSecondsThreshold: 5,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(idleSeconds: 8, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 26.0, accuracy: 0.001)
    }

    func testResolvedRingHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GosheniteHintRingSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.68,
            radiusPoints: 20.0,
            opacity: 0.74,
            idleSecondsThreshold: 5,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(idleSeconds: 8, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 40.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRing(idleSeconds: 8, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(idleSeconds: 8, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: GosheniteHintRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), GosheniteHintRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":99,"radiusPoints":-5,"opacity":4,"idleSecondsThreshold":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GosheniteHintRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, GosheniteHintRingSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, GosheniteHintRingSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, GosheniteHintRingSettings.maxOpacity)
        XCTAssertEqual(loaded.idleSecondsThreshold, GosheniteHintRingSettings.minAllowedIdleSecondsThreshold)
    }
}
