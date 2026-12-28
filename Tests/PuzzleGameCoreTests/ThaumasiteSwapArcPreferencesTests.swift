import XCTest
@testable import PuzzleGameCore

final class ThaumasiteSwapArcPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ThaumasiteSwapArcPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ThaumasiteSwapArcPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ThaumasiteSwapArcPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ThaumasiteSwapArcSettings())

        let custom = ThaumasiteSwapArcSettings(
            isEnabled: true,
            style: .vault,
            durationSeconds: 0.9,
            arcRadius: 24.0,
            opacity: 0.95,
            minMoveCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ThaumasiteSwapArcSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ThaumasiteSwapArcSettings(
            durationSeconds: .infinity,
            arcRadius: -0.0,
            opacity: -.infinity,
            minMoveCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ThaumasiteSwapArcSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.arcRadius, ThaumasiteSwapArcSettings.minArcRadius)
        XCTAssertEqual(extreme.arcRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, ThaumasiteSwapArcSettings.minOpacity)
        XCTAssertEqual(extreme.minMoveCount, ThaumasiteSwapArcSettings.maxAllowedMoveCount)

        let nanValues = ThaumasiteSwapArcSettings(
            durationSeconds: .nan,
            arcRadius: .nan,
            opacity: .nan,
            minMoveCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ThaumasiteSwapArcSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.arcRadius, ThaumasiteSwapArcSettings.defaultArcRadius)
        XCTAssertEqual(nanValues.opacity, ThaumasiteSwapArcSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMoveCount, ThaumasiteSwapArcSettings.minAllowedMoveCount)
    }

    func testResolvedArcWhenDisabledOffOrBelowThreshold() {
        let disabled = ThaumasiteSwapArcSettings(isEnabled: false, style: .arch)
        XCTAssertFalse(disabled.resolvedArc(moveCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ThaumasiteSwapArcSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedArc(moveCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ThaumasiteSwapArcSettings(isEnabled: true, style: .low, minMoveCount: 4)
        let belowPlan = settings.resolvedArc(moveCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.arcRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedArcAdaptsToReduceMotion() {
        let settings = ThaumasiteSwapArcSettings(
            isEnabled: true,
            style: .vault,
            durationSeconds: 1.1,
            arcRadius: 20.0,
            opacity: 0.85,
            minMoveCount: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedArc(moveCount: 5, scaleMultiplier: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .low)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.arcRadius, 0.0)
    }

    func testResolvedArcHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ThaumasiteSwapArcSettings(
            isEnabled: true,
            style: .arch,
            durationSeconds: 0.36,
            arcRadius: 16.0,
            opacity: 0.86,
            minMoveCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedArc(moveCount: 3, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.arcRadius, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedArc(moveCount: 3, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.arcRadius, 8.0, accuracy: 0.001)

        let nanPlan = settings.resolvedArc(moveCount: 3, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.arcRadius, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedArc(moveCount: 3, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.arcRadius, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ThaumasiteSwapArcPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ThaumasiteSwapArcSettings())

        let outOfRange = #"{"isEnabled":true,"style":"arch","durationSeconds":15,"arcRadius":0.2,"opacity":4,"minMoveCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ThaumasiteSwapArcPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .arch)
        XCTAssertEqual(loaded.durationSeconds, ThaumasiteSwapArcSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.arcRadius, ThaumasiteSwapArcSettings.minArcRadius)
        XCTAssertEqual(loaded.opacity, ThaumasiteSwapArcSettings.maxOpacity)
        XCTAssertEqual(loaded.minMoveCount, ThaumasiteSwapArcSettings.minAllowedMoveCount)
    }
}
