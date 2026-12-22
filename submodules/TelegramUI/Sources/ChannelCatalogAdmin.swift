import Foundation
import UIKit

// The editor owns a private draft. Only an explicit publication replaces
// the snapshot used by readers. Access is checked again for every write.
final class CatalogAdminSession {
    private(set) weak var host: ChannelCatalogView?
    private(set) weak var navigation: UINavigationController?
    let source: CatalogSource
    let ru: Bool
    let title: String
    let theme: CatalogTheme
    private var history: CatalogHistory?
    private var document: CatalogDocument
    private var closed = false
    private var checking = false
    private var cached: CatalogRights
    private(set) var access: CatalogRights = .denied
    private(set) var posts: [CatalogPost] = []
    private var cover: UIView?
    var draft: CatalogBoard { self.document.draft }
    var live: CatalogBoard? { self.document.published }
    var canPost: Bool { self.access.post && self.cached.post && self.source.rights.post && !self.closed }

    init(host: ChannelCatalogView) {
        self.host = host
        self.source = host.source
        self.title = host.source.title
        self.ru = host.ru
        self.theme = host.theme
        self.cached = host.source.rights
        self.document = CatalogDocument(designers: false)
    }

    func t(_ ru: String, _ en: String) -> String { self.ru ? ru : en }

    func open() {
        self.authorize { [weak self] in
            guard let self, let host = self.host, let root = host.window?.rootViewController,
                  root.presentedViewController == nil else {
                self?.close()
                return
            }
            do {
                self.document = try self.source.load()
            } catch {
                self.notice(self.t("Не удалось прочитать черновик. Данные не изменены.", "Could not read the draft. No changes were made."))
                self.close()
                return
            }
            let setup = self.live == nil && self.draft.sections.isEmpty
            let first = CatalogStructureController(session: self, page: setup ? .sections : .dashboard)
            let nav = UINavigationController(rootViewController: first)
            nav.modalPresentationStyle = .overFullScreen
            nav.navigationBar.tintColor = self.theme.list.itemAccentColor
            nav.navigationBar.barTintColor = self.theme.list.plainBackgroundColor
            nav.navigationBar.titleTextAttributes = [.foregroundColor: self.theme.list.itemPrimaryTextColor]
            if #available(iOS 13.0, *) {
                nav.overrideUserInterfaceStyle = self.theme.overallDarkAppearance ? .dark : .light
            }
            self.navigation = nav
            self.reloadHistory()
            root.present(nav, animated: true)
            self.source.watch { [weak self] rights in self?.rightsChanged(rights) }
        }
    }

    private func rightsChanged(_ current: CatalogRights) {
        guard !self.closed else { return }
        guard current.manage else {
            self.close()
            return
        }
        let hadPost = self.access.post && self.cached.post
        self.cached = current
        if hadPost && !self.canPost {
            if self.navigation?.viewControllers.contains(where: { $0 is CatalogComposeController }) == true {
                self.close()
            } else {
                (self.navigation?.topViewController as? CatalogStructureController)?.refresh()
            }
        }
    }

    func close(animated: Bool = true, _ completion: (() -> Void)? = nil) {
        guard !self.closed else { return }
        self.closed = true
        self.source.stopMonitoring()
        self.history = nil
        self.busy(false)
        self.host?.editorClosed(self)
        if let presenter = self.navigation?.presentingViewController {
            presenter.dismiss(animated: animated) { [weak host = self.host] in
                if completion == nil { host?.revealNewPostIfNeeded() }
                completion?()
            }
        } else {
            completion?()
        }
    }

    func busy(_ on: Bool) {
        self.cover?.removeFromSuperview()
        self.cover = nil
        guard on, let root = self.navigation?.presentedViewController?.view ?? self.navigation?.view ?? self.host?.superview?.window else { return }
        let shade = UIView(frame: root.bounds)
        shade.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        shade.backgroundColor = UIColor.black.withAlphaComponent(0.13)
        let spinner = UIActivityIndicatorView(style: .whiteLarge)
        spinner.color = self.theme.list.itemAccentColor
        spinner.center = CGPoint(x: shade.bounds.midX, y: shade.bounds.midY)
        spinner.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin, .flexibleTopMargin, .flexibleBottomMargin]
        shade.addSubview(spinner)
        spinner.startAnimating()
        root.addSubview(shade)
        self.cover = shade
    }

    func notice(_ message: String, then: (() -> Void)? = nil) {
        guard let presenter = self.navigation?.presentedViewController ?? self.navigation?.topViewController ?? self.host?.window?.rootViewController else { then?(); return }
        let alert = UIAlertController(title: self.title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default, handler: { _ in then?() }))
        presenter.present(alert, animated: true)
    }

    @discardableResult
    func authorize(post: Bool = false, denied: (() -> Void)? = nil, perform: @escaping () -> Void) -> Bool {
        guard !self.closed, !self.checking, let host = self.host, host.source === self.source,
              self.cached.manage, self.source.rights.manage, !post || (self.cached.post && self.source.rights.post) else {
            denied?()
            return false
        }
        self.checking = true
        self.busy(true)
        self.source.check { [weak self] rights in
            guard let self, !self.closed else { return }
            self.checking = false
            self.busy(false)
            guard let host = self.host, host.source === self.source, (host.window != nil || self.navigation?.viewIfLoaded?.window != nil) else {
                self.close()
                return
            }
            guard let rights else {
                denied?()
                self.notice(self.t("Telegram не подтвердил права. Проверьте подключение и повторите.", "Could not confirm your permissions. Check your connection and try again."))
                if self.navigation == nil { self.close() }
                return
            }
            self.access = rights
            guard rights.manage && self.cached.manage && self.source.rights.manage else {
                self.close { [weak host] in host?.reportAccessLoss() }
                return
            }
            guard !post || self.canPost else {
                denied?()
                self.notice(self.t("У вас нет права публиковать сообщения.", "You cannot post in this channel."))
                return
            }
            perform()
        }
        return true
    }

    private func reloadHistory() {
        let history = CatalogHistory(source: self.source, board: self.draft, ru: self.ru)
        self.history = history
        history.observe { [weak self] posts, ready in
            guard let self, ready else { return }
            self.posts = posts
            (self.navigation?.topViewController as? CatalogStructureController)?.refresh()
        }
    }

    func post(_ id: Int32) -> CatalogPost? {
        guard var post = self.posts.first(where: { $0.id == id }) else { return nil }
        post.style = self.draft.cards[String(id)] ?? CatalogCard()
        return post
    }

    func didSave(_ next: CatalogDocument, newPost: Bool = false) {
        let reload = newPost || self.draft.postIds != next.draft.postIds || self.draft.recentLimit != next.draft.recentLimit
        self.document = next
        if reload { self.reloadHistory() }
    }

    private func store(_ next: CatalogDocument) -> Bool {
        guard !self.closed, self.cached.manage, self.access.manage, self.source.rights.manage else { return false }
        do {
            try self.source.save(next)
            self.didSave(next)
            return true
        } catch {
            self.notice(self.t("Не удалось записать каталог на устройство.", "Could not save this catalog on your device."))
            return false
        }
    }

    func save(_ board: CatalogBoard, requiresPost: Bool = false, completion: ((Bool) -> Void)? = nil) {
        let finish: (Bool) -> Void = { [weak self] saved in
            if let completion {
                completion(saved)
            } else {
                (self?.navigation?.topViewController as? CatalogStructureController)?.refresh()
            }
        }
        self.authorize(post: requiresPost, denied: { finish(false) }) { [weak self] in
            guard let self else { return }
            var next = self.document
            next.draft = board
            finish(self.store(next))
        }
    }

    func publish() {
        self.authorize { [weak self] in
            guard let self else { return }
            var next = self.document
            next.published = next.draft
            guard self.store(next) else { return }
            self.host?.preparePublication(next.draft, posts: self.posts)
            let finish: () -> Void = { [weak self] in
                guard let self, !self.closed else { return }
                self.close(animated: false) { [weak host = self.host] in
                    host?.didPublish?()
                    host?.updateAccess()
                }
            }
            if let dashboard = self.navigation?.topViewController as? CatalogStructureController, let host = self.host {
                dashboard.publicationFeedback(in: host, completion: finish)
            } else {
                finish()
            }
        }
    }

    func preview(editing: CatalogCardController? = nil) {
        guard self.host != nil, self.access.manage, self.cached.manage else { return }
        let screen = CatalogPreviewController()
        screen.title = self.t("Предпросмотр", "Preview")
        screen.view.backgroundColor = self.theme.list.plainBackgroundColor
        let view = ChannelCatalogView(source: self.source, theme: self.theme, russian: self.ru,
                                      preview: editing?.editedBoard() ?? self.draft)
        view.translatesAutoresizingMaskIntoConstraints = false
        screen.view.addSubview(view)
        let safe = screen.view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([view.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            view.topAnchor.constraint(equalTo: safe.topAnchor), view.bottomAnchor.constraint(equalTo: safe.bottomAnchor)])
        screen.refresh = { [weak self, weak view, weak editing] in
            guard let self else { return }
            view?.updatePreview(editing?.editedBoard() ?? self.draft)
        }
        view.openPost = { [weak self, weak editing] id in
            guard let self else { return }
            if editing?.post?.id == id {
                self.navigation?.popViewController(animated: true)
                return
            }
            guard let post = self.post(id) else { return }
            self.navigation?.pushViewController(CatalogCardController(session: self, post: post), animated: true)
        }
        self.navigation?.pushViewController(screen, animated: true)
    }
}

private final class CatalogPreviewController: UIViewController {
    var refresh: (() -> Void)?

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.refresh?()
    }
}
