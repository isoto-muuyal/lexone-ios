//
//  AgentChatPage.swift
//  LexOne
//
//  AI lawyer-matching chat. The client describes their situation; the backend
//  (POST /web/api/v1/lawyers/agent) calls the LLM with the list of available
//  lawyers and replies with either a clarifying question or ranked lawyers.
//

import UIKit
import SDWebImage
import IQKeyboardManagerSwift

// MARK: - API models

struct AgentLawyer: Decodable {
    let user_id: String?
    let name: String?
    let about: String?
    let rating: String?
    let location: String?
    let user_image: String?
    let plan: String?

    private enum CodingKeys: String, CodingKey {
        case user_id, name, about, rating, location, user_image, plan
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        user_id = try c.decodeIfPresent(String.self, forKey: .user_id)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        about = try c.decodeIfPresent(String.self, forKey: .about)
        location = try c.decodeIfPresent(String.self, forKey: .location)
        user_image = try c.decodeIfPresent(String.self, forKey: .user_image)
        plan = try c.decodeIfPresent(String.self, forKey: .plan)
        // rating is stored as a string but tolerate numbers
        if let text = (try? c.decodeIfPresent(String.self, forKey: .rating)) ?? nil {
            rating = text
        } else if let number = (try? c.decodeIfPresent(Double.self, forKey: .rating)) ?? nil {
            rating = String(format: "%.1f", number)
        } else {
            rating = nil
        }
    }
}

struct AgentResponse: Decodable {
    let status_code: Int?
    let type: String?      // "question" | "results"
    let reply: String?
    let message: String?
    let lawyers: [AgentLawyer]?
}

// MARK: - Chat screen

final class AgentChatPage: UIViewController {

    private enum Item {
        case user(String)
        case agent(String)
        case lawyer(AgentLawyer)
        case typing(String)
    }

    /// Optional first message (typed on Home); sent automatically on open.
    var initialMessage: String?
    /// Client home tab: no back button, bell (notifications) in the header and admin banners on top.
    var isHomeTab = false

    private var items: [Item] = []
    private var isLoading = false
    private var previousKeyboardManagerState = true

    private let headerView = UIView()
    private let bannerStrip = HomeBannerStrip()
    private var bannerHeight: NSLayoutConstraint?
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let inputBar = UIView()
    private let inputField = UITextField()
    private let sendButton = UIButton(type: .system)

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = BACKGROUND_COLOR
        self.buildHeader()
        self.buildBannerStrip()
        self.buildInputBar()
        self.buildTable()
        if self.isHomeTab {
            Utility.shared.updateDeviceToken()
            self.loadBanners()
        }
        self.items.append(.agent(Utility.shared.localized("agent_greeting",
            fallback: "Hola, cuéntame tu situación y te recomiendo abogados de LexOne que pueden ayudarte.")))
        self.tableView.reloadData()
        if let first = self.initialMessage?.trimmingCharacters(in: .whitespacesAndNewlines), !first.isEmpty {
            self.send(first)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.navigationController?.setNavigationBarHidden(true, animated: false)
        // The input bar follows keyboardLayoutGuide; IQKeyboardManager would also move the view.
        self.previousKeyboardManagerState = IQKeyboardManager.shared.enable
        IQKeyboardManager.shared.enable = false
        if self.isHomeTab {
            self.routePendingClientNotification()
            self.refreshBellDot()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        IQKeyboardManager.shared.enable = self.previousKeyboardManagerState
    }

    // MARK: Layout

    private func buildHeader() {
        headerView.backgroundColor = PRIMARY_COLOR
        headerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerView)

        let backButton = UIButton(type: .system)
        backButton.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        backButton.tintColor = .white
        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        backButton.translatesAutoresizingMaskIntoConstraints = false

        let titleLbl = UILabel()
        titleLbl.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "")
        titleLbl.text = Utility.shared.localized("agent_title", fallback: "Asistente LexOne")
        titleLbl.translatesAutoresizingMaskIntoConstraints = false

        headerView.addSubview(backButton)
        headerView.addSubview(titleLbl)
        backButton.isHidden = isHomeTab
        if isHomeTab {
            // Same selector name as the other home screens so refreshBellDot() finds it.
            let bell = UIButton(type: .system)
            bell.setImage(UIImage(systemName: "bell"), for: .normal)
            bell.tintColor = .white
            bell.addTarget(self, action: #selector(notificationBtnTapped(_:)), for: .touchUpInside)
            bell.translatesAutoresizingMaskIntoConstraints = false
            headerView.addSubview(bell)
            NSLayoutConstraint.activate([
                bell.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -12),
                bell.centerYAnchor.constraint(equalTo: backButton.centerYAnchor),
                bell.widthAnchor.constraint(equalToConstant: 36),
                bell.heightAnchor.constraint(equalToConstant: 36),
            ])
        }
        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 56),

            backButton.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 12),
            backButton.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -10),
            backButton.widthAnchor.constraint(equalToConstant: 36),
            backButton.heightAnchor.constraint(equalToConstant: 36),

            titleLbl.centerXAnchor.constraint(equalTo: headerView.centerXAnchor),
            titleLbl.centerYAnchor.constraint(equalTo: backButton.centerYAnchor),
            titleLbl.leadingAnchor.constraint(greaterThanOrEqualTo: backButton.trailingAnchor, constant: 8),
        ])
    }

    private func buildBannerStrip() {
        bannerStrip.translatesAutoresizingMaskIntoConstraints = false
        bannerStrip.clipsToBounds = true
        bannerStrip.onOpen = { [weak self] url in self?.openInAppBrowser(url) }
        view.addSubview(bannerStrip)
        let height = bannerStrip.heightAnchor.constraint(equalToConstant: 0)
        bannerHeight = height
        NSLayoutConstraint.activate([
            bannerStrip.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            bannerStrip.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bannerStrip.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            height,
        ])
    }

    /// Admin banners (Admin → Banners) at the top of the client home; collapsed when there are none.
    private func loadBanners() {
        AppConfig.banners { [weak self] banners in
            guard let self = self else { return }
            self.bannerHeight?.constant = banners.isEmpty ? 0 : HomeBannerStrip.height
            self.bannerStrip.show(banners)
            UIView.animate(withDuration: 0.2) { self.view.layoutIfNeeded() }
        }
    }

    @objc func notificationBtnTapped(_ sender: Any) {
        let feed = NotificationsFeedPage()
        feed.hidesBottomBarWhenPushed = true
        self.navigationController?.pushViewController(feed, animated: true)
    }

    private func buildInputBar() {
        inputBar.backgroundColor = BACKGROUND_COLOR
        inputBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(inputBar)

        inputField.config(color: TEXT_BLACK_COLOR!, font: subReg, align: .left, place: "")
        inputField.placeholder = Utility.shared.localized("agent_placeholder", fallback: "Describe tu situación…")
        inputField.backgroundColor = SEARCH_BG_COLOR
        inputField.radius(value: 20)
        inputField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        inputField.leftViewMode = .always
        inputField.returnKeyType = .send
        inputField.delegate = self
        inputField.translatesAutoresizingMaskIntoConstraints = false

        sendButton.setImage(UIImage(systemName: "paperplane.fill"), for: .normal)
        sendButton.tintColor = PRIMARY_COLOR
        sendButton.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)
        sendButton.translatesAutoresizingMaskIntoConstraints = false

        inputBar.addSubview(inputField)
        inputBar.addSubview(sendButton)
        NSLayoutConstraint.activate([
            inputBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            inputBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            inputBar.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            inputField.topAnchor.constraint(equalTo: inputBar.topAnchor, constant: 8),
            inputField.bottomAnchor.constraint(equalTo: inputBar.bottomAnchor, constant: -8),
            inputField.leadingAnchor.constraint(equalTo: inputBar.leadingAnchor, constant: 15),
            inputField.heightAnchor.constraint(equalToConstant: 40),

            sendButton.leadingAnchor.constraint(equalTo: inputField.trailingAnchor, constant: 8),
            sendButton.trailingAnchor.constraint(equalTo: inputBar.trailingAnchor, constant: -12),
            sendButton.centerYAnchor.constraint(equalTo: inputField.centerYAnchor),
            sendButton.widthAnchor.constraint(equalToConstant: 40),
            sendButton.heightAnchor.constraint(equalToConstant: 40),
        ])
    }

    private func buildTable() {
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.keyboardDismissMode = .interactive
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 60
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(AgentMessageCell.self, forCellReuseIdentifier: AgentMessageCell.reuseID)
        tableView.register(AgentLawyerCell.self, forCellReuseIdentifier: AgentLawyerCell.reuseID)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: bannerStrip.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: inputBar.topAnchor),
        ])
    }

    // MARK: Actions

    @objc private func backTapped() {
        self.navigationController?.popViewController(animated: true)
    }

    @objc private func sendTapped() {
        let text = (inputField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        inputField.text = ""
        self.send(text)
    }

    private func send(_ text: String) {
        guard !isLoading else { return }
        let history = self.conversationHistory()
        self.isLoading = true
        self.sendButton.isEnabled = false
        self.append([.user(text), .typing(self.thinkingText(isFirst: !history.contains(where: { $0["role"] == "user" })))])

        let body: [String: Any] = [
            "message": text,
            "history": history,
            "location": self.userLocation(),
        ]
        BaseAPI().postWebJSON(subURl: LAWYERS_AGENT_API, body: body) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false
            self.sendButton.isEnabled = true
            self.removeTyping()
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(AgentResponse.self, from: data)
                    guard response.status_code == 200 else {
                        print("AGENT status \(response.status_code ?? -1): \(response.message ?? "")")
                        self.append([.agent(self.errorText())])
                        return
                    }
                    var newItems: [Item] = [.agent(response.reply ?? "")]
                    if response.type == "results" {
                        newItems.append(contentsOf: (response.lawyers ?? []).map { Item.lawyer($0) })
                    }
                    self.append(newItems)
                } catch {
                    print("AGENT decode error: \(error)")
                    self.append([.agent(self.errorText())])
                }
            case .failure:
                self.append([.agent(self.errorText())])
            }
        }
    }

    // MARK: Helpers

    /// Backend expects [{role: "user"|"model", text}] for conversational context.
    private func conversationHistory() -> [[String: String]] {
        return items.compactMap { item in
            switch item {
            case .user(let text): return ["role": "user", "text": text]
            case .agent(let text): return ["role": "model", "text": text]
            default: return nil
            }
        }
    }

    private func userLocation() -> String {
        guard let data = LocalDefault.shared.userInfo(),
              let profile = try? JSONDecoder().decode(ProfileModel.self, from: data) else { return "" }
        return profile.location ?? ""
    }

    /// First request: longer wait message. Later ones: short, picked at random.
    private func thinkingText(isFirst: Bool) -> String {
        if isFirst {
            return Utility.shared.localized("agent_thinking_first", fallback: "Pensando en la mejor opción, espera...")
        }
        let options = [
            Utility.shared.localized("agent_thinking", fallback: "Pensando..."),
            Utility.shared.localized("agent_searching", fallback: "Buscando..."),
        ]
        return options.randomElement() ?? options[0]
    }

    private func errorText() -> String {
        return Utility.shared.localized("agent_error",
            fallback: "No pude procesar tu mensaje en este momento. Intenta de nuevo.")
    }

    private func append(_ newItems: [Item]) {
        items.append(contentsOf: newItems)
        tableView.reloadData()
        scrollToBottom()
    }

    private func removeTyping() {
        items.removeAll { if case .typing = $0 { return true } else { return false } }
    }

    private func scrollToBottom() {
        guard !items.isEmpty else { return }
        tableView.scrollToRow(at: IndexPath(row: items.count - 1, section: 0), at: .bottom, animated: true)
    }
}

extension AgentChatPage: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch items[indexPath.row] {
        case .user(let text):
            let cell = tableView.dequeueReusableCell(withIdentifier: AgentMessageCell.reuseID, for: indexPath) as! AgentMessageCell
            cell.configure(text: text, fromUser: true)
            return cell
        case .agent(let text):
            let cell = tableView.dequeueReusableCell(withIdentifier: AgentMessageCell.reuseID, for: indexPath) as! AgentMessageCell
            cell.configure(text: text, fromUser: false)
            return cell
        case .typing(let text):
            let cell = tableView.dequeueReusableCell(withIdentifier: AgentMessageCell.reuseID, for: indexPath) as! AgentMessageCell
            cell.configure(text: text, fromUser: false)
            return cell
        case .lawyer(let lawyer):
            let cell = tableView.dequeueReusableCell(withIdentifier: AgentLawyerCell.reuseID, for: indexPath) as! AgentLawyerCell
            cell.configure(lawyer)
            return cell
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard case .lawyer(let lawyer) = items[indexPath.row], let id = lawyer.user_id else { return }
        let profileObj = TaskerDetails()
        profileObj.tasker_id = id
        self.navigationController?.pushViewController(profileObj, animated: true)
    }
}

extension AgentChatPage: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        self.sendTapped()
        return true
    }
}

// MARK: - Cells

final class AgentMessageCell: UITableViewCell {
    static let reuseID = "AgentMessageCell"

    private let bubble = UIView()
    private let messageLbl = UILabel()
    private var leadingConstraint: NSLayoutConstraint!
    private var trailingConstraint: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none

        bubble.radius(value: 16)
        bubble.translatesAutoresizingMaskIntoConstraints = false
        messageLbl.numberOfLines = 0
        messageLbl.font = subReg
        messageLbl.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(bubble)
        bubble.addSubview(messageLbl)

        leadingConstraint = bubble.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 15)
        trailingConstraint = bubble.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15)
        NSLayoutConstraint.activate([
            bubble.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            bubble.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            bubble.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.8),
            messageLbl.topAnchor.constraint(equalTo: bubble.topAnchor, constant: 10),
            messageLbl.bottomAnchor.constraint(equalTo: bubble.bottomAnchor, constant: -10),
            messageLbl.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 14),
            messageLbl.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -14),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(text: String, fromUser: Bool) {
        messageLbl.text = text
        messageLbl.textColor = fromUser ? .white : TEXT_BLACK_COLOR
        bubble.backgroundColor = fromUser ? PRIMARY_COLOR : SEARCH_BG_COLOR
        leadingConstraint.isActive = !fromUser
        trailingConstraint.isActive = fromUser
    }
}

final class AgentLawyerCell: UITableViewCell {
    static let reuseID = "AgentLawyerCell"

    private let card = UIView()
    private let photo = UIImageView()
    private let nameLbl = UILabel()
    private let detailLbl = UILabel()
    private let aboutLbl = UILabel()
    private let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .default

        card.backgroundColor = POPUP_COLOR
        card.radius(value: 12)
        card.layer.borderWidth = 1
        card.layer.borderColor = LINE_COLOR?.cgColor
        photo.contentMode = .scaleAspectFill
        photo.clipsToBounds = true
        photo.radius(value: 24)
        photo.backgroundColor = LINE_COLOR
        nameLbl.font = subBold
        nameLbl.textColor = TEXT_BLACK_COLOR
        detailLbl.font = smallReg
        detailLbl.textColor = TEXT_LITE_COLOR
        aboutLbl.font = smallReg
        aboutLbl.textColor = TEXT_BLACK_COLOR
        aboutLbl.numberOfLines = 2
        chevron.tintColor = TEXT_LITE_COLOR

        let textStack = UIStackView(arrangedSubviews: [nameLbl, detailLbl, aboutLbl])
        textStack.axis = .vertical
        textStack.spacing = 2
        [card, photo, textStack, chevron].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        contentView.addSubview(card)
        card.addSubview(photo)
        card.addSubview(textStack)
        card.addSubview(chevron)

        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 15),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15),

            photo.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            photo.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            photo.widthAnchor.constraint(equalToConstant: 48),
            photo.heightAnchor.constraint(equalToConstant: 48),
            photo.bottomAnchor.constraint(lessThanOrEqualTo: card.bottomAnchor, constant: -12),

            textStack.leadingAnchor.constraint(equalTo: photo.trailingAnchor, constant: 12),
            textStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            textStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -12),
            textStack.trailingAnchor.constraint(equalTo: chevron.leadingAnchor, constant: -8),

            chevron.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
            chevron.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            chevron.widthAnchor.constraint(equalToConstant: 10),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(_ lawyer: AgentLawyer) {
        nameLbl.text = lawyer.name ?? ""
        var details: [String] = []
        if let rating = lawyer.rating, !rating.isEmpty { details.append("★ \(rating)") }
        if let location = lawyer.location, !location.isEmpty { details.append(location) }
        detailLbl.text = details.joined(separator: " · ")
        aboutLbl.text = lawyer.about ?? ""
        aboutLbl.isHidden = (lawyer.about ?? "").isEmpty
        photo.sd_setImage(with: URL(string: lawyer.user_image ?? ""), placeholderImage: #imageLiteral(resourceName: "placeholder_img"))
    }
}

// MARK: - Home entry point

/// Card shown at the top of the client Home: a text field that opens the agent chat.
final class HomeAgentPromptView: UIView, UITextFieldDelegate {
    static let preferredHeight: CGFloat = 150

    var onSubmit: ((String) -> Void)?

    private let field = UITextField()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear

        let card = UIView()
        card.backgroundColor = POPUP_COLOR
        card.radius(value: 14)
        card.layer.borderWidth = 1
        card.layer.borderColor = LINE_COLOR?.cgColor

        let titleLbl = UILabel()
        titleLbl.font = subBold
        titleLbl.textColor = TEXT_BLACK_COLOR
        titleLbl.text = Utility.shared.localized("agent_home_title", fallback: "¿Necesitas un abogado?")

        let subtitleLbl = UILabel()
        subtitleLbl.font = smallReg
        subtitleLbl.textColor = TEXT_LITE_COLOR
        subtitleLbl.numberOfLines = 2
        subtitleLbl.text = Utility.shared.localized("agent_home_subtitle",
            fallback: "Cuéntanos tu situación y nuestro asistente te recomendará abogados.")

        field.font = subReg
        field.textColor = TEXT_BLACK_COLOR
        field.placeholder = Utility.shared.localized("agent_placeholder", fallback: "Describe tu situación…")
        field.backgroundColor = SEARCH_BG_COLOR
        field.radius(value: 20)
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        field.leftViewMode = .always
        field.returnKeyType = .send
        field.delegate = self

        let sendButton = UIButton(type: .system)
        sendButton.setImage(UIImage(systemName: "paperplane.fill"), for: .normal)
        sendButton.tintColor = PRIMARY_COLOR
        sendButton.addTarget(self, action: #selector(submit), for: .touchUpInside)

        [card, titleLbl, subtitleLbl, field, sendButton].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        addSubview(card)
        card.addSubview(titleLbl)
        card.addSubview(subtitleLbl)
        card.addSubview(field)
        card.addSubview(sendButton)

        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            card.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            card.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 15),
            card.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -15),

            titleLbl.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            titleLbl.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            titleLbl.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),

            subtitleLbl.topAnchor.constraint(equalTo: titleLbl.bottomAnchor, constant: 2),
            subtitleLbl.leadingAnchor.constraint(equalTo: titleLbl.leadingAnchor),
            subtitleLbl.trailingAnchor.constraint(equalTo: titleLbl.trailingAnchor),

            field.topAnchor.constraint(equalTo: subtitleLbl.bottomAnchor, constant: 10),
            field.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            field.heightAnchor.constraint(equalToConstant: 40),
            field.bottomAnchor.constraint(lessThanOrEqualTo: card.bottomAnchor, constant: -12),

            sendButton.leadingAnchor.constraint(equalTo: field.trailingAnchor, constant: 6),
            sendButton.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -8),
            sendButton.centerYAnchor.constraint(equalTo: field.centerYAnchor),
            sendButton.widthAnchor.constraint(equalToConstant: 40),
            sendButton.heightAnchor.constraint(equalToConstant: 40),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func submit() {
        let text = (field.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            field.becomeFirstResponder()
            return
        }
        field.text = ""
        field.resignFirstResponder()
        onSubmit?(text)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        submit()
        return true
    }
}
