import XCTest
@testable import PuzzleGameCore

final class VeszelyiteHintRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: VeszelyiteHintRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "VeszelyiteHintRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = VeszelyiteHintRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), VeszelyiteHintRingSettings())

        let custom = VeszelyiteHintRingSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 0.9,
            strokeWidthPoints: 5.0,
            opacity: 0.9,
            minIdleSeconds: 7,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), VeszelyiteHintRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = VeszelyiteHintRingSettings(
            durationSeconds: .infinity,
            strokeWidthPoints: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 99
        )
        XCTAssertEqual(extreme.durationSeconds, VeszelyiteHintRingSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.strokeWidthPoints, VeszelyiteHintRingSettings.minStrokeWidthPoints)
        XCTAssertEqual(extreme.strokeWidthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, VeszelyiteHintRingSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, VeszelyiteHintRingSettings.maxAllowedIdleSeconds)

        let nanValues = VeszelyiteHintRingSettings(
            durationSeconds: .nan,
            strokeWidthPoints: .nan,
            opacity: .nan,
            minIdleSeconds: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, VeszelyiteHintRingSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.strokeWidthPoints, VeszelyiteHintRingSettings.defaultStrokeWidthPoints)
        XCTAssertEqual(nanValues.opacity, VeszelyiteHintRingSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, VeszelyiteHintRingSettings.minAllowedIdleSeconds)
    }

    func testResolvedRingWhenDisabledOffOrBelowThreshold() {
        let disabled = VeszelyiteHintRingSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedRing(idleSeconds: 6, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = VeszelyiteHintRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(idleSeconds: 6, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = VeszelyiteHintRingSettings(isEnabled: true, style: .delicate, minIdleSeconds: 8)
        let belowPlan = settings.resolvedRing(idleSeconds: 3, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotion() {
        let settings = VeszelyiteHintRingSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 0.72,
            strokeWidthPoints: 4.0,
            opacity: 0.84,
            minIdleSeconds: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(idleSeconds: 6, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .delicate)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.strokeWidthPoints, 0.0)
    }

    func testResolvedRingHandlesNonFiniteAndNegativeZeroScale() {
        let settings = VeszelyiteHintRingSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.54,
            strokeWidthPoints: 4.0,
            opacity: 0.78,
            minIdleSeconds: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(idleSeconds: 6, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.strokeWidthPoints, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRing(idleSeconds: 6, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.strokeWidthPoints, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRing(idleSeconds: 6, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.strokeWidthPoints, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(idleSeconds: 6, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.strokeWidthPoints, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: VeszelyiteHintRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), VeszelyiteHintRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":99,"strokeWidthPoints":-10,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: VeszelyiteHintRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, VeszelyiteHintRingSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.strokeWidthPoints, VeszelyiteHintRingSettings.minStrokeWidthPoints)
        XCTAssertEqual(loaded.opacity, VeszelyiteHintRingSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, VeszelyiteHintRingSettings.minAllowedIdleSeconds)
    }
}
