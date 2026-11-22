//
//  CasesPage.swift
//  LexOne
//
//  MobileBacklog §2 — Tasker "Cases" module
//  ios-pending → ios-done
//  Copyright © 2024 LexOne. All rights reserved.
//
//  Screens:
//    CasesPage      — list of all cases for the logged-in lawyer/tasker
//    CaseDetailPage — detail view: info, document list, activity history
//

import UIKit

// ─────────────────────────────────────────────
// MARK: - Models
// ─────────────────────────────────────────────

struct LexCaseDocument: Decodable {
    let document_id:  String
    let file_name:    String
    let file_url:     String
    let uploaded_at:  String?
    let uploaded_by:  String?
    let version:      Int?
}

struct LexCaseActivity: Decodable {
    let timestamp:   String
    let actor:       String?
    let description: String
}

struct LexCase: Decodable {
    let case_id:       String
    let title:         String
    let status:        String?
    let client_name:   String?
    let created_at:    String?
    let documents:     [LexCaseDocument]?
    let activity:      [LexCaseActivity]?
}

struct CasesResponse: Decodable {
    let status_code: Int
    let cases:       [LexCase]?
    let message:     String?
}

struct CaseDetailResponse: Decodable {
    let status_code: Int
    let case_data:   LexCase?
    let message:     String?
}

// ─────────────────────────────────────────────
// MARK: - CasesPage (List)
// ─────────────────────────────────────────────

class CasesPage: UIViewController, UITableViewDataSource, UITableViewDelegate,
                 UISearchResultsUpdating {

    private let navigationView   = UIView()
    private let titleLabel       = UILabel()
    private let tableView        = UITableView()
    private let emptyLabel       = UILabel()
    private let searchController = UISearchController(searchResultsController: nil)

    private var cases:    [LexCase] = []
    private var filtered: [LexCase] = []
    private var isSearchActive: Bool {
        searchController.isActive && !(searchController.searchBar.text?.isEmpty ?? true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        fetchCases()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateTheme()
        navigationController?.navigationBar.isHidden = true
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    private func setupUI() {
        view.backgroundColor = BACKGROUND_COLOR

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

        titleLabel.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "cases")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        navigationView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: navigationView.centerXAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: navigationView.bottomAnchor, constant: -12)
        ])

        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = localizedString("search")
        searchController.searchBar.tintColor = PRIMARY_COLOR

        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(CaseCell.self, forCellReuseIdentifier: CaseCell.reuseID)
        tableView.tableHeaderView = searchController.searchBar
        tableView.backgroundColor = BACKGROUND_COLOR
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: navigationView.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        emptyLabel.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center, text: "no_cases_found")
        emptyLabel.isHidden = true
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyLabel)
        NSLayoutConstraint.activate([
            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        addLoader()
    }

    private func fetchCases() {
        guard let taskerID = LocalDefault.shared.userID() else { return }
        startLoading()
        BaseAPI().getDetails(subURl: "\(TASKER_CASES_API)/\(taskerID)") { [weak self] response in
            guard let self = self else { return }
            self.stopLoading()
            guard
                let data   = response.data,
                let result = try? JSONDecoder().decode(CasesResponse.self, from: data),
                result.status_code == 200,
                let list = result.cases
            else {
                DispatchQueue.main.async { self.emptyLabel.isHidden = false }
                return
            }
            self.cases    = list
            self.filtered = list
            DispatchQueue.main.async {
                self.emptyLabel.isHidden = !list.isEmpty
                self.tableView.reloadData()
            }
        }
    }

    func updateSearchResults(for searchController: UISearchController) {
        let q = searchController.searchBar.text?.lowercased() ?? ""
        filtered = cases.filter {
            $0.title.lowercased().contains(q) ||
            ($0.client_name?.lowercased().contains(q) ?? false) ||
            ($0.status?.lowercased().contains(q) ?? false)
        }
        tableView.reloadData()
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        isSearchActive ? filtered.count : cases.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: CaseCell.reuseID,
                                                  for: indexPath) as! CaseCell
        let item = isSearchActive ? filtered[indexPath.row] : cases[indexPath.row]
        cell.configure(with: item)
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 76 }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = isSearchActive ? filtered[indexPath.row] : cases[indexPath.row]
        let detail = CaseDetailPage()
        detail.caseID = item.case_id
        navigationController?.pushViewController(detail, animated: true)
    }

    @objc private func backTapped() { navigationController?.popViewController(animated: true) }

    private func localizedString(_ key: String) -> String {
        (Utility.shared.Json().value(forKey: key) as? String) ?? key
    }
}

// ─────────────────────────────────────────────
// MARK: - CaseCell
// ─────────────────────────────────────────────

private class CaseCell: UITableViewCell {
    static let reuseID = "CaseCell"

    private let iconView   = UIView()
    private let iconLabel  = UILabel()
    private let titleLbl   = UILabel()
    private let clientLbl  = UILabel()
    private let statusBadge = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = BACKGROUND_COLOR

        iconView.backgroundColor = SECONDARY_COLOR?.withAlphaComponent(0.15)
        iconView.layer.cornerRadius = 22
        iconView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(iconView)
        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            iconView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 44),
            iconView.heightAnchor.constraint(equalToConstant: 44)
        ])

        iconLabel.text = "⚖️"
        iconLabel.font = UIFont.systemFont(ofSize: 20)
        iconLabel.textAlignment = .center
        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        iconView.addSubview(iconLabel)
        NSLayoutConstraint.activate([
            iconLabel.centerXAnchor.constraint(equalTo: iconView.centerXAnchor),
            iconLabel.centerYAnchor.constraint(equalTo: iconView.centerYAnchor)
        ])

        titleLbl.font = subBold; titleLbl.textColor = TEXT_BLACK_COLOR
        clientLbl.font = smallReg; clientLbl.textColor = TEXT_LITE_COLOR

        statusBadge.font = UIFont(name: APP_FONT_SEMIBOLD, size: 11)
        statusBadge.textColor = TEXT_WHITE_COLOR
        statusBadge.backgroundColor = PRIMARY_COLOR
        statusBadge.layer.cornerRadius = 8
        statusBadge.clipsToBounds = true
        statusBadge.textAlignment = .center

        [titleLbl, clientLbl, statusBadge].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }

        NSLayoutConstraint.activate([
            titleLbl.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12),
            titleLbl.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 14),
            titleLbl.trailingAnchor.constraint(equalTo: statusBadge.leadingAnchor, constant: -8),
            clientLbl.leadingAnchor.constraint(equalTo: titleLbl.leadingAnchor),
            clientLbl.topAnchor.constraint(equalTo: titleLbl.bottomAnchor, constant: 4),
            statusBadge.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            statusBadge.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            statusBadge.widthAnchor.constraint(greaterThanOrEqualToConstant: 60),
            statusBadge.heightAnchor.constraint(equalToConstant: 22)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with c: LexCase) {
        titleLbl.text   = c.title
        clientLbl.text  = c.client_name ?? ""
        statusBadge.text = "  \(c.status?.capitalized ?? "Open")  "
        statusBadge.backgroundColor = statusColor(c.status)
    }

    private func statusColor(_ status: String?) -> UIColor? {
        switch status?.lowercased() {
        case "open", "active":    return PRIMARY_COLOR
        case "closed", "won":     return RATING_GREEN
        case "lost", "cancelled": return RED_COLOR
        default:                  return TEXT_LITE_COLOR
        }
    }
}

// ─────────────────────────────────────────────
// MARK: - CaseDetailPage
// ─────────────────────────────────────────────

class CaseDetailPage: UIViewController, UITableViewDataSource, UITableViewDelegate {

    var caseID = ""

    private enum Section: Int, CaseIterable {
        case info, documents, activity
    }

    private let navigationView = UIView()
    private let titleLabel     = UILabel()
    private let tableView      = UITableView(frame: .zero, style: .grouped)
    private var caseData: LexCase?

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

    private func setupUI() {
        view.backgroundColor = BACKGROUND_COLOR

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

        titleLabel.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "case_detail")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        navigationView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: navigationView.centerXAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: navigationView.bottomAnchor, constant: -12)
        ])

        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = BACKGROUND_COLOR
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "InfoCell")
        tableView.register(DocumentCell.self, forCellReuseIdentifier: DocumentCell.reuseID)
        tableView.register(ActivityCell.self, forCellReuseIdentifier: ActivityCell.reuseID)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: navigationView.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        addLoader()
    }

    private func fetchDetail() {
        startLoading()
        BaseAPI().getDetails(subURl: "\(TASKER_CASE_DETAIL_API)/\(caseID)/detail") { [weak self] response in
            guard let self = self else { return }
            self.stopLoading()
            guard
                let data   = response.data,
                let result = try? JSONDecoder().decode(CaseDetailResponse.self, from: data),
                result.status_code == 200,
                let c = result.case_data
            else { return }
            self.caseData = c
            DispatchQueue.main.async {
                self.titleLabel.text = c.title
                self.tableView.reloadData()
            }
        }
    }

    // MARK: TableView
    func numberOfSections(in tableView: UITableView) -> Int { Section.allCases.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch Section(rawValue: section)! {
        case .info:      return 4   // title, client, status, created
        case .documents: return max(caseData?.documents?.count ?? 0, 1)
        case .activity:  return max(caseData?.activity?.count ?? 0, 1)
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch Section(rawValue: section)! {
        case .info:      return localizedString("case_info")
        case .documents: return localizedString("documents")
        case .activity:  return localizedString("activity_history")
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch Section(rawValue: indexPath.section)! {

        case .info:
            let cell = tableView.dequeueReusableCell(withIdentifier: "InfoCell", for: indexPath)
            cell.backgroundColor = BACKGROUND_COLOR
            cell.textLabel?.font = subReg
            cell.textLabel?.textColor = TEXT_BLACK_COLOR
            cell.textLabel?.numberOfLines = 0
            guard let c = caseData else { cell.textLabel?.text = "—"; return cell }
            switch indexPath.row {
            case 0: cell.textLabel?.text = "📋  \(c.title)"
            case 1: cell.textLabel?.text = "👤  \(c.client_name ?? "—")"
            case 2: cell.textLabel?.text = "🔖  \(c.status?.capitalized ?? "Open")"
            case 3: cell.textLabel?.text = "📅  \(Utility.shared.toLocal(dateStr: c.created_at ?? "", format: "dd MMM yyyy") ?? c.created_at ?? "—")"
            default: break
            }
            return cell

        case .documents:
            let docs = caseData?.documents ?? []
            if docs.isEmpty {
                let cell = tableView.dequeueReusableCell(withIdentifier: "InfoCell", for: indexPath)
                cell.backgroundColor = BACKGROUND_COLOR
                cell.textLabel?.text = localizedString("no_documents")
                cell.textLabel?.textColor = TEXT_LITE_COLOR
                cell.textLabel?.font = subReg
                return cell
            }
            let cell = tableView.dequeueReusableCell(withIdentifier: DocumentCell.reuseID,
                                                      for: indexPath) as! DocumentCell
            cell.configure(with: docs[indexPath.row])
            return cell

        case .activity:
            let acts = caseData?.activity ?? []
            if acts.isEmpty {
                let cell = tableView.dequeueReusableCell(withIdentifier: "InfoCell", for: indexPath)
                cell.backgroundColor = BACKGROUND_COLOR
                cell.textLabel?.text = localizedString("no_activity")
                cell.textLabel?.textColor = TEXT_LITE_COLOR
                cell.textLabel?.font = subReg
                return cell
            }
            let cell = tableView.dequeueReusableCell(withIdentifier: ActivityCell.reuseID,
                                                      for: indexPath) as! ActivityCell
            cell.configure(with: acts[indexPath.row])
            return cell
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        UITableView.automaticDimension
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard Section(rawValue: indexPath.section) == .documents,
              let docs = caseData?.documents, !docs.isEmpty else { return }
        let doc = docs[indexPath.row]
        if let url = URL(string: doc.file_url) {
            UIApplication.shared.open(url)
        }
    }

    @objc private func backTapped() { navigationController?.popViewController(animated: true) }

    private func localizedString(_ key: String) -> String {
        (Utility.shared.Json().value(forKey: key) as? String) ?? key
    }
}

// ─────────────────────────────────────────────
// MARK: - DocumentCell
// ─────────────────────────────────────────────

private class DocumentCell: UITableViewCell {
    static let reuseID = "DocumentCell"

    private let iconLbl    = UILabel()
    private let nameLbl    = UILabel()
    private let versionLbl = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = BACKGROUND_COLOR
        accessoryType = .disclosureIndicator

        iconLbl.text = "📄"; iconLbl.font = UIFont.systemFont(ofSize: 22)
        nameLbl.font = subReg; nameLbl.textColor = TEXT_BLACK_COLOR; nameLbl.numberOfLines = 2
        versionLbl.font = smallReg; versionLbl.textColor = TEXT_LITE_COLOR

        [iconLbl, nameLbl, versionLbl].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }

        NSLayoutConstraint.activate([
            iconLbl.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            iconLbl.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            nameLbl.leadingAnchor.constraint(equalTo: iconLbl.trailingAnchor, constant: 10),
            nameLbl.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            nameLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            versionLbl.leadingAnchor.constraint(equalTo: nameLbl.leadingAnchor),
            versionLbl.topAnchor.constraint(equalTo: nameLbl.bottomAnchor, constant: 2),
            versionLbl.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with doc: LexCaseDocument) {
        nameLbl.text    = doc.file_name
        versionLbl.text = doc.version.map { "v\($0)" }
    }
}

// ─────────────────────────────────────────────
// MARK: - ActivityCell
// ─────────────────────────────────────────────

private class ActivityCell: UITableViewCell {
    static let reuseID = "ActivityCell"

    private let timeLbl = UILabel()
    private let descLbl = UILabel()
    private let dot     = UIView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = BACKGROUND_COLOR

        dot.backgroundColor = PRIMARY_COLOR
        dot.layer.cornerRadius = 5
        timeLbl.font = smallReg; timeLbl.textColor = TEXT_LITE_COLOR
        descLbl.font = subReg;   descLbl.textColor = TEXT_BLACK_COLOR; descLbl.numberOfLines = 0

        [dot, timeLbl, descLbl].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }

        NSLayoutConstraint.activate([
            dot.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            dot.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            dot.widthAnchor.constraint(equalToConstant: 10),
            dot.heightAnchor.constraint(equalToConstant: 10),
            timeLbl.leadingAnchor.constraint(equalTo: dot.trailingAnchor, constant: 10),
            timeLbl.centerYAnchor.constraint(equalTo: dot.centerYAnchor),
            descLbl.leadingAnchor.constraint(equalTo: timeLbl.leadingAnchor),
            descLbl.topAnchor.constraint(equalTo: timeLbl.bottomAnchor, constant: 4),
            descLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            descLbl.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with act: LexCaseActivity) {
        timeLbl.text = Utility.shared.toLocal(dateStr: act.timestamp, format: "dd MMM yyyy, hh:mm a") ?? act.timestamp
        descLbl.text = act.description
    }
}
