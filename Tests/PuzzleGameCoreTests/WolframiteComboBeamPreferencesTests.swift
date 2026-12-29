import XCTest
@testable import PuzzleGameCore

final class WolframiteComboBeamPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: WolframiteComboBeamPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "WolframiteComboBeamPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = WolframiteComboBeamPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), WolframiteComboBeamSettings())

        let custom = WolframiteComboBeamSettings(
            isEnabled: true,
            style: .steel,
            durationSeconds: 1.22,
            beamSpread: 9.8,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), WolframiteComboBeamSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = WolframiteComboBeamSettings(
            durationSeconds: .infinity,
            beamSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, WolframiteComboBeamSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.beamSpread, WolframiteComboBeamSettings.minBeamSpread)
        XCTAssertEqual(extreme.beamSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, WolframiteComboBeamSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, WolframiteComboBeamSettings.maxAllowedComboCount)

        let nanValues = WolframiteComboBeamSettings(
            durationSeconds: .nan,
            beamSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, WolframiteComboBeamSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.beamSpread, WolframiteComboBeamSettings.defaultBeamSpread)
        XCTAssertEqual(nanValues.opacity, WolframiteComboBeamSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, WolframiteComboBeamSettings.minAllowedComboCount)
    }

    func testResolvedBeamWhenDisabledOffOrBelowThreshold() {
        let disabled = WolframiteComboBeamSettings(isEnabled: false, style: .beam)
        XCTAssertFalse(disabled.resolvedBeam(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = WolframiteComboBeamSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBeam(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = WolframiteComboBeamSettings(isEnabled: true, style: .slim, minComboCount: 4)
        let belowPlan = settings.resolvedBeam(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.beamSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBeamAdaptsToReduceMotion() {
        let settings = WolframiteComboBeamSettings(
            isEnabled: true,
            style: .steel,
            durationSeconds: 1.25,
            beamSpread: 8.8,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBeam(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .slim)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.beamSpread, 8.8)
    }

    func testResolvedBeamHandlesNonFiniteAndNegativeZeroScale() {
        let settings = WolframiteComboBeamSettings(
            isEnabled: true,
            style: .beam,
            durationSeconds: 0.6,
            beamSpread: 6.4,
            opacity: 0.87,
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
        defaults.set(Data("corrupt".utf8), forKey: WolframiteComboBeamPreferences.storageKey)
        XCTAssertEqual(preferences.load(), WolframiteComboBeamSettings())

        let outOfRange = #"{"isEnabled":true,"style":"beam","durationSeconds":25,"beamSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: WolframiteComboBeamPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .beam)
        XCTAssertEqual(loaded.durationSeconds, WolframiteComboBeamSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.beamSpread, WolframiteComboBeamSettings.minBeamSpread)
        XCTAssertEqual(loaded.opacity, WolframiteComboBeamSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, WolframiteComboBeamSettings.minAllowedComboCount)
    }
}
