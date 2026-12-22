import Foundation
import UIKit

class CatalogForm: CatalogPage, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    let stack = UIStackView()
    private var onMedia: ((UIImage?, URL?) -> Void)?

    init(session: CatalogAdminSession, title: String) {
        super.init(session, title: title, content: CatalogScrollView())
    }
    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.content.alwaysBounceVertical = true
        self.stack.axis = .vertical
        self.stack.spacing = 14
        self.stack.translatesAutoresizingMaskIntoConstraints = false
        self.content.addSubview(self.stack)
        let guide = self.content.contentLayoutGuide
        NSLayoutConstraint.activate([
            self.stack.topAnchor.constraint(equalTo: guide.topAnchor, constant: 16),
            self.stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 16),
            self.stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -16),
            self.stack.widthAnchor.constraint(equalTo: self.content.frameLayoutGuide.widthAnchor, constant: -32),
            self.stack.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -18)
        ])
    }

    @discardableResult
    func panel(_ items: [UIView]) -> UIStackView {
        let group = UIStackView(arrangedSubviews: items)
        group.axis = .vertical
        group.isLayoutMarginsRelativeArrangement = true
        group.layoutMargins = UIEdgeInsets(top: 14, left: 15, bottom: 14, right: 15)
        group.spacing = 8
        group.backgroundColor = self.paper
        group.layer.cornerRadius = 19
        self.stack.addArrangedSubview(group)
        return group
    }

    func label(_ name: String) -> UILabel {
        let view = self.formLabel(name, size: 13, bold: true)
        view.textColor = self.tone
        return view
    }

    func row(_ name: String, _ control: UIView) -> UIStackView {
        let title = self.formLabel(name, size: 16, bold: true)
        let stack = UIStackView(arrangedSubviews: [title, control])
        stack.spacing = 10
        stack.alignment = .center
        stack.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        control.setContentHuggingPriority(.required, for: .horizontal)
        control.accessibilityLabel = name
        return stack
    }

    func input(_ field: UITextField, _ name: String, _ text: String) {
        field.placeholder = name
        field.accessibilityLabel = name
        field.font = .systemFont(ofSize: 17, weight: .medium)
        field.textColor = self.ink
        field.text = text
        field.heightAnchor.constraint(equalToConstant: 37).isActive = true
        field.clearButtonMode = .whileEditing
    }

    func pickMedia(video: Bool, completion: @escaping (UIImage?, URL?) -> Void) {
        guard UIImagePickerController.isSourceTypeAvailable(.photoLibrary) else {
            self.session.notice(self.t("Галерея недоступна", "Photo library unavailable"))
            return
        }
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.mediaTypes = video ? ["public.image", "public.movie"] : ["public.image"]
        picker.delegate = self
        self.onMedia = completion
        self.present(picker, animated: true)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        self.onMedia = nil
        picker.dismiss(animated: true)
    }

    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        let callback = self.onMedia
        self.onMedia = nil
        let image = info[.originalImage] as? UIImage
        var file: URL?
        if let source = info[.mediaURL] as? URL {
            let path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension(source.pathExtension)
            do {
                try FileManager.default.copyItem(at: source, to: path)
                file = path
            } catch {
                picker.dismiss(animated: true) { [weak self] in self?.session.notice(self?.t("Не удалось открыть видео.", "Cannot open the video.") ?? "") }
                return
            }
        }
        picker.dismiss(animated: true) { callback?(image, file) }
    }

    func scaled(_ image: UIImage, limit: CGFloat) -> UIImage {
        let side = max(image.size.width, image.size.height)
        guard side > 0 else { return image }
        let scale = min(1.0, limit / side)
        let size = CGSize(width: max(1, floor(image.size.width * scale)), height: max(1, floor(image.size.height * scale)))
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

// UIKit's full material hides the underlying cards. Keep just a fraction of the blur
// and animate the wrapper so interactive sheet dismissal can be cancelled.
private final class CatalogBackdrop: UIView {
    private let material = UIVisualEffectView(effect: nil)
    private var blur: UIViewPropertyAnimator?
    private let amount: CGFloat

    init(amount: CGFloat) {
        self.amount = amount
        super.init(frame: .zero)
        self.alpha = 0
        self.isUserInteractionEnabled = false
        self.material.autoresizingMask = [.flexibleWidth,.flexibleHeight]
        self.addSubview(self.material)
    }

    required init?(coder: NSCoder) { return nil }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        self.blur?.stopAnimation(true)
        self.blur = nil
        self.material.effect = nil
        guard self.window != nil, !UIAccessibility.isReduceTransparencyEnabled else { return }
        self.material.frame = self.bounds
        let animator = UIViewPropertyAnimator(duration: 1, curve: .linear) { [weak self] in
            self?.material.effect = UIBlurEffect(style: .regular)
        }
        animator.fractionComplete = self.amount
        self.blur = animator
    }

    deinit { self.blur?.stopAnimation(true) }
}

final class CatalogPostSheet: UIViewController, UIGestureRecognizerDelegate {
    let post: CatalogPost
    let source: CatalogSource
    let theme: CatalogTheme
    let ru: Bool
    let section: String
    weak var origin: UIView?
    var open: (() -> UIView?)?
    private let blur = CatalogBackdrop(amount: 0.23)
    private let dim = UIControl()
    private let panel = UIView()
    private let scroll = CatalogScrollView()
    private weak var artwork: UIView?
    private var appeared = false
    private var closing = false
    var play: (() -> Void)?
    var original: URL?

    init(post: CatalogPost, source: CatalogSource, theme: CatalogTheme, ru: Bool, section: String) {
        self.post = post
        self.source = source
        self.theme = theme
        self.ru = ru
        self.section = section
        super.init(nibName: nil, bundle: nil)
        self.modalPresentationStyle = .overFullScreen
    }

    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        let palette = self.theme.list
        self.view.backgroundColor = .clear
        self.view.accessibilityViewIsModal = true
        self.panel.layer.cornerRadius = 30
        if #available(iOS 13.0, *) { self.panel.layer.cornerCurve = .continuous }
        self.panel.clipsToBounds = true
        self.panel.backgroundColor = palette.plainBackgroundColor.withAlphaComponent(1)
        self.dim.backgroundColor = UIColor.black.withAlphaComponent(0.27)
        self.dim.alpha = 0
        self.dim.isAccessibilityElement = false
        self.dim.addTarget(self, action: #selector(self.closeSheet), for: .touchUpInside)
        let grip = UIView()
        grip.backgroundColor = palette.itemSecondaryTextColor.withAlphaComponent(0.42)
        grip.layer.cornerRadius = 2
        grip.translatesAutoresizingMaskIntoConstraints = false
        self.panel.addSubview(grip)
        for layer in [self.blur,self.dim] as [UIView] {
            layer.frame = self.view.bounds
            layer.autoresizingMask = [.flexibleWidth,.flexibleHeight]
            self.view.addSubview(layer)
        }
        self.panel.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(self.panel)
        let area = self.view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            self.panel.leadingAnchor.constraint(equalTo: area.leadingAnchor, constant: 7),
            self.panel.trailingAnchor.constraint(equalTo: area.trailingAnchor, constant: -7),
            self.panel.topAnchor.constraint(equalTo: area.topAnchor, constant: 36),
            self.panel.bottomAnchor.constraint(equalTo: self.view.bottomAnchor, constant: -8),
            grip.topAnchor.constraint(equalTo: self.panel.topAnchor, constant: 8),
            grip.centerXAnchor.constraint(equalTo: self.panel.centerXAnchor),
            grip.widthAnchor.constraint(equalToConstant: 40), grip.heightAnchor.constraint(equalToConstant: 4)
        ])
        let pan = UIPanGestureRecognizer(target: self, action: #selector(self.pull(_:)))
        pan.delegate = self
        self.panel.addGestureRecognizer(pan)
        self.scroll.panGestureRecognizer.require(toFail: pan)
        let date = DateFormatter()
        date.locale = Locale(identifier: self.ru ? "ru_RU" : "en_US")
        date.setLocalizedDateFormatFromTemplate("d MMMM yyyy")
        func label(_ value: String, _ size: CGFloat, _ weight: UIFont.Weight, _ color: UIColor) -> UILabel {
            let item = UILabel()
            item.text = value
            item.numberOfLines = 0
            item.font = .systemFont(ofSize: size, weight: weight)
            item.textColor = color
            return item
        }
        let title = label(self.section, 16, .semibold, palette.itemPrimaryTextColor)
        title.numberOfLines = 1
        title.textAlignment = .center
        let day = label(date.string(from: self.post.date), 12, .regular, palette.itemSecondaryTextColor)
        day.textAlignment = .center
        let heading = UIStackView(arrangedSubviews: [title,day])
        heading.axis = .vertical
        let close = CatalogAction("×", color: palette.itemSecondaryTextColor) { [weak self] in self?.closeSheet() }
        close.accessibilityLabel = self.ru ? "Закрыть" : "Close"
        close.titleLabel?.font = .systemFont(ofSize: 24, weight: .semibold)
        if let icon = catalogIcon("xmark.circle.fill", 24) {
            close.setTitle(nil, for: .normal)
            close.setImage(icon, for: .normal)
            close.tintColor = palette.itemSecondaryTextColor
        }
        let scroll = self.scroll
        scroll.alwaysBounceVertical = true
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        let pin = UIStackView()
        pin.axis = .vertical
        pin.spacing = 4
        let go = CatalogAction(self.ru ? "Открыть в ленте" : "Open in feed", color: .white) { [weak self] in
            self?.finish(toFeed: true)
        }
        go.layer.cornerRadius = 25
        go.backgroundColor = palette.itemAccentColor
        pin.addArrangedSubview(go)
        if let url = self.original {
            let link = CatalogAction(self.ru ? "Оригинал в Telegram" : "Original in Telegram", color: palette.itemAccentColor) {
                UIApplication.shared.open(url)
            }
            link.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
            link.heightAnchor.constraint(equalToConstant: 40).isActive = true
            pin.addArrangedSubview(link)
        }
        for item in [heading,close,scroll,pin] as [UIView] {
            item.translatesAutoresizingMaskIntoConstraints = false
            self.panel.addSubview(item)
        }
        scroll.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let safe = self.panel.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            heading.topAnchor.constraint(equalTo: safe.topAnchor, constant: 20),
            heading.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 58),
            heading.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -58),
            close.centerYAnchor.constraint(equalTo: heading.centerYAnchor),
            close.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -8),
            close.widthAnchor.constraint(equalToConstant: 44), close.heightAnchor.constraint(equalToConstant: 44),
            pin.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -8),
            pin.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 20),
            pin.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -20),
            go.heightAnchor.constraint(equalToConstant: 50),
            scroll.topAnchor.constraint(equalTo: heading.bottomAnchor, constant: 14),
            scroll.leadingAnchor.constraint(equalTo: safe.leadingAnchor), scroll.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: pin.topAnchor, constant: -9),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -12),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -14),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -28)
        ])
        let media = CatalogThumbnail(frame: .zero)
        if self.post.canPreview && media.load(self.post, source: self.source) {
            let frame = UIView()
            stack.addArrangedSubview(frame)
            frame.heightAnchor.constraint(equalTo: frame.widthAnchor, multiplier: 0.825).isActive = true
            frame.clipsToBounds = true
            frame.layer.cornerRadius = 18
            media.isUserInteractionEnabled = false
            media.translatesAutoresizingMaskIntoConstraints = false
            self.artwork = media
            media.layer.cornerRadius = 18
            media.clipsToBounds = true
            frame.addSubview(media)
            NSLayoutConstraint.activate([media.leadingAnchor.constraint(equalTo: frame.leadingAnchor),
                media.trailingAnchor.constraint(equalTo: frame.trailingAnchor), media.topAnchor.constraint(equalTo: frame.topAnchor),
                media.bottomAnchor.constraint(equalTo: frame.bottomAnchor)])
            if let play = self.play {
                let button = CatalogAction("▶", color: .white) { [weak self] in self?.finish(completion: play) }
                button.accessibilityLabel = self.ru ? "Смотреть видео" : "Play video"
                button.titleLabel?.font = .systemFont(ofSize: 23)
                button.layer.cornerRadius = 26
                button.backgroundColor = UIColor.black.withAlphaComponent(0.54)
                button.translatesAutoresizingMaskIntoConstraints = false
                frame.addSubview(button)
                NSLayoutConstraint.activate([button.centerXAnchor.constraint(equalTo: frame.centerXAnchor),
                    button.centerYAnchor.constraint(equalTo: frame.centerYAnchor), button.widthAnchor.constraint(equalToConstant: 52),
                    button.heightAnchor.constraint(equalToConstant: 52)])
            }
            let stamp = CatalogStamp(frame: .zero)
            stamp.display(self.post.duration)
            stamp.translatesAutoresizingMaskIntoConstraints = false
            frame.addSubview(stamp)
            NSLayoutConstraint.activate([stamp.trailingAnchor.constraint(equalTo: frame.trailingAnchor, constant: -7),
                stamp.bottomAnchor.constraint(equalTo: frame.bottomAnchor, constant: -7),stamp.heightAnchor.constraint(equalToConstant: 18),
                stamp.widthAnchor.constraint(greaterThanOrEqualToConstant: 37)])
        }
        stack.addArrangedSubview(label(self.post.headline, 25, .bold, palette.itemPrimaryTextColor))
        let text = self.post.body.flatMap { $0.isEmpty ? nil : $0 } ?? self.post.subtitle
        if text != self.post.headline {
            let body = label(text, 16.5, .regular, palette.itemPrimaryTextColor)
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 3
            body.attributedText = NSAttributedString(string: text, attributes: [.paragraphStyle: paragraph])
            stack.addArrangedSubview(body)
        }
        if let code = self.post.code {
            let text = [self.post.author, self.ru ? "Исходный код ↗" : "Source code ↗"].compactMap { $0 }.joined(separator: "  ·  ")
            let link = CatalogAction(text, color: palette.itemAccentColor) { UIApplication.shared.open(code) }
            link.contentHorizontalAlignment = .left
            link.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
            link.heightAnchor.constraint(equalToConstant: 36).isActive = true
            stack.addArrangedSubview(link)
        } else if let author = self.post.author {
            stack.addArrangedSubview(label(author, 14, .medium, palette.itemSecondaryTextColor))
        }
        let rule = UIView()
        rule.backgroundColor = palette.itemPlainSeparatorColor
        rule.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
        stack.addArrangedSubview(rule)
        let metrics = UILabel()
        metrics.attributedText = catalogMetrics(self.post, color: palette.itemSecondaryTextColor, ru: self.ru, size: 12)
        let channel = label(self.source.sample ? "@designers" : self.source.title, 12, .regular, palette.itemSecondaryTextColor)
        channel.textAlignment = .right
        stack.addArrangedSubview(UIStackView(arrangedSubviews: [metrics, channel]))
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !self.appeared else { return }
        self.appeared = true
        self.view.layoutIfNeeded()
        UIView.animate(withDuration: CatalogMotion.enabled ? 0.35 : 0) {
            self.dim.alpha = 1
            self.blur.alpha = 1
        }
        if let source = self.origin, source.window != nil {
            CatalogMotion.reveal(self.panel, from: source.convert(source.bounds, to: self.panel), duration: 0.86)
            if let artwork = self.artwork {
                CatalogMotion.travel(from: source, to: artwork, in: self.view, duration: 0.88)
            }
        } else {
            CatalogMotion.appear(self.panel, dy: 38)
        }
        for element in self.panel.subviews where element !== self.scroll {
            CatalogMotion.fadeIn(element, delay: 0.23)
        }
        if let stack = self.scroll.subviews.first(where: { $0 is UIStackView }) as? UIStackView {
            var delay = 0.18
            for child in stack.arrangedSubviews where child !== self.artwork?.superview {
                CatalogMotion.appear(child, delay: delay, dy: 13, scale: 1, duration: 0.5)
                delay += 0.035
            }
        }
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer, !self.closing else { return false }
        let v = pan.velocity(in: self.view)
        return v.y > abs(v.x) && (pan.location(in: self.panel).y < self.scroll.frame.minY || self.scroll.contentOffset.y <= 0)
    }

    @objc private func pull(_ pan: UIPanGestureRecognizer) {
        let y = max(0,pan.translation(in: self.view).y)
        switch pan.state {
        case .changed:
            self.panel.transform = CGAffineTransform(translationX: 0, y: y)
            self.dim.alpha = max(0,1-y/max(1,self.panel.bounds.height))
            self.blur.alpha = self.dim.alpha
        case .ended where y > self.panel.bounds.height*0.2 || pan.velocity(in: self.view).y > 760:
            self.closeSheet()
        case .cancelled, .failed, .ended:
            UIView.animate(withDuration: CatalogMotion.enabled ? 0.32 : 0, delay: 0,
                           usingSpringWithDamping: 0.9, initialSpringVelocity: 0, options: [.beginFromCurrentState], animations: {
                self.panel.transform = .identity
                self.dim.alpha = 1
                self.blur.alpha = 1
            }, completion: nil)
        default: break
        }
    }

    override func accessibilityPerformEscape() -> Bool { self.closeSheet(); return true }

    @objc private func closeSheet() { self.finish() }

    private func finish(toFeed: Bool = false, completion: (() -> Void)? = nil) {
        guard !self.closing else { return }
        self.closing = true
        self.view.isUserInteractionEnabled = false
        let target = toFeed ? self.open?() : self.origin
        let duration = CatalogMotion.enabled ? (toFeed ? 0.77 : 0.49) : 0.0
        let match = target?.window != nil && self.artwork != nil && duration > 0
        if match, let artwork = self.artwork, let target {
            CatalogMotion.travel(from: artwork, to: target, in: self.view, duration: duration)
            artwork.superview?.isHidden = true
        }
        UIView.animate(withDuration: duration * 0.62, delay: 0, options: [.beginFromCurrentState,.curveEaseOut], animations: {
            self.dim.alpha = 0
            self.blur.alpha = 0
            self.panel.alpha = 0
            self.panel.transform = match ? CGAffineTransform(scaleX: 0.96, y: 0.96) : CGAffineTransform(translationX: 0, y: 80)
        }, completion: nil)
        DispatchQueue.main.asyncAfter(deadline: .now()+duration*0.94) { [weak self] in
            guard let self, self.presentingViewController != nil else { return }
            self.dismiss(animated: false, completion: completion)
        }
    }
}

final class CatalogRecentController: CatalogForm {
    private let number = UITextField()
    private let backdrop = CatalogBackdrop(amount: 0.18)
    init(session: CatalogAdminSession) { super.init(session: session, title: session.t("Свежие", "Recent")) }
    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.stack.spacing = 8
        self.view.backgroundColor = self.session.theme.list.itemModalBlocksBackgroundColor.withAlphaComponent(1)
        if self.navigationController == nil {
            let paper = UIView(frame: self.view.bounds)
            paper.autoresizingMask = [.flexibleWidth,.flexibleHeight]
            paper.backgroundColor = self.view.backgroundColor
            self.view.insertSubview(paper, at: 0)
            let title = self.formLabel(self.t("Свежие", "Recent"), size: 19, bold: true)
            title.textAlignment = .center
            let close = CatalogAction("×", color: self.secondary) { [weak self] in self?.dismiss(animated: true) }
            close.titleLabel?.font = .systemFont(ofSize: 24, weight: .semibold)
            close.accessibilityLabel = self.t("Закрыть", "Close")
            let spacer = UIView()
            let line = UIStackView(arrangedSubviews: [spacer,title,close])
            spacer.widthAnchor.constraint(equalToConstant: 44).isActive = true
            close.widthAnchor.constraint(equalToConstant: 44).isActive = true
            line.heightAnchor.constraint(equalToConstant: 44).isActive = true
            self.stack.addArrangedSubview(line)
        }
        let info = self.formLabel(self.t("Здесь появятся последние посты из ленты, даже если вы не выбрали для них раздел.", "The latest posts appear here even if you don't choose a section."), size: 15)
        info.textAlignment = .center
        info.textColor = self.ink.withAlphaComponent(0.78)
        let less = CatalogAction("−", color: self.tone) { [weak self] in self?.step(-1) }
        let more = CatalogAction("+", color: self.tone) { [weak self] in self?.step(1) }
        for button in [less, more] {
            button.titleLabel?.font = .systemFont(ofSize: 25, weight: .medium)
            button.widthAnchor.constraint(equalToConstant: 44).isActive = true
            button.heightAnchor.constraint(equalToConstant: 44).isActive = true
            button.backgroundColor = self.tone.withAlphaComponent(0.10)
            button.layer.cornerRadius = 22
        }
        less.accessibilityLabel = self.t("На один меньше", "One fewer")
        more.accessibilityLabel = self.t("На один больше", "One more")
        let title = self.t("Количество постов", "Number of posts")
        self.input(self.number, title, String(self.session.draft.recentLimit))
        self.number.clearButtonMode = .never
        self.number.keyboardType = .numberPad
        self.number.textAlignment = .center
        self.number.font = .monospacedDigitSystemFont(ofSize: 26, weight: .semibold)
        let counter = UIStackView(arrangedSubviews: [less, self.number, more])
        counter.alignment = .center
        let reset = CatalogAction(self.t("По умолчанию - 10 постов", "Reset to 10 posts"), color: self.tone) { [weak self] in self?.number.text = "10" }
        reset.heightAnchor.constraint(equalToConstant: 44).isActive = true
        let countTitle = self.formLabel(title, size: 15, bold: true)
        countTitle.textAlignment = .center
        counter.backgroundColor = self.paper
        counter.layer.cornerRadius = 26
        counter.isLayoutMarginsRelativeArrangement = true
        counter.layoutMargins = UIEdgeInsets(top: 4, left: 6, bottom: 4, right: 6)
        reset.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        for item in [info,countTitle,counter,reset] as [UIView] { self.stack.addArrangedSubview(item) }
        self.hint.text = self.t("Изменения вступят в силу после публикации каталога", "Changes take effect when you publish the catalog.")
        self.hint.font = .systemFont(ofSize: 12)
        self.primary.setTitle(self.t("Сохранить", "Save"), for: .normal)
        self.primary.action = { [weak self] in
            guard let self else { return }
            guard let n = Int32(self.number.text ?? ""), n > 0 else {
                self.session.notice(self.t("Введите целое число от 1.", "Enter a positive whole number."))
                return
            }
            var board = self.session.draft
            board.recentLimit = Int(n)
            if self.navigationController != nil { self.saveAndReturn(board) }
            else {
                self.view.endEditing(true)
                self.session.save(board) { [weak self] saved in
                    guard let self, saved else { return }
                    let parent = self.session.navigation?.topViewController as? CatalogStructureController
                    self.dismiss(animated: true) { parent?.refreshRecent() }
                }
            }
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard self.navigationController == nil, !UIAccessibility.isReduceTransparencyEnabled,
              let root = self.presentingViewController?.view else { return }
        self.backdrop.frame = root.bounds
        self.backdrop.isUserInteractionEnabled = false
        self.backdrop.autoresizingMask = [.flexibleWidth,.flexibleHeight]
        root.addSubview(self.backdrop)
        UIView.animate(withDuration: CatalogMotion.enabled ? 0.32 : 0) { self.backdrop.alpha = 1 }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        let remove = { self.backdrop.alpha = 0 }
        if let coordinator = self.transitionCoordinator {
            coordinator.animate(alongsideTransition: { _ in remove() }, completion: { context in
                if context.isCancelled && !UIAccessibility.isReduceTransparencyEnabled {
                    self.backdrop.alpha = 1
                } else { self.backdrop.removeFromSuperview() }
            })
        } else {
            self.backdrop.removeFromSuperview()
        }
    }

    private func step(_ delta: Int) {
        let value = Int(Int32(self.number.text ?? "") ?? 0)
        if !UIAccessibility.isReduceMotionEnabled {
            let roll = CATransition()
            roll.type = .push
            roll.subtype = delta == 1 ? .fromTop : .fromBottom
            roll.duration = 0.29
            roll.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.86, 0.26, 1)
            self.number.layer.add(roll, forKey: "step")
        }
        self.number.text = String(max(1, min(Int(Int32.max), value + delta)))
    }
}

final class CatalogCardController: CatalogForm {
    let post: CatalogPost?
    private let fallback: String
    private var card: CatalogCard
    private var targets: Set<String>
    private let done: ((CatalogCard, Set<String>) -> Void)?
    private let headline = UITextField()
    private let detail = UITextField()
    private let banner = UIView()
    private let chips = CatalogAction("", color: .systemBlue)
    private let carousel = UISwitch()
    private let covers = UIStackView()

    init(session: CatalogAdminSession, post: CatalogPost) {
        self.post = post
        self.card = session.draft.cards[String(post.id)] ?? CatalogCard()
        self.fallback = post.title
        self.targets = Set(session.draft.manual.filter { $0.ids.contains(post.id) }.map { $0.id })
        self.done = nil
        super.init(session: session, title: session.t("Карточка поста", "Post card"))
    }

    init(session: CatalogAdminSession, fallback: String, card: CatalogCard, targets: Set<String>, done: @escaping (CatalogCard, Set<String>) -> Void) {
        self.post = nil
        self.card = card
        self.targets = targets
        self.fallback = fallback
        self.done = done
        super.init(session: session, title: session.t("Карточка поста", "Post card"))
    }

    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        if self.post != nil { self.eye(#selector(self.preview)) }
        self.stack.addArrangedSubview(self.banner)
        self.banner.heightAnchor.constraint(equalToConstant: 186).isActive = true
        let scroll = CatalogRail()
        scroll.scrollsToTop = false
        self.content.panGestureRecognizer.require(toFail: scroll.panGestureRecognizer)
        scroll.showsHorizontalScrollIndicator = false
        scroll.heightAnchor.constraint(equalToConstant: 57).isActive = true
        self.covers.spacing = 8
        self.covers.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(self.covers)
        NSLayoutConstraint.activate([
            self.covers.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            self.covers.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            self.covers.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            self.covers.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            self.covers.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor)
        ])
        for symbol in ["⏰", "⏳", "🎙️", "🎉", "🪄", "", "+"] {
            let button = CatalogAction(symbol.isEmpty ? self.t("Пост", "Post") : symbol, color: self.tone)
            button.titleLabel?.font = .systemFont(ofSize: symbol.isEmpty ? 13 : 25, weight: .medium)
            button.widthAnchor.constraint(equalToConstant: 56).isActive = true
            button.layer.cornerRadius = 15
            button.backgroundColor = self.tone.withAlphaComponent(0.09)
            button.layer.borderColor = self.tone.cgColor
            button.accessibilityIdentifier = symbol
            if let art = catalogIllustration(symbol) {
                let image = UIImageView(image: art)
                image.translatesAutoresizingMaskIntoConstraints = false
                image.contentMode = .scaleAspectFit
                button.setTitle(nil, for: .normal)
                button.accessibilityLabel = symbol
                button.addSubview(image)
                NSLayoutConstraint.activate([image.centerXAnchor.constraint(equalTo: button.centerXAnchor),
                    image.centerYAnchor.constraint(equalTo: button.centerYAnchor), image.widthAnchor.constraint(equalToConstant: 39),
                    image.heightAnchor.constraint(equalToConstant: 39)])
            }
            if symbol == "+" { button.accessibilityLabel = self.t("Выбрать обложку из галереи", "Choose cover from photos") }
            button.action = { [weak self] in
                guard let self else { return }
                if symbol == "+" {
                    self.pickMedia(video: false) { [weak self] image, _ in
                        guard let self, let image else { return }
                        self.card.photo = self.scaled(image, limit: 600).jpegData(compressionQuality: 0.8)
                        self.card.symbol = ""
                        self.paint()
                    }
                } else {
                    self.card.photo = nil
                    self.card.symbol = symbol
                    self.paint()
                }
            }
            self.covers.addArrangedSubview(button)
        }
        self.panel([self.label(self.t("Обложка", "Cover")), scroll])
        let name = self.t("Название", "Title")
        let details = self.t("Описание", "Description")
        self.input(self.headline, name, self.card.title.isEmpty ? self.fallback : self.card.title)
        self.input(self.detail, details, self.card.detail)
        for field in [self.headline, self.detail] { field.addTarget(self, action: #selector(self.paint), for: .editingChanged) }
        self.panel([self.label(name), self.headline, self.label(details), self.detail])
        self.chips.action = { [weak self] in self?.selectGroups() }
        self.carousel.isOn = self.targets.contains("hero")
        self.carousel.onTintColor = self.tone
        self.carousel.addTarget(self, action: #selector(self.paint), for: .valueChanged)
        self.panel([self.row(self.t("Разделы", "Sections"), self.chips),
                    self.row(self.t("Показать в карусели", "Show in carousel"), self.carousel)])
        self.chips.widthAnchor.constraint(lessThanOrEqualTo: self.stack.widthAnchor, multiplier: 0.54).isActive = true
        self.hint.text = self.t("Оригинал в ленте останется без изменений.", "The original post will stay unchanged.")
        self.primary.setTitle(self.t("Сохранить карточку", "Save card"), for: .normal)
        self.primary.action = { [weak self] in self?.save() }
        self.paint()
    }

    private func selectGroups() {
        let choices: [(String, () -> Void)] = self.session.draft.manual.filter { $0.id != "hero" }.map { group in
            let name = (self.targets.contains(group.id) ? "✓ " : "") + group.title(self.ru)
            return (name, { [weak self] in
                guard let self else { return }
                if self.targets.remove(group.id) == nil { self.targets.insert(group.id) }
                self.paint()
            })
        }
        self.options(self.t("Разделы и подборки", "Sections and collections"), from: self.chips, choices)
    }

    @objc private func paint() {
        let title = (self.headline.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        self.card.title = title == self.fallback ? "" : title
        self.card.detail = (self.detail.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        self.primary.isEnabled = !title.isEmpty && title.count <= 120 && self.card.detail.count <= 220
        if self.carousel.isOn { self.targets.insert("hero") } else { self.targets.remove("hero") }
        let names = self.session.draft.manual.filter { $0.id != "hero" && self.targets.contains($0.id) }.map { $0.title(self.ru) }
        self.chips.setTitle(names.joined(separator: ", ") + "  ＋", for: .normal)
        for view in self.covers.arrangedSubviews {
            let current = self.card.photo == nil ? self.card.symbol : "+"
            view.layer.borderWidth = view.accessibilityIdentifier == current ? 2 : 0
        }
        self.banner.subviews.forEach { $0.removeFromSuperview() }
        let preview = CatalogBanner(post: self.post, card: self.card, ru: self.ru, title: self.fallback,
                                    source: self.session.source, theme: self.session.theme)
        preview.frame = self.banner.bounds
        preview.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        preview.isUserInteractionEnabled = false
        self.banner.addSubview(preview)
    }

    func editedBoard() -> CatalogBoard {
        var board = self.session.draft
        if let post = self.post { board.assign(post.id, card: self.card, targets: self.targets) }
        return board
    }

    @objc private func preview() { self.session.preview(editing: self) }

    private func save() {
        if let done = self.done {
            done(self.card, self.targets)
            self.navigationController?.popViewController(animated: true)
        } else {
            self.saveAndReturn(self.editedBoard())
        }
    }
}
