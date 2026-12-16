//
//  ClientDocumentsPage.swift
//  LexOne
//
//  Client tab "Mis documentos": the client's own files (upload PDF/photo/Word, open, delete)
//  and the documents their lawyers shared in their cases (open only).
//    GET    user/documents                                  { my_documents, shared_documents }
//    POST   user/documents                 (multipart "file", max 25 MB)
//    GET    user/documents/{id}/download                    { url }  (signed, 15 min)
//    DELETE user/documents/{id}
//    GET    user/cases/{case_id}/documents/{doc_id}/download { url }
//  See LexOneWeb-API/Endpoints.md "Client documents (Mis documentos)".
//

import UIKit
import UniformTypeIdentifiers
import PhotosUI

struct ClientOwnDocument: Decodable {
    let document_id: String?
    let file_name: String?
    let content_type: String?
    let size_bytes: Int?
    let created_at: String?
}

struct ClientSharedDocument: Decodable {
    let case_id: String?
    let doc_id: String?
    let reference_id: String?
    let lawyer_name: String?
    let file_name: String?
    let date: String?
}

struct ClientDocumentsResponse: Decodable {
    let status_code: Int?
    let message: String?
    let my_documents: [ClientOwnDocument]?
    let shared_documents: [ClientSharedDocument]?
}

struct SignedURLResponse: Decodable {
    let status_code: Int?
    let message: String?
    let url: String?
}

final class ClientDocumentsPage: UIViewController {

    private static let MAX_BYTES = 25 * 1024 * 1024

    /// Tab root (client tab bar): no back button.
    var isTabRoot = false

    private var tableView = UITableView()
    private var emptyLbl = UILabel()
    private var loader = UIActivityIndicatorView()
    private let segment = UISegmentedControl()
    private var mine: [ClientOwnDocument] = []
    private var shared: [ClientSharedDocument] = []
    private var isBusy = false

    private var showingMine: Bool { segment.selectedSegmentIndex == 0 }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = BACKGROUND_COLOR
        let addBtn = UIButton(type: .system)
        addBtn.setImage(UIImage(systemName: "plus"), for: .normal)
        addBtn.addTarget(self, action: #selector(addTapped(_:)), for: .touchUpInside)
        let header = addCalendarHeader(title: Utility.shared.localized("my_documents", fallback: "Mis documentos"),
                                       backAction: #selector(backTapped), rightButton: addBtn, showsBack: !isTabRoot)
        buildLayout(below: header)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        load()
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    private func buildLayout(below header: UIView) {
        segment.insertSegment(withTitle: Utility.shared.localized("documents_mine", fallback: "Mis archivos"), at: 0, animated: false)
        segment.insertSegment(withTitle: Utility.shared.localized("documents_shared", fallback: "De mis abogados"), at: 1, animated: false)
        segment.selectedSegmentIndex = 0
        segment.selectedSegmentTintColor = PRIMARY_COLOR
        segment.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        segment.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)

        tableView.backgroundColor = .clear
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 70
        tableView.register(ClientPortalCell.self, forCellReuseIdentifier: ClientPortalCell.reuseID)
        tableView.dataSource = self
        tableView.delegate = self

        emptyLbl.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center, text: "")
        emptyLbl.numberOfLines = 0
        loader.hidesWhenStopped = true

        for subview in [segment, tableView, emptyLbl, loader] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            segment.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 12),
            segment.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            segment.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tableView.topAnchor.constraint(equalTo: segment.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            emptyLbl.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
            emptyLbl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            emptyLbl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            loader.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }

    @objc private func segmentChanged() {
        render()
    }

    private func render() {
        tableView.reloadData()
        let isEmpty = showingMine ? mine.isEmpty : shared.isEmpty
        emptyLbl.text = showingMine
            ? Utility.shared.localized("documents_empty_mine", fallback: "Aún no tienes documentos. Toca + para subir un PDF, foto o Word.")
            : Utility.shared.localized("documents_empty_shared", fallback: "Tus abogados aún no han compartido documentos contigo.")
        emptyLbl.isHidden = !isEmpty || loader.isAnimating
    }

    private func load() {
        loader.startAnimating()
        emptyLbl.isHidden = true
        BaseAPI().getWebDetails(subURl: CLIENT_DOCUMENTS_API) { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(ClientDocumentsResponse.self, from: data)
                    if response.status_code != 200 { self.showCalendarMessage(response.message) }
                    self.mine = response.my_documents ?? []
                    self.shared = response.shared_documents ?? []
                } catch {
                    print("CLIENT DOCUMENTS decode error: \(error)")
                }
            case .failure(let error):
                print("CLIENT DOCUMENTS request error: \(error)")
                self.showCalendarMessage(nil)
            }
            self.render()
        }
    }

    // MARK: Upload

    @objc private func addTapped(_ sender: UIButton) {
        let sheet = UIAlertController(title: Utility.shared.localized("documents_upload", fallback: "Subir documento"), message: nil, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("documents_from_files", fallback: "Archivos (PDF, Word)"), style: .default) { [weak self] _ in
            self?.pickFile()
        })
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("documents_from_photos", fallback: "Fotos"), style: .default) { [weak self] _ in
            self?.pickPhoto()
        })
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("cancel", fallback: "Cancelar"), style: .cancel))
        sheet.popoverPresentationController?.sourceView = sender
        present(sheet, animated: true)
    }

    private func pickFile() {
        var types: [UTType] = [.pdf, .jpeg, .png, .heic]
        if let doc = UTType(filenameExtension: "doc") { types.append(doc) }
        if let docx = UTType(filenameExtension: "docx") { types.append(docx) }
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.delegate = self
        present(picker, animated: true)
    }

    private func pickPhoto() {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }

    private func upload(data: Data, fileName: String, mimeType: String) {
        guard data.count <= ClientDocumentsPage.MAX_BYTES else {
            showCalendarMessage(Utility.shared.localized("documents_too_big", fallback: "El archivo supera 25 MB."))
            return
        }
        guard !isBusy else { return }
        isBusy = true
        loader.startAnimating()
        BaseAPI().uploadWebFile(subURl: CLIENT_DOCUMENTS_API, data: data, fileName: fileName, mimeType: mimeType) { [weak self] result in
            guard let self = self else { return }
            self.isBusy = false
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                let status = try? JSONDecoder().decode(CalendarStatusResponse.self, from: data)
                if status?.status_code != 200 { self.showCalendarMessage(status?.message) }
            case .failure(let error):
                print("CLIENT DOCUMENTS upload error: \(error)")
                self.showCalendarMessage(nil)
            }
            self.segment.selectedSegmentIndex = 0
            self.load()
        }
    }

    static func mimeType(forExtension ext: String) -> String {
        switch ext.lowercased() {
        case "pdf": return "application/pdf"
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "heic": return "image/heic"
        case "doc": return "application/msword"
        case "docx": return "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        default: return "application/octet-stream"
        }
    }

    // MARK: Open / delete

    private func open(path: String) {
        guard !isBusy else { return }
        isBusy = true
        BaseAPI().getWebDetails(subURl: path) { [weak self] result in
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
                print("CLIENT DOCUMENTS open error: \(error)")
                self.showCalendarMessage(nil)
            }
        }
    }

    private func confirmDelete(_ doc: ClientOwnDocument) {
        guard let id = doc.document_id else { return }
        let alert = UIAlertController(title: doc.file_name, message: Utility.shared.localized("documents_delete_confirm", fallback: "¿Eliminar este documento?"), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: Utility.shared.localized("no", fallback: "No"), style: .cancel))
        alert.addAction(UIAlertAction(title: Utility.shared.localized("yes", fallback: "Sí"), style: .destructive) { [weak self] _ in
            BaseAPI().deleteWebJSON(subURl: "\(CLIENT_DOCUMENTS_API)/\(id)") { result in
                if case .failure(let error) = result {
                    print("CLIENT DOCUMENTS delete error: \(error)")
                    self?.showCalendarMessage(nil)
                }
                self?.load()
            }
        })
        present(alert, animated: true)
    }
}

extension ClientDocumentsPage: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return showingMine ? mine.count : shared.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ClientPortalCell.reuseID, for: indexPath) as! ClientPortalCell
        if showingMine {
            let doc = mine[indexPath.row]
            let date = CalendarDates.parseISO(doc.created_at).map { CalendarDates.longTitle(for: CalendarDates.dayKey($0)) } ?? ""
            let size = ByteCountFormatter.string(fromByteCount: Int64(doc.size_bytes ?? 0), countStyle: .file)
            cell.configure(title: doc.file_name ?? "", subtitle: date, detail: size, status: ("", PRIMARY_COLOR!))
        } else {
            let doc = shared[indexPath.row]
            cell.configure(title: doc.file_name ?? "",
                           subtitle: "\(doc.lawyer_name ?? "") · \(doc.reference_id ?? "")",
                           detail: CalendarDates.parseISO(doc.date).map { CalendarDates.longTitle(for: CalendarDates.dayKey($0)) } ?? "",
                           status: ("", PRIMARY_COLOR!))
        }
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if showingMine {
            guard let id = mine[indexPath.row].document_id else { return }
            open(path: "\(CLIENT_DOCUMENTS_API)/\(id)/download")
        } else {
            let doc = shared[indexPath.row]
            guard let caseId = doc.case_id, let docId = doc.doc_id else { return }
            open(path: "\(CLIENT_CASES_API)/\(caseId)/documents/\(docId)/download")
        }
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard showingMine else { return nil }
        let doc = mine[indexPath.row]
        let delete = UIContextualAction(style: .destructive, title: Utility.shared.localized("delete", fallback: "Eliminar")) { [weak self] _, _, done in
            self?.confirmDelete(doc)
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [delete])
    }
}

extension ClientDocumentsPage: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        do {
            let data = try Data(contentsOf: url)
            upload(data: data, fileName: url.lastPathComponent, mimeType: ClientDocumentsPage.mimeType(forExtension: url.pathExtension))
        } catch {
            print("CLIENT DOCUMENTS read error: \(error)")
            showCalendarMessage(nil)
        }
    }
}

extension ClientDocumentsPage: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else { return }
        provider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
            DispatchQueue.main.async {
                guard let image = object as? UIImage, let data = image.jpegData(compressionQuality: 0.85) else {
                    if let error = error { print("CLIENT DOCUMENTS photo error: \(error)") }
                    self?.showCalendarMessage(nil)
                    return
                }
                let name = "foto_\(Int(Date().timeIntervalSince1970)).jpg"
                self?.upload(data: data, fileName: name, mimeType: "image/jpeg")
            }
        }
    }
}
