// Channel catalog · Telegram-iOS 4334a025cfdfcbf10ed5d98d5f07914797e7c19f · GPL-2.0-or-later
import Foundation
import UIKit

private func catalogColor(_ rgb: UInt32) -> UIColor {
    UIColor(red: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: 1)
}

private func catalogArt(_ name: String) -> UIImage? {
    let file = "ChannelCatalog-" + name
    return UIImage(named: "Media/" + file) ?? UIImage(named: file) ?? UIImage(named: "Resources/" + file)
}

func catalogIllustration(_ symbol: String) -> UIImage? {
    let names = ["⏰":"alarm_clock", "⏳":"hourglass_not_done", "🎙️":"studio_microphone",
                 "🎉":"party_popper", "🪄":"magic_wand", "💬":"speech_balloon", "📸":"camera_with_flash",
                 "😎":"smiling_face_with_sunglasses", "🎁":"wrapped_gift", "💰":"money_bag", "📂":"open_file_folder"]
    return names[symbol].flatMap(catalogArt)
}

func catalogPostCount(_ count: Int, ru: Bool) -> String {
    let unit: String
    if !ru { unit = count == 1 ? "post" : "posts" }
    else if (11...14).contains(count % 100) { unit = "постов" }
    else if count % 10 == 1 { unit = "пост" }
    else { unit = (2...4).contains(count % 10) ? "поста" : "постов" }
    return "\(count) " + unit
}

func catalogIcon(_ name: String, _ size: CGFloat, weight: UIFont.Weight = .regular) -> UIImage? {
    if #available(iOS 13.0, *) {
        let config = UIImage.SymbolConfiguration(pointSize: size, weight: weight == .regular ? .regular : .semibold)
        return UIImage(systemName: name, withConfiguration: config)
    }
    return nil
}

func catalogMetrics(_ post: CatalogPost, color: UIColor, ru: Bool, size: CGFloat = 12) -> NSAttributedString {
    let result = NSMutableAttributedString(string: "")
    for (name, value) in [("eye.fill", post.views), ("heart.fill", post.likes)] {
        guard let value else { continue }
        if result.length > 0 { result.append(NSAttributedString(string: "   ")) }
        if #available(iOS 13.0, *), let icon = catalogIcon(name, size - 1) {
            let item = NSTextAttachment()
            item.image = icon.withTintColor(color, renderingMode: .alwaysOriginal)
            item.bounds = CGRect(x: 0, y: -1, width: icon.size.width, height: icon.size.height)
            result.append(NSAttributedString(attachment: item))
        } else {
            result.append(NSAttributedString(string: name == "eye.fill" ? "◉" : "♥"))
        }
        var text = String(value)
        if value >= 1000 {
            let short = String(format: "%.2f", Double(value) / 1000)
                .replacingOccurrences(of: "\\.?0+$", with: "", options: .regularExpression)
            text = ru ? short.replacingOccurrences(of: ".", with: ",") + " тыс." : short + "K"
        }
        result.append(NSAttributedString(string: " " + text))
    }
    if result.length == 0 { result.append(NSAttributedString(string: post.caption)) }
    result.addAttributes([.font: UIFont.systemFont(ofSize: size), .foregroundColor: color],
                         range: NSRange(location: 0, length: result.length))
    return result
}

final class CatalogStamp: UILabel {
    override init(frame: CGRect) {
        super.init(frame: frame)
        self.font = .monospacedDigitSystemFont(ofSize: 10, weight: .medium)
        self.textColor = .white
        self.backgroundColor = UIColor.black.withAlphaComponent(0.65)
        self.textAlignment = .center
        self.layer.cornerRadius = 9
        self.clipsToBounds = true
    }
    required init?(coder: NSCoder) { return nil }

    func display(_ time: String?, play: Bool = false) {
        self.isHidden = time == nil
        self.text = time.map { (play ? "▶ " : "") + $0 }
    }
}

final class CatalogTile: UIButton {
    private let panel = UIView()
    private let gradient = CAGradientLayer()
    private let art = UIImageView()
    private let symbol = UILabel()
    private let name = UILabel()
    private let dots = CAShapeLayer()
    private let small: Bool

    init(_ group: CatalogSection, index: Int, ru: Bool, color: UIColor, small: Bool = false) {
        self.small = small
        super.init(frame: .zero)
        self.tag = index
        let pairs: [(UInt32, UInt32)] = [(0xddedff,0x97cffa), (0xf1e6ff,0xd5bfff), (0xfff1c3,0xffd197),
                                        (0xffe9ed,0xffb3c6), (0xd8f5ee,0x9fe5da), (0xffefd7,0xf6cb8f)]
        let pair = pairs[index % pairs.count]
        self.gradient.colors = [catalogColor(pair.0).cgColor, catalogColor(pair.1).cgColor]
        self.gradient.startPoint = .zero
        self.gradient.endPoint = CGPoint(x: 1, y: 1)
        self.panel.layer.addSublayer(self.gradient)
        self.panel.clipsToBounds = true
        self.art.image = catalogIllustration(group.symbol)
        self.art.contentMode = .scaleAspectFit
        self.symbol.text = self.art.image == nil ? group.symbol : nil
        self.symbol.textAlignment = .center
        self.name.text = group.title(ru)
        self.name.textAlignment = .center
        self.name.font = .systemFont(ofSize: small ? 12 : 14, weight: .medium)
        self.name.textColor = color
        self.name.adjustsFontSizeToFitWidth = true
        self.name.minimumScaleFactor = 0.74
        self.accessibilityLabel = self.name.text
        for child in [self.panel,self.art,self.symbol,self.name] as [UIView] {
            child.isUserInteractionEnabled = false
            self.addSubview(child)
        }
        if group.symbol == "💬", self.art.image != nil {
            self.dots.fillColor = catalogColor(0x6298d4).cgColor
            self.art.layer.addSublayer(self.dots)
        }
    }

    required init?(coder: NSCoder) { return nil }
    override var isHighlighted: Bool { didSet { CatalogMotion.press(self, down: self.isHighlighted, scale: 0.915) } }
    override func layoutSubviews() {
        super.layoutSubviews()
        let w = self.bounds.width, h = max(0, self.bounds.height - (self.small ? 21 : 26))
        self.panel.frame = CGRect(x: 0, y: 0, width: w, height: h)
        self.panel.layer.cornerRadius = min(19, h*0.31)
        let side = min(w, h)*0.81
        self.art.frame = CGRect(x: (w-side)/2, y: (h-side)/2, width: side, height: side)
        self.symbol.frame = self.panel.frame
        self.symbol.font = .systemFont(ofSize: max(1, side*0.76))
        self.name.frame = CGRect(x: 0, y: h+4, width: w, height: self.small ? 16 : 20)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        self.gradient.frame = self.panel.bounds
        if self.dots.superlayer != nil {
            let p = UIBezierPath()
            for offset in [-0.145, 0, 0.145] as [CGFloat] {
                p.append(UIBezierPath(ovalIn: CGRect(x: side*(0.454+offset), y: side*0.412, width: side*0.092, height: side*0.092)))
            }
            self.dots.path = p.cgPath
        }
        CATransaction.commit()
    }
}

final class CatalogPostButton: UIControl {
    let id: Int32
    private let picture = CatalogThumbnail(frame: .zero)
    private let custom = UIImageView()
    private let title = UILabel()
    private let detail = UILabel()
    private let caption = UILabel()
    private let fallback = UILabel()
    private let stamp = CatalogStamp(frame: .zero)
    private let chevron = UIImageView(image: catalogIcon("chevron.right", 13, weight: .semibold))
    private let divider = UIView()
    private let duration: String?
    private let recent: Bool
    var compact = false

    init(post: CatalogPost, source: CatalogSource, theme: CatalogTheme, recent: Bool = false, ru: Bool = true) {
        self.recent = recent
        self.id = post.id
        self.duration = post.canPreview ? post.duration : nil
        super.init(frame: .zero)
        self.isAccessibilityElement = true
        self.accessibilityTraits = .button
        self.accessibilityLabel = post.headline + ", " + post.caption
        let colors = theme.list
        self.picture.clipsToBounds = true
        self.picture.layer.cornerRadius = 15
        self.picture.backgroundColor = colors.mediaPlaceholderColor
        self.title.font = .systemFont(ofSize: 15.5, weight: .semibold)
        self.title.textColor = colors.itemPrimaryTextColor
        self.title.text = post.headline
        self.title.adjustsFontSizeToFitWidth = true
        self.title.minimumScaleFactor = 0.82
        self.detail.textColor = colors.itemPrimaryTextColor.withAlphaComponent(0.74)
        self.detail.font = .systemFont(ofSize: 13.5)
        self.detail.text = post.subtitle
        self.caption.textColor = colors.itemSecondaryTextColor
        self.caption.font = .systemFont(ofSize: 12.5)
        self.caption.adjustsFontSizeToFitWidth = true
        self.caption.minimumScaleFactor = 0.8
        if recent {
            let date = post.caption.components(separatedBy: "   ·   ").first ?? post.caption
            self.caption.text = [date,post.author].compactMap { $0 }.joined(separator: "  ·  ")
        } else {
            self.caption.attributedText = catalogMetrics(post, color: colors.itemSecondaryTextColor, ru: ru)
        }
        self.chevron.tintColor = colors.itemSecondaryTextColor.withAlphaComponent(0.6)
        self.divider.backgroundColor = colors.itemPlainSeparatorColor
        self.fallback.font = .systemFont(ofSize: 28)
        self.fallback.textAlignment = .center
        self.fallback.text = post.canPreview ? "📄" : "🔒"
        self.custom.clipsToBounds = true
        self.custom.layer.cornerRadius = 15
        self.custom.contentMode = .scaleAspectFill
        for child in [self.picture, self.custom, self.fallback, self.title, self.detail, self.caption,
                      self.stamp, self.chevron, self.divider] as [UIView] {
            child.isUserInteractionEnabled = false
            self.addSubview(child)
        }
        if post.canPreview, let data = post.style.photo, let image = UIImage(data: data) {
            self.custom.image = image
            self.fallback.isHidden = true
        } else if post.canPreview && !post.style.symbol.isEmpty &&
                  (!source.sample || CatalogBoard.designerSymbols[String(post.id)] != post.style.symbol) {
            self.picture.backgroundColor = colors.itemAccentColor.withAlphaComponent(0.10)
            self.custom.contentMode = .scaleAspectFit
            self.custom.image = catalogIllustration(post.style.symbol)
            self.fallback.isHidden = self.custom.image != nil
            self.fallback.text = post.style.symbol
        } else if post.canPreview {
            self.fallback.isHidden = self.picture.load(post, source: source)
            if !post.style.symbol.isEmpty { self.fallback.text = post.style.symbol }
        }
    }

    required init?(coder: NSCoder) { return nil }
    override var isHighlighted: Bool { didSet { CatalogMotion.press(self, down: self.isHighlighted) } }

    var cover: UIView { self.custom.image == nil ? self.picture : self.custom }

    var pictureFrame: CGRect { self.picture.layer.presentation()?.frame ?? self.picture.frame }
    var usesOriginal: Bool { self.fallback.isHidden && self.custom.image == nil }

    func fadeOldLabels(in scroll: UIScrollView) {
        let area: CGRect
        if self.compact {
            area = CGRect(x: self.title.frame.minX, y: 0, width: self.bounds.width-self.title.frame.minX, height: self.bounds.height)
        } else {
            area = CGRect(x: 0, y: self.picture.frame.maxY, width: self.bounds.width, height: 49)
        }
        guard !area.isEmpty, let old = self.resizableSnapshotView(from: area, afterScreenUpdates: false, withCapInsets: .zero) else { return }
        old.frame = self.convert(area, to: scroll)
        scroll.insertSubview(old, at: 0)
        CatalogMotion.dissolve(old, duration: 0.15)
    }

    func reflow(from rect: CGRect, in container: UIView, delay: Double) {
        let start = self.convert(rect, from: container)
        CatalogMotion.reflow([self.picture,self.custom,self.fallback], stamp: self.stamp,
                             from: start, to: self.picture.frame, list: self.compact, delay: delay)
        let crossesColumn = abs(start.minX-self.picture.frame.minX) > 24
        self.revealText(delay: delay + (crossesColumn ? 0.57 : 0.46))
    }

    func landCaption(delay: Double) {
        self.revealText(delay: delay)
        CatalogMotion.fadeIn(self.stamp, delay: delay, duration: 0.23)
    }

    func revealText(delay: Double) {
        for label in [self.title,self.caption,self.detail,self.chevron,self.divider] as [UIView] {
            CatalogMotion.fadeIn(label, delay: delay, duration: 0.22)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = self.bounds.width, h = self.bounds.height
        guard w > 0, h > 0 else { return }
        let side = max(1, min(72, h-12))
        self.picture.frame = self.compact ? CGRect(x: 0, y: (h-side)/2, width: side, height: side)
            : CGRect(x: 0, y: 0, width: w, height: max(1,h-49))
        self.fallback.frame = self.picture.frame
        let inset = self.custom.contentMode == .scaleAspectFit ? min(self.picture.frame.width,self.picture.frame.height)*0.12 : 0
        self.custom.frame = self.picture.frame.insetBy(dx: inset, dy: inset)
        self.stamp.display(self.duration, play: !self.compact && !self.recent)
        let badge = self.stamp.intrinsicContentSize.width + 10
        self.stamp.frame = CGRect(x: self.picture.frame.maxX-badge-5, y: self.picture.frame.maxY-23, width: badge, height: 18)
        let x = self.compact ? side+12 : 0
        let y = self.compact ? (h-65)/2 : self.picture.frame.maxY+5
        let textWidth = max(0, w-x-(self.compact ? 20 : 0))
        self.title.frame = CGRect(x: x, y: y, width: textWidth, height: 20)
        self.detail.isHidden = !self.compact
        self.detail.frame = CGRect(x: x, y: y+23, width: textWidth, height: 18)
        self.caption.frame = CGRect(x: x, y: y+(self.compact ? 46 : 23), width: textWidth, height: 17)
        self.chevron.isHidden = !self.compact
        self.chevron.frame = CGRect(x: w-11, y: (h-14)/2, width: 9, height: 14)
        self.divider.isHidden = !self.compact
        self.divider.frame = CGRect(x: x, y: h-0.5, width: max(0,w-x), height: 0.5)
    }
}

final class CatalogBanner: UIControl {
    private(set) var postId: Int32?
    private let gradient = CAGradientLayer()
    private let rings = CAShapeLayer()
    private let title = UILabel()
    private let detail = UILabel()
    private let action = UILabel()
    private let illustration = UILabel()
    private let picture = UIImageView()
    private let original = CatalogThumbnail(frame: .zero)
    private let accents = [UIImageView(), UIImageView(), UIImageView()]
    private let stars = CAShapeLayer()
    private let custom: Bool

    init(post: CatalogPost?, card: CatalogCard, ru: Bool, title fallback: String, source: CatalogSource, theme: CatalogTheme) {
        self.postId = post?.id
        let photo = post?.canPreview == false ? nil : card.photo.flatMap { UIImage(data: $0) }
        self.custom = photo != nil || card.symbol.isEmpty
        super.init(frame: .zero)
        let palette: [UInt32]
        switch card.symbol {
        case "🎙️": palette = [0x005a70,0x018385,0x55cab7]
        case "🎉": palette = [0xb02259,0xe04473,0xf18a7e]
        case "🪄", "⏳": palette = [0x403494,0x7355dc,0x9b85fa]
        default: palette = [0x123ca1,0x1265db,0x45bffa]
        }
        self.gradient.colors = palette.map { catalogColor($0).cgColor }
        self.gradient.startPoint = CGPoint(x: 0.045, y: 0)
        self.gradient.endPoint = CGPoint(x: 0.93, y: 1)
        self.layer.addSublayer(self.gradient)
        self.rings.strokeColor = UIColor.white.withAlphaComponent(0.20).cgColor
        self.rings.fillColor = nil
        self.rings.lineWidth = 0.75
        self.stars.fillColor = UIColor.white.withAlphaComponent(0.9).cgColor
        self.layer.addSublayer(self.rings)
        self.layer.addSublayer(self.stars)
        self.clipsToBounds = true
        self.layer.cornerRadius = 22
        let alarm = card.symbol == "⏰"
        for (i, accent) in self.accents.enumerated() {
            accent.image = catalogArt(alarm ? "ice" : "sparkles")
            accent.isHidden = self.custom || (i == 2 && !alarm)
            accent.contentMode = .scaleAspectFit
            self.addSubview(accent)
        }
        self.picture.image = photo ?? catalogIllustration(card.symbol)
        self.picture.contentMode = self.custom ? .scaleAspectFill : .scaleAspectFit
        self.picture.clipsToBounds = self.custom
        self.picture.layer.cornerRadius = self.custom ? 17 : 0
        self.picture.layer.shadowOpacity = 0.15
        self.picture.layer.shadowRadius = 9
        self.picture.layer.shadowOffset = CGSize(width: 0, height: 4)
        self.original.clipsToBounds = true
        self.original.layer.cornerRadius = 17
        self.original.isHidden = true
        if self.picture.image == nil, let post, post.canPreview, card.symbol.isEmpty {
            self.original.isHidden = !self.original.load(post, source: source)
        }
        if self.picture.image == nil && self.original.isHidden {
            self.illustration.text = card.symbol.isEmpty ? "📄" : card.symbol
        }
        self.illustration.textAlignment = .center
        self.title.text = card.title.isEmpty ? (post?.title ?? fallback) : card.title
        self.title.textColor = .white
        self.title.numberOfLines = 2
        self.title.adjustsFontSizeToFitWidth = true
        self.title.minimumScaleFactor = 0.63
        self.detail.text = card.detail.isEmpty ? post?.summary : card.detail
        self.detail.numberOfLines = 2
        self.detail.adjustsFontSizeToFitWidth = true
        self.detail.minimumScaleFactor = 0.82
        self.detail.textColor = .white
        self.action.textAlignment = .center
        self.action.font = .systemFont(ofSize: 13, weight: .semibold)
        self.action.adjustsFontSizeToFitWidth = true
        self.action.backgroundColor = UIColor.white.withAlphaComponent(0.91)
        self.action.textColor = catalogColor(0x075aba)
        self.action.clipsToBounds = true
        if let time = post?.duration, post?.canPreview == true {
            self.action.text = (ru ? "▶  Смотреть   " : "▶  Watch   ") + time
        } else {
            self.action.text = ru ? "Открыть пост" : "View post"
        }
        for child in [self.original, self.picture, self.illustration, self.title, self.detail, self.action] as [UIView] {
            child.isUserInteractionEnabled = false
            self.addSubview(child)
        }
        self.isAccessibilityElement = true
        self.accessibilityTraits = .button
        self.accessibilityLabel = self.title.text
        self.accessibilityHint = self.action.text
    }

    override var isHighlighted: Bool { didSet { CatalogMotion.press(self, down: self.isHighlighted, scale: 0.98) } }

    func parallax(_ offset: CGFloat) {
        let travel = CatalogMotion.enabled ? offset : 0
        self.picture.transform = CGAffineTransform(translationX: travel*0.14, y: 0)
        self.illustration.transform = self.picture.transform
        self.original.transform = self.picture.transform
        self.accents[0].transform = CGAffineTransform(translationX: travel*0.22, y: 0)
        self.accents[1].transform = CGAffineTransform(translationX: travel*0.09, y: 0)
        self.accents[2].transform = CGAffineTransform(translationX: travel*0.11, y: 0)
        for label in [self.title,self.detail,self.action] {
            label.transform = CGAffineTransform(translationX: travel*0.10, y: 0)
        }
    }

    required init?(coder: NSCoder) { return nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = self.bounds.width, h = self.bounds.height
        guard w > 0, h > 0 else { return }
        let k = min(w/332, h/184, 1.22)
        let cx = w*0.756, cy = h*0.53
        let path = UIBezierPath()
        for i in 0..<4 {
            let r = CGFloat(68+i*20)*k
            path.append(UIBezierPath(ovalIn: CGRect(x: cx-r, y: cy-r, width: 2*r, height: 2*r)))
        }
        let stars = UIBezierPath()
        for (x,y,r) in [(0.525,0.15,4),(0.66,0.08,2),(0.91,0.65,3)] as [(CGFloat,CGFloat,CGFloat)] {
            let center = CGPoint(x: x*w, y: y*h)
            stars.move(to: CGPoint(x: center.x, y: center.y-r))
            for (dx,dy) in [(1,0),(0,1),(-1,0),(0,-1)] as [(CGFloat,CGFloat)] {
                stars.addQuadCurve(to: CGPoint(x: center.x+dx*r, y: center.y+dy*r), controlPoint: center)
            }
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        self.gradient.frame = self.bounds
        self.rings.path = path.cgPath
        self.stars.path = stars.cgPath
        CATransaction.commit()
        self.accents[0].frame = CGRect(x: w-54*k, y: 6*k, width: 44*k, height: 44*k)
        self.accents[1].frame = CGRect(x: w*0.48, y: h-53*k, width: 50*k, height: 50*k)
        self.accents[2].frame = CGRect(x: w-34*k, y: h-33*k, width: 29*k, height: 29*k)
        let side = (self.custom ? 121 : 136)*k
        self.picture.frame = CGRect(x: cx-side/2, y: cy-side/2, width: side, height: side)
        self.original.frame = self.picture.frame
        self.illustration.frame = self.picture.frame
        self.illustration.font = .systemFont(ofSize: max(1, side*0.75))
        let x = 15*k, textWidth = w*0.47
        self.title.font = .systemFont(ofSize: max(1,25*k), weight: .bold)
        self.title.frame = CGRect(x: x, y: 9*k, width: textWidth, height: 60*k)
        self.detail.font = .systemFont(ofSize: max(1,13*k))
        self.detail.frame = CGRect(x: x, y: 72*k, width: textWidth, height: 39*k)
        self.action.frame = CGRect(x: x, y: h-47*k, width: min(textWidth, max(135,130*k)), height: 34*k)
        self.action.layer.cornerRadius = 17*k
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
    private let tabLabels = [UIButton(type: .custom), UIButton(type: .custom)]
    private let all = UIButton(type: .system)
    private var expanded = false
    private let recentTitle = UILabel()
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
    var videoAction: ((Int32) -> (() -> Void)?)?
    var originalURL: ((Int32) -> URL?)?
    private weak var detailSheet: UIViewController?
    var feedMedia: ((Int32) -> UIView?)?
    var feedSnapshot: (() -> UIView?)?
    private var returningFromFeed = false
    private var pendingInsertion = false
    private weak var handoff: CatalogHandoff?
    private weak var pageUnderlay: UIView?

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
        for (index, label) in self.tabLabels.enumerated() {
            label.isUserInteractionEnabled = false
            label.isAccessibilityElement = false
            label.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
            label.setTitle(self.tabs.titleForSegment(at: index), for: .normal)
            if let icon = catalogIcon(index == 0 ? "list.bullet" : "square.grid.2x2.fill", 14, weight: .semibold) {
                label.setImage(icon, for: .normal)
                label.imageEdgeInsets.right = 7
                label.titleEdgeInsets.left = 7
            }
            self.header.addSubview(label)
        }
        for i in 0...1 {
            if let image = catalogIcon(i == 0 ? "square.grid.2x2.fill" : "list.bullet", 15, weight: .semibold) {
                image.accessibilityLabel = self.mode.titleForSegment(at: i)
                self.mode.setImage(image, forSegmentAt: i)
            }
        }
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
        self.sectionsTitle.font = .systemFont(ofSize: 21.0, weight: .bold)
        self.sectionsTitle.accessibilityTraits = .header
        self.all.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        self.all.contentHorizontalAlignment = .right
        self.all.addTarget(self, action: #selector(self.toggleSections), for: .touchUpInside)
        self.recentTitle.text = russian ? "Свежие" : "Recent"
        self.recentTitle.isAccessibilityElement = false
        self.recentTitle.font = self.sectionsTitle.font
        self.notice.textAlignment = .center
        self.notice.numberOfLines = 0
        self.notice.font = .systemFont(ofSize: 16.0)
        self.back.contentHorizontalAlignment = .left
        self.back.titleLabel?.font = .systemFont(ofSize: 23, weight: .bold)
        self.back.titleLabel?.adjustsFontSizeToFitWidth = true
        self.recentButton.contentHorizontalAlignment = .right
        self.recentButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        self.back.addTarget(self, action: #selector(self.home), for: .touchUpInside)
        self.recentButton.addTarget(self, action: #selector(self.selectRecent), for: .touchUpInside)
        let children: [UIView] = [self.hero, self.pages, self.fresh, self.sectionsTitle, self.sectionRail,
                                  self.recentButton, self.recentTitle, self.all, self.notice]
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
        self.cancelTransition()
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

    func displayPublished(_ board: CatalogBoard, newPost: Bool = false) {
        if newPost { self.pendingInsertion = true }
        self.cancelTransition()
        self.board = board
        self.section = nil
        self.expanded = false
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
            self.colorMode()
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
        self.body.backgroundColor = palette.plainBackgroundColor.withAlphaComponent(1)
        self.backgroundColor = self.showCatalog ? self.body.backgroundColor : .clear
        self.sectionsTitle.textColor = palette.itemPrimaryTextColor
        self.manage.tintColor = palette.itemAccentColor
        self.notice.textColor = palette.itemSecondaryTextColor
        self.back.setTitleColor(palette.itemPrimaryTextColor, for: .normal)
        self.all.tintColor = palette.itemAccentColor
        self.recentTitle.textColor = palette.itemPrimaryTextColor
        self.recentButton.setTitleColor(palette.itemAccentColor, for: .normal)
        self.pages.currentPageIndicatorTintColor = palette.itemAccentColor
        self.pages.pageIndicatorTintColor = palette.itemSecondaryTextColor.withAlphaComponent(0.28)
        for control in [self.tabs, self.mode] {
            control.tintColor = palette.itemAccentColor
            control.clipsToBounds = true
            control.setTitleTextAttributes([.foregroundColor: control === self.tabs ? UIColor.clear : palette.itemPrimaryTextColor], for: .normal)
            control.setTitleTextAttributes([.foregroundColor: control === self.tabs ? UIColor.clear : palette.itemAccentColor], for: .selected)
            if #available(iOS 13.0, *) {
                control.selectedSegmentTintColor = self.theme.overallDarkAppearance ? catalogColor(0x444449) : .white
            }
        }
        self.colorTabs()
        self.colorMode()
    }

    private func colorTabs() {
        for (i, label) in self.tabLabels.enumerated() {
            let color = i == self.tabs.selectedSegmentIndex ? self.theme.list.itemAccentColor : self.theme.list.itemPrimaryTextColor
            label.tintColor = color
            label.setTitleColor(color, for: .normal)
        }
    }

    private func colorMode() {
        if #available(iOS 13.0, *) {
            for index in 0...1 {
                guard let icon = self.mode.imageForSegment(at: index) else { continue }
                let color = index == self.mode.selectedSegmentIndex ? self.theme.list.itemAccentColor : self.theme.list.itemPrimaryTextColor
                let image = icon.withTintColor(color, renderingMode: .alwaysOriginal)
                image.accessibilityLabel = icon.accessibilityLabel
                self.mode.setImage(image, forSegmentAt: index)
            }
        }
    }

    @objc private func changeTab() {
        self.displayCatalog(self.tabs.selectedSegmentIndex == 1, animated: true)
    }

    func navigateBack() {
        if self.showCatalog && self.section != nil { self.home() }
        else { self.displayCatalog(!self.showCatalog, animated: true) }
    }

    // The editor is still on top. Lay out the real published board before handing it the screen.
    func preparePublication(_ board: CatalogBoard, posts: [CatalogPost]) {
        self.pendingInsertion = false
        self.returningFromFeed = false
        if self.didPublish != nil { self.manage.isHidden = true }
        self.displayPublished(board)
        if !self.loaded && !posts.isEmpty {
            self.setPosts(posts)
        }
        self.layoutIfNeeded()
    }

    func revealPublication(in presenter: UIView, snapshot: UIView, banner: CatalogBanner?, tiles: [UIView]) {
        guard CatalogMotion.enabled, self.showCatalog, self.isDescendant(of: presenter) else { return }
        self.layoutIfNeeded()
        let stage = CatalogHandoff(in: presenter, snapshot: snapshot)
        self.handoff = stage
        if let source = banner, let target = self.featured.first, source.postId == target.postId,
           stage.transfer(source, to: target) {
            CatalogMotion.fadeIn(self.pages, delay: 0.24)
        } else {
            CatalogMotion.appear(self.hero, dy: 14, scale: 0.95)
        }
        for tile in self.categories where tile.frame.intersects(self.sectionRail.bounds) {
            let delay = 0.04 * Double(tile.tag % 4)
            if let source = tiles.first(where: { $0.tag == tile.tag }), stage.transfer(source, to: tile, delay: delay) { continue }
            CatalogMotion.appear(tile, delay: 0.14+delay, dy: 18, scale: 0.88)
        }
        for view in [self.sectionsTitle,self.all,self.recentTitle,self.recentButton] as [UIView] {
            CatalogMotion.appear(view, delay: 0.10, dy: 10, scale: 1, duration: 0.52)
        }
        for (i,card) in self.recentCards.prefix(4).enumerated() {
            CatalogMotion.appear(card, delay: 0.14+Double(i)*0.046, dy: 28, scale: 0.84, duration: 0.86)
        }
        for (_, button, rows) in self.collections {
            CatalogMotion.fadeIn(button, delay: 0.19)
            for (i,row) in rows.enumerated() { CatalogMotion.appear(row, delay: 0.20+Double(i)*0.04) }
        }
        stage.finish(duration: 0.35)
    }

    private func cancelTransition() {
        self.handoff?.removeFromSuperview()
        self.pageUnderlay?.removeFromSuperview()
        self.body.layer.mask = nil
        self.body.layer.removeAnimation(forKey: "catalog.position")
    }

    func revealNewPostIfNeeded() {
        guard self.pendingInsertion, self.showCatalog else { return }
        self.pendingInsertion = false
        self.layoutIfNeeded()
        self.animateInsertion()
    }

    private func animateInsertion() {
        guard CatalogMotion.enabled, self.section == nil, let first = self.recentCards.first else { return }
        self.fresh.setContentOffset(.zero, animated: false)
        let step = first.bounds.width + 12
        guard step > 12 else { return }
        for item in self.recentCards.dropFirst().prefix(4) {
            CatalogMotion.move(item, from: item.frame.offsetBy(dx: -step, dy: 0), duration: 0.95, spring: true)
        }
        CatalogMotion.appear(first, dy: -12, scale: 0.85, duration: 0.9)
        CatalogMotion.move(first, from: first.frame.offsetBy(dx: -step, dy: 0), duration: 0.95, spring: true)
    }

    private func animateHome() {
        guard CatalogMotion.enabled else { return }
        if self.section != nil {
            CatalogMotion.move(self.body, from: self.body.frame.offsetBy(dx: -self.bounds.width*0.16, dy: 0), duration: 0.72)
            return
        }
        let stage = self.handoff
        CatalogMotion.appear(self.hero, delay: 0.27, dy: 19, scale: 0.87, duration: 0.86)
        CatalogMotion.fadeIn(self.pages, delay: 0.37)
        CatalogMotion.fadeIn(self.sectionsTitle, delay: 0.46)
        CatalogMotion.fadeIn(self.all, delay: 0.46)
        for (i,tile) in self.categories.enumerated() where tile.frame.intersects(self.sectionRail.bounds) {
            CatalogMotion.appear(tile, delay: 0.47+Double(i%4)*0.044, dy: 26, scale: 0.78, duration: 0.55)
        }
        CatalogMotion.fadeIn(self.recentTitle, delay: 0.53)
        CatalogMotion.fadeIn(self.recentButton, delay: 0.53)
        let visible = self.recentCards.filter { $0.frame.intersects(self.fresh.bounds) }
        for (i,card) in visible.enumerated().reversed() {
            let rank = min(3,i)
            if let stage, card.usesOriginal, let media = self.feedMedia?(card.id),
               stage.transfer(media, to: card.cover, recentIndex: rank) {
                card.landCaption(delay: 0.65+Double(rank)*0.06)
            } else {
                CatalogMotion.appear(card, delay: 0.53+Double(rank)*0.046, dy: 23, scale: 0.9, duration: 0.62)
            }
        }
        for (_, button, rows) in self.collections {
            CatalogMotion.fadeIn(button, delay: 0.53)
            for (i,row) in rows.enumerated() { CatalogMotion.appear(row, delay: 0.55+Double(i)*0.04) }
        }
        stage?.finish(duration: 0.53)
    }

    private func displayCatalog(_ visible: Bool, animated: Bool) {
        if visible == self.showCatalog {
            return
        }
        self.showCatalog = visible
        self.tabs.selectedSegmentIndex = visible ? 1 : 0
        self.colorTabs()
        self.visibilityChanged?(visible)
        let animate = animated && CatalogMotion.enabled
        let returning = visible && animate ? self.feedSnapshot?() : nil
        self.cancelTransition()
        self.body.transform = .identity
        self.backgroundColor = visible ? self.body.backgroundColor : .clear
        if visible {
            self.returningFromFeed = animate
            self.body.isHidden = false
            self.body.alpha = 1
            if self.section == nil, let returning {
                self.layoutIfNeeded()
                let stage = CatalogHandoff(in: self.body, snapshot: returning)
                self.handoff = stage
                // A slow history load must not leave the feed covering an interactive catalog.
                DispatchQueue.main.asyncAfter(deadline: .now()+0.35) { [weak self, weak stage] in
                    guard let self, self.returningFromFeed, let stage, self.handoff === stage else { return }
                    CatalogMotion.dissolve(stage, duration: 0.18)
                    self.handoff = nil
                }
            }
            self.subscribe()
            if self.section != nil, let returning {
                returning.frame = self.body.frame
                self.addSubview(returning)
                self.pageUnderlay = returning
                returning.isUserInteractionEnabled = false
                returning.accessibilityElementsHidden = true
                returning.frame.origin.x = self.bounds.width
                CatalogMotion.move(returning, from: self.body.frame, duration: 0.78)
                DispatchQueue.main.asyncAfter(deadline: .now()+0.79) { [weak returning] in returning?.removeFromSuperview() }
            }
        } else {
            self.history = nil
            self.returningFromFeed = false
        }
        UIView.animate(withDuration: animate && !visible ? 0.29 : 0.0, delay: 0.0,
                       usingSpringWithDamping: 0.9, initialSpringVelocity: 0.0,
                       options: [.beginFromCurrentState, .allowUserInteraction], animations: {
            self.body.alpha = visible ? 1.0 : 0.0
            self.body.transform = visible ? .identity : CGAffineTransform(translationX: 0.0, y: 12.0)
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
        self.cancelTransition()
        self.detailSheet?.dismiss(animated: false)
        self.editor?.close()
        self.history = nil
        if self.showCatalog {
            self.showCatalog = false
            self.visibilityChanged?(false)
        }
        self.removeFromSuperview()
    }

    private func setPosts(_ items: [CatalogPost]) {
        self.posts = items.map { item in
            var post = item
            post.style = self.board.cards[String(item.id)] ?? CatalogCard()
            return post
        }
        self.rebuild()
    }

    private func subscribe() {
        let history = CatalogHistory(source: self.source, board: self.board, ru: self.ru)
        self.history = history
        history.observe { [weak self, weak history] items, ready in
            guard let self, let history, self.history === history, self.showCatalog else { return }
            if let sheet = self.detailSheet as? CatalogPostSheet,
               !items.contains(where: { $0.id == sheet.post.id && $0.canPreview }) {
                sheet.dismiss(animated: false)
            }
            let previous = self.recentCards.first?.id
            self.loaded = ready
            self.setPosts(items)
            if ready && self.returningFromFeed {
                self.returningFromFeed = false
                self.layoutIfNeeded()
                self.animateHome()
            } else if ready && self.editor == nil && !self.pendingInsertion,
                      let previous, let first = self.recentCards.first, first.id != previous,
                      self.recentCards.dropFirst().first?.id == previous, !self.fresh.isDragging,
                      self.fresh.contentOffset.x <= 1, self.scroll.bounds.intersects(self.fresh.frame) {
                self.layoutIfNeeded()
                self.animateInsertion()
            }
        }
    }

    private func matching(_ ids: [Int32]) -> [CatalogPost] {
        return ids.compactMap { id in self.posts.first(where: { $0.id == id }) }
    }

    private func makeCard(_ post: CatalogPost, parent: UIView) -> CatalogPostButton {
        let card = CatalogPostButton(post: post, source: self.source, theme: self.theme, recent: parent === self.fresh, ru: self.ru)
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
                let button = CatalogTile(group, index: i, ru: self.ru, color: self.theme.list.itemPrimaryTextColor)
                button.addTarget(self, action: #selector(self.selectSection(_:)), for: .touchUpInside)
                self.sectionRail.addSubview(button)
                self.categories.append(button)
            }
            let count = catalogPostCount(recent.count, ru: self.ru)
            self.recentButton.setTitle(count + "  ›", for: .normal)
            self.recentButton.accessibilityLabel = (self.recentTitle.text ?? "") + ", " + count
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

    private func showMessage(_ id: Int32, animated: Bool = true) {
        guard self.posts.contains(where: { $0.id == id }) else { return }
        if !self.preview { self.displayCatalog(false, animated: animated) }
        self.openPost?(id)
    }

    @objc private func selectCard(_ sender: CatalogPostButton) {
        self.cancelTransition()
        guard !self.preview, self.section != nil, let post = self.posts.first(where: { $0.id == sender.id }),
              post.canPreview, let presenter = self.window?.rootViewController, presenter.presentedViewController == nil else {
            self.showMessage(sender.id)
            return
        }
        let sheet = CatalogPostSheet(post: post, source: self.source, theme: self.theme, ru: self.ru,
                                     section: self.section?.title(self.ru) ?? self.source.title)
        sheet.origin = sender.cover
        sheet.open = { [weak self] in
            self?.showMessage(post.id, animated: false)
            return self?.feedMedia?(post.id)
        }
        sheet.play = self.videoAction?(post.id)
        sheet.original = self.originalURL?(post.id)
        self.detailSheet = sheet
        presenter.present(sheet, animated: false)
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
            self.updateParallax()
        }
    }

    private func updateParallax() {
        let w = self.hero.bounds.width
        for card in self.featured where card.frame.intersects(self.hero.bounds) {
            card.parallax(min(w, max(-w, card.center.x-self.hero.bounds.midX)))
        }
    }

    @objc private func toggleSections() {
        self.cancelTransition()
        self.expanded.toggle()
        self.sectionRail.setContentOffset(.zero, animated: false)
        self.setNeedsLayout()
    }

    @objc private func selectSection(_ sender: UIButton) {
        guard self.board.sections.indices.contains(sender.tag) else { return }
        self.open(self.board.sections[sender.tag], from: sender)
    }

    @objc private func selectRecent() {
        if let block = self.board.group("recent") { self.open(block, from: self.recentButton) }
    }

    @objc private func selectCollection(_ sender: UIButton) {
        guard self.board.blocks.indices.contains(sender.tag) else { return }
        self.open(self.board.blocks[sender.tag], from: sender)
    }

    private func open(_ section: CatalogSection, from source: UIView) {
        self.homeOffset = max(0.0, self.scroll.contentOffset.y)
        self.section = section
        self.isList = !self.preview && UserDefaults.standard.bool(forKey: self.key + section.id)
        self.mode.selectedSegmentIndex = self.isList ? 1 : 0
        self.colorMode()
        self.showPage(offset: 0.0, origin: source.convert(source.bounds, to: self.body))
    }

    @objc private func home() {
        self.section = nil
        self.showPage(offset: self.homeOffset)
    }

    private func showPage(offset: CGFloat, origin: CGRect? = nil) {
        self.cancelTransition()
        let previous = CatalogMotion.enabled ? self.body.snapshotView(afterScreenUpdates: false) : nil
        self.rebuild()
        self.layoutIfNeeded()
        self.scroll.setContentOffset(CGPoint(x: 0.0, y: min(offset, max(0, self.scroll.contentSize.height - self.scroll.bounds.height))), animated: false)
        if let previous {
            previous.frame = self.body.frame
            previous.clipsToBounds = true
            if let origin {
                self.pageUnderlay = previous
                previous.isUserInteractionEnabled = false
                previous.accessibilityElementsHidden = true
                self.insertSubview(previous, belowSubview: self.body)
                UIView.animate(withDuration: 0.56) {
                    previous.transform = CGAffineTransform(scaleX: 0.95, y: 0.95)
                }
                CatalogMotion.reveal(self.body, from: origin, duration: 0.68) { [weak previous] in
                    previous?.removeFromSuperview()
                }
                for (i,card) in self.cards.enumerated() where card.frame.intersects(self.scroll.bounds) {
                    let delay = 0.09 + Double(i/2)*0.053 + Double(i%2)*0.032
                    CatalogMotion.appear(card, delay: delay, dy: 26, scale: 0.94, duration: 0.82)
                }
                CatalogMotion.appear(self.mode, delay: 0.06, dy: 12, scale: 1)
                CatalogMotion.appear(self.back, delay: 0.06, dy: 12, scale: 1)
            } else {
                self.addSubview(previous)
                CatalogMotion.dissolve(previous, duration: 0.38, slide: self.bounds.width*0.5)
            }
        }
        let focus: UIView = self.section == nil ? self.scroll : self.back
        if #available(iOS 11.0, *) {
            UIAccessibility.post(notification: .layoutChanged, argument: focus)
        }
    }

    @objc private func changeMode() {
        guard let section = self.section else { return }
        self.cancelTransition()
        let oldOffset = self.scroll.bounds.minY
        let first = self.cards.first(where: { $0.frame.maxY > oldOffset })
        let leadingGap = (first?.frame.minY ?? 0) - oldOffset
        let positions = self.cards.map { card -> CGRect in
            if CatalogMotion.enabled && card.frame.intersects(self.scroll.bounds) {
                card.fadeOldLabels(in: self.scroll)
            }
            let media = card.pictureFrame
            return card.convert(media, to: self.body)
        }
        self.isList = self.mode.selectedSegmentIndex == 1
        self.colorMode()
        if !self.preview { UserDefaults.standard.set(self.isList, forKey: self.key + section.id) }
        UIView.performWithoutAnimation {
            self.setNeedsLayout()
            self.layoutIfNeeded()
            if let first {
                let limit = max(0, self.scroll.contentSize.height-self.scroll.bounds.height)
                self.scroll.contentOffset.y = min(limit, max(0, first.frame.minY-leadingGap))
            }
        }
        guard CatalogMotion.enabled else { return }
        var rank = 0
        for (i,card) in self.cards.enumerated() {
            guard card.frame.intersects(self.scroll.bounds) || positions[i].intersects(self.body.bounds) else { continue }
            card.reflow(from: positions[i], in: self.body, delay: Double(rank/2)*0.033)
            rank += 1
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = self.bounds.width
        guard w > 80.0 else { return }
        let h = max(0.0, self.bounds.height - self.headerHeight)
        self.header.frame = CGRect(x: 0.0, y: 0.0, width: w, height: self.headerHeight)
        self.tabs.frame = CGRect(x: 15.0, y: 6.0, width: w - (self.manage.isHidden ? 30.0 : 68.0), height: 35.0)
        self.manage.frame = CGRect(x: w - 50, y: 1, width: 44, height: 45)
        self.tabs.layer.cornerRadius = self.tabs.bounds.height/2
        let half = self.tabs.bounds.width/2
        for (index, label) in self.tabLabels.enumerated() {
            label.frame = CGRect(x: self.tabs.frame.minX + CGFloat(index)*half, y: self.tabs.frame.minY,
                                 width: half, height: self.tabs.bounds.height)
        }
        self.body.bounds.size = CGSize(width: w, height: h)
        self.body.center = CGPoint(x: w * 0.5, y: self.headerHeight + h * 0.5)
        guard self.showCatalog else { return }

        let detail = self.section != nil
        let controlsHeight: CGFloat = detail ? 50 : 0
        self.scroll.frame = CGRect(x: 0, y: controlsHeight, width: w, height: max(0, h - controlsHeight))
        let empty = detail ? self.cards.isEmpty : self.posts.isEmpty
        let width = w - 32.0
        let row: CGFloat = 98.0
        var y: CGFloat = 12.0
        self.hero.isHidden = self.featured.isEmpty
        self.pages.isHidden = self.featured.count < 2
        self.sectionsTitle.isHidden = self.categories.isEmpty
        self.all.isHidden = self.categories.count <= 4
        self.recentTitle.isHidden = self.recentCards.isEmpty
        self.fresh.isHidden = self.recentCards.isEmpty
        self.recentButton.isHidden = self.recentCards.isEmpty
        self.sectionRail.isHidden = self.categories.isEmpty
        self.mode.isHidden = !detail || empty
        self.back.isHidden = !detail
        self.notice.isHidden = !empty
        if detail {
            let switchWidth = min(104.0, width * 0.42)
            self.mode.layer.cornerRadius = 17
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
                    self.updateParallax()
                    self.pages.frame = CGRect(x: 16, y: y + height, width: width, height: 31)
                    y += height + (self.featured.count > 1 ? 34 : 16)
                case "sections" where !self.categories.isEmpty:
                    self.sectionsTitle.frame = CGRect(x: 16, y: y, width: width-98, height: 30)
                    self.all.setTitle(self.expanded ? (self.ru ? "Свернуть  ⌃" : "Less  ⌃") : (self.ru ? "Все  ›" : "All  ›"), for: .normal)
                    self.all.frame = CGRect(x: w-114, y: y-7, width: 98, height: 44)
                    y += 41
                    let count = min(self.categories.count, 4)
                    let cell = min(118.0, (width - 10 * CGFloat(count - 1)) / CGFloat(count))
                    let tileHeight = min(86, floor(cell*0.8)) + 26
                    let columns = self.expanded ? count : self.categories.count
                    let rows = (self.categories.count + columns - 1)/columns
                    let height = CGFloat(rows)*(tileHeight+9)-9
                    self.sectionRail.frame = CGRect(x: 0, y: y, width: w, height: height)
                    for (i, category) in self.categories.enumerated() {
                        category.frame = CGRect(x: 16 + CGFloat(i % columns)*(cell+10), y: CGFloat(i / columns)*(tileHeight+9),
                                                width: cell, height: tileHeight)
                    }
                    self.sectionRail.contentSize = CGSize(width: CGFloat(columns)*(cell+10)+22, height: height)
                    y += height + 10
                case "recent" where !self.recentCards.isEmpty:
                    self.recentTitle.frame = CGRect(x: 16, y: y, width: width*0.50, height: 44)
                    self.recentButton.frame = CGRect(x: 16, y: y, width: width, height: 44)
                    y += 49
                    let cardWidth = min(195.0, floor(width * 0.425))
                    let height = floor(cardWidth * 0.795) + 49.0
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
        let step = cellHeight + (list ? 0.0 : 16.0)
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
