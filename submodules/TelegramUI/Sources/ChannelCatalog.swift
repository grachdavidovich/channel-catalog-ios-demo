// Channel catalog · Telegram-iOS 4334a025cfdfcbf10ed5d98d5f07914797e7c19f · GPL-2.0-or-later
import Foundation
import UIKit

private func catalogColor(_ rgb: UInt32) -> UIColor {
    UIColor(red: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: 1)
}

final class CatalogPostButton: UIControl {
    let id: Int32
    private let picture = CatalogThumbnail(frame: .zero)
    private let custom = UIImageView()
    private let title = UILabel()
    private let caption = UILabel()
    private let fallback = UILabel()
    var compact = false

    init(post: CatalogPost, source: CatalogSource, theme: CatalogTheme) {
        self.id = post.id
        super.init(frame: .zero)
        self.isAccessibilityElement = true
        self.accessibilityTraits = .button
        self.accessibilityLabel = post.headline + ", " + post.caption
        self.picture.clipsToBounds = true
        self.picture.layer.cornerRadius = 14.0
        self.picture.backgroundColor = theme.list.mediaPlaceholderColor
        self.title.font = .systemFont(ofSize: 15.0, weight: .semibold)
        self.title.textColor = theme.list.itemPrimaryTextColor
        self.title.text = post.headline
        self.caption.font = .systemFont(ofSize: 12.0)
        self.caption.textColor = theme.list.itemSecondaryTextColor
        self.caption.text = post.style.detail.isEmpty ? post.caption : post.style.detail
        self.fallback.font = .systemFont(ofSize: 28.0)
        self.fallback.textAlignment = .center
        self.fallback.text = post.canPreview ? "📄" : "🔒"
        self.custom.clipsToBounds = true
        self.custom.layer.cornerRadius = 14.0
        self.custom.contentMode = .scaleAspectFill
        let subviews: [UIView] = [self.picture, self.custom, self.fallback, self.title, self.caption]
        for view in subviews {
            view.isUserInteractionEnabled = false
            self.addSubview(view)
        }
        if post.canPreview, let data = post.style.photo, let image = UIImage(data: data) {
            self.custom.image = image
        } else if post.canPreview && !post.style.symbol.isEmpty {
            self.fallback.text = post.style.symbol
            self.picture.backgroundColor = theme.list.itemAccentColor.withAlphaComponent(0.13)
        } else if post.canPreview {
            self.fallback.isHidden = self.picture.load(post, source: source)
        }
        if self.custom.image != nil { self.fallback.isHidden = true }
    }

    required init?(coder: NSCoder) { return nil }

    override var isHighlighted: Bool {
        didSet {
            self.alpha = self.isHighlighted ? 0.66 : 1.0
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = self.bounds.width
        let h = self.bounds.height
        guard w > 0.0, h > 0.0 else { return }
        let size = self.compact ? CGSize(width: 72.0, height: 72.0) : CGSize(width: w, height: max(1.0, h - 49.0))
        self.picture.frame = CGRect(x: 0.0, y: self.compact ? 6.0 : 0.0, width: size.width, height: size.height)
        self.fallback.frame = self.picture.frame
        self.custom.frame = self.picture.frame
        self.title.numberOfLines = self.compact ? 2 : 1
        let x: CGFloat = self.compact ? 85.0 : 0.0
        self.title.frame = CGRect(x: x, y: self.compact ? 10.0 : size.height + 5.0, width: max(0.0, w - x), height: self.compact ? 40.0 : 21.0)
        self.caption.frame = CGRect(x: x, y: self.compact ? 53.0 : size.height + 27.0, width: max(0.0, w - x), height: 16.0)
    }
}

final class CatalogBanner: UIControl {
    private(set) var postId: Int32?
    private let gradient = CAGradientLayer()
    private let title = UILabel()
    private let detail = UILabel()
    private let action = UILabel()
    private let illustration = UILabel()
    private let picture = UIImageView()
    private var original: CatalogPostButton?

    init(post: CatalogPost?, card: CatalogCard, ru: Bool, title fallback: String, source: CatalogSource, theme: CatalogTheme) {
        self.postId = post?.id
        super.init(frame: .zero)
        let style: (String, UIColor, UIColor)
        switch card.symbol {
        case "🎙️": style = ("🎙️", catalogColor(0x005a70), catalogColor(0x39b6a1))
        case "🎉": style = ("🎉", catalogColor(0xb02259), catalogColor(0xf18a7e))
        case "🪄", "⏳": style = (card.symbol, catalogColor(0x403494), catalogColor(0x9b85fa))
        default: style = (card.symbol.isEmpty ? "📄" : card.symbol, catalogColor(0x1343a6), catalogColor(0x38aff4))
        }
        self.gradient.colors = [style.1.cgColor, style.2.cgColor]
        self.gradient.startPoint = CGPoint(x: 0.0, y: 0.0)
        self.gradient.endPoint = CGPoint(x: 1.0, y: 1.0)
        self.layer.addSublayer(self.gradient)
        self.clipsToBounds = true
        self.layer.cornerRadius = 22.0
        self.title.text = card.title.isEmpty ? (post?.title ?? fallback) : card.title
        self.detail.text = card.detail
        self.detail.numberOfLines = 2
        self.detail.font = .systemFont(ofSize: 13.0)
        self.detail.textColor = .white
        self.picture.clipsToBounds = true
        self.picture.layer.cornerRadius = 16.0
        self.picture.contentMode = .scaleAspectFill
        if post?.canPreview != false, let data = card.photo {
            self.picture.image = UIImage(data: data)
        } else if card.symbol.isEmpty, let post {
            var raw = post
            raw.style = CatalogCard()
            let preview = CatalogPostButton(post: raw, source: source, theme: theme)
            preview.clipsToBounds = true
            preview.isUserInteractionEnabled = false
            self.picture.addSubview(preview)
            self.original = preview
        }
        self.addSubview(self.picture)
        self.title.font = .systemFont(ofSize: 23.0, weight: .bold)
        self.title.textColor = .white
        self.title.numberOfLines = 3
        self.title.adjustsFontSizeToFitWidth = true
        self.title.minimumScaleFactor = 0.72
        self.illustration.text = self.picture.image == nil && self.original == nil ? style.0 : nil
        self.illustration.textAlignment = .center
        self.illustration.adjustsFontSizeToFitWidth = true
        self.illustration.minimumScaleFactor = 0.5
        self.action.text = ru ? "Открыть пост" : "View post"
        self.action.textAlignment = .center
        self.action.font = .systemFont(ofSize: 13.0, weight: .semibold)
        self.action.backgroundColor = .white
        self.action.textColor = style.1
        self.action.layer.cornerRadius = 18.0
        self.action.clipsToBounds = true
        for label in [self.title, self.detail, self.action, self.illustration] { self.addSubview(label) }
        self.isAccessibilityElement = true
        self.accessibilityTraits = .button
        self.accessibilityLabel = self.title.text
    }

    required init?(coder: NSCoder) { return nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        self.gradient.frame = self.bounds
        CATransaction.commit()
        let w = self.bounds.width
        let h = self.bounds.height
        let extra: CGFloat = self.detail.text?.isEmpty == false ? 38.0 : 0.0
        self.title.frame = CGRect(x: 17.0, y: 8.0, width: w * 0.58 - 18.0, height: max(24, h - 72.0 - extra))
        self.detail.frame = CGRect(x: 17.0, y: self.title.frame.maxY, width: self.title.frame.width, height: extra)
        let side = min(w * 0.35, h - 30.0)
        self.picture.frame = CGRect(x: w - side - 15.0, y: (h - side) / 2.0, width: side, height: side)
        self.original?.frame = CGRect(x: 0, y: 0, width: side, height: side + 49.0)
        self.action.frame = CGRect(x: 17.0, y: h - 53.0, width: 124.0, height: 36.0)
        self.illustration.font = .systemFont(ofSize: min(112.0, w * 0.32))
        self.illustration.frame = CGRect(x: w * 0.58, y: 0.0, width: w * 0.41, height: h)
    }
}

class CatalogScrollView: UIScrollView {
    override func touchesShouldCancel(in view: UIView) -> Bool {
        // A drag can start after UIKit has already highlighted a card.
        if view is CatalogBanner || view is CatalogPostButton || view is UIButton { return true }
        return super.touchesShouldCancel(in: view)
    }
}

final class CatalogRail: CatalogScrollView {
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if gestureRecognizer === self.panGestureRecognizer {
            let distance = self.panGestureRecognizer.translation(in: self)
            let motion = distance == .zero ? self.panGestureRecognizer.velocity(in: self) : distance
            guard self.contentSize.width > self.bounds.width, abs(motion.x) > abs(motion.y) else { return false }
        }
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
    }
}

final class ChannelCatalogView: UIView, UIScrollViewDelegate {
    static let barHeight: CGFloat = 48.0
    let source: CatalogSource
    private var history: CatalogHistory?
    private let preview: Bool
    private var board: CatalogBoard
    private var editor: CatalogAdminSession?
    private let manage = UIButton(type: .system)
    var didPublish: (() -> Void)?
    private var headerHeight: CGFloat { self.preview ? 0.0 : Self.barHeight }
    private let sectionRail = CatalogRail()
    private var collections: [(CatalogSection, UIButton, [CatalogPostButton])] = []
    private let tabs: UISegmentedControl
    private let header = UIView()
    private let body = UIView()
    private let scroll = CatalogScrollView()
    private let hero = CatalogRail()
    private let pages = UIPageControl()
    private let fresh = CatalogRail()
    private let sectionsTitle = UILabel()
    private let recentButton = UIButton(type: .system)
    private let back = UIButton(type: .system)
    private let mode: UISegmentedControl
    private let notice = UILabel()
    let ru: Bool
    private var key: String { self.source.preferenceKey }
    private(set) var theme: CatalogTheme
    private var showCatalog = false
    private var posts: [CatalogPost] = []
    private var section: CatalogSection?
    private var isList = false
    private var featured: [CatalogBanner] = []
    private var categories: [UIButton] = []
    private var recentCards: [CatalogPostButton] = []
    private var cards: [CatalogPostButton] = []
    private var homeOffset: CGFloat = 0.0
    private var heroIndex = 0
    private var loaded = false
    var visibilityChanged: ((Bool) -> Void)?
    var openPost: ((Int32) -> Void)?

    init(source: CatalogSource, theme: CatalogTheme, russian: Bool, preview: CatalogBoard? = nil) {
        self.source = source
        self.preview = preview != nil
        self.board = preview ?? (try? source.load())?.published ?? CatalogBoard.initial(designers: source.sample)
        self.theme = theme
        self.ru = russian
        self.tabs = UISegmentedControl(items: russian ? ["Лента", "Каталог"] : ["Feed", "Catalog"])
        self.mode = UISegmentedControl(items: russian ? ["Сетка", "Список"] : ["Grid", "List"])
        super.init(frame: .zero)
        self.clipsToBounds = true
        if #available(iOS 13.0, *) {
            self.manage.setImage(UIImage(systemName: "square.and.pencil"), for: .normal)
        } else {
            self.manage.setTitle("✎", for: .normal)
        }
        self.manage.titleLabel?.font = .systemFont(ofSize: 24.0, weight: .medium)
        self.manage.accessibilityLabel = russian ? "Редактировать каталог" : "Edit catalog"
        self.manage.addTarget(self, action: #selector(self.startEditor), for: .touchUpInside)
        self.manage.isHidden = self.preview || !source.rights.manage
        self.header.addSubview(self.manage)
        self.tabs.selectedSegmentIndex = 0
        self.tabs.addTarget(self, action: #selector(self.changeTab), for: .valueChanged)
        self.mode.addTarget(self, action: #selector(self.changeMode), for: .valueChanged)
        self.addSubview(self.header)
        self.header.addSubview(self.tabs)
        self.addSubview(self.body)
        self.body.isHidden = true
        self.body.clipsToBounds = true
        self.body.addSubview(self.scroll)
        self.body.addSubview(self.back)
        self.body.addSubview(self.mode)
        self.scroll.alwaysBounceVertical = true
        self.scroll.showsVerticalScrollIndicator = false
        self.hero.isPagingEnabled = true
        self.hero.delegate = self
        for rail in [self.hero, self.fresh, self.sectionRail] {
            rail.showsHorizontalScrollIndicator = false
            rail.isDirectionalLockEnabled = true
            rail.scrollsToTop = false
            self.scroll.panGestureRecognizer.require(toFail: rail.panGestureRecognizer)
        }
        if #available(iOS 11.0, *) {
            for list in [self.scroll, self.fresh, self.hero, self.sectionRail] {
                list.contentInsetAdjustmentBehavior = .never
            }
        }
        self.pages.hidesForSinglePage = true
        self.pages.addTarget(self, action: #selector(self.selectPage), for: .valueChanged)
        self.sectionsTitle.text = russian ? "Разделы" : "Sections"
        self.sectionsTitle.font = .systemFont(ofSize: 20.0, weight: .bold)
        self.sectionsTitle.accessibilityTraits = .header
        self.notice.textAlignment = .center
        self.notice.numberOfLines = 0
        self.notice.font = .systemFont(ofSize: 16.0)
        for button in [self.recentButton, self.back] {
            button.contentHorizontalAlignment = .left
            button.titleLabel?.font = .systemFont(ofSize: 19.0, weight: .bold)
            button.titleLabel?.adjustsFontSizeToFitWidth = true
        }
        self.back.addTarget(self, action: #selector(self.home), for: .touchUpInside)
        self.recentButton.addTarget(self, action: #selector(self.selectRecent), for: .touchUpInside)
        let children: [UIView] = [self.hero, self.pages, self.fresh, self.sectionsTitle, self.sectionRail,
                                  self.recentButton, self.notice]
        for view in children { self.scroll.addSubview(view) }
        self.applyColors()
        if self.preview {
            self.header.isHidden = true
            self.displayCatalog(true, animated: false)
        }
    }

    required init?(coder: NSCoder) { return nil }

    @objc private func startEditor() {
        guard !self.preview, self.editor == nil, self.source.rights.manage else { return }
        let editor = CatalogAdminSession(host: self)
        self.editor = editor
        self.visibilityChanged?(true)
        editor.open()
    }

    func editorClosed(_ editor: CatalogAdminSession) {
        if self.editor === editor {
            self.editor = nil
            self.visibilityChanged?(self.showCatalog)
        }
    }

    func reportAccessLoss() {
        let alert = UIAlertController(title: self.source.title, message: self.ru ? "Нет права менять информацию о канале." : "You can no longer edit channel information.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        self.window?.rootViewController?.present(alert, animated: true)
    }

    func displayPublished(_ board: CatalogBoard) {
        self.board = board
        self.section = nil
        self.heroIndex = 0
        self.hero.contentOffset = .zero
        self.fresh.contentOffset = .zero
        self.sectionRail.contentOffset = .zero
        self.scroll.setContentOffset(.zero, animated: false)
        if self.showCatalog { self.subscribe() }
        else { self.displayCatalog(true, animated: false) }
    }

    func updatePreview(_ draft: CatalogBoard) {
        guard self.preview, self.board != draft else { return }
        self.board = draft
        if let section = self.section { self.section = draft.group(section.id) }
        self.subscribe()
    }

    func updateAccess() {
        let hidden = self.preview || !self.source.rights.manage
        guard hidden != self.manage.isHidden else { return }
        self.manage.isHidden = hidden
        if let section = self.section, !self.preview {
            self.isList = UserDefaults.standard.bool(forKey: self.key + section.id)
            self.mode.selectedSegmentIndex = self.isList ? 1 : 0
        }
        self.setNeedsLayout()
    }

    // Only the switch receives touches in Feed mode. The message list keeps
    // its original scroll position, gestures and context menus underneath.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        return super.point(inside: point, with: event) && (self.showCatalog || point.y < Self.barHeight)
    }

    func updateTheme(_ theme: CatalogTheme) {
        if self.theme !== theme {
            self.theme = theme
            self.applyColors()
            if self.showCatalog { self.rebuild() }
        }
    }

    private func applyColors() {
        let palette = self.theme.list
        self.header.backgroundColor = palette.plainBackgroundColor.withAlphaComponent(0.96)
        self.body.backgroundColor = palette.plainBackgroundColor
        self.sectionsTitle.textColor = palette.itemPrimaryTextColor
        self.manage.tintColor = palette.itemAccentColor
        self.notice.textColor = palette.itemSecondaryTextColor
        self.back.setTitleColor(palette.itemAccentColor, for: .normal)
        self.recentButton.setTitleColor(palette.itemPrimaryTextColor, for: .normal)
        self.pages.currentPageIndicatorTintColor = palette.itemAccentColor
        self.pages.pageIndicatorTintColor = palette.itemSecondaryTextColor.withAlphaComponent(0.28)
        for control in [self.tabs, self.mode] {
            control.tintColor = palette.itemAccentColor
            control.setTitleTextAttributes([.foregroundColor: palette.itemPrimaryTextColor], for: .normal)
            if #available(iOS 13.0, *) {
                control.selectedSegmentTintColor = palette.itemAccentColor
                control.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
            }
        }
    }

    @objc private func changeTab() {
        self.displayCatalog(self.tabs.selectedSegmentIndex == 1, animated: true)
    }

    private func displayCatalog(_ visible: Bool, animated: Bool) {
        if visible == self.showCatalog {
            return
        }
        self.showCatalog = visible
        self.tabs.selectedSegmentIndex = visible ? 1 : 0
        self.visibilityChanged?(visible)
        let animate = animated && !UIAccessibility.isReduceMotionEnabled
        if visible {
            self.body.isHidden = false
            self.body.alpha = animate ? 0.0 : 1.0
            self.body.transform = animate ? CGAffineTransform(translationX: 0.0, y: 14.0) : .identity
            self.subscribe()
        } else {
            self.history = nil
        }
        UIView.animate(withDuration: animate ? 0.32 : 0.0, delay: 0.0,
                       usingSpringWithDamping: 0.9, initialSpringVelocity: 0.0,
                       options: [.beginFromCurrentState, .allowUserInteraction], animations: {
            self.body.alpha = visible ? 1.0 : 0.0
            self.body.transform = visible ? .identity : CGAffineTransform(translationX: 0.0, y: 10.0)
        }, completion: { [weak self] _ in
            guard let self, !self.showCatalog else { return }
            self.body.isHidden = true
            self.body.transform = .identity
            // Discard the snapshot when returning to the feed. A removed post
            // must not flash on screen on the next visit.
            self.posts.removeAll()
            self.loaded = false
            self.rebuild()
        })
    }

    func detach() {
        self.editor?.close()
        self.history = nil
        if self.showCatalog {
            self.showCatalog = false
            self.visibilityChanged?(false)
        }
        self.removeFromSuperview()
    }

    private func subscribe() {
        let history = CatalogHistory(source: self.source, board: self.board, ru: self.ru)
        self.history = history
        history.observe { [weak self] items, ready in
            guard let self, self.showCatalog else { return }
            self.posts = items.map { item in
                var post = item
                post.style = self.board.cards[String(item.id)] ?? CatalogCard()
                return post
            }
            self.loaded = ready
            self.rebuild()
        }
    }

    private func matching(_ ids: [Int32]) -> [CatalogPost] {
        return ids.compactMap { id in self.posts.first(where: { $0.id == id }) }
    }

    private func makeCard(_ post: CatalogPost, parent: UIView) -> CatalogPostButton {
        let card = CatalogPostButton(post: post, source: self.source, theme: self.theme)
        card.addTarget(self, action: #selector(self.selectCard(_:)), for: .touchUpInside)
        parent.addSubview(card)
        return card
    }

    private func rebuild() {
        for view in self.featured { view.removeFromSuperview() }
        for view in self.categories { view.removeFromSuperview() }
        for view in self.recentCards { view.removeFromSuperview() }
        for view in self.cards { view.removeFromSuperview() }
        self.featured.removeAll()
        self.categories.removeAll()
        self.recentCards.removeAll()
        self.cards.removeAll()
        for (_, button, rows) in self.collections {
            button.removeFromSuperview()
            for row in rows { row.removeFromSuperview() }
        }
        self.collections.removeAll()
        let recent = Array(self.posts.lazy.filter { $0.inTail }.prefix(self.board.recentLimit))
        if let section = self.section {
            let selected = section.id == "recent" ? recent : self.matching(section.ids)
            self.cards = selected.map { self.makeCard($0, parent: self.scroll) }
            self.back.setTitle("‹  " + section.title(self.ru), for: .normal)
            self.back.accessibilityLabel = self.ru ? "Вернуться в каталог" : "Back to catalog"
        } else {
            for post in self.matching(self.board.group("hero")?.ids ?? []) {
                let card = CatalogBanner(post: post, card: post.style, ru: self.ru, title: post.title, source: self.source, theme: self.theme)
                card.addTarget(self, action: #selector(self.selectBanner(_:)), for: .touchUpInside)
                self.hero.addSubview(card)
                self.featured.append(card)
            }
            self.pages.numberOfPages = self.featured.count
            if !self.featured.isEmpty {
                self.heroIndex = min(self.heroIndex, self.featured.count - 1)
                self.pages.currentPage = self.heroIndex
            }
            for (i, group) in self.board.sections.enumerated() where !self.matching(group.ids).isEmpty {
                let button = UIButton(type: .custom)
                button.tag = i
                button.layer.cornerRadius = 16.0
                button.clipsToBounds = true
                button.titleLabel?.numberOfLines = 2
                button.titleLabel?.textAlignment = .center
                button.titleLabel?.adjustsFontSizeToFitWidth = true
                let colors = [catalogColor(0x4398ff), catalogColor(0x9b69f5), catalogColor(0xf6a827), catalogColor(0xf44973)]
                button.backgroundColor = colors[i % colors.count].withAlphaComponent(0.17)
                let title = NSMutableAttributedString(string: group.symbol + "\n", attributes: [.font: UIFont.systemFont(ofSize: 31)])
                title.append(NSAttributedString(string: group.title(self.ru), attributes: [
                    .font: UIFont.systemFont(ofSize: 12.5, weight: .semibold),
                    .foregroundColor: self.theme.list.itemPrimaryTextColor
                ]))
                button.setAttributedTitle(title, for: .normal)
                button.accessibilityLabel = group.title(self.ru)
                button.addTarget(self, action: #selector(self.selectSection(_:)), for: .touchUpInside)
                self.sectionRail.addSubview(button)
                self.categories.append(button)
            }
            self.recentButton.setTitle((self.ru ? "Свежие" : "Recent") + "   " + String(recent.count) + "  ›", for: .normal)
            self.recentCards = recent.map { self.makeCard($0, parent: self.fresh) }
            for (i, block) in self.board.blocks.enumerated() where !block.automatic && block.id != "hero" {
                let posts = self.matching(block.ids)
                guard !posts.isEmpty else { continue }
                let button = UIButton(type: .system)
                button.tag = i
                button.contentHorizontalAlignment = .left
                button.titleLabel?.font = .systemFont(ofSize: 19, weight: .bold)
                button.setTitleColor(self.theme.list.itemPrimaryTextColor, for: .normal)
                button.setTitle(block.title(self.ru) + "  ›", for: .normal)
                button.addTarget(self, action: #selector(self.selectCollection(_:)), for: .touchUpInside)
                self.scroll.addSubview(button)
                self.collections.append((block, button, posts.prefix(3).map { self.makeCard($0, parent: self.scroll) }))
            }
        }
        self.setNeedsLayout()
    }

    private func showMessage(_ id: Int32) {
        guard self.posts.contains(where: { $0.id == id }) else { return }
        if !self.preview { self.displayCatalog(false, animated: true) }
        self.openPost?(id)
    }

    @objc private func selectCard(_ sender: CatalogPostButton) {
        self.showMessage(sender.id)
    }

    @objc private func selectBanner(_ sender: CatalogBanner) {
        if let id = sender.postId { self.showMessage(id) }
    }

    @objc private func selectPage() {
        self.hero.setContentOffset(CGPoint(x: CGFloat(self.pages.currentPage) * self.hero.bounds.width, y: 0.0),
                                   animated: !UIAccessibility.isReduceMotionEnabled)
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        if scrollView === self.hero && !self.featured.isEmpty && self.hero.bounds.width > 0.0 {
            self.heroIndex = min(self.featured.count - 1, max(0, Int((self.hero.contentOffset.x / self.hero.bounds.width).rounded())))
            self.pages.currentPage = self.heroIndex
        }
    }

    @objc private func selectSection(_ sender: UIButton) {
        guard self.board.sections.indices.contains(sender.tag) else { return }
        self.open(self.board.sections[sender.tag])
    }

    @objc private func selectRecent() {
        if let block = self.board.group("recent") { self.open(block) }
    }

    @objc private func selectCollection(_ sender: UIButton) {
        guard self.board.blocks.indices.contains(sender.tag) else { return }
        self.open(self.board.blocks[sender.tag])
    }

    private func open(_ section: CatalogSection) {
        self.homeOffset = max(0.0, self.scroll.contentOffset.y)
        self.section = section
        self.isList = !self.preview && UserDefaults.standard.bool(forKey: self.key + section.id)
        self.mode.selectedSegmentIndex = self.isList ? 1 : 0
        self.showPage(offset: 0.0)
    }

    @objc private func home() {
        self.section = nil
        self.showPage(offset: self.homeOffset)
    }

    private func showPage(offset: CGFloat) {
        self.rebuild()
        self.layoutIfNeeded()
        self.scroll.setContentOffset(CGPoint(x: 0.0, y: min(offset, max(0, self.scroll.contentSize.height - self.scroll.bounds.height))), animated: false)
        if !UIAccessibility.isReduceMotionEnabled {
            self.body.alpha = 0.0
            self.body.transform = CGAffineTransform(translationX: self.section == nil ? -22.0 : 22.0, y: 0.0)
            UIView.animate(withDuration: 0.32, delay: 0.0, usingSpringWithDamping: 0.92, initialSpringVelocity: 0.0,
                           options: [.allowUserInteraction, .beginFromCurrentState], animations: {
                self.body.alpha = 1.0
                self.body.transform = .identity
            }, completion: nil)
        }
        let focus: UIView = self.section == nil ? self.scroll : self.back
        if #available(iOS 11.0, *) {
            UIAccessibility.post(notification: .layoutChanged, argument: focus)
        }
    }

    @objc private func changeMode() {
        guard let section = self.section else { return }
        self.isList = self.mode.selectedSegmentIndex == 1
        if !self.preview { UserDefaults.standard.set(self.isList, forKey: self.key + section.id) }
        self.setNeedsLayout()
        UIView.animate(withDuration: UIAccessibility.isReduceMotionEnabled ? 0.0 : 0.4,
                       delay: 0.0, usingSpringWithDamping: 0.93, initialSpringVelocity: 0.0,
                       options: [.beginFromCurrentState, .allowUserInteraction], animations: {
            self.layoutIfNeeded()
        }, completion: nil)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = self.bounds.width
        guard w > 80.0 else { return }
        let h = max(0.0, self.bounds.height - self.headerHeight)
        self.header.frame = CGRect(x: 0.0, y: 0.0, width: w, height: self.headerHeight)
        self.tabs.frame = CGRect(x: 15.0, y: 6.0, width: w - (self.manage.isHidden ? 30.0 : 68.0), height: 35.0)
        self.manage.frame = CGRect(x: w - 50, y: 1, width: 44, height: 45)
        self.body.bounds.size = CGSize(width: w, height: h)
        self.body.center = CGPoint(x: w * 0.5, y: self.headerHeight + h * 0.5)
        guard self.showCatalog else { return }

        let detail = self.section != nil
        let controlsHeight: CGFloat = detail ? 50 : 0
        self.scroll.frame = CGRect(x: 0, y: controlsHeight, width: w, height: max(0, h - controlsHeight))
        let empty = detail ? self.cards.isEmpty : self.posts.isEmpty
        let width = w - 32.0
        let row: CGFloat = 84.0
        var y: CGFloat = 12.0
        self.hero.isHidden = self.featured.isEmpty
        self.pages.isHidden = self.featured.count < 2
        self.sectionsTitle.isHidden = self.categories.isEmpty
        self.fresh.isHidden = self.recentCards.isEmpty
        self.recentButton.isHidden = self.recentCards.isEmpty
        self.sectionRail.isHidden = self.categories.isEmpty
        self.mode.isHidden = !detail || empty
        self.back.isHidden = !detail
        self.notice.isHidden = !empty
        if detail {
            let switchWidth = min(158.0, width * 0.5)
            self.mode.frame = CGRect(x: w - switchWidth - 16.0, y: y, width: switchWidth, height: 34.0)
            self.back.frame = CGRect(x: 16.0, y: y - 5.0, width: width - switchWidth - 8.0, height: 44.0)
        } else {
            for block in self.board.blocks {
                switch block.id {
                case "hero" where !self.featured.isEmpty:
                    let height = min(218.0, max(158.0, floor(width * 0.55)))
                    let index = self.heroIndex
                    self.hero.frame = CGRect(x: 10.0, y: y, width: w - 20.0, height: height)
                    let step = self.hero.bounds.width
                    self.hero.contentSize = CGSize(width: step * CGFloat(self.featured.count), height: height)
                    for (i, card) in self.featured.enumerated() {
                        card.frame = CGRect(x: step * CGFloat(i) + 6, y: 0, width: width, height: height)
                    }
                    if !self.hero.isTracking && !self.hero.isDragging && !self.hero.isDecelerating {
                        self.hero.contentOffset = CGPoint(x: CGFloat(index) * step, y: 0)
                    }
                    self.pages.frame = CGRect(x: 16, y: y + height, width: width, height: 31)
                    y += height + (self.featured.count > 1 ? 34 : 16)
                case "sections" where !self.categories.isEmpty:
                    self.sectionsTitle.frame = CGRect(x: 16, y: y, width: width, height: 30)
                    y += 41
                    let count = min(self.categories.count, 4)
                    let cell = min(118.0, (width - 10 * CGFloat(count - 1)) / CGFloat(count))
                    self.sectionRail.frame = CGRect(x: 0, y: y, width: w, height: 78)
                    for (i, category) in self.categories.enumerated() {
                        category.frame = CGRect(x: 16 + CGFloat(i) * (cell + 10), y: 0, width: cell, height: 78)
                    }
                    self.sectionRail.contentSize = CGSize(width: CGFloat(self.categories.count) * (cell + 10) + 22, height: 78)
                    y += 94
                case "recent" where !self.recentCards.isEmpty:
                    self.recentButton.frame = CGRect(x: 16, y: y, width: width, height: 44)
                    y += 49
                    let cardWidth = min(195.0, floor(width * 0.44))
                    let height = floor(cardWidth * 0.78) + 49.0
                    self.fresh.frame = CGRect(x: 0, y: y, width: w, height: height)
                    for (i, card) in self.recentCards.enumerated() {
                        card.frame = CGRect(x: 16 + CGFloat(i) * (cardWidth + 12), y: 0, width: cardWidth, height: height)
                    }
                    self.fresh.contentSize = CGSize(width: CGFloat(self.recentCards.count) * (cardWidth + 12) + 20, height: height)
                    y += height + 12
                default:
                    if let (_, button, rows) = self.collections.first(where: { $0.0.id == block.id }) {
                        button.frame = CGRect(x: 16, y: y, width: width, height: 44)
                        y += 44
                        for card in rows {
                            card.compact = true
                            card.frame = CGRect(x: 16, y: y, width: width, height: row)
                            y += row
                        }
                        y += 12
                    }
                }
            }
        }

        if empty {
            self.notice.text = self.loaded ? (self.ru ? "Нет доступных публикаций" : "No posts available")
                                          : (self.ru ? "Загрузка публикаций…" : "Loading posts…")
            self.notice.frame = CGRect(x: 16.0, y: max(y, (self.scroll.bounds.height - 70.0) * 0.5), width: width, height: 70.0)
        }
        let list = !detail || self.isList
        let cellWidth = list ? width : floor((width - 12.0) * 0.5)
        let cellHeight = list ? row : floor(cellWidth * 0.81) + 49.0
        let step = cellHeight + (list ? 0.0 : 14.0)
        for (i, card) in self.cards.enumerated() {
            card.compact = list
            let column = list ? 0 : i % 2
            let line = list ? i : i / 2
            card.frame = CGRect(x: 16.0 + CGFloat(column) * (cellWidth + 12.0),
                                y: y + CGFloat(line) * step, width: cellWidth, height: cellHeight)
            card.setNeedsLayout()
            card.layoutIfNeeded()
        }
        let total = y + CGFloat(list ? self.cards.count : (self.cards.count + 1) / 2) * step + 18.0
        self.scroll.contentSize = CGSize(width: w, height: total)
    }
}
