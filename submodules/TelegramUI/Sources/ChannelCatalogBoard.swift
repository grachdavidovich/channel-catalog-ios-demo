import Foundation
import UIKit

struct CatalogCard: Codable, Equatable {
    var title = ""
    var detail = ""
    var symbol = ""
    var photo: Data?
}

struct CatalogSection: Codable, Equatable {
    let id: String
    var name: String
    var symbol: String
    var ids: [Int32]
    var english: String?

    init(_ id: String, _ symbol: String, _ name: String, _ english: String? = nil, _ ids: [Int32] = []) {
        self.id = id
        self.symbol = symbol
        self.name = name
        self.english = english
        self.ids = ids
    }

    func title(_ ru: Bool) -> String { ru ? self.name : (self.english ?? self.name) }
    var automatic: Bool { self.id == "recent" || self.id == "sections" }
}

struct CatalogBoard: Codable, Equatable {
    var sections: [CatalogSection] = []
    var blocks: [CatalogSection] = [
        CatalogSection("hero", "🎞️", "Карусель", "Carousel"),
        CatalogSection("sections", "📂", "Разделы", "Sections"),
        CatalogSection("recent", "🕘", "Свежие", "Recent"),
        CatalogSection("picks", "⭐️", "Выбор читателей", "Readers’ picks")
    ]
    var recentLimit = 10
    var cards: [String: CatalogCard] = [:]

    static let designerSymbols = ["276":"⏰", "268":"🎙️", "299":"🎉", "316":"🪄"]

    static func initial(designers: Bool) -> CatalogBoard {
        var board = CatalogBoard()
        guard designers else { return board }
        board.sections = [
            CatalogSection("1", "💬", "Чаты", "Chats", [276,299,300,297,278,268]),
            CatalogSection("2", "📸", "Медиа", "Media", [316,296,280,283,295,303]),
            CatalogSection("3", "😎", "Профиль", "Profile", [293,289,291,317]),
            CatalogSection("4", "🎁", "Подарки", "Gifts", [312,290,277,306,271,286]),
            CatalogSection("5", "👥", "Группы", "Groups", [304,305,314]),
            CatalogSection("6", "💰", "Деньги", "Money", [298,302,286])
        ]
        board.blocks[0].ids = [276,268,299,316]
        board.blocks[3].ids = [304,283,299]
        for (id, icon) in Self.designerSymbols {
            board.cards[id] = CatalogCard(symbol: icon)
        }
        return board
    }

    var manual: [CatalogSection] { self.sections + self.blocks.filter { !$0.automatic } }
    var postIds: Set<Int32> { Set(self.manual.flatMap { $0.ids }) }
    func group(_ id: String) -> CatalogSection? { (self.sections + self.blocks).first { $0.id == id } }

    mutating func update(_ id: String, _ body: (inout CatalogSection) -> Void) {
        if let i = self.sections.firstIndex(where: { $0.id == id }) {
            body(&self.sections[i])
        } else if let i = self.blocks.firstIndex(where: { $0.id == id }) {
            body(&self.blocks[i])
        }
    }

    mutating func assign(_ messageId: Int32, card: CatalogCard, targets: Set<String>) {
        for group in self.manual {
            let include = targets.contains(group.id)
            if group.ids.contains(messageId) == include { continue }
            self.update(group.id) { item in
                if include { item.ids.insert(messageId, at: 0) }
                else { item.ids.removeAll { $0 == messageId } }
            }
        }
        self.cards[String(messageId)] = card == CatalogCard() ? nil : card
    }
}

// Both targets read only the published board outside the editor.
struct CatalogDocument: Codable {
    var published: CatalogBoard?
    var draft: CatalogBoard

    init(designers: Bool) {
        let board = CatalogBoard.initial(designers: designers)
        self.published = designers ? board : nil
        self.draft = board
    }
}

struct CatalogRights: Equatable {
    let manage: Bool
    let post: Bool
    static let denied = CatalogRights(manage: false, post: false)
    static let owner = CatalogRights(manage: true, post: true)
}

struct CatalogPost {
    let id: Int32
    let message: CatalogMessage
    let title: String
    let caption: String
    let canPreview: Bool
    let inTail: Bool
    var style = CatalogCard()
    var duration: String?
    var author: String?
    var summary: String?
    var body: String?
    var code: URL?
    var views: Int?
    var likes: Int?
    var headline: String { self.style.title.isEmpty ? self.title : self.style.title }
    var subtitle: String { self.style.detail.isEmpty ? (self.summary ?? self.caption) : self.style.detail }
}
