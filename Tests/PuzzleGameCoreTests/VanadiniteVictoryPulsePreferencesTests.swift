import XCTest
@testable import PuzzleGameCore

final class VanadiniteVictoryPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: VanadiniteVictoryPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "VanadiniteVictoryPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = VanadiniteVictoryPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), VanadiniteVictoryPulseSettings())

        let custom = VanadiniteVictoryPulseSettings(
            isEnabled: true,
            style: .starburst,
            durationSeconds: 1.6,
            expansionRatio: 0.85,
            opacity: 0.94,
            minStarsEarned: 2,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), VanadiniteVictoryPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = VanadiniteVictoryPulseSettings(
            durationSeconds: .infinity,
            expansionRatio: -0.0,
            opacity: -.infinity,
            minStarsEarned: 10
        )
        XCTAssertEqual(extreme.durationSeconds, VanadiniteVictoryPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.expansionRatio, VanadiniteVictoryPulseSettings.minExpansionRatio)
        XCTAssertEqual(extreme.expansionRatio.sign, .plus)
        XCTAssertEqual(extreme.opacity, VanadiniteVictoryPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minStarsEarned, VanadiniteVictoryPulseSettings.maxAllowedStarsEarned)

        let nanValues = VanadiniteVictoryPulseSettings(
            durationSeconds: .nan,
            expansionRatio: .nan,
            opacity: .nan,
            minStarsEarned: -1
        )
        XCTAssertEqual(nanValues.durationSeconds, VanadiniteVictoryPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.expansionRatio, VanadiniteVictoryPulseSettings.defaultExpansionRatio)
        XCTAssertEqual(nanValues.opacity, VanadiniteVictoryPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minStarsEarned, VanadiniteVictoryPulseSettings.minAllowedStarsEarned)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = VanadiniteVictoryPulseSettings(isEnabled: false, style: .radiant)
        XCTAssertFalse(disabled.resolvedPulse(starsEarned: 3, expansionScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = VanadiniteVictoryPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(starsEarned: 3, expansionScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = VanadiniteVictoryPulseSettings(isEnabled: true, style: .crimson, minStarsEarned: 3)
        let belowPlan = settings.resolvedPulse(starsEarned: 1, expansionScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = VanadiniteVictoryPulseSettings(
            isEnabled: true,
            style: .starburst,
            durationSeconds: 1.4,
            expansionRatio: 0.8,
            opacity: 0.9,
            minStarsEarned: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(starsEarned: 2, expansionScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .crimson)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.expansionRatio, 0.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = VanadiniteVictoryPulseSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.9,
            expansionRatio: 0.4,
            opacity: 0.88,
            minStarsEarned: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(starsEarned: 2, expansionScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.expansionRatio, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(starsEarned: 2, expansionScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.expansionRatio, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(starsEarned: 2, expansionScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.expansionRatio, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(starsEarned: 2, expansionScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.expansionRatio, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: VanadiniteVictoryPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), VanadiniteVictoryPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"radiant","durationSeconds":99,"expansionRatio":-1,"opacity":4,"minStarsEarned":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: VanadiniteVictoryPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .radiant)
        XCTAssertEqual(loaded.durationSeconds, VanadiniteVictoryPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.expansionRatio, VanadiniteVictoryPulseSettings.minExpansionRatio)
        XCTAssertEqual(loaded.opacity, VanadiniteVictoryPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minStarsEarned, VanadiniteVictoryPulseSettings.minAllowedStarsEarned)
    }
}
