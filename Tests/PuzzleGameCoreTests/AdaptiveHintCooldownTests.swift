import Foundation
import XCTest
@testable import PuzzleGameCore

final class AdaptiveHintCooldownTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.adaptive.hint.cooldown.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testConsumeEscalationDecayAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.adaptive_hint_cooldown.v1"
        let store = UserDefaultsAdaptiveHintCooldownStore(userDefaults: defaults, key: key)
        let controller = AdaptiveHintCooldownController(store: store)
        let start = Date(timeIntervalSince1970: 1000)

        XCTAssertTrue(controller.consumeHint(at: start))
        XCTAssertEqual(controller.snapshot.consecutiveHintsUsed, 1)
        XCTAssertEqual(controller.snapshot.currentCooldownSeconds, 25)
        XCTAssertFalse(controller.consumeHint(at: start.addingTimeInterval(10)))
        XCTAssertEqual(controller.lastError, .cooldownActive)

        XCTAssertTrue(controller.consumeHint(at: start.addingTimeInterval(25)))
        XCTAssertEqual(controller.snapshot.consecutiveHintsUsed, 2)
        XCTAssertEqual(controller.snapshot.currentCooldownSeconds, 35)

        XCTAssertTrue(controller.recordIndependentMove())
        XCTAssertEqual(controller.snapshot.consecutiveHintsUsed, 1)

        let reloaded = AdaptiveHintCooldownController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        XCTAssertTrue(reloaded.updateConfiguration(baseCooldownSeconds: 10, maxCooldownSeconds: 60, penaltyStepSeconds: 5))
        XCTAssertEqual(reloaded.snapshot.currentCooldownSeconds, 15)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, AdaptiveHintCooldownSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationOverflowAndCorruptedDataProtection() throws {
        let defaults = makeIsolatedDefaults()
        let key = "test.adaptive_hint_cooldown.corrupt.v1"
        let broken = Data("bad".utf8)
        defaults.set(broken, forKey: key)

        let store = UserDefaultsAdaptiveHintCooldownStore(userDefaults: defaults, key: key)
        let controller = AdaptiveHintCooldownController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.consumeHint())
        XCTAssertFalse(controller.recordIndependentMove())
        XCTAssertFalse(controller.updateConfiguration(baseCooldownSeconds: 10, maxCooldownSeconds: 60, penaltyStepSeconds: 5))
        XCTAssertEqual(defaults.data(forKey: key), broken)

        let invalidPayload = Data(#"{"baseCooldownSeconds":1,"maxCooldownSeconds":120,"penaltyStepSeconds":10,"consecutiveHintsUsed":0}"#.utf8)
        defaults.set(invalidPayload, forKey: key)
        let invalidController = AdaptiveHintCooldownController(store: store)
        XCTAssertEqual(invalidController.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), invalidPayload)

        let overflowStore = InMemoryAdaptiveHintCooldownStore(
            initialSnapshot: AdaptiveHintCooldownSnapshot(
                baseCooldownSeconds: 15,
                maxCooldownSeconds: 120,
                penaltyStepSeconds: 10,
                consecutiveHintsUsed: Int.max,
                lastHintUsedAt: nil
            )
        )
        let overflowController = AdaptiveHintCooldownController(store: overflowStore)
        XCTAssertEqual(overflowController.snapshot.currentCooldownSeconds, 120)
        XCTAssertFalse(overflowController.consumeHint(at: Date(timeIntervalSince1970: 2000)))
        XCTAssertEqual(overflowController.lastError, .overflow)
        overflowController.reset()
        XCTAssertFalse(overflowController.updateConfiguration(baseCooldownSeconds: 50, maxCooldownSeconds: 30, penaltyStepSeconds: 10))
        XCTAssertEqual(overflowController.lastError, .invalidConfiguration)
    }

    func testNoOpActionsSkipSaveAndPreserveLastError() {
        final class CountingStore: AdaptiveHintCooldownStore {
            var stored: AdaptiveHintCooldownSnapshot?
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> AdaptiveHintCooldownSnapshot? {
                stored
            }

            func save(_ snapshot: AdaptiveHintCooldownSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                saveError = nil
            }
        }

        let store = CountingStore()
        let controller = AdaptiveHintCooldownController(store: store)
        XCTAssertFalse(controller.recordIndependentMove())
        XCTAssertFalse(controller.updateConfiguration(baseCooldownSeconds: 15, maxCooldownSeconds: 120, penaltyStepSeconds: 10))
        XCTAssertEqual(store.saveCalls, 0)

        store.saveError = AdaptiveHintCooldownError.saveFailed
        XCTAssertFalse(controller.consumeHint(at: Date(timeIntervalSince1970: 100)))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = nil
        XCTAssertFalse(controller.recordIndependentMove())
        XCTAssertFalse(controller.updateConfiguration(baseCooldownSeconds: 15, maxCooldownSeconds: 120, penaltyStepSeconds: 10))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.consumeHint(at: Date(timeIntervalSince1970: 100)))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        let now = Date(timeIntervalSince1970: 500)
        let ready = AdaptiveHintCooldownCardView(snapshot: AdaptiveHintCooldownSnapshot(), referenceDate: now)
        XCTAssertEqual(ready.visualState, .ready)
        _ = ready.body

        let cooling = AdaptiveHintCooldownCardView(
            snapshot: AdaptiveHintCooldownSnapshot(consecutiveHintsUsed: 1, lastHintUsedAt: now),
            referenceDate: now.addingTimeInterval(5)
        )
        XCTAssertEqual(cooling.visualState, .coolingDown)
        XCTAssertEqual(cooling.remaining, 20)
        _ = cooling.body

        let banner = AdaptiveHintCooldownErrorBannerView(error: .cooldownActive, onReset: {})
        _ = banner.body
    }
    #endif
}
