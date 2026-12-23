//
//  Consultations.swift
//  LexOne
//
//  "Consultar": written questions between a client and a lawyer.
//    Client: lawyer profile → Consultar → ConsultationsListPage (consultations with that lawyer)
//            → "Nueva consulta" or tap one → ConsultationThreadPage.
//    Lawyer: profile menu "Consultas" → ConsultationsListPage (all addressed to them) → thread.
//  Web API (identity JWT). See LexOneWeb-API/Endpoints.md "Consultations".
//    GET  consultations?tasker_id=
//    POST consultations                         { tasker_id, text }
//    GET  consultations/{id}/messages
//    POST consultations/{id}/messages           { text }
//

import UIKit

struct ConsultationItem: Decodable {
    let consultation_id: String?
    let tasker_id: String?
    let other_name: String?
    let subject: String?
    let status: String?
    let last_message_at: String?
    let last_message_preview: String?
    let unread: Int?
}

struct ConsultationMessageItem: Decodable {
    let message_id: String?
    let sender_role: String?
    let mine: Bool?
    let text: String?
    let created_at: String?
}

struct ConsultationsResponse: Decodable {
    let status_code: Int?
    let message: String?
    let consultations: [ConsultationItem]?
}

struct ConsultationThreadResponse: Decodable {
    let status_code: Int?
    let consultation: ConsultationItem?
    let messages: [ConsultationMessageItem]?
}

/// The API uses `message` as an object on success and a string on errors.
struct ConsultationSendResponse: Decodable {
    let status_code: Int?
    let consultation: ConsultationItem?
    let messageItem: ConsultationMessageItem?
    let errorMessage: String?

    private enum CodingKeys: String, CodingKey {
        case status_code, consultation, message
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        status_code = try values.decodeIfPresent(Int.self, forKey: .status_code)
        consultation = try values.decodeIfPresent(ConsultationItem.self, forKey: .consultation)
        if let text = try? values.decode(String.self, forKey: .message) {
            errorMessage = text
            messageItem = nil
        } else {
            messageItem = try? values.decode(ConsultationMessageItem.self, forKey: .message)
            errorMessage = nil
        }
    }
}

enum ConsultationsText {
    static func when(_ iso: String?) -> String {
        guard let date = CalendarDates.parseISO(iso) else { return "" }
        if Calendar.current.isDateInToday(date) { return CalendarDates.timeString(date) }
        return "\(CalendarDates.dayLabels(for: CalendarDates.dayKey(date)).weekday) \(CalendarDates.dayLabels(for: CalendarDates.dayKey(date)).number) · \(CalendarDates.timeString(date))"
    }
}

// MARK: - List

final class ConsultationsListPage: UIViewController {

    /// Client: the lawyer whose consultations are listed (and who receives new ones).
    /// Lawyer: leave empty to list every consultation addressed to them.
    var taskerId: String = ""
    var lawyerName: String = ""

    private var isClient: Bool { LocalDefault.shared.isUser() ?? false }
    private var tableView = UITableView()
    private var emptyLbl = UILabel()
    private var loader = UIActivityIndicatorView()
    private let newBtn = UIButton(type: .system)
    private var items: [ConsultationItem] = []

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        let title = isClient && !lawyerName.isEmpty
            ? "\(Utility.shared.localized("consultations", fallback: "Consultas")) · \(lawyerName)"
            : Utility.shared.localized("consultations", fallback: "Consultas")
        (tableView, emptyLbl, loader) = buildClientPortalList(title: title, backAction: #selector(backTapped))
        emptyLbl.text = isClient
            ? Utility.shared.localized("consult_empty_client", fallback: "Aún no tienes consultas con este abogado. Escribe tu pregunta para empezar.")
            : Utility.shared.localized("consult_empty_lawyer", fallback: "Aún no tienes consultas de clientes.")
        tableView.dataSource = self
        tableView.delegate = self
        if isClient { addNewButton() }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        load()
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    private func addNewButton() {
        newBtn.backgroundColor = PRIMARY_COLOR
        newBtn.setTitleColor(.white, for: .normal)
        newBtn.titleLabel?.font = subBold
        newBtn.setTitle(Utility.shared.localized("consult_new", fallback: "Nueva consulta"), for: .normal)
        newBtn.setImage(UIImage(systemName: "square.and.pencil"), for: .normal)
        newBtn.tintColor = .white
        newBtn.imageEdgeInsets = UIEdgeInsets(top: 0, left: -8, bottom: 0, right: 0)
        newBtn.layer.cornerRadius = 10
        newBtn.addTarget(self, action: #selector(newTapped), for: .touchUpInside)
        newBtn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(newBtn)
        NSLayoutConstraint.activate([
            newBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            newBtn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            newBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            newBtn.heightAnchor.constraint(equalToConstant: 50),
        ])
        tableView.contentInset.bottom = 80
    }

    @objc private func newTapped() {
        openThread(consultationId: nil, otherName: lawyerName)
    }

    private func openThread(consultationId: String?, otherName: String) {
        let thread = ConsultationThreadPage()
        thread.consultationId = consultationId
        thread.taskerId = taskerId
        thread.otherName = otherName
        thread.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(thread, animated: true)
    }

    private func load() {
        loader.startAnimating()
        emptyLbl.isHidden = true
        let query = isClient && !taskerId.isEmpty ? ["tasker_id": taskerId] : [:]
        BaseAPI().getWebDetails(subURl: CONSULTATIONS_API, query: query) { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(ConsultationsResponse.self, from: data)
                    if response.status_code != 200 { self.showCalendarMessage(response.message) }
                    self.items = response.consultations ?? []
                } catch {
                    print("CONSULTATIONS decode error: \(error)")
                    self.items = []
                }
            case .failure(let error):
                print("CONSULTATIONS request error: \(error)")
                self.items = []
                self.showCalendarMessage(nil)
            }
            self.tableView.reloadData()
            self.emptyLbl.isHidden = !self.items.isEmpty
        }
    }
}

extension ConsultationsListPage: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { items.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ClientPortalCell.reuseID, for: indexPath) as! ClientPortalCell
        let item = items[indexPath.row]
        let unread = (item.unread ?? 0) > 0
        let subtitle = isClient ? ConsultationsText.when(item.last_message_at) : "\(item.other_name ?? "") · \(ConsultationsText.when(item.last_message_at))"
        let status: (text: String, color: UIColor) = unread
            ? ("\(item.unread ?? 0)", PRIMARY_COLOR!)
            : (item.status == "closed" ? Utility.shared.localized("consult_closed", fallback: "Cerrada") : "", TEXT_LITE_COLOR!)
        cell.configure(title: item.subject ?? "", subtitle: subtitle, detail: item.last_message_preview ?? "", status: status)
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = items[indexPath.row]
        if taskerId.isEmpty, let tasker = item.tasker_id { taskerId = tasker }
        openThread(consultationId: item.consultation_id, otherName: item.other_name ?? lawyerName)
    }
}

// MARK: - Thread

/// Conversation history + text box + send. With `consultationId == nil` the first send creates it.
final class ConsultationThreadPage: UIViewController {

    var consultationId: String?
    var taskerId: String = ""
    var otherName: String = ""

    private static let REFRESH_SECONDS: TimeInterval = 10

    private let tableView = UITableView(frame: .zero, style: .plain)
    private let inputBar = UIView()
    private let textView = UITextView()
    private let placeholderLbl = UILabel()
    private let sendBtn = UIButton(type: .system)
    private let emptyLbl = UILabel()
    private var inputBottom: NSLayoutConstraint?
    private var messages: [ConsultationMessageItem] = []
    private var refreshTimer: Timer?
    private var isSending = false

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = BACKGROUND_COLOR
        let title = otherName.isEmpty ? Utility.shared.localized("consultations", fallback: "Consultas") : otherName
        let header = addCalendarHeader(title: title, backAction: #selector(backTapped))
        buildLayout(below: header)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillChange(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        load()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: ConsultationThreadPage.REFRESH_SECONDS, repeats: true) { [weak self] _ in
            self?.load()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    private func buildLayout(below header: UIView) {
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.keyboardDismissMode = .interactive
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 60
        tableView.register(ConsultationBubbleCell.self, forCellReuseIdentifier: ConsultationBubbleCell.reuseID)
        tableView.dataSource = self

        emptyLbl.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center, text: "")
        emptyLbl.numberOfLines = 0
        emptyLbl.text = Utility.shared.localized("consult_first_hint", fallback: "Escribe tu pregunta. El abogado te responderá aquí y recibirás una notificación.")

        inputBar.backgroundColor = BACKGROUND_COLOR
        inputBar.layer.borderColor = LINE_COLOR?.cgColor
        inputBar.layer.borderWidth = 0.5

        textView.font = subReg
        textView.textColor = TEXT_BLACK_COLOR
        textView.backgroundColor = .clear
        textView.layer.cornerRadius = 10
        textView.layer.borderWidth = 1
        textView.layer.borderColor = LINE_COLOR?.cgColor
        textView.textContainerInset = UIEdgeInsets(top: 8, left: 6, bottom: 8, right: 6)
        textView.isScrollEnabled = false
        textView.delegate = self

        placeholderLbl.config(color: TEXT_LITE_COLOR!, font: subReg, align: .left, text: "")
        placeholderLbl.text = Utility.shared.localized("consult_placeholder", fallback: "Escribe tu consulta…")

        sendBtn.setImage(UIImage(systemName: "paperplane.fill"), for: .normal)
        sendBtn.tintColor = PRIMARY_COLOR
        sendBtn.isEnabled = false
        sendBtn.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)

        for subview in [tableView, emptyLbl, inputBar] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        for subview in [textView, placeholderLbl, sendBtn] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            inputBar.addSubview(subview)
        }
        let bottom = inputBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        inputBottom = bottom
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: header.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: inputBar.topAnchor),
            emptyLbl.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
            emptyLbl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            emptyLbl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            inputBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            inputBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottom,
            textView.leadingAnchor.constraint(equalTo: inputBar.leadingAnchor, constant: 12),
            textView.topAnchor.constraint(equalTo: inputBar.topAnchor, constant: 8),
            textView.bottomAnchor.constraint(equalTo: inputBar.bottomAnchor, constant: -8),
            textView.heightAnchor.constraint(greaterThanOrEqualToConstant: 40),
            textView.heightAnchor.constraint(lessThanOrEqualToConstant: 120),
            placeholderLbl.leadingAnchor.constraint(equalTo: textView.leadingAnchor, constant: 11),
            placeholderLbl.centerYAnchor.constraint(equalTo: textView.centerYAnchor),
            sendBtn.leadingAnchor.constraint(equalTo: textView.trailingAnchor, constant: 8),
            sendBtn.trailingAnchor.constraint(equalTo: inputBar.trailingAnchor, constant: -12),
            sendBtn.bottomAnchor.constraint(equalTo: textView.bottomAnchor),
            sendBtn.widthAnchor.constraint(equalToConstant: 40),
            sendBtn.heightAnchor.constraint(equalToConstant: 40),
        ])
    }

    @objc private func keyboardWillChange(_ note: Notification) {
        guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let overlap = max(0, view.bounds.maxY - view.convert(frame, from: nil).minY - view.safeAreaInsets.bottom)
        inputBottom?.constant = -overlap
        let duration = note.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        UIView.animate(withDuration: duration) { self.view.layoutIfNeeded() }
        scrollToBottom(animated: false)
    }

    private func load() {
        guard let consultationId = consultationId else {
            emptyLbl.isHidden = false
            return
        }
        BaseAPI().getWebDetails(subURl: "\(CONSULTATIONS_API)/\(consultationId)/messages") { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let data):
                guard let response = try? JSONDecoder().decode(ConsultationThreadResponse.self, from: data),
                      response.status_code == 200 else { return }
                let fresh = response.messages ?? []
                let changed = fresh.count != self.messages.count
                self.messages = fresh
                self.emptyLbl.isHidden = !fresh.isEmpty
                if changed {
                    self.tableView.reloadData()
                    self.scrollToBottom(animated: false)
                }
            case .failure(let error):
                print("CONSULTATION thread error: \(error)")
            }
        }
    }

    private func scrollToBottom(animated: Bool) {
        guard !messages.isEmpty else { return }
        tableView.scrollToRow(at: IndexPath(row: messages.count - 1, section: 0), at: .bottom, animated: animated)
    }

    @objc private func sendTapped() {
        let text = textView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }
        isSending = true
        sendBtn.isEnabled = false
        let path: String
        let body: [String: Any]
        if let consultationId = consultationId {
            path = "\(CONSULTATIONS_API)/\(consultationId)/messages"
            body = ["text": text]
        } else {
            path = CONSULTATIONS_API
            body = ["tasker_id": taskerId, "text": text]
        }
        BaseAPI().postWebJSON(subURl: path, body: body) { [weak self] result in
            guard let self = self else { return }
            self.isSending = false
            switch result {
            case .success(let data):
                guard let response = try? JSONDecoder().decode(ConsultationSendResponse.self, from: data) else {
                    self.showCalendarMessage(nil)
                    self.sendBtn.isEnabled = true
                    return
                }
                if response.status_code == 200 {
                    if self.consultationId == nil {
                        self.consultationId = response.consultation?.consultation_id
                    }
                    self.textView.text = ""
                    self.textViewDidChange(self.textView)
                    self.load()
                } else {
                    self.showCalendarMessage(response.errorMessage)
                    self.sendBtn.isEnabled = true
                }
            case .failure(let error):
                print("CONSULTATION send error: \(error)")
                self.showCalendarMessage(nil)
                self.sendBtn.isEnabled = true
            }
        }
    }
}

extension ConsultationThreadPage: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        let hasText = !textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        placeholderLbl.isHidden = !textView.text.isEmpty
        sendBtn.isEnabled = hasText && !isSending
        textView.isScrollEnabled = textView.contentSize.height > 120
    }
}

extension ConsultationThreadPage: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { messages.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ConsultationBubbleCell.reuseID, for: indexPath) as! ConsultationBubbleCell
        let message = messages[indexPath.row]
        cell.configure(text: message.text ?? "", time: ConsultationsText.when(message.created_at), mine: message.mine == true)
        return cell
    }
}

/// Chat bubble: mine on the right (primary color), the other person on the left.
final class ConsultationBubbleCell: UITableViewCell {
    static let reuseID = "ConsultationBubbleCell"

    private let bubble = UIView()
    private let textLbl = UILabel()
    private let timeLbl = UILabel()
    private var leading: NSLayoutConstraint!
    private var trailing: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none
        bubble.layer.cornerRadius = 14
        textLbl.numberOfLines = 0
        textLbl.font = subReg
        timeLbl.font = smallReg
        for subview in [bubble, textLbl, timeLbl] { subview.translatesAutoresizingMaskIntoConstraints = false }
        contentView.addSubview(bubble)
        bubble.addSubview(textLbl)
        bubble.addSubview(timeLbl)
        leading = bubble.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12)
        trailing = bubble.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12)
        NSLayoutConstraint.activate([
            bubble.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            bubble.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),
            bubble.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.78),
            textLbl.topAnchor.constraint(equalTo: bubble.topAnchor, constant: 8),
            textLbl.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 12),
            textLbl.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -12),
            timeLbl.topAnchor.constraint(equalTo: textLbl.bottomAnchor, constant: 2),
            timeLbl.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -12),
            timeLbl.leadingAnchor.constraint(greaterThanOrEqualTo: bubble.leadingAnchor, constant: 12),
            timeLbl.bottomAnchor.constraint(equalTo: bubble.bottomAnchor, constant: -6),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(text: String, time: String, mine: Bool) {
        textLbl.text = text
        timeLbl.text = time
        bubble.backgroundColor = mine ? PRIMARY_COLOR : (LINE_COLOR ?? .systemGray5)
        textLbl.textColor = mine ? .white : TEXT_BLACK_COLOR
        timeLbl.textColor = mine ? UIColor.white.withAlphaComponent(0.75) : TEXT_LITE_COLOR
        leading.isActive = !mine
        trailing.isActive = mine
    }
}
