import Foundation
import UIKit
import AVFoundation

enum CatalogAttachment {
    case image(UIImage)
    case video(URL, CGSize, Double)
}

class CatalogComposer: CatalogForm {
    private let titleField = UITextField()
    private let bodyField = UITextView()
    let include = UISwitch()
    let picker = UIDatePicker()
    private let destination = CatalogAction("", color: .systemBlue)
    private let edit = CatalogAction("", color: .systemBlue)
    private let attach = CatalogAction("", color: .systemBlue)
    let preview = UIImageView()
    private let mediaTitle = UILabel()
    private var details: UIStackView?
    private(set) var media: CatalogAttachment?
    private(set) var card = CatalogCard()
    private(set) var targets = Set<String>()
    var sending = false
    var scheduled: Bool { !self.picker.isHidden }
    private var headline: String { (self.titleField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
    private var postText: String {
        [self.headline, (self.bodyField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)]
            .filter { !$0.isEmpty }.joined(separator: "\n\n")
    }

    init(session: CatalogAdminSession) {
        super.init(session: session, title: session.t("Новая публикация", "New post"))
    }
    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.picker.isHidden = true
        self.input(self.titleField, self.t("Заголовок", "Title"), "")
        self.titleField.font = .systemFont(ofSize: 18, weight: .bold)
        self.titleField.addTarget(self, action: #selector(self.update), for: .editingChanged)
        self.bodyField.font = .systemFont(ofSize: 16)
        self.bodyField.textColor = self.ink
        self.bodyField.backgroundColor = .clear
        self.bodyField.accessibilityLabel = self.t("Текст поста", "Post text")
        self.bodyField.heightAnchor.constraint(equalToConstant: 110).isActive = true
        let mediaHeight = self.preview.heightAnchor.constraint(equalToConstant: 179)
        mediaHeight.priority = .defaultHigh
        mediaHeight.isActive = true
        self.preview.contentMode = .scaleAspectFill
        self.preview.clipsToBounds = true
        self.preview.layer.cornerRadius = 13
        self.preview.isHidden = true
        self.mediaTitle.textAlignment = .center
        self.mediaTitle.textColor = self.secondary
        self.mediaTitle.font = .systemFont(ofSize: 13, weight: .medium)
        self.mediaTitle.isHidden = true
        self.attach.action = { [weak self] in self?.chooseMedia() }
        self.attach.heightAnchor.constraint(equalToConstant: 42).isActive = true
        let post = self.panel([self.label(self.session.title), self.preview, self.mediaTitle, self.attach,
                               self.titleField, self.label(self.t("Текст поста", "Post text")), self.bodyField])
        post.backgroundColor = self.session.theme.list.plainBackgroundColor
        self.include.onTintColor = self.tone
        self.include.addTarget(self, action: #selector(self.update), for: .valueChanged)
        if let first = self.session.draft.sections.first { self.targets = [first.id] }
        self.include.isOn = !self.targets.isEmpty
        self.destination.action = { [weak self] in self?.chooseSection() }
        self.edit.action = { [weak self] in self?.editCard() }
        self.edit.heightAnchor.constraint(equalToConstant: 45).isActive = true
        self.edit.backgroundColor = self.tone.withAlphaComponent(0.08)
        self.edit.layer.cornerRadius = 13
        let controls = UIStackView(arrangedSubviews: [self.row(self.t("Раздел", "Section"), self.destination), self.edit])
        controls.axis = .vertical
        controls.spacing = 6
        self.details = controls
        self.panel([self.row(self.t("Добавить в раздел", "Add to section"), self.include), controls])
        self.update()
    }

    func enableScheduling() {
        if #available(iOS 13.0, *) {
            self.navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "calendar"), style: .plain, target: self, action: #selector(self.toggleDate))
        } else {
            self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: self.t("Дата", "Date"), style: .plain, target: self, action: #selector(self.toggleDate))
        }
        self.navigationItem.rightBarButtonItem?.accessibilityLabel = self.t("Запланировать пост", "Schedule post")
        self.picker.datePickerMode = .dateAndTime
        self.picker.minimumDate = Date().addingTimeInterval(120)
        self.picker.date = Date().addingTimeInterval(3600)
        self.stack.insertArrangedSubview(self.picker, at: 0)
    }

    @objc private func toggleDate() {
        self.view.endEditing(true)
        self.picker.isHidden.toggle()
        self.update()
    }

    @objc func update() {
        self.attach.setTitle(self.media == nil ? self.t("＋ Фото или видео", "＋ Photo or video") : self.t("Изменить вложение", "Change attachment"), for: .normal)
        self.include.isEnabled = !self.scheduled
        if self.scheduled { self.include.isOn = false }
        self.details?.isHidden = !self.include.isOn
        let names = self.session.draft.manual.filter { self.targets.contains($0.id) }.map { $0.title(self.ru) }
        self.destination.setTitle((names.isEmpty ? self.t("Выбрать", "Choose") : names.joined(separator: ", ")) + "  ⌄", for: .normal)
        let text = self.card.title.isEmpty ? self.headline : self.card.title
        self.edit.setTitle("✎  " + (text.isEmpty ? self.t("Карточка для каталога", "Catalog card") : text), for: .normal)
        self.hint.text = self.scheduled ? self.t("После выхода пост попадёт в «Свежие». Выбрать раздел можно будет из архива.", "Scheduled posts appear in Recent on delivery. Assign a section later from the archive.") : self.t("В «Свежие» пост попадёт автоматически.", "New posts appear in Recent automatically.")
        self.primary.setTitle(self.scheduled ? self.t("Запланировать", "Schedule") : self.t("Опубликовать", "Publish"), for: .normal)
        self.primary.isEnabled = !self.sending
    }

    private func chooseSection() {
        let options: [(String, () -> Void)] = self.session.draft.manual.map { group in
            (group.symbol + "  " + group.title(self.ru), { [weak self] in
                guard let self else { return }
                self.targets = [group.id]
                self.update()
            })
        }
        self.options(self.t("Раздел", "Section"), from: self.destination, options)
    }

    private func editCard() {
        let name = self.headline.isEmpty ? self.t("Публикация", "Post") : self.headline
        let editor = CatalogCardController(session: self.session, fallback: name, card: self.card, targets: self.targets) { [weak self] card, ids in
            self?.card = card
            self?.targets = ids
            self?.update()
        }
        self.navigationController?.pushViewController(editor, animated: true)
    }

    private func chooseMedia() {
        if self.media == nil { self.selectMedia(); return }
        self.options(self.t("Вложение", "Attachment"), from: self.attach, [
            (self.t("Заменить", "Replace"), { [weak self] in self?.selectMedia() })
        ], destructive: (self.t("Убрать", "Remove"), { [weak self] in self?.setMedia(nil, image: nil, label: nil) }))
    }

    private func setMedia(_ media: CatalogAttachment?, image: UIImage?, label: String?) {
        self.media = media
        self.preview.image = image
        self.preview.isHidden = image == nil
        self.mediaTitle.text = label
        self.mediaTitle.isHidden = label == nil
        self.update()
    }

    private func selectMedia() {
        self.pickMedia(video: true) { [weak self] image, file in
            guard let self else { return }
            if let file {
                self.session.busy(true)
                DispatchQueue.global(qos: .userInitiated).async {
                    let asset = AVURLAsset(url: file)
                    let duration = CMTimeGetSeconds(asset.duration)
                    let track = asset.tracks(withMediaType: .video).first
                    let size = track.map { $0.naturalSize.applying($0.preferredTransform) } ?? .zero
                    let imageMaker = AVAssetImageGenerator(asset: asset)
                    imageMaker.appliesPreferredTrackTransform = true
                    imageMaker.maximumSize = CGSize(width: 720, height: 720)
                    let cover = try? imageMaker.copyCGImage(at: .zero, actualTime: nil)
                    DispatchQueue.main.async { [weak self] in
                        guard let self else { return }
                        self.session.busy(false)
                        guard size.width != 0, size.height != 0, duration.isFinite, duration > 0 else {
                            self.session.notice(self.t("Не удалось прочитать видео.", "Cannot read this video."))
                            return
                        }
                        let dimensions = CGSize(width: abs(size.width), height: abs(size.height))
                        self.setMedia(.video(file, dimensions, duration),
                            image: cover.map { UIImage(cgImage: $0) }, label: String(format: "▶  %d:%02d", Int(duration) / 60, Int(duration) % 60))
                    }
                }
            } else if let image {
                let photo = self.scaled(image, limit: 2560)
                self.setMedia(.image(photo), image: self.scaled(photo, limit: 640), label: nil)
            }
        }
    }

    func validatedText() -> String? {
        self.view.endEditing(true)
        guard self.session.canPost, !self.sending else { return nil }
        let text = self.postText
        guard !text.isEmpty || self.media != nil else {
            self.session.notice(self.t("Добавьте текст, фото или видео.", "Add text, a photo or a video."))
            return nil
        }
        let length = self.media == nil ? 4096 : 1024
        guard text.utf16.count <= length else {
            self.session.notice(self.t("Сократите текст до \(length) символов.", "Shorten the text to \(length) characters."))
            return nil
        }
        guard !self.include.isOn || !self.targets.isEmpty else { self.chooseSection(); return nil }
        return text
    }
}
