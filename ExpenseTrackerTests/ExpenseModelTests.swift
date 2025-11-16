import XCTest
import CoreData
@testable import ExpenseTracker

final class ExpenseModelTests: XCTestCase {

    var container: NSPersistentContainer!

    override func setUp() {
        super.setUp()

        container = NSPersistentContainer(name: "ExpenseTracker")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        description.url = URL(fileURLWithPath: "/dev/null")
        container.persistentStoreDescriptions = [description]

        let expectation = self.expectation(description: "Load persistent stores")
        container.loadPersistentStores { _, error in
            XCTAssertNil(error)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 5.0)
    }

    override func tearDown() {
        container = nil
        super.tearDown()
    }

    func testInsertAndFetchExpenseWithReceiptData() throws {
        let context = container.viewContext

        let expense = Expense(context: context)
        expense.id = UUID()
        expense.title = "Test Expense"
        expense.category = "Food"
        expense.date = Date()
        expense.amount = 123.45
        expense.currency = "LKR"
        let sampleImageData = Data([0x00, 0x01, 0x02, 0x03])
        expense.receiptData = sampleImageData

        try context.save()

        let fetchRequest: NSFetchRequest<Expense> = Expense.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "title == %@", "Test Expense")

        let results = try context.fetch(fetchRequest)
        XCTAssertEqual(results.count, 1)

        guard let fetched = results.first else {
            XCTFail("No Expense fetched")
            return
        }

        XCTAssertEqual(fetched.title, "Test Expense")
        XCTAssertEqual(fetched.category, "Food")
        XCTAssertEqual(fetched.currency, "LKR")
        XCTAssertEqual(fetched.amount, 123.45, accuracy: 0.0001)
        XCTAssertNotNil(fetched.date)
        XCTAssertEqual(fetched.receiptData, sampleImageData)
    }
}
