import XCTest
@testable import PuzzleGameCore

final class FluorapatiteHintGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: FluorapatiteHintGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "FluorapatiteHintGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = FluorapatiteHintGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), FluorapatiteHintGlowSettings())

        let custom = FluorapatiteHintGlowSettings(
            isEnabled: true,
            style: .luminous,
            durationSeconds: 0.95,
            spreadRadius: 20.0,
            opacity: 0.86,
            minIdleSeconds: 7,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), FluorapatiteHintGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = FluorapatiteHintGlowSettings(
            durationSeconds: .infinity,
            spreadRadius: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 99
        )
        XCTAssertEqual(extreme.durationSeconds, FluorapatiteHintGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadRadius, FluorapatiteHintGlowSettings.minSpreadRadius)
        XCTAssertEqual(extreme.spreadRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, FluorapatiteHintGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, FluorapatiteHintGlowSettings.maxAllowedIdleSeconds)

        let nanValues = FluorapatiteHintGlowSettings(
            durationSeconds: .nan,
            spreadRadius: .nan,
            opacity: .nan,
            minIdleSeconds: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, FluorapatiteHintGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadRadius, FluorapatiteHintGlowSettings.defaultSpreadRadius)
        XCTAssertEqual(nanValues.opacity, FluorapatiteHintGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, FluorapatiteHintGlowSettings.minAllowedIdleSeconds)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = FluorapatiteHintGlowSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedGlow(idleSeconds: 6, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = FluorapatiteHintGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(idleSeconds: 6, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = FluorapatiteHintGlowSettings(isEnabled: true, style: .soft, minIdleSeconds: 8)
        let belowPlan = settings.resolvedGlow(idleSeconds: 3, spreadScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = FluorapatiteHintGlowSettings(
            isEnabled: true,
            style: .luminous,
            durationSeconds: 0.72,
            spreadRadius: 16.0,
            opacity: 0.84,
            minIdleSeconds: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(idleSeconds: 6, spreadScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadRadius, 0.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = FluorapatiteHintGlowSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.56,
            spreadRadius: 12.0,
            opacity: 0.7,
            minIdleSeconds: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(idleSeconds: 6, spreadScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadRadius, 24.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(idleSeconds: 6, spreadScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.spreadRadius, 12.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(idleSeconds: 6, spreadScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadRadius, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(idleSeconds: 6, spreadScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadRadius, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: FluorapatiteHintGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), FluorapatiteHintGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":99,"spreadRadius":-10,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: FluorapatiteHintGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, FluorapatiteHintGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadRadius, FluorapatiteHintGlowSettings.minSpreadRadius)
        XCTAssertEqual(loaded.opacity, FluorapatiteHintGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, FluorapatiteHintGlowSettings.minAllowedIdleSeconds)
    }
}
