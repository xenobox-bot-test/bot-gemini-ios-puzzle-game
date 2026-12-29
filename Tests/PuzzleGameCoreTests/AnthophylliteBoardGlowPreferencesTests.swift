import XCTest
@testable import PuzzleGameCore

final class AnthophylliteBoardGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AnthophylliteBoardGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AnthophylliteBoardGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AnthophylliteBoardGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AnthophylliteBoardGlowSettings())

        let custom = AnthophylliteBoardGlowSettings(
            isEnabled: true,
            style: .umber,
            durationSeconds: 1.16,
            glowSpread: 9.2,
            opacity: 0.93,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AnthophylliteBoardGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AnthophylliteBoardGlowSettings(
            durationSeconds: .infinity,
            glowSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AnthophylliteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowSpread, AnthophylliteBoardGlowSettings.minGlowSpread)
        XCTAssertEqual(extreme.glowSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, AnthophylliteBoardGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AnthophylliteBoardGlowSettings.maxAllowedComboCount)

        let nanValues = AnthophylliteBoardGlowSettings(
            durationSeconds: .nan,
            glowSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AnthophylliteBoardGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowSpread, AnthophylliteBoardGlowSettings.defaultGlowSpread)
        XCTAssertEqual(nanValues.opacity, AnthophylliteBoardGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AnthophylliteBoardGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = AnthophylliteBoardGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AnthophylliteBoardGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AnthophylliteBoardGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = AnthophylliteBoardGlowSettings(
            isEnabled: true,
            style: .umber,
            durationSeconds: 1.2,
            glowSpread: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowSpread, 8.2)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AnthophylliteBoardGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.56,
            glowSpread: 6.2,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowSpread, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowSpread, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowSpread, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowSpread, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AnthophylliteBoardGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AnthophylliteBoardGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AnthophylliteBoardGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, AnthophylliteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowSpread, AnthophylliteBoardGlowSettings.minGlowSpread)
        XCTAssertEqual(loaded.opacity, AnthophylliteBoardGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AnthophylliteBoardGlowSettings.minAllowedComboCount)
    }
}
