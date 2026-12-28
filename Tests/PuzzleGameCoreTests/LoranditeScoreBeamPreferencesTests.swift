import XCTest
@testable import PuzzleGameCore

final class LoranditeScoreBeamPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LoranditeScoreBeamPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LoranditeScoreBeamPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LoranditeScoreBeamPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LoranditeScoreBeamSettings())

        let custom = LoranditeScoreBeamSettings(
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
        XCTAssertEqual(preferences.load(), LoranditeScoreBeamSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LoranditeScoreBeamSettings(
            durationSeconds: .infinity,
            beamWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, LoranditeScoreBeamSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.beamWidth, LoranditeScoreBeamSettings.minBeamWidth)
        XCTAssertEqual(extreme.beamWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, LoranditeScoreBeamSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, LoranditeScoreBeamSettings.maxAllowedComboCount)

        let nanValues = LoranditeScoreBeamSettings(
            durationSeconds: .nan,
            beamWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, LoranditeScoreBeamSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.beamWidth, LoranditeScoreBeamSettings.defaultBeamWidth)
        XCTAssertEqual(nanValues.opacity, LoranditeScoreBeamSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, LoranditeScoreBeamSettings.minAllowedComboCount)
    }

    func testResolvedBeamWhenDisabledOffOrBelowThreshold() {
        let disabled = LoranditeScoreBeamSettings(isEnabled: false, style: .clear)
        XCTAssertFalse(disabled.resolvedBeam(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LoranditeScoreBeamSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBeam(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LoranditeScoreBeamSettings(isEnabled: true, style: .narrow, minComboCount: 4)
        let belowPlan = settings.resolvedBeam(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.beamWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBeamAdaptsToReduceMotion() {
        let settings = LoranditeScoreBeamSettings(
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
        let settings = LoranditeScoreBeamSettings(
            isEnabled: true,
            style: .clear,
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
        defaults.set(Data("corrupt".utf8), forKey: LoranditeScoreBeamPreferences.storageKey)
        XCTAssertEqual(preferences.load(), LoranditeScoreBeamSettings())

        let outOfRange = #"{"isEnabled":true,"style":"clear","durationSeconds":25,"beamWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LoranditeScoreBeamPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .clear)
        XCTAssertEqual(loaded.durationSeconds, LoranditeScoreBeamSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.beamWidth, LoranditeScoreBeamSettings.minBeamWidth)
        XCTAssertEqual(loaded.opacity, LoranditeScoreBeamSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, LoranditeScoreBeamSettings.minAllowedComboCount)
    }
}
