import UIKit
import AVKit
import AVFoundation

@main
final class CatalogDemoApp: UIResponder, UIApplicationDelegate {}

final class CatalogScene: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        self.window = window
        do {
            window.rootViewController = DesignersController(source: try CatalogSource())
        } catch {
            let screen = UIViewController()
            screen.view.backgroundColor = .systemBackground
            let message = UILabel()
            message.textAlignment = .center
            message.numberOfLines = 0
            message.text = "Не удалось открыть демо @designers.\nДанные на устройстве сохранены.\n\n" + error.localizedDescription
            message.translatesAutoresizingMaskIntoConstraints = false
            screen.view.addSubview(message)
            NSLayoutConstraint.activate([
                message.leadingAnchor.constraint(equalTo: screen.view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
                message.trailingAnchor.constraint(equalTo: screen.view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
                message.centerYAnchor.constraint(equalTo: screen.view.centerYAnchor)
            ])
            window.rootViewController = screen
        }
        window.makeKeyAndVisible()
    }
}

private final class DesignersController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let source: CatalogSource
    private let catalog: ChannelCatalogView
    private let role = UIButton(type: .custom)
    private let roleName = UILabel()
    private let feed = UITableView(frame: .zero, style: .plain)
    private var needsLatest = true
    private var focus: Int32?

    init(source: CatalogSource) {
        self.source = source
        self.catalog = ChannelCatalogView(source: source, theme: CatalogTheme(), russian: true)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .systemBackground
        let photo = UIImageView()
        photo.clipsToBounds = true
        photo.layer.cornerRadius = 19
        photo.contentMode = .scaleAspectFill
        if let url = CatalogMessage.resource("channel", "jpg") {
            photo.image = UIImage(contentsOfFile: url.path)
        }
        photo.layer.borderWidth = 2
        photo.layer.borderColor = UIColor.white.withAlphaComponent(0.9).cgColor
        let title = UILabel()
        title.text = self.source.title
        title.font = .systemFont(ofSize: 15.5, weight: .semibold)
        title.adjustsFontSizeToFitWidth = true
        title.minimumScaleFactor = 0.75
        let badge = UIImageView(image: UIImage(systemName: "checkmark.seal.fill"))
        badge.preferredSymbolConfiguration = UIImage.SymbolConfiguration(paletteColors: [.white,.systemBlue])
        badge.contentMode = .scaleAspectFit
        let line = UIStackView(arrangedSubviews: [title, badge])
        line.spacing = 4
        self.roleName.font = .systemFont(ofSize: 12)
        self.roleName.textColor = .secondaryLabel
        self.roleName.adjustsFontSizeToFitWidth = true
        self.roleName.textAlignment = .center
        let channel = UIStackView(arrangedSubviews: [line, self.roleName])
        channel.axis = .vertical
        channel.alignment = .center
        channel.isUserInteractionEnabled = false
        channel.isAccessibilityElement = false
        channel.spacing = 1
        let glass = UIVisualEffectView(effect: UIBlurEffect(style: .systemThinMaterial))
        glass.clipsToBounds = true
        glass.layer.cornerRadius = 23
        glass.layer.cornerCurve = .continuous
        glass.layer.borderWidth = 0.5
        glass.layer.borderColor = UIColor.white.withAlphaComponent(0.7).cgColor
        glass.isUserInteractionEnabled = false
        self.role.addSubview(glass)
        self.role.addSubview(channel)
        self.role.showsMenuAsPrimaryAction = true
        self.role.accessibilityHint = "Выбрать роль в демо"
        self.updateRole()
        let back = UIButton(type: .system)
        back.backgroundColor = .secondarySystemGroupedBackground
        back.layer.cornerRadius = 21
        back.tintColor = .label
        back.setImage(catalogIcon("chevron.left", 17, weight: .semibold), for: .normal)
        back.accessibilityLabel = "Назад"
        back.addAction(UIAction { [weak self] _ in self?.catalog.navigateBack() }, for: .touchUpInside)
        let header = UIView()
        for item in [glass, channel, self.role, back, photo] as [UIView] {
            item.translatesAutoresizingMaskIntoConstraints = false
            if item.superview == nil { header.addSubview(item) }
        }
        for item in [back,self.role,photo] as [UIView] {
            item.layer.shadowColor = UIColor.black.cgColor
            item.layer.shadowOpacity = 0.09
            item.layer.shadowOffset = CGSize(width: 0, height: 2)
            item.layer.shadowRadius = 5
        }

        self.feed.dataSource = self
        self.feed.delegate = self
        self.feed.separatorStyle = .none
        self.feed.estimatedRowHeight = 480
        self.feed.rowHeight = UITableView.automaticDimension
        self.feed.contentInsetAdjustmentBehavior = .never
        self.feed.register(FeedCell.self, forCellReuseIdentifier: "post")
        let wallpaper = UIImageView()
        wallpaper.contentMode = .scaleAspectFill
        wallpaper.clipsToBounds = true
        wallpaper.backgroundColor = UIColor(red: 0.82, green: 0.90, blue: 0.83, alpha: 1)
        if let url = CatalogMessage.resource("wallpaper", "png") {
            wallpaper.image = UIImage(contentsOfFile: url.path)
        }
        self.feed.backgroundView = wallpaper

        for child in [header, self.feed, self.catalog] as [UIView] {
            child.translatesAutoresizingMaskIntoConstraints = false
            self.view.addSubview(child)
        }
        let safe = self.view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            photo.heightAnchor.constraint(equalToConstant: 38), photo.widthAnchor.constraint(equalTo: photo.heightAnchor),
            photo.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            photo.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            back.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            back.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            back.widthAnchor.constraint(equalToConstant: 42),
            back.heightAnchor.constraint(equalToConstant: 42),
            self.role.centerXAnchor.constraint(equalTo: header.centerXAnchor),
            self.role.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            self.role.widthAnchor.constraint(lessThanOrEqualToConstant: 228),
            self.role.widthAnchor.constraint(lessThanOrEqualTo: header.widthAnchor, constant: -104),
            self.role.widthAnchor.constraint(equalTo: channel.widthAnchor, constant: 42),
            self.role.heightAnchor.constraint(equalToConstant: 46),
            glass.leadingAnchor.constraint(equalTo: self.role.leadingAnchor),
            glass.trailingAnchor.constraint(equalTo: self.role.trailingAnchor),
            glass.topAnchor.constraint(equalTo: self.role.topAnchor),
            glass.bottomAnchor.constraint(equalTo: self.role.bottomAnchor),
            channel.centerXAnchor.constraint(equalTo: self.role.centerXAnchor),
            channel.centerYAnchor.constraint(equalTo: self.role.centerYAnchor),
            badge.widthAnchor.constraint(equalToConstant: 16),
            header.topAnchor.constraint(equalTo: safe.topAnchor),
            header.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 14),
            header.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -12),
            header.heightAnchor.constraint(equalToConstant: 54),
            self.catalog.topAnchor.constraint(equalTo: header.bottomAnchor),
            self.catalog.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            self.catalog.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            self.catalog.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
            self.feed.topAnchor.constraint(equalTo: self.catalog.topAnchor, constant: ChannelCatalogView.barHeight),
            self.feed.leadingAnchor.constraint(equalTo: self.catalog.leadingAnchor),
            self.feed.trailingAnchor.constraint(equalTo: self.catalog.trailingAnchor),
            self.feed.bottomAnchor.constraint(equalTo: self.catalog.bottomAnchor)
        ])

        self.catalog.visibilityChanged = { [weak self] visible in
            if visible { self?.focus = nil }
            self?.feed.accessibilityElementsHidden = visible
            self?.feed.scrollsToTop = !visible
        }
        self.catalog.videoAction = { [weak self] id in
            guard let self, let post = self.source.posts.first(where: { $0.id == id }),
                  let url = self.source.video(post) else { return nil }
            return { [weak self] in self?.play(url) }
        }
        self.catalog.originalURL = { id in id > 0 ? URL(string: "https://t.me/designers/\(id)") : nil }
        self.catalog.feedSnapshot = { [weak self] in self?.feed.snapshotView(afterScreenUpdates: false) }
        self.catalog.feedMedia = { [weak self] id in
            guard let self else { return nil }
            for case let cell as FeedCell in self.feed.visibleCells where cell.postId == id {
                if let media = cell.mediaView, self.feed.bounds.intersects(media.convert(media.bounds, to: self.feed)) {
                    return media
                }
            }
            return nil
        }
        self.catalog.openPost = { [weak self] id in self?.showPost(id) }
        self.catalog.didPublish = { [weak self] in
            self?.chooseRole(admin: false)
            UIAccessibility.post(notification: .announcement, argument: "Каталог опубликован. Режим подписчика.")
        }
        self.source.onNewPost = { [weak self] in
            guard let self else { return }
            self.needsLatest = true
            self.feed.reloadData()
            self.view.setNeedsLayout()
            self.catalog.displayPublished(self.source.published, newPost: true)
        }
        self.catalog.displayPublished(self.source.published)
    }

    private func chooseRole(admin: Bool) {
        guard self.source.isAdmin != admin, self.presentedViewController == nil else { return }
        self.source.isAdmin = admin
        self.catalog.updateAccess()
        self.updateRole()
        UIView.animate(withDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.26,
                       delay: 0, usingSpringWithDamping: 0.92, initialSpringVelocity: 0,
                       options: [.beginFromCurrentState, .allowUserInteraction],
                       animations: { self.view.layoutIfNeeded() }, completion: nil)
    }

    private func updateRole() {
        let admin = self.source.isAdmin
        let name = admin ? "Админ" : "Подписчик"
        self.roleName.text = "@designers"
        self.role.accessibilityLabel = "Telegram Designers, роль в демо, " + name
        self.role.menu = UIMenu(title: "Демо на этом устройстве", children: [
            UIAction(title: "Админ", image: UIImage(systemName: "square.and.pencil"), state: admin ? .on : .off) { [weak self] _ in
                self?.chooseRole(admin: true)
            },
            UIAction(title: "Подписчик", image: UIImage(systemName: "person"), state: admin ? .off : .on) { [weak self] _ in
                self?.chooseRole(admin: false)
            }
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard self.needsLatest, self.feed.bounds.height > 0, !self.source.posts.isEmpty else { return }
        self.needsLatest = false
        self.feed.scrollToRow(at: IndexPath(row: self.source.posts.count - 1, section: 0), at: .bottom, animated: false)
    }

    private func showPost(_ id: Int32) {
        guard let index = self.source.posts.firstIndex(where: { $0.id == id }) else { return }
        self.needsLatest = false
        let path = IndexPath(row: self.source.posts.count - 1 - index, section: 0)
        self.focus = id
        // First pass realizes self-sizing rows. Align again with the measured heights.
        UIView.performWithoutAnimation {
            self.feed.layoutIfNeeded()
            self.feed.scrollToRow(at: path, at: .top, animated: false)
            self.feed.layoutIfNeeded()
            self.alignPost(path, id: id)
        }
        DispatchQueue.main.async { [weak self] in self?.alignPost(path, id: id) }
        DispatchQueue.main.asyncAfter(deadline: .now() + (CatalogMotion.enabled ? 0.58 : 0)) { [weak self] in
            guard let self, self.focus == id, let cell = self.feed.cellForRow(at: path) as? FeedCell,
                  cell.postId == id else { return }
            cell.highlightPost()
            UIAccessibility.post(notification: .layoutChanged, argument: cell)
        }
    }

    private func alignPost(_ path: IndexPath, id: Int32) {
        guard self.focus == id, !self.feed.isTracking, !self.feed.isDragging,
              self.source.posts.indices.contains(path.row), self.post(path).id == id else { return }
        self.feed.layoutIfNeeded()
        let maxY = max(0, self.feed.contentSize.height-self.feed.bounds.height)
        let y = min(maxY, max(0, self.feed.rectForRow(at: path).minY))
        if abs(self.feed.contentOffset.y-y) > 0.5 {
            self.feed.setContentOffset(CGPoint(x: 0, y: y), animated: false)
            self.feed.layoutIfNeeded()
        }
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) { self.focus = nil }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { self.source.posts.count }

    private func post(_ path: IndexPath) -> CatalogPost { self.source.posts[self.source.posts.count - 1 - path.row] }

    func tableView(_ tableView: UITableView, cellForRowAt path: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "post", for: path) as! FeedCell
        cell.display(self.post(path), source: self.source)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt path: IndexPath) {
        tableView.deselectRow(at: path, animated: false)
        guard let url = self.source.video(self.post(path)) else { return }
        self.play(url)
    }

    private func play(_ url: URL) {
        let player = AVPlayerViewController()
        player.player = AVPlayer(url: url)
        self.present(player, animated: true) { player.player?.play() }
    }
}

private final class FeedCell: UITableViewCell {
    private let bubble = UIStackView()
    private let image = UIImageView()
    var mediaView: UIView? { self.image.isHidden ? nil : self.image }
    private let play = UIImageView(image: UIImage(systemName: "play.circle.fill"))
    private let headline = UILabel()
    private let body = UILabel()
    private let footer = UILabel()
    private let day = UILabel()
    private let stamp = CatalogStamp(frame: .zero)
    private(set) var postId: Int32?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        self.selectionStyle = .none
        self.backgroundColor = .clear
        self.bubble.axis = .vertical
        self.bubble.spacing = 8
        self.bubble.isLayoutMarginsRelativeArrangement = true
        self.bubble.layoutMargins = UIEdgeInsets(top: 8, left: 9, bottom: 10, right: 9)
        self.bubble.layer.cornerRadius = 18
        self.bubble.layer.cornerCurve = .continuous
        self.bubble.backgroundColor = .secondarySystemGroupedBackground
        self.bubble.translatesAutoresizingMaskIntoConstraints = false
        self.contentView.addSubview(self.bubble)
        self.day.font = .systemFont(ofSize: 12, weight: .medium)
        self.day.textColor = .white
        self.day.textAlignment = .center
        self.day.backgroundColor = UIColor(red: 0.12, green: 0.32, blue: 0.24, alpha: 0.52)
        self.day.layer.cornerRadius = 11
        self.day.clipsToBounds = true
        self.day.translatesAutoresizingMaskIntoConstraints = false
        self.contentView.addSubview(self.day)
        self.stamp.translatesAutoresizingMaskIntoConstraints = false
        self.image.addSubview(self.stamp)
        let byline = UILabel()
        byline.text = "Telegram Designers"
        byline.font = .systemFont(ofSize: 14, weight: .semibold)
        byline.textColor = .systemBlue
        self.image.backgroundColor = .tertiarySystemFill
        self.image.contentMode = .scaleAspectFill
        self.image.layer.cornerRadius = 10
        self.image.clipsToBounds = true
        self.image.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        self.image.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        self.play.image = UIImage(systemName: "play.fill")
        self.play.contentMode = .center
        self.play.layer.cornerRadius = 26
        self.play.backgroundColor = UIColor.black.withAlphaComponent(0.53)
        self.play.tintColor = .white
        self.play.layer.shadowOpacity = 0.4
        self.play.layer.shadowRadius = 6
        self.play.layer.shadowOffset = .zero
        self.play.translatesAutoresizingMaskIntoConstraints = false
        self.image.addSubview(self.play)
        self.headline.font = .systemFont(ofSize: 17.5, weight: .semibold)
        self.headline.numberOfLines = 0
        self.body.font = .systemFont(ofSize: 16.5)
        self.body.numberOfLines = 0
        self.footer.font = .systemFont(ofSize: 12)
        self.footer.textAlignment = .left
        self.footer.textColor = .secondaryLabel
        self.footer.numberOfLines = 0
        for child in [byline, self.image, self.headline, self.body, self.footer] as [UIView] {
            self.bubble.addArrangedSubview(child)
        }
        let height = self.image.heightAnchor.constraint(equalTo: self.image.widthAnchor, multiplier: 0.80)
        height.priority = UILayoutPriority(999)
        let width = self.bubble.widthAnchor.constraint(equalTo: self.contentView.widthAnchor, multiplier: 0.87)
        width.priority = UILayoutPriority(999)
        NSLayoutConstraint.activate([
            self.bubble.leadingAnchor.constraint(equalTo: self.contentView.leadingAnchor, constant: 10),
            self.bubble.trailingAnchor.constraint(lessThanOrEqualTo: self.contentView.trailingAnchor, constant: -10),
            self.day.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 8),
            self.day.centerXAnchor.constraint(equalTo: self.contentView.centerXAnchor),
            self.day.widthAnchor.constraint(greaterThanOrEqualToConstant: 80),
            self.day.heightAnchor.constraint(equalToConstant: 22),
            self.stamp.leadingAnchor.constraint(equalTo: self.image.leadingAnchor, constant: 6),
            self.stamp.topAnchor.constraint(equalTo: self.image.topAnchor, constant: 6),
            self.stamp.widthAnchor.constraint(greaterThanOrEqualToConstant: 36),
            self.stamp.heightAnchor.constraint(equalToConstant: 18),
            self.bubble.topAnchor.constraint(equalTo: self.day.bottomAnchor, constant: 10),
            self.bubble.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -5),
            self.bubble.widthAnchor.constraint(lessThanOrEqualToConstant: 470), width, height,
            self.play.widthAnchor.constraint(equalToConstant: 54),
            self.play.heightAnchor.constraint(equalToConstant: 54),
            self.play.centerXAnchor.constraint(equalTo: self.image.centerXAnchor),
            self.play.centerYAnchor.constraint(equalTo: self.image.centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) { return nil }

    func display(_ post: CatalogPost, source: CatalogSource) {
        self.postId = post.id
        self.bubble.layer.removeAllAnimations()
        self.bubble.backgroundColor = .secondarySystemGroupedBackground
        self.image.image = source.thumbnail(post)
        let video = source.video(post) != nil
        self.image.isHidden = self.image.image == nil && !video
        self.play.isHidden = !video
        self.headline.text = post.title
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 2
        self.body.attributedText = NSAttributedString(string: post.message.body, attributes: [.paragraphStyle: paragraph])
        self.body.isHidden = post.message.body.isEmpty
        self.day.text = post.caption.components(separatedBy: "   ·   ").first
        self.stamp.display(post.duration)
        let metrics = NSMutableAttributedString(string: "")
        if let author = post.author {
            metrics.append(NSAttributedString(string: author + "\n", attributes: [.foregroundColor: UIColor.systemBlue,
                .font: UIFont.systemFont(ofSize: 14, weight: .medium)]))
        }
        if post.views != nil || post.likes != nil {
            metrics.append(catalogMetrics(post, color: .secondaryLabel, ru: true, size: 12))
        }
        self.footer.attributedText = metrics
        self.footer.isHidden = metrics.length == 0
        self.isAccessibilityElement = true
        self.accessibilityLabel = [source.title, post.title, post.message.body, self.footer.text ?? ""].joined(separator: ". ")
        self.accessibilityTraits = video ? .button : .staticText
        self.accessibilityHint = video ? "Воспроизвести видео" : nil
    }

    func highlightPost() {
        self.bubble.backgroundColor = .systemTeal.withAlphaComponent(0.35)
        UIView.animate(withDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.8, delay: 0.28,
                       options: [.allowUserInteraction, .beginFromCurrentState], animations: {
            self.bubble.backgroundColor = .secondarySystemGroupedBackground
        }, completion: nil)
    }
}
