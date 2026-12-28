import XCTest
@testable import PuzzleGameCore

final class CorundumLevelBadgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CorundumLevelBadgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CorundumLevelBadgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CorundumLevelBadgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CorundumLevelBadgeSettings())

        let custom = CorundumLevelBadgeSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 1.2,
            badgeScale: 1.35,
            opacity: 0.95,
            minLevelStep: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CorundumLevelBadgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CorundumLevelBadgeSettings(
            durationSeconds: .infinity,
            badgeScale: -0.0,
            opacity: -.infinity,
            minLevelStep: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CorundumLevelBadgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.badgeScale, CorundumLevelBadgeSettings.minBadgeScale)
        XCTAssertEqual(extreme.badgeScale.sign, .plus)
        XCTAssertEqual(extreme.opacity, CorundumLevelBadgeSettings.minOpacity)
        XCTAssertEqual(extreme.minLevelStep, CorundumLevelBadgeSettings.maxAllowedLevelStep)

        let nanValues = CorundumLevelBadgeSettings(
            durationSeconds: .nan,
            badgeScale: .nan,
            opacity: .nan,
            minLevelStep: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CorundumLevelBadgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.badgeScale, CorundumLevelBadgeSettings.defaultBadgeScale)
        XCTAssertEqual(nanValues.opacity, CorundumLevelBadgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minLevelStep, CorundumLevelBadgeSettings.minAllowedLevelStep)
    }

    func testResolvedBadgeWhenDisabledOffOrBelowThreshold() {
        let disabled = CorundumLevelBadgeSettings(isEnabled: false, style: .shine)
        XCTAssertFalse(disabled.resolvedBadge(levelStep: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CorundumLevelBadgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBadge(levelStep: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CorundumLevelBadgeSettings(isEnabled: true, style: .staticBadge, minLevelStep: 5)
        let belowPlan = settings.resolvedBadge(levelStep: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBadgeAdaptsToReduceMotion() {
        let settings = CorundumLevelBadgeSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 1.5,
            badgeScale: 1.5,
            opacity: 0.9,
            minLevelStep: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBadge(levelStep: 3, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .staticBadge)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.badgeScale, 1.0)
    }

    func testResolvedBadgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CorundumLevelBadgeSettings(
            isEnabled: true,
            style: .shine,
            durationSeconds: 0.65,
            badgeScale: 1.2,
            opacity: 0.92,
            minLevelStep: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBadge(levelStep: 2, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.badgeScale, 1.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedBadge(levelStep: 2, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.badgeScale, 1.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBadge(levelStep: 2, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.badgeScale, 1.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBadge(levelStep: 2, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.badgeScale, 1.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid".utf8), forKey: CorundumLevelBadgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), CorundumLevelBadgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"shine","durationSeconds":60,"badgeScale":0.5,"opacity":4,"minLevelStep":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CorundumLevelBadgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .shine)
        XCTAssertEqual(loaded.durationSeconds, CorundumLevelBadgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.badgeScale, CorundumLevelBadgeSettings.minBadgeScale)
        XCTAssertEqual(loaded.opacity, CorundumLevelBadgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minLevelStep, CorundumLevelBadgeSettings.minAllowedLevelStep)
    }
}
