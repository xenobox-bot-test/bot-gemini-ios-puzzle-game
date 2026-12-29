import XCTest
@testable import PuzzleGameCore

final class BoleiteComboMistPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BoleiteComboMistPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BoleiteComboMistPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BoleiteComboMistPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BoleiteComboMistSettings())

        let custom = BoleiteComboMistSettings(
            isEnabled: true,
            style: .cobalt,
            durationSeconds: 1.36,
            mistSpread: 9.6,
            opacity: 0.96,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BoleiteComboMistSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BoleiteComboMistSettings(
            durationSeconds: .infinity,
            mistSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BoleiteComboMistSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.mistSpread, BoleiteComboMistSettings.minMistSpread)
        XCTAssertEqual(extreme.mistSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, BoleiteComboMistSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BoleiteComboMistSettings.maxAllowedComboCount)

        let nanValues = BoleiteComboMistSettings(
            durationSeconds: .nan,
            mistSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BoleiteComboMistSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.mistSpread, BoleiteComboMistSettings.defaultMistSpread)
        XCTAssertEqual(nanValues.opacity, BoleiteComboMistSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BoleiteComboMistSettings.minAllowedComboCount)
    }

    func testResolvedMistWhenDisabledOffOrBelowThreshold() {
        let disabled = BoleiteComboMistSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BoleiteComboMistSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BoleiteComboMistSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedMist(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.mistSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedMistAdaptsToReduceMotion() {
        let settings = BoleiteComboMistSettings(
            isEnabled: true,
            style: .cobalt,
            durationSeconds: 1.4,
            mistSpread: 9.2,
            opacity: 0.94,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedMist(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.mistSpread, 9.2)
    }

    func testResolvedMistHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BoleiteComboMistSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.59,
            mistSpread: 6.8,
            opacity: 0.91,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.mistSpread, 13.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.mistSpread, 3.4, accuracy: 0.001)

        let nanPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.mistSpread, 6.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.mistSpread, 3.4, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BoleiteComboMistPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BoleiteComboMistSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":25,"mistSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BoleiteComboMistPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, BoleiteComboMistSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.mistSpread, BoleiteComboMistSettings.minMistSpread)
        XCTAssertEqual(loaded.opacity, BoleiteComboMistSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BoleiteComboMistSettings.minAllowedComboCount)
    }
}
