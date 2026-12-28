import XCTest
@testable import PuzzleGameCore

final class QandiliteTileGlazePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: QandiliteTileGlazePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "QandiliteTileGlazePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = QandiliteTileGlazePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), QandiliteTileGlazeSettings())

        let custom = QandiliteTileGlazeSettings(
            isEnabled: true,
            style: .mirror,
            durationSeconds: 1.2,
            glazeSheen: 0.8,
            opacity: 0.92,
            minLevelNumber: 6,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), QandiliteTileGlazeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = QandiliteTileGlazeSettings(
            durationSeconds: .infinity,
            glazeSheen: -0.0,
            opacity: -.infinity,
            minLevelNumber: 9999
        )
        XCTAssertEqual(extreme.durationSeconds, QandiliteTileGlazeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glazeSheen, QandiliteTileGlazeSettings.minGlazeSheen)
        XCTAssertEqual(extreme.glazeSheen.sign, .plus)
        XCTAssertEqual(extreme.opacity, QandiliteTileGlazeSettings.minOpacity)
        XCTAssertEqual(extreme.minLevelNumber, QandiliteTileGlazeSettings.maxAllowedLevelNumber)

        let nanValues = QandiliteTileGlazeSettings(
            durationSeconds: .nan,
            glazeSheen: .nan,
            opacity: .nan,
            minLevelNumber: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, QandiliteTileGlazeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glazeSheen, QandiliteTileGlazeSettings.defaultGlazeSheen)
        XCTAssertEqual(nanValues.opacity, QandiliteTileGlazeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minLevelNumber, QandiliteTileGlazeSettings.minAllowedLevelNumber)
    }

    func testResolvedGlazeWhenDisabledOffOrBelowThreshold() {
        let disabled = QandiliteTileGlazeSettings(isEnabled: false, style: .ceramic)
        XCTAssertFalse(disabled.resolvedGlaze(levelNumber: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = QandiliteTileGlazeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlaze(levelNumber: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = QandiliteTileGlazeSettings(isEnabled: true, style: .satin, minLevelNumber: 5)
        let belowPlan = settings.resolvedGlaze(levelNumber: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glazeSheen.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlazeAdaptsToReduceMotion() {
        let settings = QandiliteTileGlazeSettings(
            isEnabled: true,
            style: .mirror,
            durationSeconds: 1.4,
            glazeSheen: 0.7,
            opacity: 0.85,
            minLevelNumber: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlaze(levelNumber: 6, scaleMultiplier: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .satin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glazeSheen, 0.7)
    }

    func testResolvedGlazeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = QandiliteTileGlazeSettings(
            isEnabled: true,
            style: .ceramic,
            durationSeconds: 0.54,
            glazeSheen: 0.4,
            opacity: 0.72,
            minLevelNumber: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlaze(levelNumber: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glazeSheen, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlaze(levelNumber: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glazeSheen, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedGlaze(levelNumber: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glazeSheen, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlaze(levelNumber: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glazeSheen, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: QandiliteTileGlazePreferences.storageKey)
        XCTAssertEqual(preferences.load(), QandiliteTileGlazeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ceramic","durationSeconds":25,"glazeSheen":0.01,"opacity":4,"minLevelNumber":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: QandiliteTileGlazePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ceramic)
        XCTAssertEqual(loaded.durationSeconds, QandiliteTileGlazeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glazeSheen, QandiliteTileGlazeSettings.minGlazeSheen)
        XCTAssertEqual(loaded.opacity, QandiliteTileGlazeSettings.maxOpacity)
        XCTAssertEqual(loaded.minLevelNumber, QandiliteTileGlazeSettings.minAllowedLevelNumber)
    }
}
