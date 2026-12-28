import XCTest
@testable import PuzzleGameCore

final class MalachiteChainBadgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MalachiteChainBadgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MalachiteChainBadgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MalachiteChainBadgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MalachiteChainBadgeSettings())

        let custom = MalachiteChainBadgeSettings(
            isEnabled: true,
            style: .emerald,
            durationSeconds: 1.2,
            scaleFactor: 1.35,
            opacity: 0.94,
            minChainLength: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MalachiteChainBadgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MalachiteChainBadgeSettings(
            durationSeconds: .infinity,
            scaleFactor: -0.0,
            opacity: -.infinity,
            minChainLength: 99
        )
        XCTAssertEqual(extreme.durationSeconds, MalachiteChainBadgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.scaleFactor, MalachiteChainBadgeSettings.minScaleFactor)
        XCTAssertEqual(extreme.scaleFactor.sign, .plus)
        XCTAssertEqual(extreme.opacity, MalachiteChainBadgeSettings.minOpacity)
        XCTAssertEqual(extreme.minChainLength, MalachiteChainBadgeSettings.maxAllowedChainLength)

        let nanValues = MalachiteChainBadgeSettings(
            durationSeconds: .nan,
            scaleFactor: .nan,
            opacity: .nan,
            minChainLength: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, MalachiteChainBadgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.scaleFactor, MalachiteChainBadgeSettings.defaultScaleFactor)
        XCTAssertEqual(nanValues.opacity, MalachiteChainBadgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minChainLength, MalachiteChainBadgeSettings.minAllowedChainLength)
    }

    func testResolvedBadgeWhenDisabledOffOrBelowThreshold() {
        let disabled = MalachiteChainBadgeSettings(isEnabled: false, style: .diamond)
        XCTAssertFalse(disabled.resolvedBadge(chainLength: 4, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MalachiteChainBadgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBadge(chainLength: 4, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MalachiteChainBadgeSettings(isEnabled: true, style: .pill, minChainLength: 6)
        let belowPlan = settings.resolvedBadge(chainLength: 3, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedBadgeAdaptsToReduceMotion() {
        let settings = MalachiteChainBadgeSettings(
            isEnabled: true,
            style: .emerald,
            durationSeconds: 1.0,
            scaleFactor: 1.5,
            opacity: 0.9,
            minChainLength: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBadge(chainLength: 4, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .pill)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.scaleFactor, 1.0)
    }

    func testResolvedBadgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MalachiteChainBadgeSettings(
            isEnabled: true,
            style: .diamond,
            durationSeconds: 0.7,
            scaleFactor: 1.0,
            opacity: 0.88,
            minChainLength: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBadge(chainLength: 3, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.scaleFactor, 2.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBadge(chainLength: 3, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.scaleFactor, 1.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBadge(chainLength: 3, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.scaleFactor, 1.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBadge(chainLength: 3, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.scaleFactor, 0.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: MalachiteChainBadgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), MalachiteChainBadgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"diamond","durationSeconds":99,"scaleFactor":-1,"opacity":4,"minChainLength":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MalachiteChainBadgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .diamond)
        XCTAssertEqual(loaded.durationSeconds, MalachiteChainBadgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.scaleFactor, MalachiteChainBadgeSettings.minScaleFactor)
        XCTAssertEqual(loaded.opacity, MalachiteChainBadgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minChainLength, MalachiteChainBadgeSettings.minAllowedChainLength)
    }
}
