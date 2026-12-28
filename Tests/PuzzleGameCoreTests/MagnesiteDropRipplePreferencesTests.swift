import XCTest
@testable import PuzzleGameCore

final class MagnesiteDropRipplePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MagnesiteDropRipplePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MagnesiteDropRipplePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MagnesiteDropRipplePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MagnesiteDropRippleSettings())

        let custom = MagnesiteDropRippleSettings(
            isEnabled: true,
            style: .echo,
            durationSeconds: 0.65,
            rippleRadius: 24.0,
            opacity: 0.82,
            minDropDistance: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MagnesiteDropRippleSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MagnesiteDropRippleSettings(
            durationSeconds: .infinity,
            rippleRadius: -0.0,
            opacity: -.infinity,
            minDropDistance: 50
        )
        XCTAssertEqual(extreme.durationSeconds, MagnesiteDropRippleSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rippleRadius, MagnesiteDropRippleSettings.minRippleRadius)
        XCTAssertEqual(extreme.rippleRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, MagnesiteDropRippleSettings.minOpacity)
        XCTAssertEqual(extreme.minDropDistance, MagnesiteDropRippleSettings.maxAllowedDropDistance)

        let nanValues = MagnesiteDropRippleSettings(
            durationSeconds: .nan,
            rippleRadius: .nan,
            opacity: .nan,
            minDropDistance: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, MagnesiteDropRippleSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rippleRadius, MagnesiteDropRippleSettings.defaultRippleRadius)
        XCTAssertEqual(nanValues.opacity, MagnesiteDropRippleSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minDropDistance, MagnesiteDropRippleSettings.minAllowedDropDistance)
    }

    func testResolvedRippleWhenDisabledOffOrBelowThreshold() {
        let disabled = MagnesiteDropRippleSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedRipple(dropDistance: 3, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MagnesiteDropRippleSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRipple(dropDistance: 3, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MagnesiteDropRippleSettings(isEnabled: true, style: .soft, minDropDistance: 4)
        let belowPlan = settings.resolvedRipple(dropDistance: 2, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rippleRadius.sign, .plus)
    }

    func testResolvedRippleAdaptsToReduceMotion() {
        let settings = MagnesiteDropRippleSettings(
            isEnabled: true,
            style: .echo,
            durationSeconds: 0.72,
            rippleRadius: 18.0,
            opacity: 0.7,
            minDropDistance: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRipple(dropDistance: 3, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rippleRadius, 18.0, accuracy: 0.001)
    }

    func testResolvedRippleHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MagnesiteDropRippleSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.36,
            rippleRadius: 16.0,
            opacity: 0.65,
            minDropDistance: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRipple(dropDistance: 2, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rippleRadius, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRipple(dropDistance: 2, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rippleRadius, 8.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRipple(dropDistance: 2, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rippleRadius, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRipple(dropDistance: 2, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rippleRadius, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("{broken".utf8), forKey: MagnesiteDropRipplePreferences.storageKey)
        XCTAssertEqual(preferences.load(), MagnesiteDropRippleSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":25,"rippleRadius":-10,"opacity":2.5,"minDropDistance":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MagnesiteDropRipplePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, MagnesiteDropRippleSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rippleRadius, MagnesiteDropRippleSettings.minRippleRadius)
        XCTAssertEqual(loaded.opacity, MagnesiteDropRippleSettings.maxOpacity)
        XCTAssertEqual(loaded.minDropDistance, MagnesiteDropRippleSettings.minAllowedDropDistance)
    }
}
