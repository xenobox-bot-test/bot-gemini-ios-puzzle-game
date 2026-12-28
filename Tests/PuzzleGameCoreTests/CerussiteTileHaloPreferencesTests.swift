import XCTest
@testable import PuzzleGameCore

final class CerussiteTileHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CerussiteTileHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CerussiteTileHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CerussiteTileHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CerussiteTileHaloSettings())

        let custom = CerussiteTileHaloSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.2,
            haloRadius: 9.0,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CerussiteTileHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CerussiteTileHaloSettings(
            durationSeconds: .infinity,
            haloRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CerussiteTileHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.haloRadius, CerussiteTileHaloSettings.minHaloRadius)
        XCTAssertEqual(extreme.haloRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, CerussiteTileHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CerussiteTileHaloSettings.maxAllowedComboCount)

        let nanValues = CerussiteTileHaloSettings(
            durationSeconds: .nan,
            haloRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CerussiteTileHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.haloRadius, CerussiteTileHaloSettings.defaultHaloRadius)
        XCTAssertEqual(nanValues.opacity, CerussiteTileHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CerussiteTileHaloSettings.minAllowedComboCount)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = CerussiteTileHaloSettings(isEnabled: false, style: .halo)
        XCTAssertFalse(disabled.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CerussiteTileHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CerussiteTileHaloSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedHalo(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.haloRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = CerussiteTileHaloSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.15,
            haloRadius: 8.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.haloRadius, 8.0)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CerussiteTileHaloSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.56,
            haloRadius: 6.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.haloRadius, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.haloRadius, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.haloRadius, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.haloRadius, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CerussiteTileHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CerussiteTileHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"halo","durationSeconds":25,"haloRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CerussiteTileHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .halo)
        XCTAssertEqual(loaded.durationSeconds, CerussiteTileHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.haloRadius, CerussiteTileHaloSettings.minHaloRadius)
        XCTAssertEqual(loaded.opacity, CerussiteTileHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CerussiteTileHaloSettings.minAllowedComboCount)
    }
}
