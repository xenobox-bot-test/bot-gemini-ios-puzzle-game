import XCTest
@testable import PuzzleGameCore

final class AlexandriteMatchRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AlexandriteMatchRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AlexandriteMatchRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AlexandriteMatchRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AlexandriteMatchRingSettings())

        let custom = AlexandriteMatchRingSettings(
            isEnabled: true,
            style: .doubleRing,
            thicknessPoints: 4.5,
            expansionRatio: 1.65,
            durationMs: 320.0,
            opacity: 0.85,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AlexandriteMatchRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AlexandriteMatchRingSettings(
            thicknessPoints: .infinity,
            expansionRatio: -.infinity,
            durationMs: -0.0,
            opacity: .infinity
        )
        XCTAssertEqual(extreme.thicknessPoints, AlexandriteMatchRingSettings.maxThicknessPoints)
        XCTAssertEqual(extreme.expansionRatio, AlexandriteMatchRingSettings.minExpansionRatio)
        XCTAssertEqual(extreme.durationMs, AlexandriteMatchRingSettings.minDurationMs)
        XCTAssertEqual(extreme.durationMs.sign, .plus)
        XCTAssertEqual(extreme.opacity, AlexandriteMatchRingSettings.maxOpacity)

        let nanValues = AlexandriteMatchRingSettings(
            thicknessPoints: .nan,
            expansionRatio: .nan,
            durationMs: .nan,
            opacity: .nan
        )
        XCTAssertEqual(nanValues.thicknessPoints, AlexandriteMatchRingSettings.defaultThicknessPoints)
        XCTAssertEqual(nanValues.expansionRatio, AlexandriteMatchRingSettings.defaultExpansionRatio)
        XCTAssertEqual(nanValues.durationMs, AlexandriteMatchRingSettings.defaultDurationMs)
        XCTAssertEqual(nanValues.opacity, AlexandriteMatchRingSettings.defaultOpacity)
    }

    func testResolvedRingWhenDisabledOffOrEmptyMatch() {
        let disabled = AlexandriteMatchRingSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedRing(matchSize: 3, deviceScale: 2.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AlexandriteMatchRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(matchSize: 3, deviceScale: 2.0, isReduceMotionEnabled: false).isVisible)

        let emptyPlan = AlexandriteMatchRingSettings().resolvedRing(matchSize: 0, deviceScale: 2.0, isReduceMotionEnabled: false)
        XCTAssertFalse(emptyPlan.isVisible)
        XCTAssertEqual(emptyPlan.durationMs.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotionAndDeviceScale() {
        let settings = AlexandriteMatchRingSettings(
            isEnabled: true,
            style: .doubleRing,
            thicknessPoints: 2.33,
            expansionRatio: 1.5,
            durationMs: 360.0,
            opacity: 0.9,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(matchSize: 4, deviceScale: 2.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.thicknessPoints, 2.5, accuracy: 0.001)
        XCTAssertEqual(plan.expansionRatio, 1.0)
        XCTAssertEqual(plan.durationMs, 150.0)
        XCTAssertEqual(plan.opacity, 0.5)
    }

    func testResolvedRingHandlesInfiniteAndNegativeZeroDeviceScale() {
        let settings = AlexandriteMatchRingSettings(
            isEnabled: true,
            style: .glow,
            thicknessPoints: 2.1,
            expansionRatio: 1.5,
            durationMs: 240.0,
            opacity: 0.8,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(matchSize: 5, deviceScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.thicknessPoints, 2.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.expansionRatio, 1.74, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(matchSize: 3, deviceScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.thicknessPoints, 2.0, accuracy: 0.001)
        XCTAssertEqual(negZeroPlan.expansionRatio, 1.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: AlexandriteMatchRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AlexandriteMatchRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","thicknessPoints":999,"expansionRatio":0.1,"durationMs":9999,"opacity":-5,"respectsReduceMotion":true}"#
        defaults.set(Data(outOfRange.utf8), forKey: AlexandriteMatchRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.thicknessPoints, AlexandriteMatchRingSettings.maxThicknessPoints)
        XCTAssertEqual(loaded.expansionRatio, AlexandriteMatchRingSettings.minExpansionRatio)
        XCTAssertEqual(loaded.durationMs, AlexandriteMatchRingSettings.maxDurationMs)
        XCTAssertEqual(loaded.opacity, AlexandriteMatchRingSettings.minOpacity)
    }
}
