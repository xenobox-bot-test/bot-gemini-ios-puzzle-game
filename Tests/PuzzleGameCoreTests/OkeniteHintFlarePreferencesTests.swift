import XCTest
@testable import PuzzleGameCore

final class OkeniteHintFlarePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: OkeniteHintFlarePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "OkeniteHintFlarePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = OkeniteHintFlarePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), OkeniteHintFlareSettings())

        let custom = OkeniteHintFlareSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.9,
            flareRadius: 24.0,
            opacity: 0.88,
            minIdleSeconds: 7,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), OkeniteHintFlareSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = OkeniteHintFlareSettings(
            durationSeconds: .infinity,
            flareRadius: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 99
        )
        XCTAssertEqual(extreme.durationSeconds, OkeniteHintFlareSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.flareRadius, OkeniteHintFlareSettings.minFlareRadius)
        XCTAssertEqual(extreme.flareRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, OkeniteHintFlareSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, OkeniteHintFlareSettings.maxAllowedIdleSeconds)

        let nanValues = OkeniteHintFlareSettings(
            durationSeconds: .nan,
            flareRadius: .nan,
            opacity: .nan,
            minIdleSeconds: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, OkeniteHintFlareSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.flareRadius, OkeniteHintFlareSettings.defaultFlareRadius)
        XCTAssertEqual(nanValues.opacity, OkeniteHintFlareSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, OkeniteHintFlareSettings.minAllowedIdleSeconds)
    }

    func testResolvedFlareWhenDisabledOffOrBelowThreshold() {
        let disabled = OkeniteHintFlareSettings(isEnabled: false, style: .star)
        XCTAssertFalse(disabled.resolvedFlare(idleSeconds: 6, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = OkeniteHintFlareSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlare(idleSeconds: 6, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = OkeniteHintFlareSettings(isEnabled: true, style: .soft, minIdleSeconds: 8)
        let belowPlan = settings.resolvedFlare(idleSeconds: 3, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFlareAdaptsToReduceMotion() {
        let settings = OkeniteHintFlareSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.72,
            flareRadius: 18.0,
            opacity: 0.84,
            minIdleSeconds: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlare(idleSeconds: 6, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.flareRadius, 0.0)
    }

    func testResolvedFlareHandlesNonFiniteAndNegativeZeroScale() {
        let settings = OkeniteHintFlareSettings(
            isEnabled: true,
            style: .star,
            durationSeconds: 0.52,
            flareRadius: 14.0,
            opacity: 0.74,
            minIdleSeconds: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlare(idleSeconds: 6, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.flareRadius, 28.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlare(idleSeconds: 6, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.flareRadius, 14.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFlare(idleSeconds: 6, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.flareRadius, 14.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlare(idleSeconds: 6, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.flareRadius, 7.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: OkeniteHintFlarePreferences.storageKey)
        XCTAssertEqual(preferences.load(), OkeniteHintFlareSettings())

        let outOfRange = #"{"isEnabled":true,"style":"star","durationSeconds":99,"flareRadius":-10,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: OkeniteHintFlarePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .star)
        XCTAssertEqual(loaded.durationSeconds, OkeniteHintFlareSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.flareRadius, OkeniteHintFlareSettings.minFlareRadius)
        XCTAssertEqual(loaded.opacity, OkeniteHintFlareSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, OkeniteHintFlareSettings.minAllowedIdleSeconds)
    }
}
