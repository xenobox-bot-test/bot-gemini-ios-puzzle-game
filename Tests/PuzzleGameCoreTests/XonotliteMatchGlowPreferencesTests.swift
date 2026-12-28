import XCTest
@testable import PuzzleGameCore

final class XonotliteMatchGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: XonotliteMatchGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "XonotliteMatchGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = XonotliteMatchGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), XonotliteMatchGlowSettings())

        let custom = XonotliteMatchGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.9,
            glowRadius: 24.0,
            opacity: 0.9,
            minMatchSize: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), XonotliteMatchGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = XonotliteMatchGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minMatchSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, XonotliteMatchGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, XonotliteMatchGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, XonotliteMatchGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchSize, XonotliteMatchGlowSettings.maxAllowedMatchSize)

        let nanValues = XonotliteMatchGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minMatchSize: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, XonotliteMatchGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, XonotliteMatchGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, XonotliteMatchGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchSize, XonotliteMatchGlowSettings.minAllowedMatchSize)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = XonotliteMatchGlowSettings(isEnabled: false, style: .satin)
        XCTAssertFalse(disabled.resolvedGlow(matchSize: 4, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = XonotliteMatchGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(matchSize: 4, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = XonotliteMatchGlowSettings(isEnabled: true, style: .soft, minMatchSize: 5)
        let belowPlan = settings.resolvedGlow(matchSize: 3, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = XonotliteMatchGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.72,
            glowRadius: 20.0,
            opacity: 0.84,
            minMatchSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(matchSize: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 0.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = XonotliteMatchGlowSettings(
            isEnabled: true,
            style: .satin,
            durationSeconds: 0.5,
            glowRadius: 16.0,
            opacity: 0.76,
            minMatchSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(matchSize: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(matchSize: 4, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 16.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(matchSize: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(matchSize: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: XonotliteMatchGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), XonotliteMatchGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"satin","durationSeconds":99,"glowRadius":-10,"opacity":4,"minMatchSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: XonotliteMatchGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .satin)
        XCTAssertEqual(loaded.durationSeconds, XonotliteMatchGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, XonotliteMatchGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, XonotliteMatchGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchSize, XonotliteMatchGlowSettings.minAllowedMatchSize)
    }
}
