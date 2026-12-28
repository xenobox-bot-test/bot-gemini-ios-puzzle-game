import XCTest
@testable import PuzzleGameCore

final class GrossularBonusGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GrossularBonusGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GrossularBonusGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GrossularBonusGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GrossularBonusGlowSettings())

        let custom = GrossularBonusGlowSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.1,
            glowRadius: 22.0,
            opacity: 0.94,
            minBonusValue: 250,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GrossularBonusGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GrossularBonusGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minBonusValue: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, GrossularBonusGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, GrossularBonusGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, GrossularBonusGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minBonusValue, GrossularBonusGlowSettings.maxAllowedBonusValue)

        let nanValues = GrossularBonusGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minBonusValue: -50
        )
        XCTAssertEqual(nanValues.durationSeconds, GrossularBonusGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, GrossularBonusGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, GrossularBonusGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minBonusValue, GrossularBonusGlowSettings.minAllowedBonusValue)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = GrossularBonusGlowSettings(isEnabled: false, style: .laurel)
        XCTAssertFalse(disabled.resolvedGlow(bonusValue: 300, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GrossularBonusGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(bonusValue: 300, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GrossularBonusGlowSettings(isEnabled: true, style: .honey, minBonusValue: 500)
        let belowPlan = settings.resolvedGlow(bonusValue: 150, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = GrossularBonusGlowSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.9,
            glowRadius: 20.0,
            opacity: 0.88,
            minBonusValue: 100,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(bonusValue: 200, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .honey)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 0.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GrossularBonusGlowSettings(
            isEnabled: true,
            style: .laurel,
            durationSeconds: 0.64,
            glowRadius: 12.0,
            opacity: 0.84,
            minBonusValue: 100,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(bonusValue: 150, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 24.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(bonusValue: 150, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 12.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(bonusValue: 150, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(bonusValue: 150, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: GrossularBonusGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), GrossularBonusGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"laurel","durationSeconds":99,"glowRadius":-4,"opacity":4,"minBonusValue":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GrossularBonusGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .laurel)
        XCTAssertEqual(loaded.durationSeconds, GrossularBonusGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, GrossularBonusGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, GrossularBonusGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minBonusValue, GrossularBonusGlowSettings.minAllowedBonusValue)
    }
}
