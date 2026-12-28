import XCTest
@testable import PuzzleGameCore

final class KyanitePauseVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KyanitePauseVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KyanitePauseVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KyanitePauseVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KyanitePauseVeilSettings())

        let custom = KyanitePauseVeilSettings(
            isEnabled: true,
            style: .midnight,
            durationSeconds: 0.42,
            blurRadius: 18.0,
            opacity: 0.92,
            delayMilliseconds: 250,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KyanitePauseVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KyanitePauseVeilSettings(
            durationSeconds: .infinity,
            blurRadius: -0.0,
            opacity: -.infinity,
            delayMilliseconds: 5000
        )
        XCTAssertEqual(extreme.durationSeconds, KyanitePauseVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.blurRadius, KyanitePauseVeilSettings.minBlurRadius)
        XCTAssertEqual(extreme.blurRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, KyanitePauseVeilSettings.minOpacity)
        XCTAssertEqual(extreme.delayMilliseconds, KyanitePauseVeilSettings.maxAllowedDelayMilliseconds)

        let nanValues = KyanitePauseVeilSettings(
            durationSeconds: .nan,
            blurRadius: .nan,
            opacity: .nan,
            delayMilliseconds: -50
        )
        XCTAssertEqual(nanValues.durationSeconds, KyanitePauseVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.blurRadius, KyanitePauseVeilSettings.defaultBlurRadius)
        XCTAssertEqual(nanValues.opacity, KyanitePauseVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.delayMilliseconds, KyanitePauseVeilSettings.minAllowedDelayMilliseconds)
    }

    func testResolvedVeilWhenDisabledOffOrUnpaused() {
        let disabled = KyanitePauseVeilSettings(isEnabled: false, style: .slate)
        XCTAssertFalse(disabled.resolvedVeil(isPaused: true, blurScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = KyanitePauseVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(isPaused: true, blurScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = KyanitePauseVeilSettings(isEnabled: true, style: .frosted)
        let activePlayPlan = settings.resolvedVeil(isPaused: false, blurScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(activePlayPlan.isVisible)
        XCTAssertEqual(activePlayPlan.durationSeconds.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = KyanitePauseVeilSettings(
            isEnabled: true,
            style: .midnight,
            durationSeconds: 0.4,
            blurRadius: 16.0,
            opacity: 0.9,
            delayMilliseconds: 100,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(isPaused: true, blurScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .slate)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.blurRadius, 0.0)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = KyanitePauseVeilSettings(
            isEnabled: true,
            style: .frosted,
            durationSeconds: 0.24,
            blurRadius: 10.0,
            opacity: 0.84,
            delayMilliseconds: 120,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(isPaused: true, blurScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.blurRadius, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(isPaused: true, blurScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.blurRadius, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(isPaused: true, blurScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.blurRadius, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(isPaused: true, blurScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.blurRadius, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: KyanitePauseVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), KyanitePauseVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"slate","durationSeconds":99,"blurRadius":-3,"opacity":4,"delayMilliseconds":9999,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: KyanitePauseVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .slate)
        XCTAssertEqual(loaded.durationSeconds, KyanitePauseVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.blurRadius, KyanitePauseVeilSettings.minBlurRadius)
        XCTAssertEqual(loaded.opacity, KyanitePauseVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.delayMilliseconds, KyanitePauseVeilSettings.maxAllowedDelayMilliseconds)
    }
}
