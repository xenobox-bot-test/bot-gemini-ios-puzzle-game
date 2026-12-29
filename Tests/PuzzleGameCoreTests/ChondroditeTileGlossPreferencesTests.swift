import XCTest
@testable import PuzzleGameCore

final class ChondroditeTileGlossPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChondroditeTileGlossPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChondroditeTileGlossPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChondroditeTileGlossPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChondroditeTileGlossSettings())

        let custom = ChondroditeTileGlossSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.29,
            glossRadius: 8.4,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChondroditeTileGlossSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChondroditeTileGlossSettings(
            durationSeconds: .infinity,
            glossRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ChondroditeTileGlossSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glossRadius, ChondroditeTileGlossSettings.minGlossRadius)
        XCTAssertEqual(extreme.glossRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChondroditeTileGlossSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ChondroditeTileGlossSettings.maxAllowedComboCount)

        let nanValues = ChondroditeTileGlossSettings(
            durationSeconds: .nan,
            glossRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ChondroditeTileGlossSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glossRadius, ChondroditeTileGlossSettings.defaultGlossRadius)
        XCTAssertEqual(nanValues.opacity, ChondroditeTileGlossSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ChondroditeTileGlossSettings.minAllowedComboCount)
    }

    func testResolvedGlossWhenDisabledOffOrBelowThreshold() {
        let disabled = ChondroditeTileGlossSettings(isEnabled: false, style: .gloss)
        XCTAssertFalse(disabled.resolvedGloss(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChondroditeTileGlossSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGloss(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChondroditeTileGlossSettings(isEnabled: true, style: .satin, minComboCount: 4)
        let belowPlan = settings.resolvedGloss(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glossRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlossAdaptsToReduceMotion() {
        let settings = ChondroditeTileGlossSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.3,
            glossRadius: 7.6,
            opacity: 0.92,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGloss(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .satin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glossRadius, 7.6)
    }

    func testResolvedGlossHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChondroditeTileGlossSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 0.55,
            glossRadius: 5.8,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGloss(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glossRadius, 11.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedGloss(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glossRadius, 2.9, accuracy: 0.001)

        let nanPlan = settings.resolvedGloss(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glossRadius, 5.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGloss(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glossRadius, 2.9, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ChondroditeTileGlossPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChondroditeTileGlossSettings())

        let outOfRange = #"{"isEnabled":true,"style":"gloss","durationSeconds":25,"glossRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChondroditeTileGlossPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .gloss)
        XCTAssertEqual(loaded.durationSeconds, ChondroditeTileGlossSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glossRadius, ChondroditeTileGlossSettings.minGlossRadius)
        XCTAssertEqual(loaded.opacity, ChondroditeTileGlossSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ChondroditeTileGlossSettings.minAllowedComboCount)
    }
}
