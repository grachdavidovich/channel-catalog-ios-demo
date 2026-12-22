import XCTest
import UIKit

final class CatalogUITests: XCTestCase {
    @MainActor
    func testCatalog() {
        continueAfterFailure = true
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        app.launch()
        let pencil = app.buttons["Редактировать каталог"]
        guard pencil.waitForExistence(timeout: 12) else { XCTFail("No catalog"); return }
        let width = app.frame.width
        func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
        }
        func button(_ prefix: String) -> XCUIElement {
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
        }
        func record(_ name: String) {
            let capture = XCUIScreen.main.screenshot()
            let attachment = XCTAttachment(screenshot: capture)
            attachment.name = name
            attachment.lifetime = .keepAlways
            self.add(attachment)
            let image = capture.image
            let w = Int(image.size.width), h = Int(image.size.height)
            var bytes = [UInt8](repeating: 0, count: w * h * 4)
            bytes.withUnsafeMutableBytes { raw in
                let context = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8,
                    bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                context.draw(image.cgImage!, in: CGRect(origin: .zero, size: image.size))
            }
            func pixel(_ x: Int, _ y: Int) -> String {
                let i = (w*y+x)*4
                return String(format:"%02x%02x%02x",Int(bytes[i]),Int(bytes[i+1]),Int(bytes[i+2]))
            }
            let samples = stride(from: 180, to: h-40, by: 30).map { y in
                "\(y):" + [25, Int(Double(w)*0.89),Int(Double(w)*0.95),w-3].map{pixel($0,y)}.joined(separator:"/")
            }
            print("CATQA \(name) \(w)x\(h) "+samples.joined(separator:" "))
        }
        func order() -> [String] {
            app.cells.allElementsBoundByIndex.map { $0.label }.prefix(4).map { String($0.prefix(32)) }
        }
        pencil.tap()
        let cells = app.cells
        if cells.element(boundBy: 2).waitForExistence(timeout: 4) {
            let before = order()
            let recent = cells.element(boundBy: 2), sections = cells.element(boundBy: 1)
            let from = recent.frame, to = sections.frame
            print("CATQA before \(before) \(from) \(to)")
            at(from.midX, from.midY).press(forDuration: 0.85, thenDragTo: at(to.midX,to.minY+12), withVelocity: .slow, thenHoldForDuration: 0.4)
            let held = order()
            print("CATQA longPress \(held)")
            let row = cells.element(boundBy: 2).frame
            let destination = cells.element(boundBy: 1).frame
            at(row.maxX-19,row.midY).press(forDuration: 0.48, thenDragTo: at(row.maxX-19,destination.minY+10), withVelocity: .slow, thenHoldForDuration: 0.4)
            let moved = order()
            print("CATQA handle \(moved)")
            XCTAssertNotEqual(before, held)
            XCTAssertNotEqual(held, moved)
        }
        let eye = app.buttons["Предпросмотр"]
        if eye.exists {
            eye.tap()
            let hero = button("Капсула времени")
            if hero.waitForExistence(timeout: 3) {
                record("beforeEdit")
                hero.tap()
                let hourglass = app.buttons["⏳"]
                if hourglass.waitForExistence(timeout: 2) { hourglass.tap() }
                else { print("CATQA covers",app.buttons.allElementsBoundByIndex.map{$0.label}) }
                let save = app.buttons["Сохранить карточку"]
                if save.exists { save.tap() }
                _ = hero.waitForExistence(timeout: 2)
                record("afterEdit")
                print("CATQA preview", hero.frame)
            }
            app.navigationBars.buttons.firstMatch.tap()
        }
        let publish = app.buttons["Опубликовать каталог"]
        if publish.exists { print("CATQA saved",order()); publish.tap() }
        let first = button("Капсула времени")
        guard first.waitForExistence(timeout: 4) else { XCTFail("No hero"); return }
        let y = first.frame.midY
        print("CATQA hero start",first.frame)
        at(width-45,y).press(forDuration: 0.35,thenDragTo:at(42,y),withVelocity:.slow,thenHoldForDuration:0.1)
        let second = button("Голосовые в текст")
        print("CATQA hero swipe", second.frame,second.isHittable)
        XCTAssertTrue(second.isHittable)
        if second.isHittable {
            second.tap()
            let feed = app.cells.firstMatch
            if feed.waitForExistence(timeout: 3) {
                print("CATQA feed",app.cells.allElementsBoundByIndex.filter{$0.isHittable}.map{String($0.label.prefix(30))})
                record("feed")
            }
            app.buttons["Каталог"].tap()
            print("CATQA hero return",second.frame,second.isHittable)
            XCTAssertTrue(second.isHittable)
        }
        let chats = app.buttons["Чаты"]
        if chats.exists {
            let cy = chats.frame.midY
            at(width-50,cy).press(forDuration: 0.25,thenDragTo:at(40,cy))
            print("CATQA sections",app.buttons["Деньги"].isHittable)
            XCTAssertTrue(app.buttons["Деньги"].isHittable)
        }
        let fresh = button("Свежие")
        if fresh.exists {
            let fy = fresh.frame.maxY+70
            let tree = button("Ёлка в профиле")
            let x = tree.frame.minX
            at(width-75,fy).press(forDuration:0.28,thenDragTo:at(38,fy))
            print("CATQA recent swipe",x,tree.frame.minX,tree.isHittable)
            XCTAssertFalse(tree.isHittable)
            fresh.tap()
            let back = app.buttons["Вернуться в каталог"], list = app.buttons["Список"]
            let top = back.frame.minY
            let card = button("Ёлка в профиле")
            let old = card.frame.minY
            at(width*0.68,app.frame.height-118).press(forDuration:0.27,thenDragTo:at(width*0.68,255))
            print("CATQA vertical",old,card.frame.minY,"back",top,back.frame.minY,back.isHittable,"list",list.isHittable)
            XCTAssertTrue(back.isHittable && list.isHittable)
            XCTAssertEqual(top,back.frame.minY,accuracy:1)
            if list.isHittable { list.tap(); print("CATQA list",list.isSelected); XCTAssertTrue(list.isSelected) }
            if back.isHittable { back.tap(); print("CATQA back",fresh.isHittable); XCTAssertTrue(fresh.isHittable) }
        }
    }
}
