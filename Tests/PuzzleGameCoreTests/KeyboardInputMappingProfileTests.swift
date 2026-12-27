import XCTest
@testable import PuzzleGameCore

@MainActor
final class KeyboardInputMappingProfileTests: XCTestCase {
    func testPresetsCustomRemappingAndPersistenceRoundTrip() throws {
        let suiteName = "KeyboardInputMappingProfileTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsKeyboardInputMappingStore(userDefaults: defaults)
        let controller = KeyboardInputMappingController(store: store)

        XCTAssertEqual(controller.snapshot.preset, .arrows)
        XCTAssertEqual(controller.resolveAction(forKey: " ArrowUp "), .moveUp)

        XCTAssertTrue(controller.applyPreset(.wasd))
        XCTAssertEqual(controller.resolveAction(forKey: "W"), .moveUp)
        XCTAssertEqual(controller.resolveAction(forKey: "d"), .moveRight)

        XCTAssertTrue(controller.setKey("SPACE", for: .pause))
        XCTAssertEqual(controller.snapshot.preset, .custom)
        XCTAssertEqual(controller.resolveAction(forKey: "space"), .pause)

        let reloaded = KeyboardInputMappingController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertNil(reloaded.lastError)
    }

    func testConflictValidationInvalidKeysAndNoOpSaveGuard() {
        let store = InMemoryKeyboardInputMappingStore()
        let controller = KeyboardInputMappingController(store: store)

        XCTAssertTrue(controller.applyPreset(.arrows))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.setKey("", for: .undo))
        XCTAssertEqual(controller.lastError, .invalidKey)
        XCTAssertFalse(controller.setKey("ctrl+z", for: .undo))
        XCTAssertEqual(controller.lastError, .invalidKey)

        XCTAssertFalse(controller.setKey("r", for: .undo))
        XCTAssertEqual(controller.lastError, .duplicateBinding(existingAction: .restart))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setKey("u", for: .undo))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.setKey("u", for: .undo))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testCorruptedDataBlocksMutationsUntilReset() throws {
        let suiteName = "KeyboardInputMappingCorruptedTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.keyboardInputMappingProfile.v1"
        defaults.set(Data("broken-json".utf8), forKey: key)

        let store = UserDefaultsKeyboardInputMappingStore(userDefaults: defaults, key: key)
        let controller = KeyboardInputMappingController(store: store)

        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.applyPreset(.vim))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setKey("x", for: .undo))
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertTrue(controller.reset())
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.applyPreset(.vim))
        XCTAssertEqual(controller.resolveAction(forKey: "k"), .moveUp)
    }

    func testUserDefaultsRejectsDuplicateBindingsAsCorrupted() throws {
        let suiteName = "KeyboardInputMappingDuplicateTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.keyboardInputMappingProfile.v1"
        var bindings = KeyboardBindingPreset.arrows.defaultBindings
        bindings[.undo] = bindings[.restart]
        let invalidSnapshot = KeyboardInputMappingSnapshot(preset: .custom, bindings: bindings)
        defaults.set(try JSONEncoder().encode(invalidSnapshot), forKey: key)

        let store = UserDefaultsKeyboardInputMappingStore(userDefaults: defaults, key: key)
        let controller = KeyboardInputMappingController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
    }
}
