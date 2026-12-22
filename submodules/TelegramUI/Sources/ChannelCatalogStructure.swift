import Foundation
import UIKit

final class CatalogAction: UIButton {
    var action: (() -> Void)?

    init(_ title: String, color: UIColor, action: (() -> Void)? = nil) {
        self.action = action
        super.init(frame: .zero)
        self.setTitle(title, for: .normal)
        self.setTitleColor(color, for: .normal)
        self.setTitleColor(color.withAlphaComponent(0.35), for: .disabled)
        self.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        self.titleLabel?.adjustsFontSizeToFitWidth = true
        self.titleLabel?.minimumScaleFactor = 0.73
        self.addTarget(self, action: #selector(self.tapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { return nil }
    override var isHighlighted: Bool {
        didSet { CatalogMotion.press(self, down: self.isHighlighted, scale: self.bounds.width <= 48 ? 0.86 : 0.964) }
    }
    @objc private func tapped() { self.action?() }
}

class CatalogPage: UIViewController {
    let session: CatalogAdminSession
    let content: UIScrollView
    let primary = CatalogAction("", color: .white)
    let hint = UILabel()
    var tone: UIColor { self.session.theme.list.itemAccentColor }
    var ink: UIColor { self.session.theme.list.itemPrimaryTextColor }
    var secondary: UIColor { self.session.theme.list.itemSecondaryTextColor }
    var paper: UIColor { self.session.theme.list.itemBlocksBackgroundColor }
    var ru: Bool { self.session.ru }

    init(_ session: CatalogAdminSession, title: String, content: UIScrollView) {
        self.session = session
        self.content = content
        super.init(nibName: nil, bundle: nil)
        self.title = title
    }

    required init?(coder: NSCoder) { return nil }

    func t(_ ru: String, _ en: String) -> String { self.session.t(ru, en) }

    override func viewDidLoad() {
        super.viewDidLoad()
        if self.navigationController?.viewControllers.first === self {
            self.navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(self.closeEditor))
        }
        let title = UIStackView()
        title.axis = .vertical
        let lines = self is CatalogStructureController ? [self.title ?? ""] : [self.title ?? "", self.session.title]
        for (i, string) in lines.enumerated() {
            let label = UILabel()
            label.font = .systemFont(ofSize: i == 0 ? 17 : 12, weight: i == 0 ? .semibold : .regular)
            label.text = string
            label.textColor = i == 0 ? self.ink : self.secondary
            label.textAlignment = .center
            title.addArrangedSubview(label)
        }
        self.navigationItem.titleView = title
        self.view.backgroundColor = self.session.theme.list.itemModalBlocksBackgroundColor
        self.hint.font = .systemFont(ofSize: 13)
        self.hint.textColor = self.secondary
        self.hint.numberOfLines = 0
        self.hint.textAlignment = .center
        self.primary.layer.cornerRadius = 25.0
        self.primary.backgroundColor = self.tone
        self.primary.titleLabel?.font = .systemFont(ofSize: 17.0, weight: .semibold)
        self.content.backgroundColor = .clear
        self.content.keyboardDismissMode = .interactive
        self.content.contentInsetAdjustmentBehavior = .never
        let safe = self.view.safeAreaLayoutGuide
        for v in [self.content, self.primary, self.hint] as [UIView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            self.view.addSubview(v)
        }
        self.hint.setContentCompressionResistancePriority(.required, for: .vertical)
        NSLayoutConstraint.activate([
            self.content.topAnchor.constraint(equalTo: safe.topAnchor),
            self.content.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            self.content.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            self.content.bottomAnchor.constraint(equalTo: self.hint.topAnchor, constant: -5),
            self.hint.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 18),
            self.hint.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -18),
            self.hint.bottomAnchor.constraint(equalTo: self.primary.topAnchor, constant: -10),
            self.primary.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 16),
            self.primary.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -16),
            self.primary.heightAnchor.constraint(equalToConstant: 50),
            self.primary.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -9)
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(self.keyboard(_:)),
            name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.keyboard(_:)),
            name: UIResponder.keyboardWillHideNotification, object: nil)
    }

    @objc private func closeEditor() { self.session.close() }

    @objc private func keyboard(_ event: Notification) {
        guard self.viewIfLoaded?.window != nil else { return }
        let frame = event.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect ?? .zero
        let intersection = self.content.convert(frame, from: nil).intersection(self.content.bounds)
        self.content.contentInset.bottom = event.name == UIResponder.keyboardWillHideNotification || intersection.isNull ? 0 : intersection.height + 15
        self.content.scrollIndicatorInsets = self.content.contentInset
        if let field = self.content.firstCatalogResponder {
            self.content.scrollRectToVisible(field.convert(field.bounds, to: self.content).insetBy(dx: 0, dy: -10), animated: true)
        }
    }

    func eye(_ action: Selector) {
        if #available(iOS 13.0, *) {
            self.navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "eye"), style: .plain, target: self, action: action)
        } else {
            self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: self.t("Вид", "View"), style: .plain, target: self, action: action)
        }
        self.navigationItem.rightBarButtonItem?.accessibilityLabel = self.t("Предпросмотр", "Preview")
    }

    func options(_ title: String, from source: UIView, _ choices: [(String, () -> Void)], destructive: (String, () -> Void)? = nil) {
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .actionSheet)
        for (name, action) in choices {
            alert.addAction(UIAlertAction(title: name, style: .default, handler: { _ in action() }))
        }
        if let (name, action) = destructive {
            alert.addAction(UIAlertAction(title: name, style: .destructive, handler: { _ in action() }))
        }
        alert.addAction(UIAlertAction(title: self.t("Отмена", "Cancel"), style: .cancel))
        alert.popoverPresentationController?.sourceView = source
        alert.popoverPresentationController?.sourceRect = source.bounds
        self.present(alert, animated: true)
    }

    func confirm(_ title: String, _ message: String, _ action: String, destructive: Bool = false, go: @escaping () -> Void) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: self.t("Отмена", "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: action, style: destructive ? .destructive : .default, handler: { _ in go() }))
        self.present(alert, animated: true)
    }

    func formLabel(_ text: String, size: CGFloat = 15, bold: Bool = false) -> UILabel {
        let label = UILabel()
        label.numberOfLines = 0
        label.textColor = self.ink
        label.text = text
        label.font = .systemFont(ofSize: size, weight: bold ? .semibold : .regular)
        return label
    }

    func saveAndReturn(_ board: CatalogBoard) {
        self.session.save(board) { [weak self] saved in
            if saved { self?.navigationController?.popViewController(animated: true) }
        }
    }
}

private extension UIView {
    var firstCatalogResponder: UIView? {
        if self.isFirstResponder { return self }
        for child in self.subviews {
            if let responder = child.firstCatalogResponder { return responder }
        }
        return nil
    }
}

class CatalogTablePage: CatalogPage, UITableViewDelegate, UITableViewDataSource {
    let table: UITableView

    init(session: CatalogAdminSession, title: String) {
        let style: UITableView.Style
        if #available(iOS 13.0, *) { style = .insetGrouped } else { style = .grouped }
        let table = UITableView(frame: .zero, style: style)
        self.table = table
        super.init(session, title: title, content: table)
    }

    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.table.delegate = self
        self.table.dataSource = self
        self.table.separatorColor = self.session.theme.list.itemPlainSeparatorColor
        self.table.tintColor = self.tone
    }

    func cell(_ text: String = "") -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
        cell.backgroundColor = self.paper
        cell.textLabel?.text = text
        cell.textLabel?.textColor = self.ink
        cell.textLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        cell.detailTextLabel?.textColor = self.tone
        cell.tintColor = self.tone
        return cell
    }

    func postCell(_ post: CatalogPost) -> UITableViewCell {
        let cell = self.cell()
        let child = CatalogPostButton(post: post, source: self.session.source, theme: self.session.theme, ru: self.ru)
        child.compact = true
        child.isUserInteractionEnabled = false
        child.frame = cell.contentView.bounds.insetBy(dx: 12, dy: 0)
        child.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        cell.contentView.addSubview(child)
        cell.accessibilityLabel = child.accessibilityLabel
        return cell
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 0 }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { self.cell() }
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {}
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 84.0 }
}

final class CatalogStructureController: CatalogTablePage, UITableViewDragDelegate, UITableViewDropDelegate, UIGestureRecognizerDelegate {
    enum Page { case sections, dashboard, posts(String) }
    private let page: Page
    // UIKit needs the new order synchronously, while Telegram may still be checking permissions.
    private var pendingOrder: CatalogBoard?
    private var lift: (origin: Int, row: Int, offset: CGFloat, image: UIView, gesture: UILongPressGestureRecognizer)?
    private var autoScroll: CADisplayLink?
    private lazy var hold = UILongPressGestureRecognizer(target: self, action: #selector(self.holdBlock(_:)))
    private lazy var handle = UILongPressGestureRecognizer(target: self, action: #selector(self.holdBlock(_:)))
    private weak var heroPreview: CatalogBanner?
    private weak var sectionPreviews: UIStackView?
    private weak var recentCount: UILabel?
    private var presentedOnce = false
    private var displayedBoard: CatalogBoard { self.pendingOrder ?? self.session.draft }
    private var needsRefresh = false
    private var groups: [CatalogSection] {
        switch self.page {
        case .sections: return self.displayedBoard.sections
        case .dashboard: return self.displayedBoard.blocks
        case .posts: return []
        }
    }
    private var ids: [Int32] {
        if case let .posts(id) = self.page { return self.displayedBoard.group(id)?.ids ?? [] }
        return []
    }
    private var movableCount: Int {
        if case .posts = self.page { return self.ids.count }
        return self.groups.count
    }
    private var addingBlock: Bool {
        if case .dashboard = self.page { return true }
        return false
    }
    private let tools = UIStackView()
    private var compose: CatalogAction?

    init(session: CatalogAdminSession, page: Page) {
        self.page = page
        let title: String
        switch page {
        case .sections: title = session.t("Каталог канала", "Channel catalog")
        case .dashboard: title = session.t("Витрина", "Showcase")
        case let .posts(id): title = session.draft.group(id)?.title(session.ru) ?? session.t("Посты", "Posts")
        }
        super.init(session: session, title: title)
    }
    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.eye(#selector(self.preview))
        self.table.allowsSelectionDuringEditing = true
        if self.addingBlock {
            self.table.separatorStyle = .none
            self.hold.minimumPressDuration = 0.35
            self.handle.minimumPressDuration = 0.06
            self.handle.allowableMovement = 25
            for gesture in [self.hold,self.handle] {
                gesture.delegate = self
                self.table.addGestureRecognizer(gesture)
                self.table.panGestureRecognizer.require(toFail: gesture)
            }
        } else {
            self.table.dragDelegate = self
            self.table.dropDelegate = self
            self.table.dragInteractionEnabled = true
        }
        self.table.setEditing(!self.addingBlock, animated: false)
        self.tools.axis = .vertical
        self.tools.alignment = .fill
        self.tools.spacing = 5
        self.tools.isLayoutMarginsRelativeArrangement = true
        self.tools.layoutMargins = UIEdgeInsets(top: 15, left: 16, bottom: 0, right: 16)
        switch self.page {
        case .sections:
            let icon = self.formLabel("💬  📂  📸", size: 44)
            let title = self.formLabel(self.t("Соберите посты по темам", "Organize posts by topic"), size: 21, bold: true)
            let caption = self.formLabel(self.t("Читатель выбирает между лентой и каталогом. Потяните за ручку, чтобы поменять порядок разделов.", "Readers choose between feed and catalog. Drag the handles to reorder sections."), size: 14)
            caption.textColor = self.secondary
            for label in [icon, title, caption] {
                label.textAlignment = .center
                self.tools.addArrangedSubview(label)
            }
            self.primary.setTitle(self.navigationController?.viewControllers.first === self ? self.t("Создать каталог", "Create catalog") : self.t("Готово", "Done"), for: .normal)
            self.primary.action = { [weak self] in self?.finishSections() }
            self.hint.text = self.t("Оригиналы публикаций останутся в ленте.", "Original posts stay in the feed.")
        case .dashboard:
            let bar = UIStackView()
            bar.distribution = .fillEqually
            bar.layer.cornerRadius = 23
            bar.backgroundColor = self.paper
            bar.layer.shadowColor = UIColor.black.cgColor
            bar.layer.shadowOpacity = 0.08
            bar.layer.shadowRadius = 6
            bar.layer.shadowOffset = CGSize(width: 0, height: 2)
            let add = CatalogAction(self.t("Добавить посты", "Add posts"), color: self.tone) { [weak self] in self?.archive(nil) }
            add.setImage(catalogIcon("plus.circle.fill", 15), for: .normal)
            bar.addArrangedSubview(add)
            let compose = CatalogAction(self.t("Новый пост", "New post"), color: self.tone) { [weak self] in
                guard let self else { return }
                self.session.authorize(post: true) { [weak self] in
                    guard let self else { return }
                    self.navigationController?.pushViewController(CatalogComposeController(session: self.session), animated: true)
                }
            }
            compose.setImage(catalogIcon("pencil", 17), for: .normal)
            for button in [add,compose] {
                button.tintColor = self.tone
                button.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
                button.imageEdgeInsets.right = 6
                button.titleEdgeInsets.left = 6
            }
            bar.addArrangedSubview(compose)
            self.compose = compose
            self.tools.addArrangedSubview(bar)
            self.primary.setTitle(self.t("Опубликовать каталог", "Publish catalog"), for: .normal)
            self.hint.text = self.t("Каталог виден только на этом устройстве", "Catalog changes stay on this device")
            self.hint.font = .systemFont(ofSize: 12)
            self.primary.action = { [weak self] in
                guard let self, self.pendingOrder == nil else { return }
                self.session.publish()
            }
        case let .posts(id):
            self.tools.addArrangedSubview(CatalogAction(self.t("＋ Добавить посты", "＋ Add posts"), color: self.tone) { [weak self] in self?.archive(id) })
            self.primary.setTitle(self.t("Готово", "Done"), for: .normal)
            self.primary.action = { [weak self] in self?.navigationController?.popViewController(animated: true) }
            self.hint.text = self.t("Нажмите на пост для правки. Перетащите для сортировки.", "Tap to edit a card. Drag to reorder.")
        }
        self.tools.frame = CGRect(x: 0, y: 0, width: self.view.bounds.width, height: self.isSections ? 163 : 64)
        self.table.tableHeaderView = self.tools
    }

    private var isSections: Bool {
        if case .sections = self.page { return true }
        return false
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.refresh()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard self.addingBlock, !self.presentedOnce else { return }
        self.presentedOnce = true
        CatalogMotion.appear(self.tools, dy: 28, scale: 1, duration: 0.75)
        for (index, cell) in self.table.visibleCells.enumerated() {
            if let block = cell.contentView.subviews.first(where: { $0 is UIStackView }) {
                CatalogMotion.appear(block, delay: Double(index)*0.07, dy: 32, scale: 0.98, duration: 0.78)
            }
        }
        CatalogMotion.appear(self.primary, delay: 0.13, dy: 42, scale: 1)
    }

    func refreshRecent() {
        self.refresh()
        self.table.layoutIfNeeded()
        if let count = self.recentCount {
            CatalogMotion.appear(count, dy: 12, scale: 0.96, duration: 0.45)
        }
    }

    func publicationFeedback(in host: ChannelCatalogView, completion: @escaping () -> Void) {
        guard CatalogMotion.enabled, self.view.window != nil,
              let navigation = self.navigationController, let presenter = navigation.presentingViewController else {
            completion()
            return
        }
        navigation.view.isUserInteractionEnabled = false
        let circle = UIView(frame: self.primary.frame)
        circle.layer.cornerRadius = circle.bounds.height/2
        circle.backgroundColor = self.tone
        self.view.insertSubview(circle, belowSubview: self.primary)
        self.primary.backgroundColor = .clear
        let radius = circle.bounds.height/2
        let check = CAShapeLayer()
        check.frame = CGRect(x: 0, y: 0, width: radius*2, height: radius*2)
        let path = UIBezierPath()
        path.move(to: CGPoint(x: radius-9, y: radius))
        path.addLine(to: CGPoint(x: radius-3, y: radius+6))
        path.addLine(to: CGPoint(x: radius+10, y: radius-7))
        check.path = path.cgPath
        check.strokeColor = UIColor.white.cgColor
        check.lineCap = .round
        check.lineJoin = .round
        check.lineWidth = 3
        check.fillColor = nil
        let mark = UIView(frame: CGRect(x: circle.center.x-radius, y: circle.center.y-radius,
                                        width: radius*2, height: radius*2))
        mark.layer.addSublayer(check)
        self.view.addSubview(mark)
        let draw = CABasicAnimation(keyPath: "strokeEnd")
        draw.fromValue = 0
        draw.toValue = 1
        draw.beginTime = check.convertTime(CACurrentMediaTime(), from: nil)+0.29
        draw.fillMode = .backwards
        draw.duration = 0.21
        draw.timingFunction = CAMediaTimingFunction(name: .easeOut)
        check.add(draw, forKey: "publish")
        UIView.animate(withDuration: 0.13) { self.primary.alpha = 0; self.hint.alpha = 0 }
        UIView.animate(withDuration: 0.51, delay: 0, usingSpringWithDamping: 1, initialSpringVelocity: 0,
                       options: [.beginFromCurrentState], animations: {
            circle.bounds.size.width = radius*2
        }, completion: { [weak self, weak host, weak navigation, weak presenter] _ in
            guard let self, let host, let navigation, let presenter,
                  navigation.presentingViewController === presenter, self.view.window != nil else {
                completion()
                return
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            // Hand the last editor frame to the view underneath before removing the modal.
            if let snapshot = navigation.view.snapshotView(afterScreenUpdates: false) {
                func visible(_ view: UIView) -> Bool {
                    view.window != nil && self.table.bounds.contains(view.convert(view.bounds, to: self.table))
                }
                let hero = self.heroPreview.flatMap { visible($0) ? $0 : nil }
                let tiles = self.sectionPreviews?.arrangedSubviews.filter(visible) ?? []
                host.revealPublication(in: presenter.view, snapshot: snapshot, banner: hero, tiles: tiles)
            }
            completion()
        })
    }

    func refresh() {
        guard self.isViewLoaded else { return }
        self.compose?.isHidden = !self.session.canPost
        guard self.pendingOrder == nil, !self.table.hasActiveDrag, !self.table.hasUncommittedUpdates else {
            self.needsRefresh = true
            return
        }
        self.needsRefresh = false
        self.table.reloadData()
    }

    @objc private func preview() { self.session.preview() }

    private func archive(_ group: String?) {
        self.navigationController?.pushViewController(CatalogArchiveController(session: self.session, group: group), animated: true)
    }

    private func finishSections() {
        guard !self.groups.isEmpty else { self.editGroup(nil); return }
        if self.navigationController?.viewControllers.first === self {
            let screen = CatalogStructureController(session: self.session, page: .dashboard)
            self.navigationController?.setViewControllers([screen], animated: true)
        } else {
            self.navigationController?.popViewController(animated: true)
        }
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if case .posts = self.page { return self.ids.count }
        return self.groups.count + 1
    }

    @objc func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle { .none }
    @objc func tableView(_ tableView: UITableView, shouldIndentWhileEditingRowAt indexPath: IndexPath) -> Bool { false }

    @objc func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        self.movableCount > 1 && indexPath.row < self.movableCount
    }

    @objc func tableView(_ tableView: UITableView, targetIndexPathForMoveFromRowAt sourceIndexPath: IndexPath,
                   toProposedIndexPath proposedDestinationIndexPath: IndexPath) -> IndexPath {
        IndexPath(row: max(0, min(self.movableCount - 1, proposedDestinationIndexPath.row)), section: 0)
    }

    func tableView(_ tableView: UITableView, itemsForBeginning session: UIDragSession, at indexPath: IndexPath) -> [UIDragItem] {
        guard self.pendingOrder == nil, self.tableView(tableView, canMoveRowAt: indexPath) else { return [] }
        let item = UIDragItem(itemProvider: NSItemProvider())
        item.localObject = indexPath
        return [item]
    }

    func tableView(_ tableView: UITableView, dragSessionIsRestrictedToDraggingApplication session: UIDragSession) -> Bool {
        true
    }

    func tableView(_ tableView: UITableView, canHandle session: UIDropSession) -> Bool {
        tableView.hasActiveDrag && session.localDragSession != nil && session.items.count == 1
    }

    func tableView(_ tableView: UITableView, dropSessionDidUpdate session: UIDropSession,
                   withDestinationIndexPath destinationIndexPath: IndexPath?) -> UITableViewDropProposal {
        guard self.pendingOrder == nil, self.tableView(tableView, canHandle: session) else {
            return UITableViewDropProposal(operation: .cancel)
        }
        return UITableViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath)
    }

    func tableView(_ tableView: UITableView, performDropWith coordinator: UITableViewDropCoordinator) {
        // UIKit routes a single local move to moveRowAt. Other drops are not accepted.
    }

    func tableView(_ tableView: UITableView, dragSessionDidEnd session: UIDragSession) {
        self.refreshAfterMove()
    }

    private func refreshAfterMove() {
        guard self.needsRefresh else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.needsRefresh else { return }
            self.refresh()
        }
    }

    @objc func tableView(_ tableView: UITableView, moveRowAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {
        let a = sourceIndexPath.row, b = destinationIndexPath.row
        guard a != b, self.pendingOrder == nil, (0..<self.movableCount).contains(a), (0..<self.movableCount).contains(b) else { return }
        var board = self.session.draft
        func move<T>(_ items: inout [T]) {
            let item = items.remove(at: a)
            items.insert(item, at: b)
        }
        switch self.page {
        case .dashboard: move(&board.blocks)
        case .sections: move(&board.sections)
        case let .posts(id): board.update(id) { move(&$0.ids) }
        }
        self.persistOrder(board)
    }

    private func persistOrder(_ board: CatalogBoard) {
        self.pendingOrder = board
        self.session.save(board) { [weak self] saved in
            guard let self else { return }
            self.pendingOrder = nil
            if !saved { self.needsRefresh = true }
            self.refreshAfterMove()
        }
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard self.addingBlock, self.pendingOrder == nil,
              let path = self.table.indexPathForRow(at: touch.location(in: self.table)),
              self.tableView(self.table, canMoveRowAt: path),
              let cell = self.table.cellForRow(at: path) else { return false }
        let point = touch.location(in: cell.contentView)
        guard cell.contentView.bounds.insetBy(dx: 0, dy: 5).contains(point) else { return false }
        let overHandle = point.x >= cell.contentView.bounds.width-48 && point.y <= 51
        return overHandle ? gestureRecognizer === self.handle : gestureRecognizer === self.hold
    }

    @objc private func holdBlock(_ gesture: UILongPressGestureRecognizer) {
        switch gesture.state {
        case .began:
            guard self.pendingOrder == nil,
                  let path = self.table.indexPathForRow(at: gesture.location(in: self.table)),
                  self.tableView(self.table, canMoveRowAt: path),
                  let cell = self.table.cellForRow(at: path),
                  let content = cell.contentView.subviews.first(where: { $0 is UIStackView }),
                  let image = content.snapshotView(afterScreenUpdates: false) else { return }
            image.frame = content.convert(content.bounds, to: self.view)
            image.isUserInteractionEnabled = false
            image.layer.cornerRadius = 19
            image.layer.borderColor = self.tone.withAlphaComponent(0.55).cgColor
            image.layer.borderWidth = 1
            image.layer.shadowColor = UIColor.black.cgColor
            image.layer.shadowOpacity = 0.0
            image.layer.shadowRadius = 14
            image.layer.shadowOffset = CGSize(width: 0, height: 6)
            self.view.addSubview(image)
            self.pendingOrder = self.session.draft
            self.lift = (path.row, path.row, gesture.location(in: self.view).y - image.center.y, image, gesture)
            self.primary.isEnabled = false
            self.tools.isUserInteractionEnabled = false
            self.navigationItem.rightBarButtonItem?.isEnabled = false
            cell.alpha = 0.12
            UIView.animate(withDuration: CatalogMotion.enabled ? 0.36 : 0, delay: 0,
                           usingSpringWithDamping: 0.78, initialSpringVelocity: 0, options: [.allowUserInteraction], animations: {
                image.layer.shadowOpacity = 0.2
                if CatalogMotion.enabled { image.transform = CGAffineTransform(scaleX: 1.033, y: 1.033) }
            }, completion: nil)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            let link = CADisplayLink(target: self, selector: #selector(self.trackBlock(_:)))
            self.autoScroll = link
            link.add(to: .main, forMode: .common)
        case .ended:
            self.finishLift(commit: true)
        case .cancelled, .failed:
            self.finishLift(commit: false)
        default: break
        }
    }

    @objc private func trackBlock(_ link: CADisplayLink) {
        guard let lift = self.lift, var board = self.pendingOrder else { return }
        let finger = lift.gesture.location(in: self.view).y
        let frame = self.table.frame
        let edge = max(0, finger - frame.maxY + 45) - max(0, frame.minY + 45 - finger)
        if edge != 0 {
            let limit = max(0, self.table.contentSize.height - frame.height)
            let dy = max(-460, min(460, edge * 9)) * CGFloat(link.targetTimestamp - link.timestamp)
            self.table.contentOffset.y = min(limit, max(0, self.table.contentOffset.y + dy))
        }
        lift.image.center.y = min(frame.maxY, max(frame.minY, finger - lift.offset))
        let center = self.table.convert(lift.image.center, from: self.view).y
        var target = lift.row
        func mid(_ row: Int) -> CGFloat { self.table.rectForRow(at: IndexPath(row: row, section: 0)).midY }
        while target > 0 && center < mid(target - 1) { target -= 1 }
        while target + 1 < board.blocks.count && center > mid(target + 1) { target += 1 }
        guard target != lift.row else { return }
        let block = board.blocks.remove(at: lift.row)
        board.blocks.insert(block, at: target)
        self.pendingOrder = board
        self.lift?.row = target
        let to = IndexPath(row: target, section: 0)
        self.table.moveRow(at: IndexPath(row: lift.row, section: 0), to: to)
        self.table.cellForRow(at: to)?.alpha = 0.12
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func finishLift(commit: Bool) {
        self.autoScroll?.invalidate()
        self.autoScroll = nil
        guard let lift = self.lift, let board = self.pendingOrder else { return }
        self.lift = nil
        self.primary.isEnabled = true
        self.tools.isUserInteractionEnabled = true
        self.navigationItem.rightBarButtonItem?.isEnabled = true
        let index = IndexPath(row: lift.row, section: 0)
        let rect = self.table.convert(self.table.rectForRow(at: index), to: self.view)
        let cell = self.table.cellForRow(at: index)
        UIView.animate(withDuration: commit && CatalogMotion.enabled ? 0.32 : 0,
                       delay: 0, usingSpringWithDamping: 0.86, initialSpringVelocity: 0,
                       options: [.allowUserInteraction,.beginFromCurrentState], animations: {
            lift.image.transform = .identity
            lift.image.center = CGPoint(x: rect.midX,y: rect.midY)
            lift.image.layer.shadowOpacity = 0
            lift.image.layer.borderWidth = 0
        }, completion: { [weak self,weak cell] _ in
            if self?.lift?.row != index.row { cell?.alpha = 1 }
            lift.image.removeFromSuperview()
        })
        if commit && lift.row != lift.origin {
            self.persistOrder(board)
        } else {
            self.pendingOrder = nil
            self.refresh()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        self.finishLift(commit: false)
        super.viewWillDisappear(animated)
    }

    private func height(_ group: CatalogSection) -> CGFloat {
        if group.id == "recent" { return 86 }
        if group.id == "sections" { return 138 }
        if group.ids.isEmpty { return 85 }
        return group.id == "hero" ? 245 : 62 + CGFloat(min(group.ids.count, 2)) * 51
    }

    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if case .posts = self.page { return 84 }
        if self.addingBlock && indexPath.row < self.groups.count { return self.height(self.groups[indexPath.row]) }
        return 56
    }

    override func tableView(_ tableView: UITableView, cellForRowAt path: IndexPath) -> UITableViewCell {
        if case .posts = self.page {
            let id = self.ids[path.row]
            let row = self.session.post(id).map(self.postCell) ?? self.cell(self.t("Пост недоступен", "Unavailable post"))
            row.showsReorderControl = true
            return row
        }
        guard path.row < self.groups.count else {
            let cell = self.cell(self.addingBlock ? self.t("＋ Добавить блок", "＋ Add block") : self.t("＋ Добавить раздел", "＋ Add section"))
            cell.textLabel?.textColor = self.tone
            return cell
        }
        let group = self.groups[path.row]
        if self.isSections {
            let row = self.cell(group.symbol + "   " + group.title(self.ru))
            row.detailTextLabel?.text = group.ids.isEmpty ? "" : String(group.ids.count)
            row.showsReorderControl = true
            return row
        }
        let cell = self.cell()
        cell.alpha = self.lift?.row == path.row ? 0.12 : 1
        cell.backgroundColor = .clear
        cell.selectionStyle = .none
        if #available(iOS 14.0, *) { cell.backgroundConfiguration = .clear() }
        let box = UIStackView()
        box.isLayoutMarginsRelativeArrangement = true
        box.layoutMargins = UIEdgeInsets(top: 6, left: 13, bottom: 8, right: 13)
        let surface = UIView()
        surface.backgroundColor = self.paper
        surface.layer.cornerRadius = 21
        if #available(iOS 13.0, *) { surface.layer.cornerCurve = .continuous }
        surface.translatesAutoresizingMaskIntoConstraints = false
        box.insertSubview(surface, at: 0)
        NSLayoutConstraint.activate([
            surface.leadingAnchor.constraint(equalTo: box.leadingAnchor),
            surface.trailingAnchor.constraint(equalTo: box.trailingAnchor),
            surface.topAnchor.constraint(equalTo: box.topAnchor),
            surface.bottomAnchor.constraint(equalTo: box.bottomAnchor)
        ])
        box.isUserInteractionEnabled = false
        box.axis = .vertical
        box.spacing = 4
        box.translatesAutoresizingMaskIntoConstraints = false
        cell.contentView.addSubview(box)
        NSLayoutConstraint.activate([
            box.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor),
            box.trailingAnchor.constraint(equalTo: cell.contentView.trailingAnchor),
            box.topAnchor.constraint(equalTo: cell.contentView.topAnchor, constant: 5),
            box.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor, constant: -5)
        ])
        let heading = UIStackView()
        heading.alignment = .center
        let name = self.formLabel(group.title(self.ru), size: 16, bold: true)
        name.numberOfLines = 1
        heading.addArrangedSubview(name)
        if group.id == "recent" {
            let count = self.formLabel(catalogPostCount(self.session.draft.recentLimit, ru: self.ru), size: 14)
            self.recentCount = count
            count.textColor = self.tone
            count.setContentHuggingPriority(.required, for: .horizontal)
            heading.addArrangedSubview(count)
        }
        heading.spacing = 8
        let arrow = UIImageView(image: catalogIcon("chevron.right", 13, weight: .semibold))
        arrow.tintColor = self.secondary.withAlphaComponent(0.65)
        arrow.contentMode = .center
        arrow.widthAnchor.constraint(equalToConstant: 12).isActive = true
        heading.addArrangedSubview(arrow)
        let handle = UIImageView(image: catalogIcon("line.3.horizontal", 16, weight: .semibold))
        handle.contentMode = .right
        handle.tintColor = self.secondary.withAlphaComponent(0.66)
        handle.widthAnchor.constraint(equalToConstant: 27).isActive = true
        if handle.image == nil {
            let fallback = self.formLabel("≡", size: 22)
            fallback.frame = CGRect(x: 0, y: 0, width: 27, height: 24)
            handle.heightAnchor.constraint(equalToConstant: 24).isActive = true
            handle.addSubview(fallback)
        }
        handle.isAccessibilityElement = false
        heading.addArrangedSubview(handle)
        heading.heightAnchor.constraint(equalToConstant: 30).isActive = true
        box.addArrangedSubview(heading)
        let posts = group.ids.compactMap(self.session.post)
        if group.id == "sections" && !self.session.draft.sections.isEmpty {
            let row = UIStackView()
            row.distribution = .fillEqually
            row.spacing = 7
            self.sectionPreviews = row
            for (i, section) in self.session.draft.sections.prefix(4).enumerated() {
                row.addArrangedSubview(CatalogTile(section, index: i, ru: self.ru, color: self.ink, small: true))
            }
            box.addArrangedSubview(row)
        } else if group.id == "hero", let post = posts.first {
            let preview = CatalogBanner(post: post, card: post.style, ru: self.ru, title: post.title, source: self.session.source, theme: self.session.theme)
            self.heroPreview = preview
            box.addArrangedSubview(preview)
            if posts.count > 1 {
                let dots = UIPageControl()
                dots.numberOfPages = posts.count
                dots.currentPageIndicatorTintColor = self.tone
                dots.pageIndicatorTintColor = self.secondary.withAlphaComponent(0.2)
                dots.heightAnchor.constraint(equalToConstant: 12).isActive = true
                dots.isAccessibilityElement = false
                box.addArrangedSubview(dots)
            }
        } else if !posts.isEmpty {
            let rows = UIStackView()
            rows.axis = .vertical
            rows.distribution = .fillEqually
            for post in posts.prefix(2) {
                let image = CatalogThumbnail(frame: .zero)
                image.layer.cornerRadius = 9
                image.clipsToBounds = true
                image.backgroundColor = self.session.theme.list.mediaPlaceholderColor
                if post.canPreview { _ = image.load(post, source: self.session.source) }
                image.widthAnchor.constraint(equalToConstant: 40).isActive = true
                image.heightAnchor.constraint(equalToConstant: 40).isActive = true
                let label = self.formLabel(post.headline, size: 14, bold: true)
                label.numberOfLines = 1
                let duration = self.formLabel(post.duration ?? "", size: 12)
                duration.textColor = self.secondary
                duration.setContentHuggingPriority(.required, for: .horizontal)
                let row = UIStackView(arrangedSubviews: [image,label,duration])
                row.alignment = .center
                row.spacing = 10
                rows.addArrangedSubview(row)
            }
            box.addArrangedSubview(rows)
        } else {
            let label = self.formLabel(group.id == "recent" ? self.t("Автоматически из ленты", "Automatic from feed") :
                (group.id == "sections" ? self.t("＋ Добавить раздел", "＋ Add section") : self.t("Посты и порядок  ›", "Posts and order  ›")), size: 13)
            label.textColor = self.secondary
            box.addArrangedSubview(label)
        }
        cell.accessibilityLabel = group.title(self.ru)
        cell.accessibilityHint = self.t("Удерживайте блок, чтобы переместить его", "Hold the block to move it")
        if #available(iOS 13.0, *) {
            cell.accessibilityCustomActions = [-1,1].map { step -> UIAccessibilityCustomAction in
                let caption = step < 0 ? self.t("Переместить выше","Move up") : self.t("Переместить ниже","Move down")
                return UIAccessibilityCustomAction(name: caption) { [weak self,weak cell] _ in
                    guard let self, let cell, self.pendingOrder == nil, let from = self.table.indexPath(for: cell),
                          self.groups.indices.contains(from.row + step) else { return false }
                    let to = IndexPath(row: from.row+step, section: 0)
                    self.tableView(self.table, moveRowAt: from, to: to)
                    self.table.moveRow(at: from, to: to)
                    return true
                }
            }
        }
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt path: IndexPath) {
        tableView.deselectRow(at: path, animated: true)
        guard self.pendingOrder == nil else { return }
        let anchor = tableView.cellForRow(at: path) ?? UITableViewCell()
        if case let .posts(groupId) = self.page {
            let id = self.ids[path.row]
            var choices: [(String, () -> Void)] = []
            let post = self.session.post(id)
            if let post {
                choices.append((self.t("Карточка поста", "Edit card"), { [weak self] in
                    guard let self else { return }
                    self.navigationController?.pushViewController(CatalogCardController(session: self.session, post: post), animated: true)
                }))
            }
            self.options(post?.headline ?? self.t("Пост недоступен", "Unavailable post"), from: anchor, choices,
                destructive: (self.t("Убрать из подборки", "Remove from collection"), { [weak self] in
                    guard let self else { return }
                    var board = self.session.draft
                    board.update(groupId) { $0.ids.removeAll { $0 == id } }
                    self.session.save(board)
                }))
            return
        }
        guard path.row < self.groups.count else { self.editGroup(nil); return }
        let item = self.groups[path.row]
        switch item.id {
        case "sections":
            self.navigationController?.pushViewController(CatalogStructureController(session: self.session, page: .sections), animated: true)
        case "recent":
            let editor = CatalogRecentController(session: self.session)
            if #available(iOS 15.0, *) {
                editor.modalPresentationStyle = .pageSheet
                if let sheet = editor.sheetPresentationController {
                    if #available(iOS 16.0, *) {
                        sheet.detents = [.custom { min(350, $0.maximumDetentValue) }, .large()]
                    } else { sheet.detents = [.medium(), .large()] }
                    sheet.prefersGrabberVisible = true
                    sheet.preferredCornerRadius = 32
                }
                self.present(editor, animated: true)
            } else {
                self.navigationController?.pushViewController(editor, animated: true)
            }
        default:
            let choices: [(String, () -> Void)] = [
                (self.t("Посты и порядок", "Posts and order"), { [weak self] in
                    guard let self else { return }
                    self.navigationController?.pushViewController(CatalogStructureController(session: self.session, page: .posts(item.id)), animated: true)
                }),
                (self.t("Добавить посты", "Add posts"), { [weak self] in self?.archive(item.id) }),
                (self.t("Изменить", "Edit"), { [weak self] in self?.editGroup(item) })
            ]
            self.options(item.title(self.ru), from: anchor, choices, destructive: item.id == "hero" ? nil :
                (self.t("Убрать из каталога", "Remove from catalog"), { [weak self] in
                    guard let self else { return }
                    self.confirm(self.t("Убрать подборку?", "Remove collection?"), self.t("Посты останутся в канале.", "Posts will stay in the channel."), self.t("Убрать", "Remove"), destructive: true) {
                        var board = self.session.draft
                        board.sections.removeAll { $0.id == item.id }
                        board.blocks.removeAll { $0.id == item.id }
                        self.session.save(board)
                    }
                }))
        }
    }

    private func editGroup(_ current: CatalogSection?) {
        let prompt = UIAlertController(title: self.addingBlock ? self.t("Блок витрины", "Showcase block") : self.t("Раздел", "Section"), message: nil, preferredStyle: .alert)
        prompt.addTextField { field in
            field.placeholder = self.t("Название", "Title")
            field.text = current?.title(self.ru)
        }
        if !self.addingBlock {
            prompt.addTextField { field in
                field.placeholder = self.t("Эмодзи", "Emoji")
                field.text = current?.symbol ?? "📂"
            }
        }
        prompt.addAction(UIAlertAction(title: self.t("Отмена", "Cancel"), style: .cancel))
        prompt.addAction(UIAlertAction(title: self.t("Сохранить", "Save"), style: .default, handler: { [weak self, weak prompt] _ in
            guard let self, let fields = prompt?.textFields else { return }
            let name = (fields[0].text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, name.count <= 32, !self.groups.contains(where: {
                $0.id != current?.id && $0.title(self.ru).localizedCaseInsensitiveCompare(name) == .orderedSame
            }), !["свежие", "recent"].contains(name.lowercased()) else {
                self.session.notice(self.t("Укажите уникальное название до 32 символов.", "Choose a unique name up to 32 characters."))
                return
            }
            let emoji = fields.count == 2 ? fields[1].text?.first.map { String($0) } ?? "📂" : "⭐️"
            var board = self.session.draft
            if let current {
                board.update(current.id) { $0.name = name; $0.english = nil; $0.symbol = emoji }
            } else {
                let item = CatalogSection(UUID().uuidString, emoji, name)
                if self.addingBlock { board.blocks.append(item) } else { board.sections.append(item) }
            }
            self.session.save(board)
        }))
        self.present(prompt, animated: true)
    }
}
