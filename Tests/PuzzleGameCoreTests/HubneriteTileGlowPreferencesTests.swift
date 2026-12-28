import XCTest
@testable import PuzzleGameCore

final class HubneriteTileGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HubneriteTileGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HubneriteTileGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HubneriteTileGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HubneriteTileGlowSettings())

        let custom = HubneriteTileGlowSettings(
            isEnabled: true,
            style: .bronze,
            durationSeconds: 1.02,
            glowDepth: 8.0,
            opacity: 0.88,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HubneriteTileGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HubneriteTileGlowSettings(
            durationSeconds: .infinity,
            glowDepth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, HubneriteTileGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowDepth, HubneriteTileGlowSettings.minGlowDepth)
        XCTAssertEqual(extreme.glowDepth.sign, .plus)
        XCTAssertEqual(extreme.opacity, HubneriteTileGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, HubneriteTileGlowSettings.maxAllowedComboCount)

        let nanValues = HubneriteTileGlowSettings(
            durationSeconds: .nan,
            glowDepth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, HubneriteTileGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowDepth, HubneriteTileGlowSettings.defaultGlowDepth)
        XCTAssertEqual(nanValues.opacity, HubneriteTileGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, HubneriteTileGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = HubneriteTileGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HubneriteTileGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HubneriteTileGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowDepth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = HubneriteTileGlowSettings(
            isEnabled: true,
            style: .bronze,
            durationSeconds: 1.06,
            glowDepth: 7.0,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowDepth, 7.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HubneriteTileGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.48,
            glowDepth: 5.2,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowDepth, 10.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowDepth, 2.6, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowDepth, 5.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowDepth, 2.6, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: HubneriteTileGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HubneriteTileGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowDepth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HubneriteTileGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, HubneriteTileGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowDepth, HubneriteTileGlowSettings.minGlowDepth)
        XCTAssertEqual(loaded.opacity, HubneriteTileGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, HubneriteTileGlowSettings.minAllowedComboCount)
    }
}
