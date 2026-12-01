//
//  NotificationsFeed.swift
//  LexOne
//
//  Bell feed for clients and lawyers: new appointments, cancellations, chat messages and
//  (lawyers) case activities that are overdue or due soon.
//    GET  notifications?limit=30      (web API; see LexOneWeb-API/Endpoints.md "Notifications feed")
//    POST notifications/read          { ids?: [...] }  (no ids = all)
//

import UIKit

struct FeedNotification: Decodable {
    let notification_id: String?
    let type: String?
    let title: String?
    let body: String?
    let ref_id: String?
    let starts_at: String?
    let read: Bool?
    let created_at: String?
}

struct FeedAttention: Decodable {
    let case_id: String?
    let reference_id: String?
    let client_name: String?
    let description: String?
    let due_date: String?
    let overdue: Bool?
}

struct NotificationsFeedResponse: Decodable {
    let status_code: Int?
    let unread_count: Int?
    let notifications: [FeedNotification]?
    let attention: [FeedAttention]?
}

enum NotificationsFeed {

    static func load(limit: Int = 30, onComplete: @escaping (NotificationsFeedResponse?) -> Void) {
        BaseAPI().getWebDetails(subURl: NOTIFICATIONS_API, query: ["limit": "\(limit)"]) { result in
            switch result {
            case .success(let data):
                guard let response = try? JSONDecoder().decode(NotificationsFeedResponse.self, from: data),
                      response.status_code == 200 else {
                    onComplete(nil)
                    return
                }
                onComplete(response)
            case .failure(let error):
                print("NOTIFICATIONS request error: \(error)")
                onComplete(nil)
            }
        }
    }

    static func markAllRead(onComplete: (() -> Void)? = nil) {
        BaseAPI().postWebJSON(subURl: "\(NOTIFICATIONS_API)/read", body: [:]) { result in
            if case .failure(let error) = result { print("NOTIFICATIONS mark read error: \(error)") }
            onComplete?()
        }
    }

    /// Type label in the user's language, e.g. "Nueva cita".
    static func label(for type: String?) -> String {
        switch type {
        case "appointment_new": return Utility.shared.localized("notif_appointment_new", fallback: "Nueva cita")
        case "appointment_cancelled": return Utility.shared.localized("notif_appointment_cancelled", fallback: "Cita cancelada")
        case "message": return Utility.shared.localized("notif_message", fallback: "Nuevo mensaje")
        case "consultation_message": return Utility.shared.localized("notif_consultation", fallback: "Nueva respuesta en consulta")
        default: return Utility.shared.localized("notifications", fallback: "Notificaciones")
        }
    }

    /// One line for a notification: "Nueva cita · Juan Pérez · lun 30 nov 13:00".
    static func line(for item: FeedNotification) -> (title: String, detail: String) {
        var parts = [label(for: item.type)]
        if let who = item.title, !who.isEmpty { parts.append(who) }
        var detail = item.body ?? ""
        if let start = CalendarDates.parseISO(item.starts_at) {
            let when = "\(CalendarDates.longTitle(for: CalendarDates.dayKey(start))) · \(CalendarDates.timeString(start))"
            detail = detail.isEmpty ? when : "\(detail) · \(when)"
        }
        return (parts.joined(separator: " · "), detail)
    }

    static func line(for item: FeedAttention) -> (title: String, detail: String) {
        let prefix = item.overdue == true
            ? Utility.shared.localized("notif_overdue", fallback: "Vencida")
            : Utility.shared.localized("notif_due_soon", fallback: "Por vencer")
        let title = "\(prefix) · \(item.reference_id ?? "")"
        let client = (item.client_name ?? "").isEmpty ? "" : " · \(item.client_name!)"
        return (title, "\(item.description ?? "")\(client) · \(item.due_date ?? "")")
    }

    /// Opens what a notification refers to.
    static func open(_ item: FeedNotification, from controller: UIViewController) {
        let isUser = LocalDefault.shared.isUser() ?? false
        switch item.type {
        case "appointment_new", "appointment_cancelled":
            let page: UIViewController = isUser ? ClientAppointmentsPage() : LawyerCalendarPage()
            page.hidesBottomBarWhenPushed = true
            controller.navigationController?.pushViewController(page, animated: true)
        case "consultation_message":
            guard let consultationId = item.ref_id, !consultationId.isEmpty else { return }
            let thread = ConsultationThreadPage()
            thread.consultationId = consultationId
            thread.otherName = item.title ?? ""
            thread.hidesBottomBarWhenPushed = true
            controller.navigationController?.pushViewController(thread, animated: true)
        case "message":
            guard let chatId = item.ref_id, !chatId.isEmpty else { return }
            openChat(chatId: chatId, isUser: isUser, from: controller)
        default:
            break
        }
    }

    private static func openChat(chatId: String, isUser: Bool, from controller: UIViewController) {
        let request = NSMutableDictionary()
        request.setValue(LocalDefault.shared.userID(), forKey: "user_id")
        request.setValue(chatId, forKey: "chat_id")
        BaseAPI().baseService(subURl: isUser ? USER_CHAT_INFO : TASKER_CHAT_INFO, params: request as? Parameters) { response in
            guard let responseDict = response.value as? NSDictionary,
                  (responseDict.value(forKey: "status_code") as? Int) == 200 else { return }
            let detail = MessageDetails()
            detail.chatDict = responseDict
            detail.receiverID = responseDict.value(forKey: "user_id") as? String ?? ""
            detail.chatID = responseDict.value(forKey: "chat_id") as? String ?? chatId
            detail.viewType = "chat"
            detail.bookingID = responseDict.value(forKey: "booking_id") as? String ?? ""
            detail.refreshChat = {}
            controller.navigationController?.pushViewController(detail, animated: true)
        }
    }
}

extension UIButton {
    /// Small red dot on the bell when there are unread notifications.
    func setNotificationDot(_ visible: Bool) {
        let tag = 4711
        if let dot = viewWithTag(tag) {
            dot.isHidden = !visible
            return
        }
        guard visible else { return }
        let dot = UIView(frame: CGRect(x: bounds.width - 10, y: 2, width: 9, height: 9))
        dot.tag = tag
        dot.backgroundColor = .systemRed
        dot.layer.cornerRadius = 4.5
        dot.isUserInteractionEnabled = false
        dot.autoresizingMask = [.flexibleLeftMargin, .flexibleBottomMargin]
        addSubview(dot)
    }
}

extension UIViewController {
    /// The xib button wired to `notificationBtnTapped:` (searched so no outlet is needed).
    func bellButton(in root: UIView? = nil) -> UIButton? {
        for subview in (root ?? view).subviews {
            if let button = subview as? UIButton,
               button.actions(forTarget: self, forControlEvent: .touchUpInside)?.contains("notificationBtnTapped:") == true {
                return button
            }
            if let found = bellButton(in: subview) { return found }
        }
        return nil
    }

    /// Shows the red dot on the bell when there is something unread (or, for lawyers, overdue).
    func refreshBellDot(onFeed: ((NotificationsFeedResponse?) -> Void)? = nil) {
        NotificationsFeed.load(limit: 5) { [weak self] response in
            let attention = (response?.attention ?? []).contains { $0.overdue == true }
            self?.bellButton()?.setNotificationDot((response?.unread_count ?? 0) > 0 || attention)
            onFeed?(response)
        }
    }
}

/// Full list: "Requiere tu atención" (lawyers) and recent notifications. Opening it marks all read.
final class NotificationsFeedPage: UIViewController {

    private var tableView = UITableView()
    private var emptyLbl = UILabel()
    private var loader = UIActivityIndicatorView()
    private var attention: [FeedAttention] = []
    private var items: [FeedNotification] = []

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        (tableView, emptyLbl, loader) = buildClientPortalList(title: Utility.shared.localized("notifications", fallback: "Notificaciones"), backAction: #selector(backTapped))
        emptyLbl.text = Utility.shared.localized("notif_empty", fallback: "No tienes notificaciones.")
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
        NotificationsFeed.load { [weak self] response in
            guard let self = self else { return }
            self.loader.stopAnimating()
            if response == nil { self.showCalendarMessage(nil) }
            self.attention = response?.attention ?? []
            self.items = response?.notifications ?? []
            self.tableView.reloadData()
            self.emptyLbl.isHidden = !(self.attention.isEmpty && self.items.isEmpty)
            if (response?.unread_count ?? 0) > 0 { NotificationsFeed.markAllRead() }
        }
    }
}

extension NotificationsFeedPage: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return section == 0 ? attention.count : items.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        if section == 0 { return attention.isEmpty ? nil : Utility.shared.localized("notif_attention", fallback: "Requiere tu atención") }
        return items.isEmpty ? nil : Utility.shared.localized("notif_recent", fallback: "Recientes")
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ClientPortalCell.reuseID, for: indexPath) as! ClientPortalCell
        if indexPath.section == 0 {
            let item = attention[indexPath.row]
            let line = NotificationsFeed.line(for: item)
            cell.configure(title: line.title, subtitle: "", detail: line.detail,
                           status: ("", item.overdue == true ? .systemRed : .systemOrange))
            cell.selectionStyle = .none
        } else {
            let item = items[indexPath.row]
            let line = NotificationsFeed.line(for: item)
            let unread = item.read == false
            cell.configure(title: line.title, subtitle: "", detail: line.detail,
                           status: (unread ? "●" : "", unread ? PRIMARY_COLOR! : TEXT_LITE_COLOR!))
            cell.selectionStyle = .default
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.section == 1 else { return }
        NotificationsFeed.open(items[indexPath.row], from: self)
    }
}
