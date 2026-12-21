import Foundation
import UIKit

final class CatalogArchiveController: CatalogTablePage, UISearchBarDelegate {
    private var target: String
    private let search = UISearchBar()
    private let destination = CatalogAction("", color: .systemBlue)
    private let selectAll = CatalogAction("", color: .systemBlue)
    private let more = CatalogAction("", color: .systemBlue)
    private let archive = CatalogSearch()
    private var debounce: DispatchWorkItem?
    private var query = ""
    private var selected = Set<Int32>()
    private var selectionOrder: [Int32] = []
    private var posts: [CatalogPost] = []
    private var groups: [String] = []
    private var rows: [[CatalogPost]] = []
    private var loading = false
    private var existing: Set<Int32> { Set(self.session.draft.group(self.target)?.ids ?? []) }

    init(session: CatalogAdminSession, group: String?) {
        self.target = group ?? session.draft.manual.first?.id ?? "hero"
        super.init(session: session, title: session.t("Посты канала", "Channel posts"))
    }
    required init?(coder: NSCoder) { return nil }

    deinit {
        self.debounce?.cancel()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.table.isEditing = false
        self.search.searchBarStyle = .minimal
        self.search.placeholder = self.t("Поиск по каналу", "Search channel")
        self.search.delegate = self
        let header = UIStackView(arrangedSubviews: [self.destination, self.search, self.selectAll])
        header.axis = .vertical
        header.distribution = .fillEqually
        header.frame = CGRect(x: 0, y: 0, width: self.view.bounds.width, height: 141)
        self.table.tableHeaderView = header
        self.destination.action = { [weak self] in self?.choose() }
        self.selectAll.action = { [weak self] in self?.toggleAll() }
        self.more.frame = CGRect(x: 0, y: 0, width: self.view.bounds.width, height: 54)
        self.more.action = { [weak self] in self?.nextPage() }
        self.table.tableFooterView = self.more
        self.primary.action = { [weak self] in self?.addSelected() }
        self.hint.text = self.t("Посты останутся в ленте на своих местах.", "Posts stay in their original positions.")
        self.reset("")
    }

    private func choose() {
        let options: [(String, () -> Void)] = self.session.draft.manual.map { item in
            (item.symbol + " " + item.title(self.ru), { [weak self] in
                guard let self else { return }
                self.target = item.id
                self.selected.subtract(self.existing)
                self.selectionOrder.removeAll { !self.selected.contains($0) }
                self.update()
            })
        }
        self.options(self.t("Добавить в раздел", "Add to section"), from: self.destination, options)
    }

    private func addSelected() {
        let ids = self.selectionOrder.filter { self.selected.contains($0) }
        guard !ids.isEmpty else { return }
        var board = self.session.draft
        board.update(self.target) { item in
            let existing = Set(item.ids)
            item.ids.append(contentsOf: ids.filter { !existing.contains($0) })
        }
        self.saveAndReturn(board)
    }

    private func toggleAll() {
        let existing = self.existing
        let available = self.posts.map { $0.id }.filter { !existing.contains($0) }
        if self.selected.isSuperset(of: available) {
            self.selected.subtract(available)
            self.selectionOrder.removeAll { !self.selected.contains($0) }
        } else {
            for id in available where self.selected.insert(id).inserted { self.selectionOrder.append(id) }
        }
        self.update()
    }

    private func update() {
        let title = self.session.draft.group(self.target)?.title(self.ru) ?? ""
        self.destination.setTitle(self.t("Добавить в раздел     ", "Add to section     ") + title + "  ⌄", for: .normal)
        let existing = self.existing
        let available = self.posts.map { $0.id }.filter { !existing.contains($0) }
        self.selectAll.isEnabled = !available.isEmpty
        self.selectAll.setTitle(!available.isEmpty && self.selected.isSuperset(of: available)
            ? self.t("Снять выбор", "Clear selection") : self.t("Выбрать все", "Select all"), for: .normal)
        self.primary.isEnabled = !self.selected.isEmpty
        self.primary.setTitle(self.selected.isEmpty ? self.t("Выберите посты", "Select posts")
            : self.t("Добавить выбранные", "Add selected") + " (\(self.selected.count))", for: .normal)
        self.table.reloadData()
    }

    private func reset(_ text: String) {
        self.archive.reset()
        self.query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        self.loading = false
        self.posts = []
        self.rows = []
        self.groups = []
        self.update()
        self.nextPage()
    }

    private func nextPage() {
        guard !self.loading else { return }
        self.loading = true
        self.more.isEnabled = false
        self.more.setTitle(self.t("Загрузка…", "Loading…"), for: .normal)
        self.archive.load(source: self.session.source, query: self.query, ru: self.ru) { [weak self] posts, completed in
            guard let self else { return }
            self.loading = false
            let month = DateFormatter()
            month.locale = Locale(identifier: self.ru ? "ru_RU" : "en_US")
            month.dateFormat = "LLLL yyyy"
            self.groups = []
            self.rows = []
            self.posts = posts
            for post in posts {
                let key = month.string(from: post.date).capitalized
                if self.groups.last != key { self.groups.append(key); self.rows.append([]) }
                self.rows[self.rows.count - 1].append(post)
            }
            self.more.isEnabled = !completed || self.posts.isEmpty
            self.more.setTitle(self.posts.isEmpty ? self.t("Ничего не найдено. Повторить", "No results. Retry")
                : completed ? "" : self.t("Показать ещё", "Load more"), for: .normal)
            self.update()
        }
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange text: String) {
        self.debounce?.cancel()
        let task = DispatchWorkItem { [weak self] in self?.reset(text) }
        self.debounce = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: task)
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        self.debounce?.cancel()
        searchBar.resignFirstResponder()
        self.reset(searchBar.text ?? "")
    }

    @objc func numberOfSections(in tableView: UITableView) -> Int { self.rows.count }
    @objc func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { self.groups[section] }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { self.rows[section].count }

    override func tableView(_ tableView: UITableView, cellForRowAt path: IndexPath) -> UITableViewCell {
        let post = self.rows[path.section][path.row]
        let cell = self.postCell(post)
        let exists = self.existing.contains(post.id)
        cell.accessoryType = exists || self.selected.contains(post.id) ? .checkmark : .none
        if exists {
            cell.contentView.alpha = 0.45
            cell.accessibilityValue = self.t("Уже добавлено", "Already added")
        }
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt path: IndexPath) {
        tableView.deselectRow(at: path, animated: true)
        let id = self.rows[path.section][path.row].id
        guard !self.existing.contains(id) else { return }
        if self.selected.remove(id) != nil { self.selectionOrder.removeAll { $0 == id } }
        else { self.selected.insert(id); self.selectionOrder.append(id) }
        self.update()
    }
}
