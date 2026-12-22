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
        pencil.tap()
        let eye = app.buttons["Предпросмотр"]
        if eye.waitForExistence(timeout: 3) {
            eye.tap()
            record("beforeEdit")
            at(190,215).tap()
            let hourglass = app.buttons["⏳"]
            if hourglass.waitForExistence(timeout: 2) {
                hourglass.tap()
                at(201,805).tap()
                record("afterEdit")
                print("CATQA preview",app.navigationBars.allElementsBoundByIndex.map{$0.identifier})
            } else { print("CATQA no cover",app.buttons.allElementsBoundByIndex.map{$0.label}) }
            at(29,84).tap()
            let publish = app.buttons["Опубликовать каталог"]
            if publish.isHittable { at(201,805).tap() }
        }
        if !app.buttons["Каталог"].isHittable { app.launch() }
        print("CATQA reader",app.buttons.allElementsBoundByIndex.prefix(3).map{$0.label})
        let y: CGFloat = 262
        at(330,y).press(forDuration: 0.35,thenDragTo:at(42,y),withVelocity:.slow,thenHoldForDuration:0.1)
        let second = button("Голосовые в текст")
        print("CATQA hero swipe", second.exists && second.isHittable)
        if second.exists && second.isHittable {
            at(175,y).tap()
            record("feed")
            print("CATQA feed",app.cells.allElementsBoundByIndex.filter{$0.isHittable}.map{String($0.label.prefix(30))})
            at(285,140).tap()
            print("CATQA hero return",second.exists && second.isHittable)
        } else {
            record("heroSwipe")
            at(285,140).tap()
        }
        let chats = app.buttons["Чаты"]
        if chats.exists {
            let cy = chats.frame.midY
            at(width-50,cy).press(forDuration: 0.25,thenDragTo:at(40,cy))
            print("CATQA sections",app.buttons["Деньги"].isHittable)
        }
        let fresh = button("Свежие")
        if fresh.exists {
            let fy = fresh.frame.maxY+70
            let tree = button("Ёлка в профиле")
            print("CATQA fresh before",tree.exists && tree.isHittable)
            at(width-75,fy).press(forDuration:0.28,thenDragTo:at(38,fy))
            print("CATQA recent swipe",tree.exists && tree.isHittable,button("Фильтр слов").isHittable)
            at(85,fresh.frame.midY).tap()
            let back = app.buttons["Вернуться в каталог"], list = app.buttons["Список"]
            if back.exists && list.exists {
                let top = back.frame.minY
                let wasVisible = tree.exists && tree.isHittable
                at(width*0.68,app.frame.height-118).press(forDuration:0.27,thenDragTo:at(width*0.68,255))
                print("CATQA vertical",wasVisible,tree.exists && tree.isHittable,"back",top,back.frame.minY,back.isHittable,"list",list.isHittable)
                if list.isHittable { list.tap(); print("CATQA list",list.isSelected) }
                if back.isHittable { back.tap(); print("CATQA back",fresh.isHittable) }
            } else { print("CATQA visible labels",app.buttons.allElementsBoundByIndex.map{$0.label}) }
        }
    }
}
