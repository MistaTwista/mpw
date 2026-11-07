import XCTest

final class SmokeTests: XCTestCase {
    /// Launches the app with an empty config folder and unlocks it with the reference vector.
    @MainActor
    private func launchAndUnlock() -> XCUIApplication {
        let app = XCUIApplication()
        let configDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        app.launchEnvironment["MPW_CONFIG_DIR"] = configDir.path
        app.launch()

        let name = app.textFields["fullName"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Robert Lee Mitchell")
        let password = app.secureTextFields["masterPassword"]
        password.tap()
        password.typeText("banana colored duckling")
        app.buttons["unlock"].tap()
        return app
    }

    @MainActor
    private func search(_ app: XCUIApplication, for text: String) {
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText(text)
    }

    /// Unlock with the reference vector and read the password of a site that is not saved.
    @MainActor
    func testUnlockAndGeneratePassword() throws {
        let app = launchAndUnlock()
        search(app, for: "masterpasswordapp.com")
        app.buttons["oneOff"].tap()
        app.buttons["show"].tap()

        XCTAssertTrue(app.staticTexts["Jejr5[RepuSosp"].waitForExistence(timeout: 5))
    }

    /// Launches the app with a config.json that already has `FULL_NAME`; returns the app and the file.
    @MainActor
    private func launch(savedName: String) throws -> (XCUIApplication, URL) {
        let configDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: configDir, withIntermediateDirectories: true)
        let configFile = configDir.appendingPathComponent("config.json")
        let config = try JSONSerialization.data(withJSONObject: ["FULL_NAME": savedName, "sites": []])
        try config.write(to: configFile)

        let app = XCUIApplication()
        app.launchEnvironment["MPW_CONFIG_DIR"] = configDir.path
        app.launch()
        return (app, configFile)
    }

    /// A saved name is collapsed and not shown, but still used to unlock.
    @MainActor
    func testSavedNameIsCollapsed() throws {
        let (app, _) = try launch(savedName: "Robert Lee Mitchell")

        XCTAssertTrue(app.buttons["changeName"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.textFields["fullName"].exists)
        XCTAssertFalse(app.staticTexts["Robert Lee Mitchell"].exists)

        let password = app.secureTextFields["masterPassword"]
        password.tap()
        password.typeText("banana colored duckling")
        app.buttons["unlock"].tap()
        search(app, for: "masterpasswordapp.com")
        app.buttons["oneOff"].tap()
        app.buttons["show"].tap()
        XCTAssertTrue(app.staticTexts["Jejr5[RepuSosp"].waitForExistence(timeout: 5))
    }

    /// Replacing the remembered name and unlocking saves the new name to config.json.
    @MainActor
    func testChangedNameIsRemembered() throws {
        let (app, configFile) = try launch(savedName: "Old Name")

        let changeName = app.buttons["changeName"]
        XCTAssertTrue(changeName.waitForExistence(timeout: 10))
        changeName.tap()
        let name = app.textFields["fullName"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertEqual(name.value as? String, "Old Name")
        name.tap()
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "Old Name".count))
        name.typeText("Robert Lee Mitchell")
        XCTAssertTrue(app.switches["rememberName"].exists, "offer to remember a changed name")
        let password = app.secureTextFields["masterPassword"]
        password.tap()
        password.typeText("banana colored duckling")
        app.buttons["unlock"].tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 10))

        let saved = try JSONSerialization.jsonObject(with: Data(contentsOf: configFile)) as? [String: Any]
        XCTAssertEqual(saved?["FULL_NAME"] as? String, "Robert Lee Mitchell")
    }

    /// Add a site, open it, then edit its counter: the shown password follows the edit.
    @MainActor
    func testPasswordFollowsEdit() throws {
        let app = launchAndUnlock()
        search(app, for: "masterpasswordapp.com")
        app.buttons["addSearched"].tap()
        let save = app.buttons["save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        save.tap()

        let site = app.buttons["site:masterpasswordapp.com"]
        XCTAssertTrue(site.waitForExistence(timeout: 5))
        site.tap()
        app.buttons["show"].tap()
        XCTAssertTrue(app.staticTexts["Jejr5[RepuSosp"].waitForExistence(timeout: 5))

        app.buttons["edit"].tap()
        let counter = app.steppers["counter"]
        XCTAssertTrue(counter.waitForExistence(timeout: 5))
        counter.buttons["counter-Increment"].tap()
        app.buttons["save"].tap()

        // Long, counter 2, from internal/mpw/testdata/golden.json.
        XCTAssertTrue(app.staticTexts["GornJuci5/Zafs"].waitForExistence(timeout: 5))
    }
}
