import XCTest
@testable import PuzzleGameCore

final class ViolariteHintBeamPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ViolariteHintBeamPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ViolariteHintBeamPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ViolariteHintBeamPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ViolariteHintBeamSettings())

        let custom = ViolariteHintBeamSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.4,
            beamLength: 16.0,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ViolariteHintBeamSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ViolariteHintBeamSettings(
            durationSeconds: .infinity,
            beamLength: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ViolariteHintBeamSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.beamLength, ViolariteHintBeamSettings.minBeamLength)
        XCTAssertEqual(extreme.beamLength.sign, .plus)
        XCTAssertEqual(extreme.opacity, ViolariteHintBeamSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ViolariteHintBeamSettings.maxAllowedComboCount)

        let nanValues = ViolariteHintBeamSettings(
            durationSeconds: .nan,
            beamLength: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ViolariteHintBeamSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.beamLength, ViolariteHintBeamSettings.defaultBeamLength)
        XCTAssertEqual(nanValues.opacity, ViolariteHintBeamSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ViolariteHintBeamSettings.minAllowedComboCount)
    }

    func testResolvedBeamWhenDisabledOffOrBelowThreshold() {
        let disabled = ViolariteHintBeamSettings(isEnabled: false, style: .beam)
        XCTAssertFalse(disabled.resolvedBeam(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ViolariteHintBeamSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBeam(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ViolariteHintBeamSettings(isEnabled: true, style: .soft, minComboCount: 5)
        let belowPlan = settings.resolvedBeam(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.beamLength.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBeamAdaptsToReduceMotion() {
        let settings = ViolariteHintBeamSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.25,
            beamLength: 14.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBeam(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.beamLength, 14.0)
    }

    func testResolvedBeamHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ViolariteHintBeamSettings(
            isEnabled: true,
            style: .beam,
            durationSeconds: 0.7,
            beamLength: 12.0,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.beamLength, 24.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.beamLength, 6.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.beamLength, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBeam(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.beamLength, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ViolariteHintBeamPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ViolariteHintBeamSettings())

        let outOfRange = #"{"isEnabled":true,"style":"beam","durationSeconds":25,"beamLength":0.2,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ViolariteHintBeamPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .beam)
        XCTAssertEqual(loaded.durationSeconds, ViolariteHintBeamSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.beamLength, ViolariteHintBeamSettings.minBeamLength)
        XCTAssertEqual(loaded.opacity, ViolariteHintBeamSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ViolariteHintBeamSettings.minAllowedComboCount)
    }
}
