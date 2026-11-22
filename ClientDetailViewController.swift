//
//  ClientDetailViewController.swift
//  LexOne
//
//  Backlog §1 — Tasker "Clients" module (Detail screen).
//  iOS COMPLETED
//  Copyright © 2024 LexOne. All rights reserved.
//

import UIKit

class ClientDetailViewController: UIViewController {

    // MARK: - Properties
    private var client: LexClient
    private let api = LexAPIService()

    // MARK: - UI

    private let scrollView = UIScrollView()
    private let contentStack: UIStackView = {
        let sv = UIStackView()
        sv.axis = .vertical
        sv.spacing = 16
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()

    private let notesTextView: UITextView = {
        let tv = UITextView()
        tv.font = UIFont.systemFont(ofSize: 14)
        tv.layer.cornerRadius = 8
        tv.layer.borderColor = UIColor.separator.cgColor
        tv.layer.borderWidth = 1
        tv.textContainerInset = UIEdgeInsets(top: 10, left: 8, bottom: 10, right: 8)
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.heightAnchor.constraint(greaterThanOrEqualToConstant: 100).isActive = true
        return tv
    }()

    private let saveNotesBtn: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle(Utility.shared.Json().value(forKey: "save") as? String ?? "Guardar notas", for: .normal)
        btn.backgroundColor = PRIMARY_COLOR
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        btn.layer.cornerRadius = 10
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: 46).isActive = true
        return btn
    }()

    private let casesTitleLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = Utility.shared.Json().value(forKey: "cases") as? String ?? "Casos"
        lbl.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    // MARK: - Init

    init(client: LexClient) {
        self.client = client
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = client.name
        view.backgroundColor = BACKGROUND_COLOR
        setupLayout()
        populate()
        saveNotesBtn.addTarget(self, action: #selector(saveNotesTapped), for: .touchUpInside)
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
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -20),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -32),
        ])
    }

    // MARK: - Populate

    private func populate() {
        // Info card
        let infoCard = makeCard()
        let infoStack = UIStackView()
        infoStack.axis = .vertical
        infoStack.spacing = 8
        infoStack.translatesAutoresizingMaskIntoConstraints = false
        infoCard.addSubview(infoStack)
        NSLayoutConstraint.activate([
            infoStack.topAnchor.constraint(equalTo: infoCard.topAnchor, constant: 16),
            infoStack.leadingAnchor.constraint(equalTo: infoCard.leadingAnchor, constant: 16),
            infoStack.trailingAnchor.constraint(equalTo: infoCard.trailingAnchor, constant: -16),
            infoStack.bottomAnchor.constraint(equalTo: infoCard.bottomAnchor, constant: -16),
        ])

        if let email = client.email, !email.isEmpty {
            infoStack.addArrangedSubview(infoRow(icon: "envelope.fill", text: email))
        }
        if let phone = client.phone, !phone.isEmpty {
            infoStack.addArrangedSubview(infoRow(icon: "phone.fill", text: phone))
        }
        if let address = client.address, !address.isEmpty {
            infoStack.addArrangedSubview(infoRow(icon: "mappin.and.ellipse", text: address))
        }
        contentStack.addArrangedSubview(infoCard)

        // Notes
        let notesCard = makeCard()
        let notesStack = UIStackView()
        notesStack.axis = .vertical
        notesStack.spacing = 8
        notesStack.translatesAutoresizingMaskIntoConstraints = false
        notesCard.addSubview(notesStack)
        NSLayoutConstraint.activate([
            notesStack.topAnchor.constraint(equalTo: notesCard.topAnchor, constant: 16),
            notesStack.leadingAnchor.constraint(equalTo: notesCard.leadingAnchor, constant: 16),
            notesStack.trailingAnchor.constraint(equalTo: notesCard.trailingAnchor, constant: -16),
            notesStack.bottomAnchor.constraint(equalTo: notesCard.bottomAnchor, constant: -16),
        ])
        let notesTitle = makeTitle(Utility.shared.Json().value(forKey: "private_notes") as? String ?? "Notas privadas")
        notesStack.addArrangedSubview(notesTitle)
        notesTextView.text = client.notes ?? ""
        notesStack.addArrangedSubview(notesTextView)
        notesStack.addArrangedSubview(saveNotesBtn)
        contentStack.addArrangedSubview(notesCard)
    }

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

    private func makeTitle(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        lbl.textColor = .secondaryLabel
        return lbl
    }

    private func infoRow(icon: String, text: String) -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 10
        stack.alignment = .top

        let img = UIImageView(image: UIImage(systemName: icon))
        img.tintColor = PRIMARY_COLOR
        img.translatesAutoresizingMaskIntoConstraints = false
        img.widthAnchor.constraint(equalToConstant: 20).isActive = true
        img.heightAnchor.constraint(equalToConstant: 20).isActive = true
        img.contentMode = .scaleAspectFit

        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.systemFont(ofSize: 14)
        lbl.numberOfLines = 0

        stack.addArrangedSubview(img)
        stack.addArrangedSubview(lbl)
        return stack
    }

    // MARK: - Actions

    @objc private func saveNotesTapped() {
        guard let clientID = client.client_id.isEmpty ? nil : Optional(client.client_id),
              let taskerID = LocalDefault.shared.userID() else { return }
        let notes = notesTextView.text ?? ""
        api.saveClientNotes(clientID: clientID, taskerID: taskerID, notes: notes) { [weak self] success in
            DispatchQueue.main.async {
                if success {
                    Utility.shared.showToast(msg: "notes_saved")
                } else {
                    Utility.shared.customToast(msg: "Error saving notes")
                }
            }
        }
    }
}
