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
    private let role = UIButton(type: .system)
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
        let title = UILabel()
        title.text = self.source.title
        title.font = .systemFont(ofSize: 17, weight: .semibold)
        title.adjustsFontSizeToFitWidth = true
        title.minimumScaleFactor = 0.76
        let handle = UILabel()
        handle.text = "@designers  ·  демо"
        handle.font = .systemFont(ofSize: 13)
        handle.textColor = .secondaryLabel
        let channel = UIStackView(arrangedSubviews: [title, handle])
        channel.axis = .vertical
        channel.spacing = 2
        let header = UIStackView(arrangedSubviews: [photo, channel, self.role])
        header.alignment = .center
        header.spacing = 10
        self.role.setContentCompressionResistancePriority(.required, for: .horizontal)
        self.role.setContentHuggingPriority(.required, for: .horizontal)
        self.role.showsMenuAsPrimaryAction = true
        self.role.accessibilityHint = "Выбрать роль в демо"
        self.updateRole()

        self.feed.dataSource = self
        self.feed.delegate = self
        self.feed.separatorStyle = .none
        self.feed.estimatedRowHeight = 350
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
            self?.feed.accessibilityElementsHidden = visible
            self?.feed.scrollsToTop = !visible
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
            self.catalog.displayPublished(self.source.published)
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
        var config = UIButton.Configuration.tinted()
        config.cornerStyle = .capsule
        config.buttonSize = .small
        config.title = name
        config.image = UIImage(systemName: "chevron.down", withConfiguration: UIImage.SymbolConfiguration(pointSize: 10, weight: .bold))
        config.imagePlacement = .trailing
        config.imagePadding = 5
        self.role.configuration = config
        self.role.accessibilityLabel = "Роль в демо, " + name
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
        self.feed.scrollToRow(at: path, at: .middle, animated: false)
        self.feed.layoutIfNeeded()
        DispatchQueue.main.asyncAfter(deadline: .now() + (UIAccessibility.isReduceMotionEnabled ? 0 : 0.28)) { [weak self] in
            guard let self, self.focus == id, let cell = self.feed.cellForRow(at: path) as? FeedCell,
                  cell.postId == id else { return }
            cell.highlightPost()
            UIAccessibility.post(notification: .layoutChanged, argument: cell)
        }
    }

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
        let player = AVPlayerViewController()
        player.player = AVPlayer(url: url)
        self.present(player, animated: true) { player.player?.play() }
    }
}

private final class FeedCell: UITableViewCell {
    private let bubble = UIStackView()
    private let image = UIImageView()
    private let play = UIImageView(image: UIImage(systemName: "play.circle.fill"))
    private let headline = UILabel()
    private let body = UILabel()
    private let footer = UILabel()
    private(set) var postId: Int32?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        self.selectionStyle = .none
        self.backgroundColor = .clear
        self.bubble.axis = .vertical
        self.bubble.spacing = 6
        self.bubble.isLayoutMarginsRelativeArrangement = true
        self.bubble.layoutMargins = UIEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)
        self.bubble.layer.cornerRadius = 18
        self.bubble.layer.cornerCurve = .continuous
        self.bubble.backgroundColor = .secondarySystemGroupedBackground
        self.bubble.translatesAutoresizingMaskIntoConstraints = false
        self.contentView.addSubview(self.bubble)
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
        self.play.tintColor = .white
        self.play.layer.shadowOpacity = 0.4
        self.play.layer.shadowRadius = 6
        self.play.layer.shadowOffset = .zero
        self.play.translatesAutoresizingMaskIntoConstraints = false
        self.image.addSubview(self.play)
        self.headline.font = .systemFont(ofSize: 17, weight: .semibold)
        self.headline.numberOfLines = 0
        self.body.font = .systemFont(ofSize: 16)
        self.body.numberOfLines = 0
        self.footer.font = .systemFont(ofSize: 12)
        self.footer.textAlignment = .right
        self.footer.textColor = .secondaryLabel
        self.footer.numberOfLines = 0
        for child in [byline, self.image, self.headline, self.body, self.footer] as [UIView] {
            self.bubble.addArrangedSubview(child)
        }
        let height = self.image.heightAnchor.constraint(equalTo: self.image.widthAnchor, multiplier: 0.66)
        height.priority = UILayoutPriority(999)
        let width = self.bubble.widthAnchor.constraint(equalTo: self.contentView.widthAnchor, multiplier: 0.90)
        width.priority = UILayoutPriority(999)
        NSLayoutConstraint.activate([
            self.bubble.leadingAnchor.constraint(equalTo: self.contentView.leadingAnchor, constant: 10),
            self.bubble.trailingAnchor.constraint(lessThanOrEqualTo: self.contentView.trailingAnchor, constant: -10),
            self.bubble.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 5),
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
        self.body.text = post.message.body
        self.body.isHidden = post.message.body.isEmpty
        let parts = [post.message.author, video ? post.message.duration : nil, post.caption]
        self.footer.text = parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "   ·   ")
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
