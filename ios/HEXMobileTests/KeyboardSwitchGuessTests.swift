import XCTest
@testable import HEX

@MainActor
final class KeyboardSwitchGuessTests: XCTestCase {
    private let field = UUID()

    /// Each successful switch survives a new keyboard instance. Rejected switches leave the saved layout alone.
    func testLastLayoutSurvivesReopening() throws {
        let suite = "KeyboardSwitchGuessTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = FullKeyboardSettings(defaults: defaults)
        settings.isEnabled = false
        let model = KeyboardViewModel()
        XCTAssertFalse(settings.switchLayouts)
        XCTAssertFalse(model.toggleLayout(settings: settings, fullAccess: true))
        XCTAssertFalse(model.showsFullKeyboard(settings: settings, fullAccess: true))
        settings.switchLayouts = true
        XCTAssertTrue(model.toggleLayout(settings: settings, fullAccess: true))
        XCTAssertTrue(model.showsFullKeyboard(settings: settings, fullAccess: true))
        let reopened = KeyboardViewModel()
        let saved = FullKeyboardSettings(defaults: try XCTUnwrap(UserDefaults(suiteName: suite)))
        XCTAssertTrue(saved.isEnabled)
        XCTAssertTrue(reopened.showsFullKeyboard(settings: saved, fullAccess: true))
        for phase in [KeyboardDictationState.starting, .recording, .transcribing] {
            model.configureFixture(snapshot: KeyboardSnapshot(state: phase, heartbeat: 100, expiresAt: 200), now: 100)
            XCTAssertFalse(model.toggleLayout(settings: settings, fullAccess: true))
            XCTAssertTrue(model.showsFullKeyboard(settings: settings, fullAccess: true))
        }
        XCTAssertTrue(reopened.toggleLayout(settings: saved, fullAccess: true))
        XCTAssertFalse(settings.isEnabled)
        XCTAssertFalse(KeyboardViewModel().showsFullKeyboard(settings: settings, fullAccess: true))
        model.configureFixture(snapshot: .offline, now: 100)
        XCTAssertFalse(model.showsFullKeyboard(settings: settings, fullAccess: true))
        XCTAssertTrue(model.showsFullKeyboard(settings: settings, fullAccess: false))
        XCTAssertFalse(model.toggleLayout(settings: settings, fullAccess: false))
        XCTAssertFalse(settings.isEnabled)
    }

    func testSameFieldAfterHidingIsASwitchBack() {
        let guess = KeyboardSwitchGuess(hiddenDocument: field, hiddenAt: 100, hostLeftAt: nil)
        XCTAssertTrue(guess.isSwitchBack(to: field))
    }

    func testAnotherFieldOrAnUnnamedOneIsNot() {
        let guess = KeyboardSwitchGuess(hiddenDocument: field, hiddenAt: 100, hostLeftAt: nil)
        XCTAssertFalse(guess.isSwitchBack(to: UUID()))
        XCTAssertFalse(guess.isSwitchBack(to: nil))
        XCTAssertFalse(KeyboardSwitchGuess().isSwitchBack(to: field))
    }

    func testTheAppLeavingAroundOrAfterTheHideIsNot() {
        let leftAfter = KeyboardSwitchGuess(hiddenDocument: field, hiddenAt: 100, hostLeftAt: 130)
        let leftJustBefore = KeyboardSwitchGuess(hiddenDocument: field, hiddenAt: 100, hostLeftAt: 99)
        let leftLongBefore = KeyboardSwitchGuess(hiddenDocument: field, hiddenAt: 100, hostLeftAt: 50)
        XCTAssertFalse(leftAfter.isSwitchBack(to: field))
        XCTAssertFalse(leftJustBefore.isSwitchBack(to: field))
        XCTAssertTrue(leftLongBefore.isSwitchBack(to: field))
    }

    func testStoreRoundTrips() throws {
        let suite = "KeyboardSwitchGuessTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = KeyboardSwitchGuessStore(defaults: defaults)
        store.keyboardHid(in: field, at: 100)
        XCTAssertTrue(store.guess.isSwitchBack(to: field))
        store.hostLeft(at: 101)
        XCTAssertFalse(store.guess.isSwitchBack(to: field))
    }

    func testAutoStartDefaultsToWhenSwitching() throws {
        let suite = "KeyboardSwitchGuessTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = FullKeyboardSettings(defaults: defaults)
        XCTAssertEqual(settings.dictationBarAutoStart, .whenSwitching)
        settings.dictationBarAutoStart = .always
        XCTAssertEqual(settings.dictationBarAutoStart, .always)
    }
}
