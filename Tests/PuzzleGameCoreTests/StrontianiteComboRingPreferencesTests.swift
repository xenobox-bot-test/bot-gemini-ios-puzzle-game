import XCTest
@testable import PuzzleGameCore

final class StrontianiteComboRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: StrontianiteComboRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "StrontianiteComboRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = StrontianiteComboRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), StrontianiteComboRingSettings())

        let custom = StrontianiteComboRingSettings(
            isEnabled: true,
            style: .doubleRing,
            durationSeconds: 0.92,
            radiusPoints: 42.0,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), StrontianiteComboRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = StrontianiteComboRingSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, StrontianiteComboRingSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, StrontianiteComboRingSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, StrontianiteComboRingSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, StrontianiteComboRingSettings.maxAllowedComboCount)

        let nanValues = StrontianiteComboRingSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, StrontianiteComboRingSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, StrontianiteComboRingSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, StrontianiteComboRingSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, StrontianiteComboRingSettings.minAllowedComboCount)
    }

    func testResolvedRingWhenDisabledOffOrBelowThreshold() {
        let disabled = StrontianiteComboRingSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedRing(comboCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = StrontianiteComboRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(comboCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = StrontianiteComboRingSettings(isEnabled: true, style: .band, minComboCount: 4)
        let belowPlan = settings.resolvedRing(comboCount: 2, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotion() {
        let settings = StrontianiteComboRingSettings(
            isEnabled: true,
            style: .doubleRing,
            durationSeconds: 0.85,
            radiusPoints: 32.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(comboCount: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .band)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 32.0, accuracy: 0.001)
    }

    func testResolvedRingHandlesNonFiniteAndNegativeZeroScale() {
        let settings = StrontianiteComboRingSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.54,
            radiusPoints: 24.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(comboCount: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 48.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRing(comboCount: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(comboCount: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: StrontianiteComboRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), StrontianiteComboRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: StrontianiteComboRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, StrontianiteComboRingSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, StrontianiteComboRingSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, StrontianiteComboRingSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, StrontianiteComboRingSettings.minAllowedComboCount)
    }
}
