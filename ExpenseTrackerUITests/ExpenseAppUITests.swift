import XCTest

final class ExpenseAppUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    func testAddExpenseAndExportAnalytics() {
        // Open Add Expense screen (toolbar + or Save button identified as addButton)
        let addButton = app.buttons["addButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5), "Add button not found")
        addButton.tap()

        // Fill in title and amount
        let titleField = app.textFields["Title"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 5), "Title field not found")
        titleField.tap()
        titleField.typeText("UITest Expense")

        let amountField = app.textFields["Amount"]
        XCTAssertTrue(amountField.waitForExistence(timeout: 5), "Amount field not found")
        amountField.tap()
        amountField.typeText("50.00")

        // Attach photo from simulator photo library
        let attachPhotoButton = app.buttons["Attach Photo"]
        XCTAssertTrue(attachPhotoButton.waitForExistence(timeout: 5), "Attach Photo button not found")
        attachPhotoButton.tap()

        // NOTE: For this to work on a simulator, ensure the Photos library has at least one image.
        // This selects the first available photo.
        let firstPhoto = app.cells.element(boundBy: 0)
        if firstPhoto.waitForExistence(timeout: 10) {
            firstPhoto.tap()
        }

        // Save the expense
        let saveButton = app.buttons["addButton"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5), "Save (addButton) not found")
        saveButton.tap()

        // Verify the new row appears by title
        let newExpenseCell = app.staticTexts["UITest Expense"]
        XCTAssertTrue(newExpenseCell.waitForExistence(timeout: 5), "New expense row not found")

        // Open Analytics via toolbar menu (ellipsis + Analytics)
        let navBar = app.navigationBars["Expenses"]
        let moreButton = navBar.buttons["ellipsis.circle"]
        XCTAssertTrue(moreButton.waitForExistence(timeout: 5), "Menu button not found")
        moreButton.tap()

        let analyticsButton = app.buttons["Analytics"]
        XCTAssertTrue(analyticsButton.waitForExistence(timeout: 5), "Analytics menu item not found")
        analyticsButton.tap()

        // Tap Export and verify share sheet appears
        let exportButton = app.buttons["exportButton"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 5), "Export button not found")
        exportButton.tap()

        // Share sheet (UIActivityViewController) should appear
        let shareSheet = app.sheets.firstMatch
        XCTAssertTrue(shareSheet.waitForExistence(timeout: 10), "Share sheet did not appear")
    }
}
