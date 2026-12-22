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

final class CatalogRecentController: CatalogForm {
    private let number = UITextField()
    init(session: CatalogAdminSession) { super.init(session: session, title: session.t("Свежие", "Recent")) }
    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        let info = self.formLabel(self.t("Новые посты попадают сюда из ленты, даже если вы не выбрали раздел.", "New posts appear here automatically, even without a section."))
        info.textColor = self.secondary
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
        self.number.keyboardType = .numberPad
        self.number.textAlignment = .center
        self.number.font = .monospacedDigitSystemFont(ofSize: 24, weight: .semibold)
        let counter = UIStackView(arrangedSubviews: [less, self.number, more])
        counter.alignment = .center
        let reset = CatalogAction(self.t("По умолчанию - 10 постов", "Reset to 10 posts"), color: self.tone) { [weak self] in self?.number.text = "10" }
        reset.heightAnchor.constraint(equalToConstant: 44).isActive = true
        self.panel([info, self.label(title), counter, reset])
        self.primary.setTitle(self.t("Сохранить", "Save"), for: .normal)
        self.primary.action = { [weak self] in
            guard let self else { return }
            guard let n = Int32(self.number.text ?? ""), n > 0 else {
                self.session.notice(self.t("Введите целое число от 1.", "Enter a positive whole number."))
                return
            }
            var board = self.session.draft
            board.recentLimit = Int(n)
            self.saveAndReturn(board)
        }
    }

    private func step(_ delta: Int) {
        let value = Int(Int32(self.number.text ?? "") ?? 0)
        if !UIAccessibility.isReduceMotionEnabled {
            let roll = CATransition()
            roll.type = .push
            roll.subtype = delta == 1 ? .fromTop : .fromBottom
            roll.duration = 0.22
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
