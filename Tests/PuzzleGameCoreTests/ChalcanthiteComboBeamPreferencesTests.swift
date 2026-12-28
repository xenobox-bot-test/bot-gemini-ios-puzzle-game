import XCTest
@testable import PuzzleGameCore

final class ChalcanthiteComboBeamPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChalcanthiteComboBeamPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChalcanthiteComboBeamPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChalcanthiteComboBeamPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChalcanthiteComboBeamSettings())

        let custom = ChalcanthiteComboBeamSettings(
            isEnabled: true,
            style: .laser,
            durationSeconds: 1.05,
            beamWidth: 8.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChalcanthiteComboBeamSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChalcanthiteComboBeamSettings(
            durationSeconds: .infinity,
            beamWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ChalcanthiteComboBeamSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.beamWidth, ChalcanthiteComboBeamSettings.minBeamWidth)
        XCTAssertEqual(extreme.beamWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChalcanthiteComboBeamSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ChalcanthiteComboBeamSettings.maxAllowedComboCount)

        let nanValues = ChalcanthiteComboBeamSettings(
            durationSeconds: .nan,
            beamWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ChalcanthiteComboBeamSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.beamWidth, ChalcanthiteComboBeamSettings.defaultBeamWidth)
        XCTAssertEqual(nanValues.opacity, ChalcanthiteComboBeamSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ChalcanthiteComboBeamSettings.minAllowedComboCount)
    }

    func testResolvedBeamWhenDisabledOffOrBelowThreshold() {
        let disabled = ChalcanthiteComboBeamSettings(isEnabled: false, style: .beam)
        XCTAssertFalse(disabled.resolvedBeam(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChalcanthiteComboBeamSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBeam(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChalcanthiteComboBeamSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedBeam(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.beamWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBeamAdaptsToReduceMotion() {
        let settings = ChalcanthiteComboBeamSettings(
            isEnabled: true,
            style: .laser,
            durationSeconds: 1.1,
            beamWidth: 7.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBeam(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.beamWidth, 7.5)
    }

    func testResolvedBeamHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChalcanthiteComboBeamSettings(
            isEnabled: true,
            style: .beam,
            durationSeconds: 0.52,
            beamWidth: 6.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.beamWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.beamWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.beamWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.beamWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ChalcanthiteComboBeamPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChalcanthiteComboBeamSettings())

        let outOfRange = #"{"isEnabled":true,"style":"beam","durationSeconds":25,"beamWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChalcanthiteComboBeamPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .beam)
        XCTAssertEqual(loaded.durationSeconds, ChalcanthiteComboBeamSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.beamWidth, ChalcanthiteComboBeamSettings.minBeamWidth)
        XCTAssertEqual(loaded.opacity, ChalcanthiteComboBeamSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ChalcanthiteComboBeamSettings.minAllowedComboCount)
    }
}
