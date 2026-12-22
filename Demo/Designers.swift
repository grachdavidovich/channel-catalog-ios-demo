import Foundation
import UIKit
import ImageIO

// Only the standalone target builds these types. All sample media is bundled.
final class CatalogTheme {
    var list: CatalogTheme { self }
    var overallDarkAppearance: Bool { UITraitCollection.current.userInterfaceStyle == .dark }
    let itemAccentColor = UIColor.systemBlue
    let itemPrimaryTextColor = UIColor.label
    let itemSecondaryTextColor = UIColor.secondaryLabel
    let itemPlainSeparatorColor = UIColor.separator
    let plainBackgroundColor = UIColor.systemBackground
    let itemBlocksBackgroundColor = UIColor.secondarySystemGroupedBackground
    let itemModalBlocksBackgroundColor = UIColor.systemGroupedBackground
    let mediaPlaceholderColor = UIColor.tertiarySystemFill
}

struct CatalogMessage: Codable {
    let id: Int32
    let title: String
    let description: String?
    let body: String
    let date: String
    let author: String?
    let views: Int?
    var likes: Int?
    var code: String?
    let duration: String?
    var picture: String?
    var video: String?

    static let day: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func resource(_ name: String, _ ext: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Media")
    }
}

extension CatalogPost {
    var date: Date { CatalogMessage.day.date(from: self.message.date) ?? .distantPast }
}

final class CatalogSource {
    private struct State: Codable {
        var document: CatalogDocument
        var additions: [CatalogMessage] = []
    }

    private let directory: URL
    private let file: URL
    private let seed: [CatalogMessage]
    private var state: State
    private var onRights: ((CatalogRights) -> Void)?
    private let images = NSCache<NSString, UIImage>()
    private(set) var posts: [CatalogPost] = []
    var onNewPost: (() -> Void)?
    let title = "Telegram Designers"
    let sample = true

    var isAdmin = true {
        didSet { self.onRights?(self.rights) }
    }
    var published: CatalogBoard { self.state.document.published ?? CatalogBoard.initial(designers: true) }
    var rights: CatalogRights { self.isAdmin ? .owner : .denied }
    var preferenceKey: String { self.isAdmin ? "demo.admin." : "demo.reader." }

    init() throws {
        let manager = FileManager.default
        let support = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                      appropriateFor: nil, create: true)
        let directory = support.appendingPathComponent("Designers", isDirectory: true)
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        self.directory = directory
        let file = directory.appendingPathComponent("catalog.plist")
        self.file = file
        guard let json = CatalogMessage.resource("posts", "json") else { throw CocoaError(.fileNoSuchFile) }
        let posts = try JSONDecoder().decode([CatalogMessage].self, from: Data(contentsOf: json))
        guard !posts.isEmpty, posts.allSatisfy({ $0.id > 0 }), Set(posts.map(\.id)).count == posts.count else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.seed = posts.sorted { $0.id > $1.id }
        if manager.fileExists(atPath: file.path) {
            self.state = try PropertyListDecoder().decode(State.self, from: Data(contentsOf: file))
        } else {
            var document = CatalogDocument(designers: true)
            for message in posts where document.draft.cards[String(message.id)] != nil {
                document.draft.cards[String(message.id)]?.detail = message.description ?? ""
            }
            document.published = document.draft
            self.state = State(document: document)
        }
        self.images.totalCostLimit = 32 * 1024 * 1024
        self.rebuildPosts()
    }

    private func rebuildPosts() {
        let date = DateFormatter()
        date.locale = Locale(identifier: "ru_RU")
        date.setLocalizedDateFormatFromTemplate("d MMM")
        self.posts = (self.state.additions + self.seed).map { message in
            var caption = CatalogMessage.day.date(from: message.date).map { date.string(from: $0) } ?? message.date
            if let views = message.views { caption += "   ·   \(views) просм." }
            var post = CatalogPost(id: message.id, message: message, title: message.title, caption: caption,
                                   canPreview: true, inTail: true)
            post.duration = message.duration
            post.author = message.author
            post.summary = message.description
            post.body = message.body
            post.views = message.views
            post.likes = message.likes
            if message.id > 0, let code = message.code, let url = URL(string: code),
               url.scheme == "https", url.host == "github.com" { post.code = url }
            return post
        }
    }

    func check(_ completion: @escaping (CatalogRights?) -> Void) { completion(self.rights) }
    func watch(_ changed: @escaping (CatalogRights) -> Void) { self.onRights = changed }
    func stopMonitoring() { self.onRights = nil }
    func load() throws -> CatalogDocument { self.state.document }

    func save(_ document: CatalogDocument) throws {
        var next = self.state
        next.document = document
        try self.commit(next)
    }

    private func commit(_ next: State) throws {
        guard self.isAdmin else { throw CocoaError(.fileWriteNoPermission) }
        try PropertyListEncoder().encode(next).write(to: self.file, options: [.atomic, .completeFileProtection])
        self.state = next
    }

    private func mediaURL(_ name: String?) -> URL? {
        guard let name, !name.isEmpty, name != ".", name != "..", !name.contains("/") else { return nil }
        return self.directory.appendingPathComponent(name)
    }

    func video(_ post: CatalogPost) -> URL? {
        post.id > 0 ? CatalogMessage.resource(String(post.id), "mp4") : self.mediaURL(post.message.video)
    }

    func thumbnail(_ post: CatalogPost) -> UIImage? {
        let key = String(post.id) as NSString
        if let result = self.images.object(forKey: key) { return result }
        let url = post.id > 0 ? CatalogMessage.resource(String(post.id), "jpg") : self.mediaURL(post.message.picture)
        guard let url, let image = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                        kCGImageSourceCreateThumbnailWithTransform: true,
                                        kCGImageSourceThumbnailMaxPixelSize: 800]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(image, 0, options as CFDictionary) else { return nil }
        let result = UIImage(cgImage: cg)
        self.images.setObject(result, forKey: key, cost: cg.bytesPerRow * cg.height)
        return result
    }

    // Negative ids belong to this phone. A feed post becomes visible immediately.
    // Its manual placement and cover stay in the draft until Publish Catalog.
    func addPost(text: String, media: CatalogAttachment?, preview: UIImage?, card: CatalogCard,
                 targets: Set<String>) throws -> CatalogDocument {
        guard self.rights.post else { throw CocoaError(.fileWriteNoPermission) }
        var next = self.state
        guard let count = Int32(exactly: next.additions.count), count < Int32.max else {
            throw CocoaError(.fileWriteOutOfSpace)
        }
        let id = -count - 1
        let parts = text.components(separatedBy: "\n\n")
        let first = parts.first ?? ""
        let title = String(first.prefix(120))
        let body = title == first ? parts.dropFirst().joined(separator: "\n\n") : text
        var message = CatalogMessage(id: id, title: title.isEmpty ? "Публикация" : title, description: nil,
            body: body, date: CatalogMessage.day.string(from: Date()), author: "Вы", views: nil, duration: nil)
        let basename = UUID().uuidString
        var files: [URL] = []
        do {
            var image: UIImage?
            switch media {
            case let .image(photo):
                image = photo
            case let .video(url, _, _):
                let ext = ["mp4", "mov", "m4v"].contains(url.pathExtension.lowercased()) ? url.pathExtension : "mov"
                let video = self.directory.appendingPathComponent(basename).appendingPathExtension(ext)
                try FileManager.default.copyItem(at: url, to: video)
                files.append(video)
                message.video = video.lastPathComponent
                image = preview
            case nil:
                break
            }
            if let image {
                guard let jpeg = image.jpegData(compressionQuality: 0.87) else { throw CocoaError(.fileWriteUnknown) }
                let photo = self.directory.appendingPathComponent(basename).appendingPathExtension("jpg")
                try jpeg.write(to: photo, options: [.atomic, .completeFileProtection])
                files.append(photo)
                message.picture = photo.lastPathComponent
            }
            next.additions.insert(message, at: 0)
            if !targets.isEmpty { next.document.draft.assign(id, card: card, targets: targets) }
            try self.commit(next)
        } catch {
            for file in files { try? FileManager.default.removeItem(at: file) }
            throw error
        }
        self.rebuildPosts()
        self.onNewPost?()
        return next.document
    }
}

final class CatalogThumbnail: UIImageView {
    func load(_ post: CatalogPost, source: CatalogSource) -> Bool {
        self.contentMode = .scaleAspectFill
        self.image = source.thumbnail(post)
        return self.image != nil
    }
}

final class CatalogHistory {
    private let source: CatalogSource

    init(source: CatalogSource, board: CatalogBoard, ru: Bool) { self.source = source }
    func observe(_ change: @escaping ([CatalogPost], Bool) -> Void) { change(self.source.posts, true) }
}

final class CatalogSearch {
    private var limit = 0

    func reset() { self.limit = 0 }

    func load(source: CatalogSource, query: String, ru: Bool, completion: @escaping ([CatalogPost], Bool) -> Void) {
        let results = source.posts.filter { post in
            query.isEmpty || [post.title, post.message.body, post.message.author ?? ""]
                .contains(where: { $0.localizedCaseInsensitiveContains(query) })
        }
        self.limit += 50
        completion(Array(results.prefix(self.limit)), self.limit >= results.count)
    }
}

final class CatalogComposeController: CatalogComposer {
    override func viewDidLoad() {
        super.viewDidLoad()
        self.primary.action = { [weak self] in self?.publishLocally() }
    }

    override func update() {
        super.update()
        self.hint.text = self.include.isOn
            ? "Пост сразу появится в ленте и в «Свежих». В раздел он попадёт после публикации каталога."
            : "Пост появится в ленте и в «Свежих» только в этом демо."
        self.primary.setTitle("Опубликовать в демо", for: .normal)
    }

    private func publishLocally() {
        guard let text = self.validatedText() else { return }
        self.session.authorize(post: true) { [weak self] in
            guard let self, self.navigationController?.topViewController === self else { return }
            self.sending = true
            self.update()
            do {
                let next = try self.session.source.addPost(text: text, media: self.media, preview: self.preview.image,
                    card: self.card, targets: self.include.isOn ? self.targets : [])
                self.session.didSave(next, newPost: true)
                self.navigationController?.popViewController(animated: true)
            } catch {
                self.sending = false
                self.update()
                self.session.notice("Не удалось сохранить пост на устройстве. Текст и вложение остались в редакторе.")
            }
        }
    }
}
