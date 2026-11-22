//
//  ClientsPage.swift
//  LexOne
//
//  MobileBacklog §1 — Tasker "Clients" module
//  ios-pending → ios-done
//  Copyright © 2024 LexOne. All rights reserved.
//
//  Screens:
//    ClientsPage      — list of all clients for the logged-in lawyer/tasker
//    ClientDetailPage — detail + private notes for a single client
//

import UIKit

// ─────────────────────────────────────────────
// MARK: - Model
// ─────────────────────────────────────────────

struct LexClient: Decodable {
    let client_id:  String
    let name:       String
    let email:      String?
    let phone:      String?
    let address:    String?
    let chat_id:    String?
    let case_ids:   [String]?
    let notes:      String?     // lawyer-private notes
}

struct ClientsResponse: Decodable {
    let status_code: Int
    let clients:     [LexClient]?
    let message:     String?
}

struct ClientDetailResponse: Decodable {
    let status_code: Int
    let client:      LexClient?
    let message:     String?
}

// ─────────────────────────────────────────────
// MARK: - ClientsPage (List)
// ─────────────────────────────────────────────

class ClientsPage: UIViewController, UITableViewDataSource, UITableViewDelegate,
                   UISearchResultsUpdating {

    // MARK: UI
    private let navigationView = UIView()
    private let titleLabel     = UILabel()
    private let tableView      = UITableView()
    private let emptyLabel     = UILabel()
    private let searchController = UISearchController(searchResultsController: nil)

    // MARK: Data
    private var clients:        [LexClient] = []
    private var filtered:       [LexClient] = []
    private var isSearchActive: Bool {
        searchController.isActive && !(searchController.searchBar.text?.isEmpty ?? true)
    }

    // MARK: Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        fetchClients()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateTheme()
        navigationController?.navigationBar.isHidden = true
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: Setup
    private func setupUI() {
        view.backgroundColor = BACKGROUND_COLOR

        // Navigation bar
        navigationView.backgroundColor = PRIMARY_COLOR
        view.addSubview(navigationView)
        navigationView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            navigationView.topAnchor.constraint(equalTo: view.topAnchor),
            navigationView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            navigationView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            navigationView.heightAnchor.constraint(equalToConstant: 90)
        ])

        // Back button
        let backBtn = UIButton(type: .system)
        backBtn.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        backBtn.tintColor = TEXT_WHITE_COLOR
        backBtn.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        backBtn.translatesAutoresizingMaskIntoConstraints = false
        navigationView.addSubview(backBtn)
        NSLayoutConstraint.activate([
            backBtn.leadingAnchor.constraint(equalTo: navigationView.leadingAnchor, constant: 16),
            backBtn.bottomAnchor.constraint(equalTo: navigationView.bottomAnchor, constant: -12),
            backBtn.widthAnchor.constraint(equalToConstant: 32),
            backBtn.heightAnchor.constraint(equalToConstant: 32)
        ])

        // Title
        titleLabel.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "clients")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        navigationView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: navigationView.centerXAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: navigationView.bottomAnchor, constant: -12)
        ])

        // Search
        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = localizedString("search")
        searchController.searchBar.tintColor = PRIMARY_COLOR

        // Table
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(ClientCell.self, forCellReuseIdentifier: ClientCell.reuseID)
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        tableView.tableHeaderView = searchController.searchBar
        tableView.backgroundColor = BACKGROUND_COLOR
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: navigationView.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Empty state
        emptyLabel.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center, text: "no_clients_found")
        emptyLabel.isHidden = true
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyLabel)
        NSLayoutConstraint.activate([
            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        addLoader()
    }

    // MARK: Fetch
    private func fetchClients() {
        guard let taskerID = LocalDefault.shared.userID() else { return }
        startLoading()
        let api = BaseAPI()
        api.getDetails(subURl: "\(TASKER_CLIENTS_API)/\(taskerID)") { [weak self] response in
            guard let self = self else { return }
            self.stopLoading()
            guard
                let data  = response.data,
                let result = try? JSONDecoder().decode(ClientsResponse.self, from: data),
                result.status_code == 200,
                let list = result.clients
            else {
                self.emptyLabel.isHidden = false
                return
            }
            self.clients  = list
            self.filtered = list
            DispatchQueue.main.async {
                self.emptyLabel.isHidden = !list.isEmpty
                self.tableView.reloadData()
            }
        }
    }

    // MARK: Search
    func updateSearchResults(for searchController: UISearchController) {
        let query = searchController.searchBar.text?.lowercased() ?? ""
        filtered = clients.filter {
            $0.name.lowercased().contains(query) ||
            ($0.email?.lowercased().contains(query) ?? false) ||
            ($0.phone?.contains(query) ?? false)
        }
        tableView.reloadData()
    }

    // MARK: TableView
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        isSearchActive ? filtered.count : clients.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ClientCell.reuseID,
                                                  for: indexPath) as! ClientCell
        let client = isSearchActive ? filtered[indexPath.row] : clients[indexPath.row]
        cell.configure(with: client)
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 72 }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let client = isSearchActive ? filtered[indexPath.row] : clients[indexPath.row]
        let detail = ClientDetailPage()
        detail.clientID = client.client_id
        navigationController?.pushViewController(detail, animated: true)
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    private func localizedString(_ key: String) -> String {
        (Utility.shared.Json().value(forKey: key) as? String) ?? key
    }
}

// ─────────────────────────────────────────────
// MARK: - ClientCell
// ─────────────────────────────────────────────

private class ClientCell: UITableViewCell {
    static let reuseID = "ClientCell"

    private let avatarView  = UIView()
    private let avatarLabel = UILabel()
    private let nameLbl     = UILabel()
    private let subLbl      = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = BACKGROUND_COLOR

        // Avatar circle
        avatarView.backgroundColor = PRIMARY_COLOR
        avatarView.layer.cornerRadius = 22
        avatarView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(avatarView)
        NSLayoutConstraint.activate([
            avatarView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            avatarView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            avatarView.widthAnchor.constraint(equalToConstant: 44),
            avatarView.heightAnchor.constraint(equalToConstant: 44)
        ])

        avatarLabel.font = headBold
        avatarLabel.textColor = TEXT_WHITE_COLOR
        avatarLabel.textAlignment = .center
        avatarLabel.translatesAutoresizingMaskIntoConstraints = false
        avatarView.addSubview(avatarLabel)
        NSLayoutConstraint.activate([
            avatarLabel.centerXAnchor.constraint(equalTo: avatarView.centerXAnchor),
            avatarLabel.centerYAnchor.constraint(equalTo: avatarView.centerYAnchor)
        ])

        nameLbl.font = subBold
        nameLbl.textColor = TEXT_BLACK_COLOR
        nameLbl.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(nameLbl)

        subLbl.font = smallReg
        subLbl.textColor = TEXT_LITE_COLOR
        subLbl.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(subLbl)

        NSLayoutConstraint.activate([
            nameLbl.leadingAnchor.constraint(equalTo: avatarView.trailingAnchor, constant: 12),
            nameLbl.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 14),
            nameLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            subLbl.leadingAnchor.constraint(equalTo: nameLbl.leadingAnchor),
            subLbl.topAnchor.constraint(equalTo: nameLbl.bottomAnchor, constant: 4),
            subLbl.trailingAnchor.constraint(equalTo: nameLbl.trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with client: LexClient) {
        nameLbl.text = client.name
        subLbl.text  = client.email ?? client.phone ?? ""
        avatarLabel.text = String(client.name.prefix(1)).uppercased()
    }
}

// ─────────────────────────────────────────────
// MARK: - ClientDetailPage
// ─────────────────────────────────────────────

class ClientDetailPage: UIViewController, UITextViewDelegate {

    var clientID = ""

    // MARK: UI
    private let navigationView = UIView()
    private let titleLabel     = UILabel()
    private let scrollView     = UIScrollView()
    private let contentStack   = UIStackView()

    private let nameLbl        = UILabel()
    private let emailLbl       = UILabel()
    private let phoneLbl       = UILabel()
    private let addressLbl     = UILabel()
    private let caseCountLbl   = UILabel()

    private let notesHeader    = UILabel()
    private let notesTV        = UITextView()
    private let saveNotesBtn   = UIButton(type: .system)

    private var client: LexClient?

    // MARK: Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        fetchDetail()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateTheme()
        navigationController?.navigationBar.isHidden = true
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: Setup
    private func setupUI() {
        view.backgroundColor = BACKGROUND_COLOR

        // Nav bar
        navigationView.backgroundColor = PRIMARY_COLOR
        view.addSubview(navigationView)
        navigationView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            navigationView.topAnchor.constraint(equalTo: view.topAnchor),
            navigationView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            navigationView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            navigationView.heightAnchor.constraint(equalToConstant: 90)
        ])

        let backBtn = UIButton(type: .system)
        backBtn.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        backBtn.tintColor = TEXT_WHITE_COLOR
        backBtn.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        backBtn.translatesAutoresizingMaskIntoConstraints = false
        navigationView.addSubview(backBtn)
        NSLayoutConstraint.activate([
            backBtn.leadingAnchor.constraint(equalTo: navigationView.leadingAnchor, constant: 16),
            backBtn.bottomAnchor.constraint(equalTo: navigationView.bottomAnchor, constant: -12),
            backBtn.widthAnchor.constraint(equalToConstant: 32),
            backBtn.heightAnchor.constraint(equalToConstant: 32)
        ])

        titleLabel.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "client_detail")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        navigationView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: navigationView.centerXAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: navigationView.bottomAnchor, constant: -12)
        ])

        // Scroll + stack
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: navigationView.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        contentStack.axis    = .vertical
        contentStack.spacing = 12
        contentStack.layoutMargins = UIEdgeInsets(top: 20, left: 20, bottom: 30, right: 20)
        contentStack.isLayoutMarginsRelativeArrangement = true
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])

        // Info rows
        [nameLbl, emailLbl, phoneLbl, addressLbl, caseCountLbl].forEach {
            $0.font          = subReg
            $0.textColor     = TEXT_BLACK_COLOR
            $0.numberOfLines = 0
            contentStack.addArrangedSubview($0)
        }
        nameLbl.font = headBold

        // Separator
        let sep       = UIView()
        sep.backgroundColor = LINE_COLOR
        sep.heightAnchor.constraint(equalToConstant: 1).isActive = true
        contentStack.addArrangedSubview(sep)

        // Notes header
        notesHeader.config(color: TEXT_BLACK_COLOR!, font: subBold, align: .left, text: "private_notes")
        contentStack.addArrangedSubview(notesHeader)

        // Notes text view
        notesTV.font            = subReg
        notesTV.textColor       = TEXT_BLACK_COLOR
        notesTV.backgroundColor = LINE_COLOR?.withAlphaComponent(0.3)
        notesTV.layer.cornerRadius = 8
        notesTV.textContainerInset = UIEdgeInsets(top: 10, left: 8, bottom: 10, right: 8)
        notesTV.delegate        = self
        notesTV.heightAnchor.constraint(equalToConstant: 120).isActive = true
        contentStack.addArrangedSubview(notesTV)

        // Save button
        saveNotesBtn.setTitle(localizedString("save"), for: .normal)
        saveNotesBtn.titleLabel?.font = subBold
        saveNotesBtn.setTitleColor(TEXT_WHITE_COLOR, for: .normal)
        saveNotesBtn.backgroundColor = PRIMARY_COLOR
        saveNotesBtn.layer.cornerRadius = 10
        saveNotesBtn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        saveNotesBtn.addTarget(self, action: #selector(saveNotes), for: .touchUpInside)
        contentStack.addArrangedSubview(saveNotesBtn)

        addLoader()
    }

    // MARK: Fetch
    private func fetchDetail() {
        startLoading()
        let api = BaseAPI()
        api.getDetails(subURl: "\(TASKER_CLIENTS_API)/\(clientID)/detail") { [weak self] response in
            guard let self = self else { return }
            self.stopLoading()
            guard
                let data   = response.data,
                let result = try? JSONDecoder().decode(ClientDetailResponse.self, from: data),
                result.status_code == 200,
                let c = result.client
            else { return }
            self.client = c
            DispatchQueue.main.async { self.populate(c) }
        }
    }

    private func populate(_ c: LexClient) {
        nameLbl.text      = c.name
        emailLbl.text     = c.email.map { "✉️  \($0)" } ?? ""
        phoneLbl.text     = c.phone.map { "📞  \($0)" } ?? ""
        addressLbl.text   = c.address.map { "📍  \($0)" } ?? ""
        caseCountLbl.text = "📁  \(c.case_ids?.count ?? 0) \(localizedString("cases"))"
        notesTV.text      = c.notes ?? ""
    }

    // MARK: Save notes
    @objc private func saveNotes() {
        view.endEditing(true)
        guard let c = client else { return }
        startLoading()
        let api     = BaseAPI()
        let request = NSMutableDictionary()
        request.setValue(c.client_id,    forKey: "client_id")
        request.setValue(notesTV.text,   forKey: "notes")
        request.setValue(LocalDefault.shared.userID(), forKey: "tasker_id")
        api.baseService(subURl: TASKER_CLIENT_NOTES_API,
                        params: request as? Parameters) { [weak self] response in
            guard let self = self else { return }
            self.stopLoading()
            let dict = response.value as? NSDictionary
            let code = dict?.value(forKey: "status_code") as? Int ?? 0
            if code == 200 {
                Utility.shared.showToast(msg: "notes_saved")
            } else {
                Utility.shared.serverAlert(msg: (dict?.value(forKey: "message") as? String) ?? "")
            }
        }
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    private func localizedString(_ key: String) -> String {
        (Utility.shared.Json().value(forKey: key) as? String) ?? key
    }

    // MARK: TextView delegate — dismiss on return
    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange,
                  replacementText text: String) -> Bool {
        !text.containsEmoji()
    }
}
