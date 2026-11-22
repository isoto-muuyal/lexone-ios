//
//  CaseDetailViewController.swift
//  LexOne
//
//  Backlog §2 — Tasker "Cases" module (Detail, documents, activity history).
//  Backlog §12 — Case Activities (inline list + create form + status update).
//  Backlog §13 — Clickable case rows (entry point is CaseListViewController.didSelectRowAt).
//  Backlog §7  — "Compartir con colegas" multi-select sharing.
//  iOS COMPLETED
//  Copyright © 2024 LexOne. All rights reserved.
//

import UIKit
import UniformTypeIdentifiers

class CaseDetailViewController: UIViewController {

    // MARK: - Properties
    var lexCase: LexCase
    private var activities: [LexActivity] = []
    private let api = LexAPIService()

    // MARK: - UI
    private let scrollView = UIScrollView()
    private let contentStack: UIStackView = {
        let sv = UIStackView()
        sv.axis = .vertical
        sv.spacing = 18
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()

    private let activitiesStack: UIStackView = {
        let sv = UIStackView()
        sv.axis = .vertical
        sv.spacing = 8
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()

    private let documentsStack: UIStackView = {
        let sv = UIStackView()
        sv.axis = .vertical
        sv.spacing = 8
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()

    // MARK: - Init

    init(lexCase: LexCase) {
        self.lexCase = lexCase
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = lexCase.reference_id ?? "Caso"
        view.backgroundColor = BACKGROUND_COLOR
        setupNavButtons()
        setupLayout()
        buildStaticSections()
        fetchActivities()
    }

    // MARK: - Nav buttons

    private func setupNavButtons() {
        // §7 — share with colleagues
        let shareBtn = UIBarButtonItem(image: UIImage(systemName: "person.2.fill"),
                                       style: .plain, target: self,
                                       action: #selector(shareTapped))
        // Upload document
        let uploadBtn = UIBarButtonItem(image: UIImage(systemName: "arrow.up.doc.fill"),
                                        style: .plain, target: self,
                                        action: #selector(uploadDocTapped))
        navigationItem.rightBarButtonItems = [shareBtn, uploadBtn]
    }

    // MARK: - Layout

    private func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -24),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -32),
        ])
    }

    // MARK: - Build static sections

    private func buildStaticSections() {
        // Info card
        let infoCard = makeCard()
        let infoStack = makeVStack(inCard: infoCard)
        infoStack.addArrangedSubview(infoRow(label: "Cliente", value: lexCase.client_name ?? "—"))
        infoStack.addArrangedSubview(infoRow(label: "Referencia", value: lexCase.reference_id ?? "—"))
        infoStack.addArrangedSubview(infoRow(label: "Descripción", value: lexCase.description ?? "—"))
        infoStack.addArrangedSubview(infoRow(label: "Estado", value: statusDisplay(lexCase.status ?? "pending")))
        infoStack.addArrangedSubview(infoRow(label: "Fecha", value: formatDate(lexCase.created_date)))
        contentStack.addArrangedSubview(infoCard)

        // Documents section
        buildDocumentsSection()

        // Activities section (populated after fetch)
        let actCard = makeCard()
        let actHeader = makeVStack(inCard: actCard)
        let actTitle = sectionTitle("Actividades")
        let addActBtn = UIButton(type: .system)
        addActBtn.setImage(UIImage(systemName: "plus.circle.fill"), for: .normal)
        addActBtn.setTitle(" Nueva", for: .normal)
        addActBtn.tintColor = PRIMARY_COLOR
        addActBtn.addTarget(self, action: #selector(addActivityTapped), for: .touchUpInside)

        let actTitleRow = UIStackView(arrangedSubviews: [actTitle, UIView(), addActBtn])
        actTitleRow.axis = .horizontal
        actHeader.addArrangedSubview(actTitleRow)
        actHeader.addArrangedSubview(activitiesStack)
        contentStack.addArrangedSubview(actCard)
    }

    private func buildDocumentsSection() {
        let docCard = makeCard()
        let docInner = makeVStack(inCard: docCard)
        docInner.addArrangedSubview(sectionTitle("Documentos"))
        docInner.addArrangedSubview(documentsStack)

        let docs = lexCase.documents ?? []
        if docs.isEmpty {
            let empty = UILabel()
            empty.text = "No hay documentos."
            empty.font = UIFont.systemFont(ofSize: 13)
            empty.textColor = .secondaryLabel
            documentsStack.addArrangedSubview(empty)
        } else {
            for doc in docs {
                documentsStack.addArrangedSubview(documentRow(doc: doc))
            }
        }
        contentStack.addArrangedSubview(docCard)
    }

    // MARK: - Fetch Activities

    private func fetchActivities() {
        guard let caseID = lexCase.case_id.isEmpty ? nil : Optional(lexCase.case_id),
              let taskerID = LocalDefault.shared.userID() else { return }
        api.getActivities(caseID: caseID, taskerID: taskerID) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let acts):
                    self?.activities = acts
                    self?.refreshActivitiesUI()
                case .failure:
                    break
                }
            }
        }
    }

    private func refreshActivitiesUI() {
        activitiesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if activities.isEmpty {
            let empty = UILabel()
            empty.text = "No hay actividades."
            empty.font = UIFont.systemFont(ofSize: 13)
            empty.textColor = .secondaryLabel
            activitiesStack.addArrangedSubview(empty)
        } else {
            for (idx, act) in activities.enumerated() {
                activitiesStack.addArrangedSubview(activityRow(activity: act, index: idx))
            }
        }
    }

    // MARK: - Builders

    private func documentRow(doc: LexDocument) -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 10
        stack.alignment = .center

        let icon = UIImageView(image: UIImage(systemName: "doc.fill"))
        icon.tintColor = .systemBlue
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 24).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 24).isActive = true

        let textStack = UIStackView()
        textStack.axis = .vertical
        textStack.spacing = 2
        let nameLbl = UILabel()
        nameLbl.text = doc.file_name ?? "Documento"
        nameLbl.font = UIFont.systemFont(ofSize: 13, weight: .medium)
        let versionLbl = UILabel()
        versionLbl.text = "v\(doc.version ?? 1) · \(doc.type ?? "")"
        versionLbl.font = UIFont.systemFont(ofSize: 11)
        versionLbl.textColor = .secondaryLabel
        textStack.addArrangedSubview(nameLbl)
        textStack.addArrangedSubview(versionLbl)

        let openBtn = UIButton(type: .system)
        openBtn.setImage(UIImage(systemName: "arrow.down.circle"), for: .normal)
        openBtn.tintColor = PRIMARY_COLOR
        if let urlStr = doc.file_url, let url = URL(string: urlStr) {
            openBtn.tag = 0
            openBtn.addAction(UIAction { _ in UIApplication.shared.open(url) }, for: .touchUpInside)
        }

        stack.addArrangedSubview(icon)
        stack.addArrangedSubview(textStack)
        stack.addArrangedSubview(UIView()) // spacer
        stack.addArrangedSubview(openBtn)
        return stack
    }

    private func activityRow(activity: LexActivity, index: Int) -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 10
        stack.alignment = .center

        let descLbl = UILabel()
        descLbl.text = activity.description
        descLbl.font = UIFont.systemFont(ofSize: 13)
        descLbl.numberOfLines = 2

        let badge = UIButton(type: .system)
        badge.setTitle("  \(statusLabel(activity.status))  ", for: .normal)
        badge.titleLabel?.font = UIFont.systemFont(ofSize: 11, weight: .semibold)
        badge.setTitleColor(.white, for: .normal)
        badge.backgroundColor = statusBadgeColor(activity.status)
        badge.layer.cornerRadius = 8
        badge.clipsToBounds = true
        badge.tag = index
        badge.addTarget(self, action: #selector(activityStatusTapped(_:)), for: .touchUpInside)

        stack.addArrangedSubview(descLbl)
        stack.addArrangedSubview(UIView())
        stack.addArrangedSubview(badge)
        return stack
    }

    // MARK: - Actions

    @objc private func addActivityTapped() {
        let alert = UIAlertController(title: "Nueva Actividad", message: nil, preferredStyle: .alert)
        alert.addTextField { tf in tf.placeholder = "Descripción" }
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alert.addAction(UIAlertAction(title: "Agregar", style: .default) { [weak self] _ in
            let desc = alert.textFields?.first?.text ?? ""
            guard !desc.isEmpty, let self else { return }
            self.createActivity(description: desc)
        })
        present(alert, animated: true)
    }

    private func createActivity(description: String) {
        guard let caseID = lexCase.case_id.isEmpty ? nil : Optional(lexCase.case_id),
              let taskerID = LocalDefault.shared.userID() else { return }
        api.createActivity(caseID: caseID, taskerID: taskerID, description: description, status: "en_progreso") { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let act):
                    self?.activities.append(act)
                    self?.refreshActivitiesUI()
                case .failure(let err):
                    Utility.shared.customToast(msg: err.localizedDescription)
                }
            }
        }
    }

    @objc private func activityStatusTapped(_ sender: UIButton) {
        let idx = sender.tag
        guard idx < activities.count else { return }
        let statuses = ["en_progreso", "pausada", "completada", "cancelada"]
        let labels   = ["En progreso", "Pausada", "Completada", "Cancelada"]
        let sheet = UIAlertController(title: "Cambiar estado", message: nil, preferredStyle: .actionSheet)
        for (s, l) in zip(statuses, labels) {
            sheet.addAction(UIAlertAction(title: l, style: .default) { [weak self] _ in
                self?.updateActivityStatus(index: idx, newStatus: s)
            })
        }
        sheet.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        if let popover = sheet.popoverPresentationController {
            popover.sourceView = sender
        }
        present(sheet, animated: true)
    }

    private func updateActivityStatus(index: Int, newStatus: String) {
        var act = activities[index]
        guard let actID = act.activity_id,
              let taskerID = LocalDefault.shared.userID() else { return }
        api.updateActivityStatus(activityID: actID, taskerID: taskerID, status: newStatus) { [weak self] success in
            DispatchQueue.main.async {
                guard let self else { return }
                if success {
                    self.activities[index] = LexActivity(
                        activity_id: act.activity_id,
                        description: act.description,
                        due_date: act.due_date,
                        status: newStatus,
                        tasker_id: act.tasker_id,
                        case_id: act.case_id,
                        created_at: act.created_at
                    )
                    self.refreshActivitiesUI()
                }
            }
        }
    }

    @objc private func uploadDocTapped() {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf, .image, .data])
        picker.delegate = self
        picker.allowsMultipleSelection = false
        present(picker, animated: true)
    }

    // §7 — Compartir con colegas
    @objc private func shareTapped() {
        guard let taskerID = LocalDefault.shared.userID() else { return }
        api.getColleagues(taskerID: taskerID) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let colleagues):
                    self?.showShareSheet(colleagues: colleagues)
                case .failure(let err):
                    Utility.shared.customToast(msg: err.localizedDescription)
                }
            }
        }
    }

    private func showShareSheet(colleagues: [LexColleague]) {
        let vc = ColleagueShareViewController(lexCase: lexCase, colleagues: colleagues, api: api)
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
    }

    // MARK: - Helpers

    private func makeCard() -> UIView {
        let card = UIView()
        card.backgroundColor = .secondarySystemBackground
        card.layer.cornerRadius = 14
        card.layer.shadowColor = UIColor.black.cgColor
        card.layer.shadowOpacity = 0.07
        card.layer.shadowOffset = .init(width: 0, height: 2)
        card.layer.shadowRadius = 5
        card.translatesAutoresizingMaskIntoConstraints = false
        return card
    }

    private func makeVStack(inCard card: UIView) -> UIStackView {
        let sv = UIStackView()
        sv.axis = .vertical
        sv.spacing = 10
        sv.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(sv)
        NSLayoutConstraint.activate([
            sv.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            sv.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            sv.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            sv.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
        ])
        return sv
    }

    private func sectionTitle(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        lbl.textColor = .secondaryLabel
        return lbl
    }

    private func infoRow(label: String, value: String) -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 8
        let lbl = UILabel()
        lbl.text = label + ":"
        lbl.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        lbl.textColor = .secondaryLabel
        lbl.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        let val = UILabel()
        val.text = value
        val.font = UIFont.systemFont(ofSize: 13)
        val.numberOfLines = 0
        stack.addArrangedSubview(lbl)
        stack.addArrangedSubview(val)
        return stack
    }

    private func statusDisplay(_ s: String) -> String {
        switch s {
        case "started":   return "En curso"
        case "accepted":  return "Aceptado"
        case "completed": return "Completado"
        default:          return "Pendiente"
        }
    }

    private func statusLabel(_ s: String) -> String {
        switch s {
        case "en_progreso": return "En progreso"
        case "pausada":     return "Pausada"
        case "completada":  return "Completada"
        case "cancelada":   return "Cancelada"
        default:            return s
        }
    }

    private func statusBadgeColor(_ s: String) -> UIColor {
        switch s {
        case "completada":  return .systemGreen
        case "pausada":     return .systemOrange
        case "cancelada":   return .systemRed
        default:            return PRIMARY_COLOR ?? .systemBlue
        }
    }

    private func formatDate(_ str: String?) -> String {
        guard let str else { return "—" }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: str) {
            let df = DateFormatter()
            df.dateStyle = .medium
            return df.string(from: date)
        }
        return str
    }
}

// MARK: - UIDocumentPickerDelegate

extension CaseDetailViewController: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first,
              let taskerID = LocalDefault.shared.userID(),
              let caseID = lexCase.case_id.isEmpty ? nil : Optional(lexCase.case_id) else { return }

        url.startAccessingSecurityScopedResource()
        defer { url.stopAccessingSecurityScopedResource() }

        guard let data = try? Data(contentsOf: url) else { return }

        let typeAlert = UIAlertController(title: "Tipo de documento", message: nil, preferredStyle: .actionSheet)
        let types = ["Contrato", "Demanda", "Sentencia", "Prueba", "Otro"]
        for t in types {
            typeAlert.addAction(UIAlertAction(title: t, style: .default) { [weak self] _ in
                self?.api.uploadDocument(caseID: caseID, taskerID: taskerID,
                                         docType: t.lowercased(), fileName: url.lastPathComponent,
                                         data: data) { result in
                    DispatchQueue.main.async {
                        switch result {
                        case .success(let doc):
                            self?.lexCase.documents?.append(doc) ?? {
                                // rebuild section if needed
                                Utility.shared.customToast(msg: "Documento subido")
                            }()
                        case .failure(let err):
                            Utility.shared.customToast(msg: err.localizedDescription)
                        }
                    }
                }
            })
        }
        typeAlert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        if let popover = typeAlert.popoverPresentationController {
            popover.sourceView = view
        }
        present(typeAlert, animated: true)
    }
}
