import XCTest
@testable import PuzzleGameCore

final class OrpimentStreakBeamPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: OrpimentStreakBeamPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "OrpimentStreakBeamPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = OrpimentStreakBeamPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), OrpimentStreakBeamSettings())

        let custom = OrpimentStreakBeamSettings(
            isEnabled: true,
            style: .wide,
            durationSeconds: 1.4,
            beamWidth: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), OrpimentStreakBeamSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = OrpimentStreakBeamSettings(
            durationSeconds: .infinity,
            beamWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, OrpimentStreakBeamSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.beamWidth, OrpimentStreakBeamSettings.minBeamWidth)
        XCTAssertEqual(extreme.beamWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, OrpimentStreakBeamSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, OrpimentStreakBeamSettings.maxAllowedComboCount)

        let nanValues = OrpimentStreakBeamSettings(
            durationSeconds: .nan,
            beamWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, OrpimentStreakBeamSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.beamWidth, OrpimentStreakBeamSettings.defaultBeamWidth)
        XCTAssertEqual(nanValues.opacity, OrpimentStreakBeamSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, OrpimentStreakBeamSettings.minAllowedComboCount)
    }

    func testResolvedBeamWhenDisabledOffOrBelowThreshold() {
        let disabled = OrpimentStreakBeamSettings(isEnabled: false, style: .medium)
        XCTAssertFalse(disabled.resolvedBeam(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = OrpimentStreakBeamSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBeam(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = OrpimentStreakBeamSettings(isEnabled: true, style: .narrow, minComboCount: 4)
        let belowPlan = settings.resolvedBeam(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.beamWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBeamAdaptsToReduceMotion() {
        let settings = OrpimentStreakBeamSettings(
            isEnabled: true,
            style: .wide,
            durationSeconds: 1.2,
            beamWidth: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBeam(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .narrow)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.beamWidth, 4.0)
    }

    func testResolvedBeamHandlesNonFiniteAndNegativeZeroScale() {
        let settings = OrpimentStreakBeamSettings(
            isEnabled: true,
            style: .medium,
            durationSeconds: 0.68,
            beamWidth: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.beamWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.beamWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.beamWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.beamWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: OrpimentStreakBeamPreferences.storageKey)
        XCTAssertEqual(preferences.load(), OrpimentStreakBeamSettings())

        let outOfRange = #"{"isEnabled":true,"style":"medium","durationSeconds":25,"beamWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: OrpimentStreakBeamPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .medium)
        XCTAssertEqual(loaded.durationSeconds, OrpimentStreakBeamSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.beamWidth, OrpimentStreakBeamSettings.minBeamWidth)
        XCTAssertEqual(loaded.opacity, OrpimentStreakBeamSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, OrpimentStreakBeamSettings.minAllowedComboCount)
    }
}
