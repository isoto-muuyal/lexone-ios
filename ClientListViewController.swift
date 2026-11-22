//
//  ClientListViewController.swift
//  LexOne
//
//  Backlog §1 — Tasker "Clients" module (List screen).
//  iOS COMPLETED
//  Copyright © 2024 LexOne. All rights reserved.
//

import UIKit

class ClientListViewController: UIViewController {

    // MARK: - UI

    private let searchBar: UISearchBar = {
        let sb = UISearchBar()
        sb.placeholder = Utility.shared.Json().value(forKey: "search") as? String ?? "Search"
        sb.searchBarStyle = .minimal
        sb.translatesAutoresizingMaskIntoConstraints = false
        return sb
    }()

    private let tableView: UITableView = {
        let tv = UITableView()
        tv.register(ClientCell.self, forCellReuseIdentifier: ClientCell.reuseID)
        tv.separatorStyle = .none
        tv.backgroundColor = BACKGROUND_COLOR
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    private let emptyLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = Utility.shared.Json().value(forKey: "no_clients") as? String ?? "No clients yet."
        lbl.textAlignment = .center
        lbl.textColor = .secondaryLabel
        lbl.font = UIFont.systemFont(ofSize: 16)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.isHidden = true
        return lbl
    }()

    // MARK: - State
    private var allClients: [LexClient] = []
    private var filteredClients: [LexClient] = []
    private let api = LexAPIService()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = Utility.shared.Json().value(forKey: "mis_clientes") as? String ?? "Mis Clientes"
        view.backgroundColor = BACKGROUND_COLOR
        setupLayout()
        tableView.delegate = self
        tableView.dataSource = self
        searchBar.delegate = self
        fetchClients()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: true)
    }

    // MARK: - Layout

    private func setupLayout() {
        view.addSubview(searchBar)
        view.addSubview(tableView)
        view.addSubview(emptyLabel)

        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            searchBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            searchBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),

            tableView.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 4),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }

    // MARK: - Data

    private func fetchClients() {
        guard let taskerID = LocalDefault.shared.userID() else { return }
        addLoader()
        api.getClients(taskerID: taskerID) { [weak self] result in
            DispatchQueue.main.async {
                self?.removeLoader()
                switch result {
                case .success(let clients):
                    self?.allClients = clients
                    self?.filteredClients = clients
                    self?.tableView.reloadData()
                    self?.emptyLabel.isHidden = !clients.isEmpty
                case .failure(let error):
                    Utility.shared.customToast(msg: error.localizedDescription)
                }
            }
        }
    }

    private func addLoader() { startLoading() }
    private func removeLoader() { stopLoading() }
}

// MARK: - UITableViewDataSource / Delegate

extension ClientListViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        filteredClients.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ClientCell.reuseID, for: indexPath) as! ClientCell
        cell.configure(with: filteredClients[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 76 }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let detail = ClientDetailViewController(client: filteredClients[indexPath.row])
        navigationController?.pushViewController(detail, animated: true)
    }
}

// MARK: - UISearchBarDelegate

extension ClientListViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        if searchText.isEmpty {
            filteredClients = allClients
        } else {
            filteredClients = allClients.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                ($0.email?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                ($0.phone?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        tableView.reloadData()
        emptyLabel.isHidden = !filteredClients.isEmpty
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
}

// MARK: - ClientCell

private final class ClientCell: UITableViewCell {

    static let reuseID = "ClientCell"

    private let avatarView: UIView = {
        let v = UIView()
        v.layer.cornerRadius = 22
        v.clipsToBounds = true
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let initialsLabel: UILabel = {
        let lbl = UILabel()
        lbl.textAlignment = .center
        lbl.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        lbl.textColor = .white
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let nameLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let subtitleLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = .secondaryLabel
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let caseCountLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        lbl.textColor = PRIMARY_COLOR
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = BACKGROUND_COLOR
        selectionStyle = .none

        let card = UIView()
        card.backgroundColor = .secondarySystemBackground
        card.layer.cornerRadius = 12
        card.layer.shadowColor = UIColor.black.cgColor
        card.layer.shadowOpacity = 0.06
        card.layer.shadowOffset = .init(width: 0, height: 2)
        card.layer.shadowRadius = 4
        card.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(card)

        avatarView.addSubview(initialsLabel)
        card.addSubview(avatarView)
        card.addSubview(nameLabel)
        card.addSubview(subtitleLabel)
        card.addSubview(caseCountLabel)

        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),

            avatarView.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            avatarView.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            avatarView.widthAnchor.constraint(equalToConstant: 44),
            avatarView.heightAnchor.constraint(equalToConstant: 44),

            initialsLabel.centerXAnchor.constraint(equalTo: avatarView.centerXAnchor),
            initialsLabel.centerYAnchor.constraint(equalTo: avatarView.centerYAnchor),

            nameLabel.leadingAnchor.constraint(equalTo: avatarView.trailingAnchor, constant: 12),
            nameLabel.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            nameLabel.trailingAnchor.constraint(equalTo: caseCountLabel.leadingAnchor, constant: -8),

            subtitleLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 2),
            subtitleLabel.trailingAnchor.constraint(equalTo: nameLabel.trailingAnchor),

            caseCountLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
            caseCountLabel.centerYAnchor.constraint(equalTo: card.centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with client: LexClient) {
        nameLabel.text = client.name
        subtitleLabel.text = client.email ?? client.phone ?? ""
        let count = client.case_ids?.count ?? 0
        caseCountLabel.text = count > 0 ? "\(count) casos" : ""

        // Avatar color derived from name
        let colors: [UIColor] = [PRIMARY_COLOR!, .systemTeal, .systemIndigo, .systemOrange, .systemPurple]
        let idx = abs(client.name.hashValue) % colors.count
        avatarView.backgroundColor = colors[idx]

        let parts = client.name.split(separator: " ")
        if let first = parts.first?.prefix(1), let last = parts.last?.prefix(1), parts.count > 1 {
            initialsLabel.text = "\(first)\(last)".uppercased()
        } else {
            initialsLabel.text = String(client.name.prefix(2)).uppercased()
        }
    }
}
