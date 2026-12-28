import XCTest
@testable import PuzzleGameCore

final class KornerupineMatchRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KornerupineMatchRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KornerupineMatchRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KornerupineMatchRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KornerupineMatchRingSettings())

        let custom = KornerupineMatchRingSettings(
            isEnabled: true,
            style: .doubleRing,
            durationSeconds: 0.9,
            ringWidthPoints: 6.0,
            opacity: 0.92,
            minMatchSize: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KornerupineMatchRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KornerupineMatchRingSettings(
            durationSeconds: .infinity,
            ringWidthPoints: -0.0,
            opacity: -.infinity,
            minMatchSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, KornerupineMatchRingSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.ringWidthPoints, KornerupineMatchRingSettings.minRingWidthPoints)
        XCTAssertEqual(extreme.ringWidthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, KornerupineMatchRingSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchSize, KornerupineMatchRingSettings.maxAllowedMatchSize)

        let nanValues = KornerupineMatchRingSettings(
            durationSeconds: .nan,
            ringWidthPoints: .nan,
            opacity: .nan,
            minMatchSize: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, KornerupineMatchRingSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.ringWidthPoints, KornerupineMatchRingSettings.defaultRingWidthPoints)
        XCTAssertEqual(nanValues.opacity, KornerupineMatchRingSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchSize, KornerupineMatchRingSettings.minAllowedMatchSize)
    }

    func testResolvedRingWhenDisabledOffOrBelowThreshold() {
        let disabled = KornerupineMatchRingSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedRing(matchSize: 4, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = KornerupineMatchRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(matchSize: 4, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = KornerupineMatchRingSettings(isEnabled: true, style: .thin, minMatchSize: 5)
        let belowPlan = settings.resolvedRing(matchSize: 3, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotion() {
        let settings = KornerupineMatchRingSettings(
            isEnabled: true,
            style: .doubleRing,
            durationSeconds: 0.72,
            ringWidthPoints: 5.0,
            opacity: 0.86,
            minMatchSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(matchSize: 4, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.ringWidthPoints, 0.0)
    }

    func testResolvedRingHandlesNonFiniteAndNegativeZeroScale() {
        let settings = KornerupineMatchRingSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.5,
            ringWidthPoints: 4.0,
            opacity: 0.8,
            minMatchSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(matchSize: 4, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.ringWidthPoints, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRing(matchSize: 4, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.ringWidthPoints, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRing(matchSize: 4, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.ringWidthPoints, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(matchSize: 4, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.ringWidthPoints, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: KornerupineMatchRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), KornerupineMatchRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":99,"ringWidthPoints":-10,"opacity":4,"minMatchSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: KornerupineMatchRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, KornerupineMatchRingSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.ringWidthPoints, KornerupineMatchRingSettings.minRingWidthPoints)
        XCTAssertEqual(loaded.opacity, KornerupineMatchRingSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchSize, KornerupineMatchRingSettings.minAllowedMatchSize)
    }
}
