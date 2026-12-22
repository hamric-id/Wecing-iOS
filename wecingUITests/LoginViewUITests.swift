//
//  LoginViewUITests.swift
//  wecing
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import XCTest

final class LoginViewUITests: XCTestCase {
    func testLoginScreenRendersBrandAndPrimaryAction() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.images["WECING"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Login with Google"].exists)
        XCTAssertTrue(app.staticTexts["Sign in to Enter"].exists)
        XCTAssertTrue(app.staticTexts["Copyright ©2026 Hamric"].exists)
    }
}
