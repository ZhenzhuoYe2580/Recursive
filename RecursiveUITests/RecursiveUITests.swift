//
//  RecursiveUITests.swift
//  RecursiveUITests
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//

import XCTest

final class RecursiveUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    #if DEBUG && targetEnvironment(simulator)
    @MainActor
    func testInlineInputDismissal() {
        let app = XCUIApplication()
        app.launchArguments.append("-inMemoryUITests")
        app.launch()

        let field = app.textFields.firstMatch
        func tapMargin() {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.35)).tap()
            XCTAssertTrue(field.waitForNonExistence(timeout: 3))
        }

        app.buttons["Add to-do"].tap()
        field.typeText("Discard")
        tapMargin()
        XCTAssertTrue(app.staticTexts["No to-dos"].exists)

        app.tabBars.buttons["Plan"].tap()
        let add = app.buttons["Add Study task"]
        add.tap()
        tapMargin()
        add.tap()
        field.typeText("Original\n")
        app.buttons["Original"].tap()
        field.tap()
        field.typeText(" changed")
        tapMargin()
        XCTAssertTrue(app.buttons["Original"].exists)
    }
    #endif

    @MainActor
    func testExample() throws {
        // UI tests must launch the application that they test.
        let app = XCUIApplication()
        app.launch()

        // Use XCTAssert and related functions to verify your tests produce the correct results.
        // XCUIAutomation Documentation
        // https://developer.apple.com/documentation/xcuiautomation
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
