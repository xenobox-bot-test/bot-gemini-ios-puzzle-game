import XCTest
@testable import PuzzleGameCore

final class VarisciteHintGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: VarisciteHintGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "VarisciteHintGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = VarisciteHintGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), VarisciteHintGlowSettings())

        let custom = VarisciteHintGlowSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.5,
            blurRadiusPoints: 18.0,
            opacity: 0.9,
            idleDelaySeconds: 12,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), VarisciteHintGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = VarisciteHintGlowSettings(
            durationSeconds: .infinity,
            blurRadiusPoints: -0.0,
            opacity: -.infinity,
            idleDelaySeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, VarisciteHintGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.blurRadiusPoints, VarisciteHintGlowSettings.minBlurRadiusPoints)
        XCTAssertEqual(extreme.blurRadiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, VarisciteHintGlowSettings.minOpacity)
        XCTAssertEqual(extreme.idleDelaySeconds, VarisciteHintGlowSettings.maxAllowedIdleDelaySeconds)

        let nanValues = VarisciteHintGlowSettings(
            durationSeconds: .nan,
            blurRadiusPoints: .nan,
            opacity: .nan,
            idleDelaySeconds: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, VarisciteHintGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.blurRadiusPoints, VarisciteHintGlowSettings.defaultBlurRadiusPoints)
        XCTAssertEqual(nanValues.opacity, VarisciteHintGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.idleDelaySeconds, VarisciteHintGlowSettings.minAllowedIdleDelaySeconds)
    }

    func testResolvedGlowWhenDisabledOffOrBelowDelay() {
        let disabled = VarisciteHintGlowSettings(isEnabled: false, style: .beacon)
        XCTAssertFalse(disabled.resolvedGlow(idleSeconds: 20, blurScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = VarisciteHintGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(idleSeconds: 20, blurScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = VarisciteHintGlowSettings(isEnabled: true, style: .soft, idleDelaySeconds: 8)
        let belowPlan = settings.resolvedGlow(idleSeconds: 4, blurScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = VarisciteHintGlowSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.2,
            blurRadiusPoints: 16.0,
            opacity: 0.85,
            idleDelaySeconds: 6,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(idleSeconds: 10, blurScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .outline)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.blurRadiusPoints, 0.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = VarisciteHintGlowSettings(
            isEnabled: true,
            style: .soft,
            durationSeconds: 1.0,
            blurRadiusPoints: 12.0,
            opacity: 0.8,
            idleDelaySeconds: 6,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(idleSeconds: 10, blurScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.blurRadiusPoints, 24.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(idleSeconds: 10, blurScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.blurRadiusPoints, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(idleSeconds: 10, blurScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.blurRadiusPoints, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: VarisciteHintGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), VarisciteHintGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"beacon","durationSeconds":99,"blurRadiusPoints":-5,"opacity":4,"idleDelaySeconds":-10,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: VarisciteHintGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .beacon)
        XCTAssertEqual(loaded.durationSeconds, VarisciteHintGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.blurRadiusPoints, VarisciteHintGlowSettings.minBlurRadiusPoints)
        XCTAssertEqual(loaded.opacity, VarisciteHintGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.idleDelaySeconds, VarisciteHintGlowSettings.minAllowedIdleDelaySeconds)
    }
}
