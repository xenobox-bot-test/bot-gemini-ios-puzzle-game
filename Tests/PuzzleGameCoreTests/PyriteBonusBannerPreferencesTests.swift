import XCTest
@testable import PuzzleGameCore

final class PyriteBonusBannerPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PyriteBonusBannerPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PyriteBonusBannerPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PyriteBonusBannerPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PyriteBonusBannerSettings())

        let custom = PyriteBonusBannerSettings(
            isEnabled: true,
            style: .ribbon,
            displayDurationSeconds: 2.2,
            slidePoints: 32.0,
            opacity: 0.85,
            minBonusPoints: 100,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PyriteBonusBannerSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PyriteBonusBannerSettings(
            displayDurationSeconds: .infinity,
            slidePoints: -0.0,
            opacity: -.infinity,
            minBonusPoints: 5000
        )
        XCTAssertEqual(extreme.displayDurationSeconds, PyriteBonusBannerSettings.maxDisplayDurationSeconds)
        XCTAssertEqual(extreme.slidePoints, 0.0)
        XCTAssertEqual(extreme.slidePoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, PyriteBonusBannerSettings.minOpacity)
        XCTAssertEqual(extreme.minBonusPoints, PyriteBonusBannerSettings.maxAllowedBonusPoints)

        let nanValues = PyriteBonusBannerSettings(
            displayDurationSeconds: .nan,
            slidePoints: .nan,
            opacity: .nan,
            minBonusPoints: -5
        )
        XCTAssertEqual(nanValues.displayDurationSeconds, PyriteBonusBannerSettings.defaultDisplayDurationSeconds)
        XCTAssertEqual(nanValues.slidePoints, PyriteBonusBannerSettings.defaultSlidePoints)
        XCTAssertEqual(nanValues.opacity, PyriteBonusBannerSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minBonusPoints, PyriteBonusBannerSettings.minAllowedBonusPoints)
    }

    func testResolvedBannerWhenDisabledOffOrBelowThreshold() {
        let disabled = PyriteBonusBannerSettings(isEnabled: false, style: .toast)
        XCTAssertFalse(disabled.resolvedBanner(bonusPoints: 200, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PyriteBonusBannerSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBanner(bonusPoints: 200, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PyriteBonusBannerSettings(isEnabled: true, style: .pill, minBonusPoints: 80)
        let belowPlan = settings.resolvedBanner(bonusPoints: 50, durationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.displayDurationSeconds.sign, .plus)
    }

    func testResolvedBannerAdaptsToReduceMotion() {
        let settings = PyriteBonusBannerSettings(
            isEnabled: true,
            style: .ribbon,
            displayDurationSeconds: 1.8,
            slidePoints: 30.0,
            opacity: 0.9,
            minBonusPoints: 50,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBanner(bonusPoints: 100, durationScale: 1.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .pill)
        XCTAssertEqual(plan.slidePoints, 0.0)
        XCTAssertEqual(plan.displayDurationSeconds, 1.8, accuracy: 0.001)
    }

    func testResolvedBannerHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PyriteBonusBannerSettings(
            isEnabled: true,
            style: .toast,
            displayDurationSeconds: 2.0,
            slidePoints: 20.0,
            opacity: 0.9,
            minBonusPoints: 50,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBanner(bonusPoints: 100, durationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.displayDurationSeconds, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBanner(bonusPoints: 100, durationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.displayDurationSeconds, 2.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBanner(bonusPoints: 100, durationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.displayDurationSeconds, 1.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: PyriteBonusBannerPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PyriteBonusBannerSettings())

        let outOfRange = #"{"isEnabled":true,"style":"toast","displayDurationSeconds":99,"slidePoints":-10,"opacity":2,"minBonusPoints":-50,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PyriteBonusBannerPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .toast)
        XCTAssertEqual(loaded.displayDurationSeconds, PyriteBonusBannerSettings.maxDisplayDurationSeconds)
        XCTAssertEqual(loaded.slidePoints, PyriteBonusBannerSettings.minSlidePoints)
        XCTAssertEqual(loaded.opacity, PyriteBonusBannerSettings.maxOpacity)
        XCTAssertEqual(loaded.minBonusPoints, PyriteBonusBannerSettings.minAllowedBonusPoints)
    }
}
