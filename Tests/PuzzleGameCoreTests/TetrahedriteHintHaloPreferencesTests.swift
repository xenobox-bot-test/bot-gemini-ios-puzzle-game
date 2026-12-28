import XCTest
@testable import PuzzleGameCore

final class TetrahedriteHintHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TetrahedriteHintHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TetrahedriteHintHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TetrahedriteHintHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TetrahedriteHintHaloSettings())

        let custom = TetrahedriteHintHaloSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.4,
            haloRadius: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TetrahedriteHintHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TetrahedriteHintHaloSettings(
            durationSeconds: .infinity,
            haloRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, TetrahedriteHintHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.haloRadius, TetrahedriteHintHaloSettings.minHaloRadius)
        XCTAssertEqual(extreme.haloRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, TetrahedriteHintHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, TetrahedriteHintHaloSettings.maxAllowedComboCount)

        let nanValues = TetrahedriteHintHaloSettings(
            durationSeconds: .nan,
            haloRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, TetrahedriteHintHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.haloRadius, TetrahedriteHintHaloSettings.defaultHaloRadius)
        XCTAssertEqual(nanValues.opacity, TetrahedriteHintHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, TetrahedriteHintHaloSettings.minAllowedComboCount)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = TetrahedriteHintHaloSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TetrahedriteHintHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = TetrahedriteHintHaloSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedHalo(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.haloRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = TetrahedriteHintHaloSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.2,
            haloRadius: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.haloRadius, 4.0)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = TetrahedriteHintHaloSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.68,
            haloRadius: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.haloRadius, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.haloRadius, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.haloRadius, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.haloRadius, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: TetrahedriteHintHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), TetrahedriteHintHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":25,"haloRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TetrahedriteHintHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, TetrahedriteHintHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.haloRadius, TetrahedriteHintHaloSettings.minHaloRadius)
        XCTAssertEqual(loaded.opacity, TetrahedriteHintHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, TetrahedriteHintHaloSettings.minAllowedComboCount)
    }
}
