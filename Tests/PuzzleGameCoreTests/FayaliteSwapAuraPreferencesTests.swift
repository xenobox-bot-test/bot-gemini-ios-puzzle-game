import XCTest
@testable import PuzzleGameCore

final class FayaliteSwapAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: FayaliteSwapAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "FayaliteSwapAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = FayaliteSwapAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), FayaliteSwapAuraSettings())

        let custom = FayaliteSwapAuraSettings(
            isEnabled: true,
            style: .shimmer,
            durationSeconds: 0.65,
            spreadPoints: 24.0,
            opacity: 0.9,
            minSwapCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), FayaliteSwapAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = FayaliteSwapAuraSettings(
            durationSeconds: .infinity,
            spreadPoints: -0.0,
            opacity: -.infinity,
            minSwapCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, FayaliteSwapAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadPoints, FayaliteSwapAuraSettings.minSpreadPoints)
        XCTAssertEqual(extreme.spreadPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, FayaliteSwapAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minSwapCount, FayaliteSwapAuraSettings.maxAllowedSwapCount)

        let nanValues = FayaliteSwapAuraSettings(
            durationSeconds: .nan,
            spreadPoints: .nan,
            opacity: .nan,
            minSwapCount: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, FayaliteSwapAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadPoints, FayaliteSwapAuraSettings.defaultSpreadPoints)
        XCTAssertEqual(nanValues.opacity, FayaliteSwapAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minSwapCount, FayaliteSwapAuraSettings.minAllowedSwapCount)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = FayaliteSwapAuraSettings(isEnabled: false, style: .ember)
        XCTAssertFalse(disabled.resolvedAura(swapCount: 3, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = FayaliteSwapAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(swapCount: 3, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = FayaliteSwapAuraSettings(isEnabled: true, style: .dusk, minSwapCount: 5)
        let belowPlan = settings.resolvedAura(swapCount: 2, spreadScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = FayaliteSwapAuraSettings(
            isEnabled: true,
            style: .shimmer,
            durationSeconds: 0.5,
            spreadPoints: 20.0,
            opacity: 0.85,
            minSwapCount: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(swapCount: 2, spreadScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .dusk)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadPoints, 0.0)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = FayaliteSwapAuraSettings(
            isEnabled: true,
            style: .ember,
            durationSeconds: 0.34,
            spreadPoints: 16.0,
            opacity: 0.74,
            minSwapCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(swapCount: 2, spreadScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadPoints, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedAura(swapCount: 2, spreadScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.spreadPoints, 16.0, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(swapCount: 2, spreadScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadPoints, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(swapCount: 2, spreadScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadPoints, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: FayaliteSwapAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), FayaliteSwapAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ember","durationSeconds":99,"spreadPoints":-4,"opacity":4,"minSwapCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: FayaliteSwapAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ember)
        XCTAssertEqual(loaded.durationSeconds, FayaliteSwapAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadPoints, FayaliteSwapAuraSettings.minSpreadPoints)
        XCTAssertEqual(loaded.opacity, FayaliteSwapAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minSwapCount, FayaliteSwapAuraSettings.minAllowedSwapCount)
    }
}
