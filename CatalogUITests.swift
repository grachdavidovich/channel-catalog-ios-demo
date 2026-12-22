import XCTest
import UIKit

final class CatalogUITests: XCTestCase {
    @MainActor
    func testCatalog() {
        runCatalog(transitionsOnly: false)
    }

    @MainActor
    func testTransitions() {
        runCatalog(transitionsOnly: true)
    }

    @MainActor
    private func runCatalog(transitionsOnly: Bool) {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
        }
        func mark(_ phase: String) { print("CATQA \(Date().timeIntervalSince1970) \(phase)") }
        let pencil = app.buttons["Редактировать каталог"]
        let publish = app.buttons["Опубликовать каталог"]
        let chats = app.buttons["Чаты"]
        let cells = app.cells
        app.launch()
        guard pencil.waitForExistence(timeout: 12) else { XCTFail("No editor"); return }
        pencil.tap()
        guard publish.waitForExistence(timeout: 5) else { XCTFail("No publish"); return }
        publish.tap()
        guard chats.waitForExistence(timeout: 6) else { XCTFail("No catalog"); return }
        at(89,140).tap()
        mark("reader-feed")
        at(210,266).press(forDuration: 0.14, thenDragTo: at(210,662), withVelocity: XCUIGestureVelocity(rawValue: 405), thenHoldForDuration: 0.09)
        mark("reader-home")
        at(291,140).tap()
        XCTAssertTrue(chats.waitForExistence(timeout: 5))
        XCTAssertFalse(pencil.exists)
        if !transitionsOnly {
            mark("reader-banner")
            at(330,260).press(forDuration: 0.17, thenDragTo: at(42,264), withVelocity: XCUIGestureVelocity(rawValue: 485), thenHoldForDuration: 0.04)
            mark("reader-chats")
            if chats.isHittable { chats.tap() } else { at(53,490).tap() }
            mark("reader-list")
            at(360,192).tap()
            mark("reader-grid")
            at(309,192).tap()
            mark("reader-card")
            at(100,300).tap()
            let open = app.buttons["Открыть в ленте"]
            let opened = open.waitForExistence(timeout: 4)
            if opened {
                mark("reader-original")
                open.tap()
                _ = cells.firstMatch.waitForExistence(timeout: 4)
                mark("reader-return")
                at(33,90).tap()
            }
            XCTAssertTrue(opened)
        }
        Thread.sleep(forTimeInterval: 1.3)
        mark("reader-end")
        app.terminate()
        app.launch()
        guard pencil.waitForExistence(timeout: 12) else { XCTFail("No editor"); return }
        mark("admin-enter")
        pencil.tap()
        guard cells.element(boundBy: 2).waitForExistence(timeout: 5) else { XCTFail("No blocks"); return }
        let a = cells.element(boundBy: 2).frame
        let b = cells.element(boundBy: 1).frame
        mark("admin-drag")
        at(a.midX,a.midY).press(forDuration: 0.57, thenDragTo: at(b.midX,b.minY+17), withVelocity: XCUIGestureVelocity(rawValue: 180), thenHoldForDuration: 0.16)
        let after = cells.element(boundBy: 1).label
        if !transitionsOnly {
            let row = cells.element(boundBy: after == "Свежие" ? 1 : 2).frame
            mark("admin-sheet \(after)")
            at(row.midX,row.midY).tap()
            let plus = app.buttons["На один больше"]
            let sheet = plus.waitForExistence(timeout: 4)
            if sheet {
                mark("admin-plus1")
                plus.tap()
                mark("admin-plus2")
                plus.tap()
                mark("admin-save")
                app.buttons["Сохранить"].tap()
            }
            XCTAssertTrue(sheet)
        }
        guard publish.isHittable else { XCTFail("No publish action"); return }
        mark("admin-publish")
        publish.tap()
        XCTAssertTrue(chats.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 2.0)
        mark("admin-end")
        XCTAssertFalse(pencil.exists)
        XCTAssertEqual(after,"Свежие")
        let count = transitionsOnly ? "10 постов" : "12 постов"
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", count)).firstMatch.exists)
    }
}
