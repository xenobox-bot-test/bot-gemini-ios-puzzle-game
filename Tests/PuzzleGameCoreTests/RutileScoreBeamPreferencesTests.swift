import XCTest
@testable import PuzzleGameCore

final class RutileScoreBeamPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: RutileScoreBeamPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "RutileScoreBeamPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = RutileScoreBeamPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), RutileScoreBeamSettings())

        let custom = RutileScoreBeamSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.24,
            beamSpread: 9.8,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), RutileScoreBeamSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = RutileScoreBeamSettings(
            durationSeconds: .infinity,
            beamSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, RutileScoreBeamSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.beamSpread, RutileScoreBeamSettings.minBeamSpread)
        XCTAssertEqual(extreme.beamSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, RutileScoreBeamSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, RutileScoreBeamSettings.maxAllowedComboCount)

        let nanValues = RutileScoreBeamSettings(
            durationSeconds: .nan,
            beamSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, RutileScoreBeamSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.beamSpread, RutileScoreBeamSettings.defaultBeamSpread)
        XCTAssertEqual(nanValues.opacity, RutileScoreBeamSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, RutileScoreBeamSettings.minAllowedComboCount)
    }

    func testResolvedBeamWhenDisabledOffOrBelowThreshold() {
        let disabled = RutileScoreBeamSettings(isEnabled: false, style: .beam)
        XCTAssertFalse(disabled.resolvedBeam(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = RutileScoreBeamSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBeam(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = RutileScoreBeamSettings(isEnabled: true, style: .slim, minComboCount: 4)
        let belowPlan = settings.resolvedBeam(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.beamSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBeamAdaptsToReduceMotion() {
        let settings = RutileScoreBeamSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.3,
            beamSpread: 8.6,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBeam(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .slim)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.beamSpread, 8.6)
    }

    func testResolvedBeamHandlesNonFiniteAndNegativeZeroScale() {
        let settings = RutileScoreBeamSettings(
            isEnabled: true,
            style: .beam,
            durationSeconds: 0.62,
            beamSpread: 6.4,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.beamSpread, 12.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.beamSpread, 3.2, accuracy: 0.001)

        let nanPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.beamSpread, 6.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.beamSpread, 3.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: RutileScoreBeamPreferences.storageKey)
        XCTAssertEqual(preferences.load(), RutileScoreBeamSettings())

        let outOfRange = #"{"isEnabled":true,"style":"beam","durationSeconds":25,"beamSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: RutileScoreBeamPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .beam)
        XCTAssertEqual(loaded.durationSeconds, RutileScoreBeamSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.beamSpread, RutileScoreBeamSettings.minBeamSpread)
        XCTAssertEqual(loaded.opacity, RutileScoreBeamSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, RutileScoreBeamSettings.minAllowedComboCount)
    }
}
