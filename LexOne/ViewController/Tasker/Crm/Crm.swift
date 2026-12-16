//
//  Crm.swift
//  LexOne
//
//  "CRM" (Administración de clientes), lawyers only. Profile menu "CRM" → CrmPage:
//    Clientes (activos / anteriores) → CrmClientDetailPage (contact, address, cases, appointments)
//    Prospectos → people who contacted the lawyer without a case yet (opens the consultation)
//    Calendario → consolidated agenda for the next 60 days + "Sincronizar con Google Calendar"
//  Web API (identity JWT), lexone-api src/routes/crm.js:
//    GET    crm/clients?status=active|past
//    GET    crm/clients/{crm_id}
//    GET    crm/leads
//    GET    crm/calendar?from&to
//    GET    crm/calendar/feed      POST crm/calendar/feed      DELETE crm/calendar/feed
//

import UIKit

// MARK: - Models

struct CrmClient: Decodable {
    let crm_id: String
    let kind: String?
    let name: String?
    let email: String?
    let phone: String?
    let address: String?
    let status: String?
    let cases_count: Int?
    let open_cases_count: Int?
    let last_activity_at: String?
    let next_appointment_at: String?
    let notes: String?
    let cases: [CrmCase]?
    let appointments: [CrmAppointment]?
}

struct CrmCase: Decodable {
    let case_id: String
    let reference_id: String?
    let description: String?
    let status: String?
    let created_date: String?
}

struct CrmAppointment: Decodable {
    let appointment_id: String
    let title: String?
    let start_at: String?
    let status: String?
}

struct CrmLead: Decodable {
    let lead_id: String
    let user_id: String?
    let name: String?
    let email: String?
    let phone: String?
    let sources: [String]?
    let subject: String?
    let last_contact_at: String?
    let consultation_id: String?
    let next_appointment_at: String?
}

struct CrmEvent: Decodable {
    let event_id: String
    let kind: String?
    let title: String?
    let client_name: String?
    let start_at: String?
    let all_day: Bool?
    let status: String?
    let case_reference: String?
}

struct CrmClientsResponse: Decodable { let status_code: Int?; let message: String?; let clients: [CrmClient]? }
struct CrmClientResponse: Decodable { let status_code: Int?; let message: String?; let client: CrmClient? }
struct CrmLeadsResponse: Decodable { let status_code: Int?; let message: String?; let leads: [CrmLead]? }
struct CrmEventsResponse: Decodable { let status_code: Int?; let message: String?; let events: [CrmEvent]? }

struct CrmFeedResponse: Decodable {
    let status_code: Int?
    let message: String?
    let enabled: Bool?
    let feed_url: String?
    let google_calendar_url: String?
}

enum CrmText {
    static func t(_ key: String, _ fallback: String) -> String {
        return Utility.shared.localized(key, fallback: fallback)
    }

    static func dateTime(_ iso: String?) -> String {
        guard let date = CalendarDates.parseISO(iso) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = CalendarDates.displayLocale
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    static func date(_ iso: String?) -> String {
        guard let date = CalendarDates.parseISO(iso) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = CalendarDates.displayLocale
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    static func caseStatus(_ status: String?) -> (text: String, color: UIColor) {
        switch status {
        case "completed": return (t("crm_case_completed", "Completado"), .systemGreen)
        case "settled": return (t("crm_case_settled", "Conciliado"), .systemGreen)
        case "pending": return (t("crm_case_pending", "Pendiente"), TEXT_LITE_COLOR!)
        case "accepted": return (t("crm_case_accepted", "Aceptado"), SECONDARY_COLOR ?? PRIMARY_COLOR!)
        default: return (t("crm_case_started", "En curso"), SECONDARY_COLOR ?? PRIMARY_COLOR!)
        }
    }

    static func eventKind(_ kind: String?) -> String {
        switch kind {
        case "block": return t("crm_event_block", "Bloqueo")
        case "case_activity": return t("crm_event_activity", "Actividad")
        default: return t("crm_event_appointment", "Cita")
        }
    }

    static func leadSource(_ source: String) -> String {
        return source == "consultation" ? t("crm_source_consultation", "Consulta") : t("crm_source_appointment", "Cita")
    }
}

// MARK: - CRM page

final class CrmPage: UIViewController {

    private enum Tab: Int { case clients, leads, calendar }

    private let tabControl = UISegmentedControl(items: [
        CrmText.t("crm_tab_clients", "Clientes"),
        CrmText.t("crm_tab_leads", "Prospectos"),
        CrmText.t("crm_tab_calendar", "Calendario"),
    ])
    private let statusControl = UISegmentedControl(items: [
        CrmText.t("crm_active", "Activos"),
        CrmText.t("crm_past", "Anteriores"),
    ])
    private let syncBtn = UIButton(type: .system)
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let emptyLbl = UILabel()
    private let loader = UIActivityIndicatorView(style: .medium)

    private var currentTab: Tab = .clients
    private var clients: [CrmClient] = []
    private var leads: [CrmLead] = []
    private var eventDays: [(day: String, events: [CrmEvent])] = []

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = BACKGROUND_COLOR
        let calendarIcon = UIButton(type: .system)
        calendarIcon.setImage(UIImage(systemName: "calendar.badge.plus"), for: .normal)
        calendarIcon.addTarget(self, action: #selector(syncTapped), for: .touchUpInside)
        calendarIcon.accessibilityLabel = CrmText.t("crm_sync_google", "Sincronizar con Google Calendar")
        let header = addCalendarHeader(title: CrmText.t("my_crm", "CRM"), backAction: #selector(backTapped), rightButton: calendarIcon)

        for control in [tabControl, statusControl] {
            control.selectedSegmentIndex = 0
            control.selectedSegmentTintColor = PRIMARY_COLOR
            control.setTitleTextAttributes([.foregroundColor: UIColor.white, .font: subBold as Any], for: .selected)
            control.setTitleTextAttributes([.foregroundColor: TEXT_BLACK_COLOR as Any, .font: subReg as Any], for: .normal)
        }
        tabControl.addTarget(self, action: #selector(tabChanged), for: .valueChanged)
        statusControl.addTarget(self, action: #selector(statusChanged), for: .valueChanged)

        syncBtn.backgroundColor = PRIMARY_COLOR
        syncBtn.setTitleColor(.white, for: .normal)
        syncBtn.titleLabel?.font = subBold
        syncBtn.setTitle(CrmText.t("crm_sync_google", "Sincronizar con Google Calendar"), for: .normal)
        syncBtn.layer.cornerRadius = 10
        syncBtn.addTarget(self, action: #selector(syncTapped), for: .touchUpInside)

        let controls = UIStackView(arrangedSubviews: [tabControl, statusControl, syncBtn])
        controls.axis = .vertical
        controls.spacing = 10
        syncBtn.heightAnchor.constraint(equalToConstant: 44).isActive = true

        tableView.backgroundColor = .clear
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 72
        tableView.register(ClientPortalCell.self, forCellReuseIdentifier: ClientPortalCell.reuseID)
        tableView.dataSource = self
        tableView.delegate = self
        let refresh = UIRefreshControl()
        refresh.addTarget(self, action: #selector(refreshPulled(_:)), for: .valueChanged)
        tableView.refreshControl = refresh

        emptyLbl.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center, text: "")
        emptyLbl.numberOfLines = 0
        emptyLbl.isHidden = true
        loader.hidesWhenStopped = true

        for subview in [controls, tableView, emptyLbl, loader] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            controls.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 12),
            controls.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            controls.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tableView.topAnchor.constraint(equalTo: controls.bottomAnchor, constant: 4),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            emptyLbl.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
            emptyLbl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            emptyLbl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            loader.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
        ])
        updateControls()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        load()
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func tabChanged() {
        currentTab = Tab(rawValue: tabControl.selectedSegmentIndex) ?? .clients
        updateControls()
        load()
    }

    @objc private func statusChanged() {
        load()
    }

    @objc private func refreshPulled(_ sender: UIRefreshControl) {
        load { sender.endRefreshing() }
    }

    private func updateControls() {
        statusControl.isHidden = currentTab != .clients
        syncBtn.isHidden = currentTab != .calendar
    }

    private func load(done: (() -> Void)? = nil) {
        loader.startAnimating()
        emptyLbl.isHidden = true
        let finish: (String) -> Void = { [weak self] emptyText in
            guard let self = self else { return }
            self.loader.stopAnimating()
            self.tableView.reloadData()
            self.emptyLbl.text = emptyText
            self.emptyLbl.isHidden = self.numberOfRows() > 0
            done?()
        }
        switch currentTab {
        case .clients:
            let status = statusControl.selectedSegmentIndex == 0 ? "active" : "past"
            BaseAPI().getWebDetails(subURl: CRM_CLIENTS_API, query: ["status": status]) { [weak self] result in
                guard let self = self else { return }
                let response: CrmClientsResponse? = self.decode(result)
                self.clients = response?.clients ?? []
                finish(status == "active"
                    ? CrmText.t("crm_empty_active", "No hay clientes activos.")
                    : CrmText.t("crm_empty_past", "No hay clientes anteriores."))
            }
        case .leads:
            BaseAPI().getWebDetails(subURl: CRM_LEADS_API) { [weak self] result in
                guard let self = self else { return }
                let response: CrmLeadsResponse? = self.decode(result)
                self.leads = response?.leads ?? []
                finish(CrmText.t("crm_empty_leads", "No hay prospectos por ahora. Aquí aparecen las personas que te contactan y aún no tienen un caso contigo."))
            }
        case .calendar:
            let now = Date()
            let from = Calendar.current.startOfDay(for: now)
            let to = Calendar.current.date(byAdding: .day, value: 60, to: from) ?? now
            let query = ["from": CalendarDates.isoString(from), "to": CalendarDates.isoString(to)]
            BaseAPI().getWebDetails(subURl: CRM_CALENDAR_API, query: query) { [weak self] result in
                guard let self = self else { return }
                let response: CrmEventsResponse? = self.decode(result)
                self.eventDays = CrmPage.groupByDay(response?.events ?? [])
                finish(CrmText.t("crm_empty_calendar", "Sin eventos en los próximos 60 días."))
            }
        }
    }

    private func decode<T: Decodable>(_ result: Result<Data, Error>) -> T? {
        switch result {
        case .success(let data):
            do {
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                print("CRM decode error: \(error)")
                return nil
            }
        case .failure(let error):
            print("CRM request error: \(error)")
            showCalendarMessage(nil)
            return nil
        }
    }

    static func groupByDay(_ events: [CrmEvent]) -> [(day: String, events: [CrmEvent])] {
        var groups: [String: [CrmEvent]] = [:]
        for event in events {
            guard let date = CalendarDates.parseISO(event.start_at) else { continue }
            groups[CalendarDates.dayKey(date), default: []].append(event)
        }
        return groups.keys.sorted().map { day in
            let sorted = (groups[day] ?? []).sorted {
                (CalendarDates.parseISO($0.start_at) ?? .distantPast) < (CalendarDates.parseISO($1.start_at) ?? .distantPast)
            }
            return (day, sorted)
        }
    }

    fileprivate func numberOfRows() -> Int {
        switch currentTab {
        case .clients: return clients.count
        case .leads: return leads.count
        case .calendar: return eventDays.reduce(0) { $0 + $1.events.count }
        }
    }

    // MARK: Google Calendar sync

    @objc private func syncTapped() {
        let sheet = UIAlertController(
            title: CrmText.t("crm_sync_google", "Sincronizar con Google Calendar"),
            message: CrmText.t("crm_sync_message", "LexOne crea un enlace privado con tus citas. Google Calendar lo agrega como calendario y lo actualiza cada pocas horas. Si generas un enlace nuevo, el anterior deja de funcionar."),
            preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: CrmText.t("crm_sync_add", "Agregar a Google Calendar"), style: .default) { [weak self] _ in
            self?.createFeed(copyOnly: false)
        })
        sheet.addAction(UIAlertAction(title: CrmText.t("crm_sync_copy", "Copiar enlace (Apple, Outlook)"), style: .default) { [weak self] _ in
            self?.createFeed(copyOnly: true)
        })
        sheet.addAction(UIAlertAction(title: CrmText.t("crm_sync_disable", "Desactivar sincronización"), style: .destructive) { [weak self] _ in
            self?.disableFeed()
        })
        sheet.addAction(UIAlertAction(title: CrmText.t("cancel", "Cancelar"), style: .cancel))
        sheet.popoverPresentationController?.sourceView = syncBtn
        present(sheet, animated: true)
    }

    private func createFeed(copyOnly: Bool) {
        loader.startAnimating()
        BaseAPI().postWebJSON(subURl: CRM_FEED_API, body: [:]) { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            let response: CrmFeedResponse? = self.decode(result)
            guard let response = response, response.status_code == 200, let feedUrl = response.feed_url else {
                self.showCalendarMessage(nil)
                return
            }
            if copyOnly {
                UIPasteboard.general.string = feedUrl
                self.showCalendarMessage(CrmText.t("crm_sync_copied", "Enlace copiado. No lo compartas: cualquiera que lo tenga puede ver tu agenda."))
            } else if let link = response.google_calendar_url, let url = URL(string: link) {
                UIApplication.shared.open(url)
            }
        }
    }

    private func disableFeed() {
        loader.startAnimating()
        BaseAPI().deleteWebJSON(subURl: CRM_FEED_API) { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            let response: CrmFeedResponse? = self.decode(result)
            self.showCalendarMessage(response?.status_code == 200
                ? CrmText.t("crm_sync_disabled", "Sincronización desactivada.")
                : nil)
        }
    }
}

extension CrmPage: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int {
        return currentTab == .calendar ? eventDays.count : 1
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch currentTab {
        case .clients: return clients.count
        case .leads: return leads.count
        case .calendar: return eventDays[section].events.count
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return currentTab == .calendar ? CalendarDates.longTitle(for: eventDays[section].day) : nil
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ClientPortalCell.reuseID, for: indexPath) as! ClientPortalCell
        cell.accessoryType = .none
        switch currentTab {
        case .clients:
            let client = clients[indexPath.row]
            let contact = [client.phone, client.email].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
            let next = client.next_appointment_at.map { "\(CrmText.t("crm_next_appointment", "Próxima cita")): \(CrmText.dateTime($0))" }
            let detail = next ?? "\(client.open_cases_count ?? 0) \(CrmText.t("crm_open_cases", "caso(s) abierto(s)")) / \(client.cases_count ?? 0)"
            let active = client.status == "active"
            cell.configure(
                title: client.name?.isEmpty == false ? client.name! : CrmText.t("crm_no_name", "Sin nombre"),
                subtitle: contact,
                detail: detail,
                status: (active ? CrmText.t("crm_active_one", "Activo") : CrmText.t("crm_past_one", "Anterior"),
                         active ? (SECONDARY_COLOR ?? PRIMARY_COLOR!) : TEXT_LITE_COLOR!))
            cell.accessoryType = .disclosureIndicator
        case .leads:
            let lead = leads[indexPath.row]
            let sources = (lead.sources ?? []).map(CrmText.leadSource).joined(separator: ", ")
            let contact = [lead.phone, lead.email].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
            cell.configure(
                title: lead.name?.isEmpty == false ? lead.name! : CrmText.t("crm_no_name", "Sin nombre"),
                subtitle: lead.subject ?? "",
                detail: [contact, CrmText.dateTime(lead.last_contact_at)].filter { !$0.isEmpty }.joined(separator: "\n"),
                status: (sources, SECONDARY_COLOR ?? PRIMARY_COLOR!))
            cell.accessoryType = lead.consultation_id != nil ? .disclosureIndicator : .none
        case .calendar:
            let event = eventDays[indexPath.section].events[indexPath.row]
            let time = event.all_day == true
                ? CrmText.t("crm_all_day", "Todo el día")
                : CalendarDates.parseISO(event.start_at).map(CalendarDates.timeString) ?? ""
            let who = [event.client_name, event.case_reference].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
            let color: UIColor = event.status == "cancelled" ? TEXT_LITE_COLOR! : (event.kind == "appointment" ? PRIMARY_COLOR! : (SECONDARY_COLOR ?? PRIMARY_COLOR!))
            cell.configure(title: event.title ?? "", subtitle: time, detail: who, status: (CrmText.eventKind(event.kind), color))
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch currentTab {
        case .clients:
            let detail = CrmClientDetailPage()
            detail.crmId = clients[indexPath.row].crm_id
            detail.hidesBottomBarWhenPushed = true
            navigationController?.pushViewController(detail, animated: true)
        case .leads:
            let lead = leads[indexPath.row]
            guard let consultationId = lead.consultation_id else { return }
            let thread = ConsultationThreadPage()
            thread.consultationId = consultationId
            thread.otherName = lead.name ?? ""
            thread.hidesBottomBarWhenPushed = true
            navigationController?.pushViewController(thread, animated: true)
        case .calendar:
            break
        }
    }
}

// MARK: - Client detail

final class CrmClientDetailPage: UIViewController {

    var crmId: String = ""

    private enum Section: Int, CaseIterable { case contact, cases, appointments }
    private struct ContactRow { let label: String; let value: String; let url: URL? }

    private var tableView = UITableView()
    private var emptyLbl = UILabel()
    private var loader = UIActivityIndicatorView()
    private var client: CrmClient?
    private var contactRows: [ContactRow] = []

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        (tableView, emptyLbl, loader) = buildClientPortalList(title: CrmText.t("crm_client", "Cliente"), backAction: #selector(backTapped))
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "CrmContactCell")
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
        loader.startAnimating()
        let path = "\(CRM_CLIENTS_API)/\(crmId.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? crmId)"
        BaseAPI().getWebDetails(subURl: path) { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(CrmClientResponse.self, from: data)
                    if response.status_code != 200 { self.showCalendarMessage(response.message) }
                    self.client = response.client
                } catch {
                    print("CRM client decode error: \(error)")
                }
            case .failure(let error):
                print("CRM client request error: \(error)")
                self.showCalendarMessage(nil)
            }
            self.buildContactRows()
            self.tableView.reloadData()
        }
    }

    private func buildContactRows() {
        guard let client = client else { contactRows = []; return }
        var rows: [ContactRow] = [
            ContactRow(label: CrmText.t("crm_name", "Nombre"), value: client.name ?? "", url: nil),
        ]
        if let email = client.email, !email.isEmpty {
            rows.append(ContactRow(label: CrmText.t("crm_email", "Correo"), value: email, url: URL(string: "mailto:\(email)")))
        }
        if let phone = client.phone, !phone.isEmpty {
            let digits = phone.filter { $0.isNumber || $0 == "+" }
            rows.append(ContactRow(label: CrmText.t("crm_phone", "Teléfono"), value: phone, url: URL(string: "tel:\(digits)")))
        }
        if let address = client.address, !address.isEmpty {
            let query = address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            rows.append(ContactRow(label: CrmText.t("crm_address", "Dirección"), value: address, url: URL(string: "http://maps.apple.com/?q=\(query)")))
        }
        if let notes = client.notes, !notes.isEmpty {
            rows.append(ContactRow(label: CrmText.t("crm_notes", "Notas"), value: notes, url: nil))
        }
        contactRows = rows
    }
}

extension CrmClientDetailPage: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int {
        return client == nil ? 0 : Section.allCases.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch Section(rawValue: section) {
        case .contact: return contactRows.count
        case .cases: return client?.cases?.count ?? 0
        case .appointments: return client?.appointments?.count ?? 0
        case .none: return 0
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch Section(rawValue: section) {
        case .contact: return CrmText.t("crm_contact", "Contacto")
        case .cases: return "\(CrmText.t("crm_cases", "Casos")) (\(client?.cases?.count ?? 0))"
        case .appointments: return (client?.appointments?.isEmpty ?? true) ? nil : CrmText.t("crm_appointments", "Citas")
        case .none: return nil
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch Section(rawValue: indexPath.section) {
        case .contact:
            let row = contactRows[indexPath.row]
            let cell = tableView.dequeueReusableCell(withIdentifier: "CrmContactCell", for: indexPath)
            var content = UIListContentConfiguration.subtitleCell()
            content.text = row.label
            content.textProperties.font = smallReg ?? .systemFont(ofSize: 12)
            content.textProperties.color = TEXT_LITE_COLOR ?? .gray
            content.secondaryText = row.value
            content.secondaryTextProperties.font = subReg ?? .systemFont(ofSize: 15)
            content.secondaryTextProperties.color = row.url == nil ? (TEXT_BLACK_COLOR ?? .label) : (PRIMARY_COLOR ?? .systemBlue)
            cell.contentConfiguration = content
            cell.selectionStyle = row.url == nil ? .none : .default
            return cell
        case .cases:
            let cas = client!.cases![indexPath.row]
            let cell = tableView.dequeueReusableCell(withIdentifier: ClientPortalCell.reuseID, for: indexPath) as! ClientPortalCell
            cell.configure(
                title: cas.reference_id?.isEmpty == false ? cas.reference_id! : CrmText.t("crm_no_reference", "Sin referencia"),
                subtitle: CrmText.date(cas.created_date),
                detail: cas.description ?? "",
                status: CrmText.caseStatus(cas.status))
            cell.accessoryType = .disclosureIndicator
            return cell
        default:
            let appointment = client!.appointments![indexPath.row]
            let cell = tableView.dequeueReusableCell(withIdentifier: ClientPortalCell.reuseID, for: indexPath) as! ClientPortalCell
            cell.configure(
                title: appointment.title ?? "",
                subtitle: CrmText.dateTime(appointment.start_at),
                detail: "",
                status: ClientPortalText.appointmentStatus(appointment.status))
            return cell
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if Section(rawValue: indexPath.section) == .cases, let cas = client?.cases?[indexPath.row] {
            // Case documents, with the "Cliente" share switch.
            let page = LawyerCaseDocumentsPage()
            page.caseId = cas.case_id
            page.reference = cas.reference_id ?? ""
            page.hidesBottomBarWhenPushed = true
            navigationController?.pushViewController(page, animated: true)
            return
        }
        guard Section(rawValue: indexPath.section) == .contact, let url = contactRows[indexPath.row].url else { return }
        UIApplication.shared.open(url)
    }
}
