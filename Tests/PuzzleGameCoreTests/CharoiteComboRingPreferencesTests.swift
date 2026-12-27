import XCTest
@testable import PuzzleGameCore

final class CharoiteComboRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CharoiteComboRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CharoiteComboRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CharoiteComboRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CharoiteComboRingSettings())

        let custom = CharoiteComboRingSettings(
            isEnabled: true,
            style: .doubleBand,
            durationSeconds: 1.0,
            strokePoints: 5.5,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CharoiteComboRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CharoiteComboRingSettings(
            durationSeconds: .infinity,
            strokePoints: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CharoiteComboRingSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.strokePoints, CharoiteComboRingSettings.minStrokePoints)
        XCTAssertEqual(extreme.strokePoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, CharoiteComboRingSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CharoiteComboRingSettings.maxAllowedComboCount)

        let nanValues = CharoiteComboRingSettings(
            durationSeconds: .nan,
            strokePoints: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CharoiteComboRingSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.strokePoints, CharoiteComboRingSettings.defaultStrokePoints)
        XCTAssertEqual(nanValues.opacity, CharoiteComboRingSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CharoiteComboRingSettings.minAllowedComboCount)
    }

    func testResolvedRingWhenDisabledOffOrBelowThreshold() {
        let disabled = CharoiteComboRingSettings(isEnabled: false, style: .radiant)
        XCTAssertFalse(disabled.resolvedRing(comboCount: 5, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CharoiteComboRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(comboCount: 5, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CharoiteComboRingSettings(isEnabled: true, style: .thin, minComboCount: 3)
        let belowPlan = settings.resolvedRing(comboCount: 1, durationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotion() {
        let settings = CharoiteComboRingSettings(
            isEnabled: true,
            style: .doubleBand,
            durationSeconds: 0.8,
            strokePoints: 4.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(comboCount: 4, durationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.strokePoints, 4.5, accuracy: 0.001)
    }

    func testResolvedRingHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CharoiteComboRingSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.6,
            strokePoints: 3.5,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(comboCount: 4, durationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.durationSeconds, 1.2, accuracy: 0.001)

        let nanPlan = settings.resolvedRing(comboCount: 4, durationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.durationSeconds, 0.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(comboCount: 4, durationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.durationSeconds, 0.3, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: CharoiteComboRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CharoiteComboRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"radiant","durationSeconds":99,"strokePoints":-5,"opacity":4,"minComboCount":-8,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CharoiteComboRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .radiant)
        XCTAssertEqual(loaded.durationSeconds, CharoiteComboRingSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.strokePoints, CharoiteComboRingSettings.minStrokePoints)
        XCTAssertEqual(loaded.opacity, CharoiteComboRingSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CharoiteComboRingSettings.minAllowedComboCount)
    }
}
