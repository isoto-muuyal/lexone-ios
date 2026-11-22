//
//  FindLawyersPage.swift
//  LexOne
//
//  MobileBacklog §5 — "Find Lawyers" AI-assisted search entry point
//  ios-pending → ios-done
//  Copyright © 2024 LexOne. All rights reserved.
//
//  Entry point card + placeholder conversational screen.
//  The real AI backend (agent_api / STORY-005) is not yet live;
//  this screen is designed so `sendMessage()` is the only swap point
//  once the `/agent/chat` endpoint is ready.
//

import UIKit

// ─────────────────────────────────────────────
// MARK: - FindLawyersPage  (conversational UI)
// ─────────────────────────────────────────────

struct ChatMessage {
    enum Role { case user, assistant }
    let role:    Role
    let content: String
}

class FindLawyersPage: UIViewController, UITableViewDataSource, UITableViewDelegate,
                       UITextFieldDelegate {

    // MARK: UI
    private let navigationView = UIView()
    private let titleLabel     = UILabel()
    private let tableView      = UITableView()
    private let inputContainer = UIView()
    private let inputField     = UITextField()
    private let sendBtn        = UIButton(type: .system)

    private var inputBottomConstraint: NSLayoutConstraint!

    // MARK: Data
    private var messages: [ChatMessage] = [
        ChatMessage(role: .assistant,
                    content: "Hi! I'm your LexOne legal assistant. Tell me what kind of lawyer you're looking for and I'll help you find the right match.")
    ]

    // MARK: Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        registerKeyboardNotifications()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateTheme()
        navigationController?.navigationBar.isHidden = true
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        NotificationCenter.default.removeObserver(self)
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

        titleLabel.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "find_lawyers")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        navigationView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: navigationView.centerXAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: navigationView.bottomAnchor, constant: -12)
        ])

        // Chat table
        tableView.dataSource = self
        tableView.delegate   = self
        tableView.register(UserBubbleCell.self,     forCellReuseIdentifier: UserBubbleCell.reuseID)
        tableView.register(AssistantBubbleCell.self, forCellReuseIdentifier: AssistantBubbleCell.reuseID)
        tableView.separatorStyle  = .none
        tableView.backgroundColor = BACKGROUND_COLOR
        tableView.keyboardDismissMode = .interactive
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        // Input bar
        inputContainer.backgroundColor = .white
        inputContainer.layer.shadowColor   = UIColor.black.cgColor
        inputContainer.layer.shadowOpacity = 0.06
        inputContainer.layer.shadowOffset  = CGSize(width: 0, height: -2)
        inputContainer.layer.shadowRadius  = 4
        inputContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(inputContainer)

        inputField.placeholder   = localizedString("type_message")
        inputField.font          = subReg
        inputField.textColor     = TEXT_BLACK_COLOR
        inputField.delegate      = self
        inputField.returnKeyType = .send
        inputField.layer.borderColor  = LINE_COLOR?.cgColor
        inputField.layer.borderWidth  = 1
        inputField.layer.cornerRadius = 20
        inputField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 0))
        inputField.leftViewMode = .always
        inputField.translatesAutoresizingMaskIntoConstraints = false
        inputContainer.addSubview(inputField)

        sendBtn.setImage(UIImage(systemName: "arrow.up.circle.fill"), for: .normal)
        sendBtn.tintColor   = PRIMARY_COLOR
        sendBtn.contentVerticalAlignment   = .fill
        sendBtn.contentHorizontalAlignment = .fill
        sendBtn.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)
        sendBtn.translatesAutoresizingMaskIntoConstraints = false
        inputContainer.addSubview(sendBtn)

        inputBottomConstraint = inputContainer.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: navigationView.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: inputContainer.topAnchor),

            inputContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            inputContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            inputContainer.heightAnchor.constraint(equalToConstant: 64),
            inputBottomConstraint,

            inputField.leadingAnchor.constraint(equalTo: inputContainer.leadingAnchor, constant: 16),
            inputField.centerYAnchor.constraint(equalTo: inputContainer.centerYAnchor),
            inputField.trailingAnchor.constraint(equalTo: sendBtn.leadingAnchor, constant: -10),
            inputField.heightAnchor.constraint(equalToConstant: 40),

            sendBtn.trailingAnchor.constraint(equalTo: inputContainer.trailingAnchor, constant: -16),
            sendBtn.centerYAnchor.constraint(equalTo: inputContainer.centerYAnchor),
            sendBtn.widthAnchor.constraint(equalToConstant: 36),
            sendBtn.heightAnchor.constraint(equalToConstant: 36)
        ])
    }

    // MARK: Keyboard
    private func registerKeyboardNotifications() {
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow(_:)),
            name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification, object: nil)
    }

    @objc private func keyboardWillShow(_ n: Notification) {
        guard let frame = n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let duration = n.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        UIView.animate(withDuration: duration) {
            self.inputBottomConstraint.constant = -frame.height + self.view.safeAreaInsets.bottom
            self.view.layoutIfNeeded()
        }
        scrollToBottom()
    }

    @objc private func keyboardWillHide(_ n: Notification) {
        let duration = n.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        UIView.animate(withDuration: duration) {
            self.inputBottomConstraint.constant = 0
            self.view.layoutIfNeeded()
        }
    }

    // MARK: Send
    @objc private func sendTapped() {
        guard let text = inputField.text, !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        appendMessage(ChatMessage(role: .user, content: text))
        inputField.text = nil
        sendMessage(text)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        sendTapped()
        return false
    }

    /// 🔄 SWAP POINT — replace this stub with a real call to `agent_api/` once STORY-005 is done.
    private func sendMessage(_ text: String) {
        // Show typing indicator
        appendMessage(ChatMessage(role: .assistant, content: "…"))
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            guard let self = self else { return }
            // Remove typing indicator
            self.messages.removeLast()
            let reply = "I'm still learning! The AI search feature is coming soon. " +
                        "In the meantime, browse available lawyers from the home screen."
            self.appendMessage(ChatMessage(role: .assistant, content: reply))
        }
    }

    private func appendMessage(_ msg: ChatMessage) {
        messages.append(msg)
        let ip = IndexPath(row: messages.count - 1, section: 0)
        tableView.insertRows(at: [ip], with: .bottom)
        scrollToBottom()
    }

    private func scrollToBottom() {
        guard !messages.isEmpty else { return }
        let ip = IndexPath(row: messages.count - 1, section: 0)
        tableView.scrollToRow(at: ip, at: .bottom, animated: true)
    }

    // MARK: TableView
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        messages.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let msg = messages[indexPath.row]
        switch msg.role {
        case .user:
            let cell = tableView.dequeueReusableCell(withIdentifier: UserBubbleCell.reuseID,
                                                      for: indexPath) as! UserBubbleCell
            cell.configure(text: msg.content)
            return cell
        case .assistant:
            let cell = tableView.dequeueReusableCell(withIdentifier: AssistantBubbleCell.reuseID,
                                                      for: indexPath) as! AssistantBubbleCell
            cell.configure(text: msg.content)
            return cell
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        UITableView.automaticDimension
    }

    @objc private func backTapped() { navigationController?.popViewController(animated: true) }

    private func localizedString(_ key: String) -> String {
        (Utility.shared.Json().value(forKey: key) as? String) ?? key
    }
}

// ─────────────────────────────────────────────
// MARK: - Chat Bubble Cells
// ─────────────────────────────────────────────

private class UserBubbleCell: UITableViewCell {
    static let reuseID = "UserBubbleCell"
    private let bubble = UIView()
    private let label  = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear

        bubble.backgroundColor = PRIMARY_COLOR
        bubble.layer.cornerRadius = 16
        bubble.layer.maskedCorners = [.layerMinXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMinYCorner]
        bubble.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(bubble)

        label.font = subReg; label.textColor = .white; label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        bubble.addSubview(label)

        NSLayoutConstraint.activate([
            bubble.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            bubble.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            bubble.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            bubble.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.75),
            label.topAnchor.constraint(equalTo: bubble.topAnchor, constant: 10),
            label.bottomAnchor.constraint(equalTo: bubble.bottomAnchor, constant: -10),
            label.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -12)
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
    func configure(text: String) { label.text = text }
}

private class AssistantBubbleCell: UITableViewCell {
    static let reuseID = "AssistantBubbleCell"
    private let bubble    = UIView()
    private let label     = UILabel()
    private let avatarLbl = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear

        avatarLbl.text = "L1"; avatarLbl.font = smallBold; avatarLbl.textColor = .white
        avatarLbl.textAlignment = .center
        avatarLbl.backgroundColor = SECONDARY_COLOR
        avatarLbl.layer.cornerRadius = 16; avatarLbl.clipsToBounds = true
        avatarLbl.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(avatarLbl)

        bubble.backgroundColor = LINE_COLOR?.withAlphaComponent(0.5)
        bubble.layer.cornerRadius = 16
        bubble.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner, .layerMinXMinYCorner]
        bubble.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(bubble)

        label.font = subReg; label.textColor = TEXT_BLACK_COLOR; label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        bubble.addSubview(label)

        NSLayoutConstraint.activate([
            avatarLbl.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            avatarLbl.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            avatarLbl.widthAnchor.constraint(equalToConstant: 32),
            avatarLbl.heightAnchor.constraint(equalToConstant: 32),

            bubble.leadingAnchor.constraint(equalTo: avatarLbl.trailingAnchor, constant: 8),
            bubble.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            bubble.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            bubble.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.75),

            label.topAnchor.constraint(equalTo: bubble.topAnchor, constant: 10),
            label.bottomAnchor.constraint(equalTo: bubble.bottomAnchor, constant: -10),
            label.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -12)
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
    func configure(text: String) { label.text = text }
}
