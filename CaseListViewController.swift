//
//  CaseListViewController.swift
//  LexOne
//
//  Backlog §2 — Tasker "Cases" module (List screen).
//  iOS COMPLETED
//  Copyright © 2024 LexOne. All rights reserved.
//

import UIKit

class CaseListViewController: UIViewController {

    // MARK: - UI

    private let searchBar: UISearchBar = {
        let sb = UISearchBar()
        sb.placeholder = Utility.shared.Json().value(forKey: "search_cases") as? String ?? "Buscar casos…"
        sb.searchBarStyle = .minimal
        sb.translatesAutoresizingMaskIntoConstraints = false
        return sb
    }()

    private let tableView: UITableView = {
        let tv = UITableView()
        tv.register(CaseCell.self, forCellReuseIdentifier: CaseCell.reuseID)
        tv.separatorStyle = .none
        tv.backgroundColor = BACKGROUND_COLOR
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    private let emptyLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = Utility.shared.Json().value(forKey: "no_cases") as? String ?? "No hay casos aún."
        lbl.textAlignment = .center
        lbl.textColor = .secondaryLabel
        lbl.font = UIFont.systemFont(ofSize: 16)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.isHidden = true
        return lbl
    }()

    // MARK: - State
    private var allCases: [LexCase] = []
    private var filteredCases: [LexCase] = []
    private let api = LexAPIService()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = Utility.shared.Json().value(forKey: "cases") as? String ?? "Casos"
        view.backgroundColor = BACKGROUND_COLOR
        setupLayout()
        tableView.delegate = self
        tableView.dataSource = self
        searchBar.delegate = self
        fetchCases()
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

    private func fetchCases() {
        guard let taskerID = LocalDefault.shared.userID() else { return }
        addLoader()
        api.getCases(taskerID: taskerID) { [weak self] result in
            DispatchQueue.main.async {
                self?.removeLoader()
                switch result {
                case .success(let cases):
                    self?.allCases = cases
                    self?.filteredCases = cases
                    self?.tableView.reloadData()
                    self?.emptyLabel.isHidden = !cases.isEmpty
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

extension CaseListViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        filteredCases.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: CaseCell.reuseID, for: indexPath) as! CaseCell
        cell.configure(with: filteredCases[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 90 }

    // §13 — Any tap on a case row navigates to case detail
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let detail = CaseDetailViewController(lexCase: filteredCases[indexPath.row])
        navigationController?.pushViewController(detail, animated: true)
    }
}

// MARK: - UISearchBarDelegate

extension CaseListViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        if searchText.isEmpty {
            filteredCases = allCases
        } else {
            filteredCases = allCases.filter {
                ($0.reference_id?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                ($0.description?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                ($0.client_name?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        tableView.reloadData()
        emptyLabel.isHidden = !filteredCases.isEmpty
    }
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) { searchBar.resignFirstResponder() }
}

// MARK: - CaseCell

final class CaseCell: UITableViewCell {

    static let reuseID = "CaseCell"

    private let refLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 11, weight: .medium)
        lbl.textColor = PRIMARY_COLOR
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let clientLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let descLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = .secondaryLabel
        lbl.numberOfLines = 2
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let statusBadge: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 11, weight: .semibold)
        lbl.textColor = .white
        lbl.textAlignment = .center
        lbl.layer.cornerRadius = 8
        lbl.clipsToBounds = true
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

        card.addSubview(refLabel)
        card.addSubview(clientLabel)
        card.addSubview(descLabel)
        card.addSubview(statusBadge)

        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),

            refLabel.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
            refLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),

            clientLabel.topAnchor.constraint(equalTo: refLabel.bottomAnchor, constant: 2),
            clientLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            clientLabel.trailingAnchor.constraint(equalTo: statusBadge.leadingAnchor, constant: -8),

            descLabel.topAnchor.constraint(equalTo: clientLabel.bottomAnchor, constant: 2),
            descLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            descLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),

            statusBadge.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
            statusBadge.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            statusBadge.widthAnchor.constraint(greaterThanOrEqualToConstant: 70),
            statusBadge.heightAnchor.constraint(equalToConstant: 22),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with lexCase: LexCase) {
        refLabel.text = lexCase.reference_id.map { "Ref: \($0)" } ?? ""
        clientLabel.text = lexCase.client_name ?? "—"
        descLabel.text = lexCase.description ?? ""
        let status = lexCase.status ?? "pending"
        statusBadge.text = "  \(statusDisplay(status))  "
        statusBadge.backgroundColor = statusColor(status)
    }

    private func statusDisplay(_ s: String) -> String {
        switch s {
        case "started":   return "En curso"
        case "accepted":  return "Aceptado"
        case "completed": return "Completado"
        default:          return "Pendiente"
        }
    }

    private func statusColor(_ s: String) -> UIColor {
        switch s {
        case "completed": return .systemGreen
        case "started":   return .systemBlue
        case "accepted":  return PRIMARY_COLOR ?? .systemTeal
        default:          return .systemOrange
        }
    }
}
