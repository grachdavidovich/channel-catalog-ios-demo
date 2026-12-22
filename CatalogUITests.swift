import XCTest
import UIKit

final class CatalogUITests: XCTestCase {
    @MainActor
    func testCatalog() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
        }
        func shot(_ name: String) {
            let item = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            item.name = name
            item.lifetime = .keepAlways
            self.add(item)
            print("CATQA screen",name)
        }
        func login() -> Bool {
            app.launch()
            let pencil = app.buttons["Редактировать каталог"]
            guard pencil.waitForExistence(timeout: 12) else { shot("launch"); return false }
            pencil.tap()
            return app.cells.element(boundBy: 2).waitForExistence(timeout: 5)
        }
        func order() -> [String] {
            (0..<3).map { app.cells.element(boundBy: $0).label }
        }
        func move(_ from: Int, _ to: Int) {
            let a = app.cells.element(boundBy: from).frame
            let b = app.cells.element(boundBy: to).frame
            let target = from > to ? b.minY+17 : b.maxY-17
            print("CATQA center \(a.midX),\(a.midY) -> \(b.midX),\(target), row \(a)")
            at(a.midX,a.midY).press(forDuration: 0.85, thenDragTo: at(b.midX,target), withVelocity: .slow, thenHoldForDuration: 0.45)
        }
        guard login() else { XCTFail("No editor"); return }
        let start = order()
        print("CATQA start",start)
        shot("01-admin")
        move(2,1)
        let changed = order()
        print("CATQA moved",changed)
        shot("02-drag")
        app.terminate()
        guard login() else { XCTFail("No editor after restart"); return }
        let restored = order()
        print("CATQA restart",restored)
        shot("03-restart")
        if restored[1] == "Свежие" { move(1,2) }
        let end = order()
        print("CATQA restored",end)
        let recent = app.cells.element(boundBy: end[1] == "Свежие" ? 1 : 2).frame
        at(recent.midX, recent.midY).tap()
        if app.buttons["Сохранить"].waitForExistence(timeout: 3) {
            shot("04-recent")
            at(188,255).tap()
        } else { shot("04-editor") }
        let publish = app.buttons["Опубликовать каталог"]
        if publish.isHittable { publish.tap() }
        else { app.terminate(); app.launch() }
        let chats = app.buttons["Чаты"]
        if chats.waitForExistence(timeout: 5) {
            print("CATQA role",app.buttons.firstMatch.label)
            shot("05-home")
            at(339,261).press(forDuration: 0.32, thenDragTo: at(40,261), withVelocity: .slow, thenHoldForDuration: 0.15)
            _ = app.buttons["Голосовые в текст"].isHittable
            shot("06-carousel")
            if chats.isHittable { chats.tap() }
            let back = app.buttons["Вернуться в каталог"]
            if back.waitForExistence(timeout: 3) {
                shot("07-grid")
                at(360,192).tap()
                shot("08-list")
                at(309,192).tap()
                at(100,300).tap()
                let open = app.buttons["Открыть в ленте"]
                if open.waitForExistence(timeout: 2) {
                    shot("09-post")
                    open.tap()
                }
                _ = app.cells.firstMatch.waitForExistence(timeout: 3)
                shot("10-feed")
            } else { shot("07-other") }
        } else { shot("05-other") }
        XCTAssertEqual(start, ["Карусель","Разделы","Свежие"])
        XCTAssertEqual(changed, ["Карусель","Свежие","Разделы"])
        XCTAssertEqual(restored, changed)
        XCTAssertEqual(end, start)
    }
}
