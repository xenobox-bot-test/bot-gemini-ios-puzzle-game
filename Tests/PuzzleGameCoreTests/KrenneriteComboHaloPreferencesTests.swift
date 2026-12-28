import XCTest
@testable import PuzzleGameCore

final class KrenneriteComboHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KrenneriteComboHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KrenneriteComboHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KrenneriteComboHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KrenneriteComboHaloSettings())

        let custom = KrenneriteComboHaloSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 1.4,
            haloRadius: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KrenneriteComboHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KrenneriteComboHaloSettings(
            durationSeconds: .infinity,
            haloRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, KrenneriteComboHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.haloRadius, KrenneriteComboHaloSettings.minHaloRadius)
        XCTAssertEqual(extreme.haloRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, KrenneriteComboHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, KrenneriteComboHaloSettings.maxAllowedComboCount)

        let nanValues = KrenneriteComboHaloSettings(
            durationSeconds: .nan,
            haloRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, KrenneriteComboHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.haloRadius, KrenneriteComboHaloSettings.defaultHaloRadius)
        XCTAssertEqual(nanValues.opacity, KrenneriteComboHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, KrenneriteComboHaloSettings.minAllowedComboCount)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = KrenneriteComboHaloSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = KrenneriteComboHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = KrenneriteComboHaloSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedHalo(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.haloRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = KrenneriteComboHaloSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 1.2,
            haloRadius: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.haloRadius, 4.0)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = KrenneriteComboHaloSettings(
            isEnabled: true,
            style: .glow,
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
        defaults.set(Data("corrupt".utf8), forKey: KrenneriteComboHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), KrenneriteComboHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"haloRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: KrenneriteComboHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, KrenneriteComboHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.haloRadius, KrenneriteComboHaloSettings.minHaloRadius)
        XCTAssertEqual(loaded.opacity, KrenneriteComboHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, KrenneriteComboHaloSettings.minAllowedComboCount)
    }
}
