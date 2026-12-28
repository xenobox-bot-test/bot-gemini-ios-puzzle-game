import XCTest
@testable import PuzzleGameCore

final class AndalusiteComboGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AndalusiteComboGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AndalusiteComboGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AndalusiteComboGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AndalusiteComboGlowSettings())

        let custom = AndalusiteComboGlowSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 0.95,
            radiusPoints: 40.0,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AndalusiteComboGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AndalusiteComboGlowSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, AndalusiteComboGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, AndalusiteComboGlowSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, AndalusiteComboGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AndalusiteComboGlowSettings.maxAllowedComboCount)

        let nanValues = AndalusiteComboGlowSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AndalusiteComboGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, AndalusiteComboGlowSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, AndalusiteComboGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AndalusiteComboGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = AndalusiteComboGlowSettings(isEnabled: false, style: .halo)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AndalusiteComboGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AndalusiteComboGlowSettings(isEnabled: true, style: .ember, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = AndalusiteComboGlowSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 0.85,
            radiusPoints: 30.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ember)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 30.0, accuracy: 0.001)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AndalusiteComboGlowSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.56,
            radiusPoints: 24.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 48.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: AndalusiteComboGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AndalusiteComboGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"halo","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AndalusiteComboGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .halo)
        XCTAssertEqual(loaded.durationSeconds, AndalusiteComboGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, AndalusiteComboGlowSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, AndalusiteComboGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AndalusiteComboGlowSettings.minAllowedComboCount)
    }
}
