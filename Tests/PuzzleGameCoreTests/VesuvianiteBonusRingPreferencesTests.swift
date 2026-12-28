import XCTest
@testable import PuzzleGameCore

final class VesuvianiteBonusRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: VesuvianiteBonusRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "VesuvianiteBonusRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = VesuvianiteBonusRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), VesuvianiteBonusRingSettings())

        let custom = VesuvianiteBonusRingSettings(
            isEnabled: true,
            style: .double,
            durationSeconds: 0.85,
            ringRadius: 34.0,
            opacity: 0.9,
            minBonusTier: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), VesuvianiteBonusRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = VesuvianiteBonusRingSettings(
            durationSeconds: .infinity,
            ringRadius: -0.0,
            opacity: -.infinity,
            minBonusTier: 50
        )
        XCTAssertEqual(extreme.durationSeconds, VesuvianiteBonusRingSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.ringRadius, VesuvianiteBonusRingSettings.minRingRadius)
        XCTAssertEqual(extreme.ringRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, VesuvianiteBonusRingSettings.minOpacity)
        XCTAssertEqual(extreme.minBonusTier, VesuvianiteBonusRingSettings.maxAllowedBonusTier)

        let nanValues = VesuvianiteBonusRingSettings(
            durationSeconds: .nan,
            ringRadius: .nan,
            opacity: .nan,
            minBonusTier: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, VesuvianiteBonusRingSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.ringRadius, VesuvianiteBonusRingSettings.defaultRingRadius)
        XCTAssertEqual(nanValues.opacity, VesuvianiteBonusRingSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minBonusTier, VesuvianiteBonusRingSettings.minAllowedBonusTier)
    }

    func testResolvedRingWhenDisabledOffOrBelowThreshold() {
        let disabled = VesuvianiteBonusRingSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedRing(bonusTier: 2, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = VesuvianiteBonusRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(bonusTier: 2, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = VesuvianiteBonusRingSettings(isEnabled: true, style: .thin, minBonusTier: 4)
        let belowPlan = settings.resolvedRing(bonusTier: 2, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.ringRadius.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotion() {
        let settings = VesuvianiteBonusRingSettings(
            isEnabled: true,
            style: .double,
            durationSeconds: 0.75,
            ringRadius: 24.0,
            opacity: 0.8,
            minBonusTier: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(bonusTier: 3, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.ringRadius, 24.0, accuracy: 0.001)
    }

    func testResolvedRingHandlesNonFiniteAndNegativeZeroScale() {
        let settings = VesuvianiteBonusRingSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.5,
            ringRadius: 20.0,
            opacity: 0.78,
            minBonusTier: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(bonusTier: 2, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.ringRadius, 40.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRing(bonusTier: 2, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.ringRadius, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRing(bonusTier: 2, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.ringRadius, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(bonusTier: 2, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.ringRadius, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: VesuvianiteBonusRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), VesuvianiteBonusRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":40,"ringRadius":-8,"opacity":3,"minBonusTier":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: VesuvianiteBonusRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, VesuvianiteBonusRingSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.ringRadius, VesuvianiteBonusRingSettings.minRingRadius)
        XCTAssertEqual(loaded.opacity, VesuvianiteBonusRingSettings.maxOpacity)
        XCTAssertEqual(loaded.minBonusTier, VesuvianiteBonusRingSettings.minAllowedBonusTier)
    }
}
