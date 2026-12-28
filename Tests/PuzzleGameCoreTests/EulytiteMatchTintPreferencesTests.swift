import XCTest
@testable import PuzzleGameCore

final class EulytiteMatchTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: EulytiteMatchTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "EulytiteMatchTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = EulytiteMatchTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), EulytiteMatchTintSettings())

        let custom = EulytiteMatchTintSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 0.72,
            saturation: 0.9,
            opacity: 0.92,
            minMatchSize: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), EulytiteMatchTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = EulytiteMatchTintSettings(
            durationSeconds: .infinity,
            saturation: -0.0,
            opacity: -.infinity,
            minMatchSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, EulytiteMatchTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.saturation, EulytiteMatchTintSettings.minSaturation)
        XCTAssertEqual(extreme.saturation.sign, .plus)
        XCTAssertEqual(extreme.opacity, EulytiteMatchTintSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchSize, EulytiteMatchTintSettings.maxAllowedMatchSize)

        let nanValues = EulytiteMatchTintSettings(
            durationSeconds: .nan,
            saturation: .nan,
            opacity: .nan,
            minMatchSize: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, EulytiteMatchTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.saturation, EulytiteMatchTintSettings.defaultSaturation)
        XCTAssertEqual(nanValues.opacity, EulytiteMatchTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchSize, EulytiteMatchTintSettings.minAllowedMatchSize)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = EulytiteMatchTintSettings(isEnabled: false, style: .jewel)
        XCTAssertFalse(disabled.resolvedTint(matchSize: 4, saturationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = EulytiteMatchTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(matchSize: 4, saturationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = EulytiteMatchTintSettings(isEnabled: true, style: .pastel, minMatchSize: 5)
        let belowPlan = settings.resolvedTint(matchSize: 3, saturationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = EulytiteMatchTintSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 0.65,
            saturation: 0.8,
            opacity: 0.86,
            minMatchSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(matchSize: 4, saturationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .pastel)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.saturation, 0.0)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = EulytiteMatchTintSettings(
            isEnabled: true,
            style: .jewel,
            durationSeconds: 0.44,
            saturation: 0.4,
            opacity: 0.78,
            minMatchSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(matchSize: 4, saturationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.saturation, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(matchSize: 4, saturationScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.saturation, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(matchSize: 4, saturationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.saturation, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(matchSize: 4, saturationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.saturation, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: EulytiteMatchTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), EulytiteMatchTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"jewel","durationSeconds":99,"saturation":-1,"opacity":4,"minMatchSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: EulytiteMatchTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .jewel)
        XCTAssertEqual(loaded.durationSeconds, EulytiteMatchTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.saturation, EulytiteMatchTintSettings.minSaturation)
        XCTAssertEqual(loaded.opacity, EulytiteMatchTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchSize, EulytiteMatchTintSettings.minAllowedMatchSize)
    }
}
