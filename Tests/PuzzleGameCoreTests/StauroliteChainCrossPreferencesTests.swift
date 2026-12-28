import XCTest
@testable import PuzzleGameCore

final class StauroliteChainCrossPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: StauroliteChainCrossPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "StauroliteChainCrossPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = StauroliteChainCrossPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), StauroliteChainCrossSettings())

        let custom = StauroliteChainCrossSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.95,
            armLength: 42.0,
            opacity: 0.88,
            minChainDepth: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), StauroliteChainCrossSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = StauroliteChainCrossSettings(
            durationSeconds: .infinity,
            armLength: -0.0,
            opacity: -.infinity,
            minChainDepth: 99
        )
        XCTAssertEqual(extreme.durationSeconds, StauroliteChainCrossSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.armLength, StauroliteChainCrossSettings.minArmLength)
        XCTAssertEqual(extreme.armLength.sign, .plus)
        XCTAssertEqual(extreme.opacity, StauroliteChainCrossSettings.minOpacity)
        XCTAssertEqual(extreme.minChainDepth, StauroliteChainCrossSettings.maxAllowedChainDepth)

        let nanValues = StauroliteChainCrossSettings(
            durationSeconds: .nan,
            armLength: .nan,
            opacity: .nan,
            minChainDepth: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, StauroliteChainCrossSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.armLength, StauroliteChainCrossSettings.defaultArmLength)
        XCTAssertEqual(nanValues.opacity, StauroliteChainCrossSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minChainDepth, StauroliteChainCrossSettings.minAllowedChainDepth)
    }

    func testResolvedCrossWhenDisabledOffOrBelowThreshold() {
        let disabled = StauroliteChainCrossSettings(isEnabled: false, style: .cross)
        XCTAssertFalse(disabled.resolvedCross(chainDepth: 3, lengthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = StauroliteChainCrossSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedCross(chainDepth: 3, lengthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = StauroliteChainCrossSettings(isEnabled: true, style: .subtle, minChainDepth: 5)
        let belowPlan = settings.resolvedCross(chainDepth: 2, lengthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.armLength.sign, .plus)
    }

    func testResolvedCrossAdaptsToReduceMotion() {
        let settings = StauroliteChainCrossSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.9,
            armLength: 32.0,
            opacity: 0.85,
            minChainDepth: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedCross(chainDepth: 4, lengthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.armLength, 32.0, accuracy: 0.001)
    }

    func testResolvedCrossHandlesNonFiniteAndNegativeZeroScale() {
        let settings = StauroliteChainCrossSettings(
            isEnabled: true,
            style: .cross,
            durationSeconds: 0.55,
            armLength: 24.0,
            opacity: 0.8,
            minChainDepth: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedCross(chainDepth: 2, lengthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.armLength, 48.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedCross(chainDepth: 2, lengthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.armLength, 12.0, accuracy: 0.001)

        let nanPlan = settings.resolvedCross(chainDepth: 2, lengthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.armLength, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedCross(chainDepth: 2, lengthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.armLength, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid".utf8), forKey: StauroliteChainCrossPreferences.storageKey)
        XCTAssertEqual(preferences.load(), StauroliteChainCrossSettings())

        let outOfRange = #"{"isEnabled":true,"style":"cross","durationSeconds":75,"armLength":-5,"opacity":3,"minChainDepth":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: StauroliteChainCrossPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .cross)
        XCTAssertEqual(loaded.durationSeconds, StauroliteChainCrossSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.armLength, StauroliteChainCrossSettings.minArmLength)
        XCTAssertEqual(loaded.opacity, StauroliteChainCrossSettings.maxOpacity)
        XCTAssertEqual(loaded.minChainDepth, StauroliteChainCrossSettings.minAllowedChainDepth)
    }
}
