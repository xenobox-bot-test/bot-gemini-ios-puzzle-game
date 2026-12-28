import XCTest
@testable import PuzzleGameCore

final class MuscoviteHintGlintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MuscoviteHintGlintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MuscoviteHintGlintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MuscoviteHintGlintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MuscoviteHintGlintSettings())

        let custom = MuscoviteHintGlintSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 1.25,
            glintWidth: 0.48,
            opacity: 0.88,
            minIdleSeconds: 10,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MuscoviteHintGlintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MuscoviteHintGlintSettings(
            durationSeconds: .infinity,
            glintWidth: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, MuscoviteHintGlintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glintWidth, MuscoviteHintGlintSettings.minGlintWidth)
        XCTAssertEqual(extreme.glintWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, MuscoviteHintGlintSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, MuscoviteHintGlintSettings.maxAllowedIdleSeconds)

        let nanValues = MuscoviteHintGlintSettings(
            durationSeconds: .nan,
            glintWidth: .nan,
            opacity: .nan,
            minIdleSeconds: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, MuscoviteHintGlintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glintWidth, MuscoviteHintGlintSettings.defaultGlintWidth)
        XCTAssertEqual(nanValues.opacity, MuscoviteHintGlintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, MuscoviteHintGlintSettings.minAllowedIdleSeconds)
    }

    func testResolvedGlintWhenDisabledOffOrBelowThreshold() {
        let disabled = MuscoviteHintGlintSettings(isEnabled: false, style: .glint)
        XCTAssertFalse(disabled.resolvedGlint(idleSeconds: 10, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MuscoviteHintGlintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlint(idleSeconds: 10, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MuscoviteHintGlintSettings(isEnabled: true, style: .pearl, minIdleSeconds: 8)
        let belowPlan = settings.resolvedGlint(idleSeconds: 3, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glintWidth.sign, .plus)
    }

    func testResolvedGlintAdaptsToReduceMotion() {
        let settings = MuscoviteHintGlintSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 1.5,
            glintWidth: 0.4,
            opacity: 0.8,
            minIdleSeconds: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlint(idleSeconds: 6, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .pearl)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glintWidth, 0.4, accuracy: 0.001)
    }

    func testResolvedGlintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MuscoviteHintGlintSettings(
            isEnabled: true,
            style: .glint,
            durationSeconds: 0.72,
            glintWidth: 0.4,
            opacity: 0.76,
            minIdleSeconds: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlint(idleSeconds: 5, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glintWidth, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlint(idleSeconds: 5, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glintWidth, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedGlint(idleSeconds: 5, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glintWidth, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlint(idleSeconds: 5, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glintWidth, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: MuscoviteHintGlintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MuscoviteHintGlintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glint","durationSeconds":40,"glintWidth":-2,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MuscoviteHintGlintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glint)
        XCTAssertEqual(loaded.durationSeconds, MuscoviteHintGlintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glintWidth, MuscoviteHintGlintSettings.minGlintWidth)
        XCTAssertEqual(loaded.opacity, MuscoviteHintGlintSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, MuscoviteHintGlintSettings.minAllowedIdleSeconds)
    }
}
