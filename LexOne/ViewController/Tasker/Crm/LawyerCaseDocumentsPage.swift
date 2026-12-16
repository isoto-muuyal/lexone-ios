//
//  LawyerCaseDocumentsPage.swift
//  LexOne
//
//  Lawyer: documents of one case (opened from CRM → client → case). Open, upload, and the
//  "Cliente" switch that shares a document with the client's "Mis documentos".
//    GET  tasker/cases/{tasker_id}/{case_id}                         { case: { documents, client_user_id } }
//    POST tasker/cases/{case_id}/documents   (multipart: tasker_id, doc_type, file)
//    GET  tasker/cases/{case_id}/documents/{doc_id}/download?tasker_id&format=json   { url }
//    PUT  tasker/cases/{case_id}/documents/{doc_id}/share            { tasker_id, shared }
//  See LexOneWeb-API/Endpoints.md "Client documents (Mis documentos)".
//

import UIKit

struct LawyerCaseDocument: Decodable {
    let doc_id: String?
    let type: String?
    let version: Int?
    let file_name: String?
    let shared_with_client: Bool?
    let date: String?
}

struct LawyerCaseInfo: Decodable {
    let case_id: String?
    let reference_id: String?
    let client_name: String?
    let client_user_id: String?
    let documents: [LawyerCaseDocument]?
}

struct LawyerCaseResponse: Decodable {
    let status_code: Int?
    let message: String?
    let `case`: LawyerCaseInfo?
}

final class LawyerCaseDocumentsPage: UIViewController {

    var caseId: String = ""
    var reference: String = ""

    private var taskerId: String { LocalDefault.shared.userID() ?? "" }
    private var tableView = UITableView()
    private var emptyLbl = UILabel()
    private var loader = UIActivityIndicatorView()
    private let hintLbl = UILabel()
    private var info: LawyerCaseInfo?
    private var documents: [LawyerCaseDocument] = []
    private var isBusy = false
    private lazy var picker = DocumentPickerCoordinator(presenter: self) { [weak self] file in
        self?.askTypeAndUpload(file)
    }

    private var clientLinked: Bool { !(info?.client_user_id ?? "").isEmpty }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = BACKGROUND_COLOR
        let addBtn = UIButton(type: .system)
        addBtn.setImage(UIImage(systemName: "plus"), for: .normal)
        addBtn.addTarget(self, action: #selector(addTapped(_:)), for: .touchUpInside)
        let title = reference.isEmpty ? Utility.shared.localized("case_documents", fallback: "Documentos del caso") : reference
        let header = addCalendarHeader(title: title, backAction: #selector(backTapped), rightButton: addBtn)

        hintLbl.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .left, text: "")
        hintLbl.numberOfLines = 0
        tableView.backgroundColor = .clear
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 70
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "LawyerCaseDocumentCell")
        tableView.dataSource = self
        tableView.delegate = self
        emptyLbl.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center, text: "")
        emptyLbl.numberOfLines = 0
        emptyLbl.text = Utility.shared.localized("case_documents_empty", fallback: "Este caso aún no tiene documentos. Toca + para subir uno.")
        emptyLbl.isHidden = true
        loader.hidesWhenStopped = true
        for subview in [hintLbl, tableView, emptyLbl, loader] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            hintLbl.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 10),
            hintLbl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            hintLbl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tableView.topAnchor.constraint(equalTo: hintLbl.bottomAnchor, constant: 6),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            emptyLbl.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyLbl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            emptyLbl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            loader.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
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
        guard !caseId.isEmpty, !taskerId.isEmpty else { return }
        loader.startAnimating()
        BaseAPI().getWebDetails(subURl: "\(TASKER_CASES_API)/\(taskerId)/\(caseId)") { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(LawyerCaseResponse.self, from: data)
                    if response.status_code != 200 { self.showCalendarMessage(response.message) }
                    self.info = response.case
                    self.documents = (response.case?.documents ?? []).reversed()
                } catch {
                    print("LAWYER CASE decode error: \(error)")
                }
            case .failure(let error):
                print("LAWYER CASE request error: \(error)")
                self.showCalendarMessage(nil)
            }
            self.hintLbl.text = self.clientLinked
                ? Utility.shared.localized("case_share_hint", fallback: "Activa \"Cliente\" para que tu cliente vea el documento en \"Mis documentos\".")
                : Utility.shared.localized("case_share_no_client", fallback: "Para compartir documentos, crea el caso desde la cita del cliente.")
            self.tableView.reloadData()
            self.emptyLbl.isHidden = !self.documents.isEmpty
        }
    }

    // MARK: Upload

    @objc private func addTapped(_ sender: UIButton) {
        picker.present(from: sender)
    }

    private func askTypeAndUpload(_ file: DocumentPickerCoordinator.PickedFile) {
        let alert = UIAlertController(title: Utility.shared.localized("case_document_type", fallback: "Tipo de documento"), message: file.fileName, preferredStyle: .alert)
        alert.addTextField { field in
            field.placeholder = Utility.shared.localized("case_document_type_placeholder", fallback: "Ej. Contrato, Demanda, Identificación")
        }
        alert.addAction(UIAlertAction(title: Utility.shared.localized("cancel", fallback: "Cancelar"), style: .cancel))
        alert.addAction(UIAlertAction(title: Utility.shared.localized("documents_upload", fallback: "Subir documento"), style: .default) { [weak self, weak alert] _ in
            let typed = alert?.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            self?.upload(file, docType: typed.isEmpty ? Utility.shared.localized("case_document_default_type", fallback: "Documento") : typed)
        })
        present(alert, animated: true)
    }

    private func upload(_ file: DocumentPickerCoordinator.PickedFile, docType: String) {
        guard !isBusy else { return }
        isBusy = true
        loader.startAnimating()
        BaseAPI().uploadWebFile(subURl: "\(TASKER_CASES_API)/\(caseId)/documents", data: file.data, fileName: file.fileName,
                                mimeType: file.mimeType, fields: ["tasker_id": taskerId, "doc_type": docType]) { [weak self] result in
            guard let self = self else { return }
            self.isBusy = false
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                let status = try? JSONDecoder().decode(CalendarStatusResponse.self, from: data)
                if status?.status_code != 200 { self.showCalendarMessage(status?.message) }
            case .failure(let error):
                print("LAWYER CASE upload error: \(error)")
                self.showCalendarMessage(nil)
            }
            self.load()
        }
    }

    // MARK: Open / share

    private func open(_ doc: LawyerCaseDocument) {
        guard let docId = doc.doc_id, !isBusy else { return }
        isBusy = true
        BaseAPI().getWebDetails(subURl: "\(TASKER_CASES_API)/\(caseId)/documents/\(docId)/download",
                                query: ["tasker_id": taskerId, "format": "json"]) { [weak self] result in
            guard let self = self else { return }
            self.isBusy = false
            switch result {
            case .success(let data):
                let response = try? JSONDecoder().decode(SignedURLResponse.self, from: data)
                if response?.status_code == 200, let url = AppConfig.safeWebURL(response?.url) {
                    self.openInAppBrowser(url)
                } else {
                    self.showCalendarMessage(response?.message)
                }
            case .failure(let error):
                print("LAWYER CASE open error: \(error)")
                self.showCalendarMessage(nil)
            }
        }
    }

    @objc private func shareChanged(_ sender: UISwitch) {
        guard sender.tag < documents.count, let docId = documents[sender.tag].doc_id else { return }
        let shared = sender.isOn
        sender.isEnabled = false
        BaseAPI().putWebJSON(subURl: "\(TASKER_CASES_API)/\(caseId)/documents/\(docId)/share",
                             body: ["tasker_id": taskerId, "shared": shared]) { [weak self] result in
            sender.isEnabled = true
            var ok = false
            if case .success(let data) = result {
                let status = try? JSONDecoder().decode(CalendarStatusResponse.self, from: data)
                ok = status?.status_code == 200
                if !ok { self?.showCalendarMessage(status?.message) }
            } else {
                self?.showCalendarMessage(nil)
            }
            if !ok { sender.setOn(!shared, animated: true) }
            self?.load()
        }
    }
}

extension LawyerCaseDocumentsPage: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { documents.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "LawyerCaseDocumentCell", for: indexPath)
        let doc = documents[indexPath.row]
        var content = UIListContentConfiguration.subtitleCell()
        content.text = doc.file_name
        content.secondaryText = [doc.type, doc.version.map { "v\($0)" }, doc.date].compactMap { $0 }.joined(separator: " · ")
        content.textProperties.color = TEXT_BLACK_COLOR!
        content.secondaryTextProperties.color = TEXT_LITE_COLOR!
        cell.contentConfiguration = content
        cell.backgroundColor = .clear

        let label = UILabel()
        label.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .right, text: "")
        label.text = Utility.shared.localized("case_share_client", fallback: "Cliente")
        let toggle = UISwitch()
        toggle.onTintColor = PRIMARY_COLOR
        toggle.isOn = doc.shared_with_client == true
        toggle.isEnabled = clientLinked
        toggle.tag = indexPath.row
        toggle.addTarget(self, action: #selector(shareChanged(_:)), for: .valueChanged)
        let stack = UIStackView(arrangedSubviews: [label, toggle])
        stack.spacing = 6
        stack.alignment = .center
        stack.frame = CGRect(x: 0, y: 0, width: 110, height: 32)
        cell.accessoryView = stack
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        open(documents[indexPath.row])
    }
}
