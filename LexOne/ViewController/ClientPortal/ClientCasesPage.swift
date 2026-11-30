//
//  ClientCasesPage.swift
//  LexOne
//
//  Client "Mis casos": cases a lawyer opened for this client (from an appointment).
//  Read-only: status and progress (activities). Documents stay with the lawyer.
//    GET user/cases
//    GET user/cases/{case_id}
//

import UIKit

final class ClientCasesPage: UIViewController {

    private var tableView = UITableView()
    private var emptyLbl = UILabel()
    private var loader = UIActivityIndicatorView()
    private var cases: [ClientCase] = []

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        (tableView, emptyLbl, loader) = buildClientPortalList(title: Utility.shared.localized("my_client_cases", fallback: "Mis casos"), backAction: #selector(backTapped))
        emptyLbl.text = Utility.shared.localized("client_no_cases", fallback: "Aún no tienes casos. Después de una cita, tu abogado puede abrir uno para ti.")
        tableView.dataSource = self
        tableView.delegate = self
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        load()
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    private func load() {
        loader.startAnimating()
        emptyLbl.isHidden = true
        BaseAPI().getWebDetails(subURl: CLIENT_CASES_API) { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(ClientCasesResponse.self, from: data)
                    if response.status_code != 200 { self.showCalendarMessage(response.message) }
                    self.cases = response.cases ?? []
                } catch {
                    print("CLIENT CASES decode error: \(error)")
                    self.cases = []
                }
            case .failure(let error):
                print("CLIENT CASES request error: \(error)")
                self.cases = []
                self.showCalendarMessage(nil)
            }
            self.tableView.reloadData()
            self.emptyLbl.isHidden = !self.cases.isEmpty
        }
    }
}

extension ClientCasesPage: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { cases.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ClientPortalCell.reuseID, for: indexPath) as! ClientPortalCell
        let item = cases[indexPath.row]
        cell.configure(title: item.reference_id ?? "",
                       subtitle: item.lawyer_name ?? "",
                       detail: item.description ?? "",
                       status: ClientPortalText.caseStatus(item.status))
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let caseId = cases[indexPath.row].case_id else { return }
        let detail = ClientCaseDetailPage()
        detail.caseId = caseId
        detail.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(detail, animated: true)
    }
}

/// One case: header (reference, lawyer, status, description) and its activities.
final class ClientCaseDetailPage: UIViewController {

    var caseId: String = ""
    private var tableView = UITableView()
    private var emptyLbl = UILabel()
    private var loader = UIActivityIndicatorView()
    private var item: ClientCase?

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        (tableView, emptyLbl, loader) = buildClientPortalList(title: Utility.shared.localized("client_case", fallback: "Caso"), backAction: #selector(backTapped))
        emptyLbl.text = Utility.shared.localized("client_no_activities", fallback: "Sin actividad todavía.")
        tableView.dataSource = self
        tableView.delegate = self
        load()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    private func load() {
        guard !caseId.isEmpty else { return }
        loader.startAnimating()
        BaseAPI().getWebDetails(subURl: "\(CLIENT_CASES_API)/\(caseId)") { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(ClientCaseResponse.self, from: data)
                    if response.status_code != 200 { self.showCalendarMessage(response.message) }
                    self.item = response.case
                } catch {
                    print("CLIENT CASE decode error: \(error)")
                }
            case .failure(let error):
                print("CLIENT CASE request error: \(error)")
                self.showCalendarMessage(nil)
            }
            self.tableView.reloadData()
            self.emptyLbl.isHidden = self.item == nil || !(self.item?.activities ?? []).isEmpty
        }
    }
}

extension ClientCaseDetailPage: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { item == nil ? 0 : 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return section == 0 ? 1 : (item?.activities ?? []).count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return section == 1 && !(item?.activities ?? []).isEmpty ? Utility.shared.localized("client_case_progress", fallback: "Avance") : nil
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ClientPortalCell.reuseID, for: indexPath) as! ClientPortalCell
        cell.selectionStyle = .none
        guard let item = item else { return cell }
        if indexPath.section == 0 {
            let opened = Utility.shared.localized("client_case_opened", fallback: "Abierto el")
            cell.configure(title: item.reference_id ?? "",
                           subtitle: "\(item.lawyer_name ?? "") · \(opened) \(item.created_date ?? "")",
                           detail: item.description ?? "",
                           status: ClientPortalText.caseStatus(item.status))
        } else {
            let activity = (item.activities ?? [])[indexPath.row]
            cell.configure(title: activity.description ?? "",
                           subtitle: "",
                           detail: activity.date ?? "",
                           status: ClientPortalText.activityStatus(activity.status))
        }
        return cell
    }
}
