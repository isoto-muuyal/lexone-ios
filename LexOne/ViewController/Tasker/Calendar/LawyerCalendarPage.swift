//
//  LawyerCalendarPage.swift
//  LexOne
//
//  Lawyer side "Mi calendario": day strip (7 days back, 28 ahead) and the list of
//  appointments for the selected day. Tapping an appointment lets the lawyer mark it
//  completed / no-show or cancel it. The gear button opens LawyerScheduleSettingsPage.
//
//  Backend (web API, commonJwt). See LexOneWeb-API/Endpoints.md "Lawyer calendar".
//    GET tasker/appointments/{tasker_id}?from&to            (ISO dates)
//    PUT tasker/appointments/{appointment_id}               { tasker_id, status }
//    PUT tasker/appointments/{appointment_id}/cancel        { tasker_id }
//    POST tasker/cases  { tasker_id, appointment_id, reference_id, description }
//         ("Crear caso": the client who booked sees it in "Mis casos")
//

import UIKit

final class LawyerCalendarPage: UIViewController {

    private static let DAYS_BACK = 7
    private static let DAYS_AHEAD = 28

    private var tasker_id: String { LocalDefault.shared.userID() ?? "" }
    private var days: [String] = []
    private var appointmentsByDay: [String: [UpcomingActivity]] = [:]
    private var selectedDay: String = CalendarDates.dayKey(Date())
    private var isUpdating = false

    private var headerView = UIView()
    private let dayTitleLbl = UILabel()
    private let emptyLbl = UILabel()
    private let loader = UIActivityIndicatorView(style: .medium)
    private let tableView = UITableView(frame: .zero, style: .plain)

    private lazy var dayCollection: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.itemSize = CalendarDayCell.size
        layout.minimumLineSpacing = 8
        layout.sectionInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        let collection = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collection.backgroundColor = .clear
        collection.showsHorizontalScrollIndicator = false
        collection.register(CalendarDayCell.self, forCellWithReuseIdentifier: CalendarDayCell.reuseID)
        collection.dataSource = self
        collection.delegate = self
        return collection
    }()

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = BACKGROUND_COLOR
        days = CalendarDates.days(count: LawyerCalendarPage.DAYS_BACK + LawyerCalendarPage.DAYS_AHEAD,
                                  startingOffset: -LawyerCalendarPage.DAYS_BACK)
        buildLayout()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        // Reload every time: the schedule screen or a new booking may have changed things.
        loadAppointments()
    }

    // MARK: Layout

    private func buildLayout() {
        let scheduleButton = UIButton(type: .system)
        scheduleButton.setImage(UIImage(systemName: "gearshape"), for: .normal)
        scheduleButton.addTarget(self, action: #selector(scheduleTapped), for: .touchUpInside)
        scheduleButton.accessibilityLabel = Utility.shared.localized("calendar_my_hours", fallback: "Mi horario")
        headerView = addCalendarHeader(title: Utility.shared.localized("my_calendar", fallback: "Mi calendario"),
                                       backAction: #selector(backTapped), rightButton: scheduleButton)

        let hoursButton = UIButton(type: .system)
        hoursButton.setTitle(Utility.shared.localized("calendar_set_hours", fallback: "Configurar mi disponibilidad"), for: .normal)
        hoursButton.titleLabel?.font = subBold
        hoursButton.tintColor = PRIMARY_COLOR
        hoursButton.contentHorizontalAlignment = .leading
        hoursButton.addTarget(self, action: #selector(scheduleTapped), for: .touchUpInside)

        dayTitleLbl.config(color: TEXT_BLACK_COLOR!, font: subBold, align: .left, text: "")
        emptyLbl.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center, text: "")
        emptyLbl.text = Utility.shared.localized("calendar_no_appointments", fallback: "No tienes citas este día.")
        emptyLbl.numberOfLines = 0
        emptyLbl.isHidden = true
        loader.color = TEXT_LITE_COLOR
        loader.hidesWhenStopped = true

        tableView.backgroundColor = .clear
        tableView.separatorColor = LINE_COLOR
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 76
        tableView.tableFooterView = UIView()
        tableView.register(AppointmentCell.self, forCellReuseIdentifier: AppointmentCell.reuseID)

        for subview in [hoursButton, dayCollection, dayTitleLbl, tableView, emptyLbl, loader] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            hoursButton.topAnchor.constraint(equalTo: headerView.bottomAnchor, constant: 10),
            hoursButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            hoursButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            dayCollection.topAnchor.constraint(equalTo: hoursButton.bottomAnchor, constant: 8),
            dayCollection.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dayCollection.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dayCollection.heightAnchor.constraint(equalToConstant: 74),

            dayTitleLbl.topAnchor.constraint(equalTo: dayCollection.bottomAnchor, constant: 12),
            dayTitleLbl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            dayTitleLbl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tableView.topAnchor.constraint(equalTo: dayTitleLbl.bottomAnchor, constant: 6),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            emptyLbl.topAnchor.constraint(equalTo: tableView.topAnchor, constant: 40),
            emptyLbl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            emptyLbl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            loader.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            loader.topAnchor.constraint(equalTo: tableView.topAnchor, constant: 40),
        ])
        dayTitleLbl.text = CalendarDates.longTitle(for: selectedDay)
    }

    // MARK: Data

    private func loadAppointments() {
        guard !tasker_id.isEmpty,
              let first = days.first.flatMap(CalendarDates.date(fromDayKey:)),
              let last = days.last.flatMap(CalendarDates.date(fromDayKey:)),
              let end = Calendar.current.date(byAdding: .day, value: 1, to: last) else { return }
        loader.startAnimating()
        emptyLbl.isHidden = true
        let query = ["from": CalendarDates.isoString(first), "to": CalendarDates.isoString(end)]
        BaseAPI().getWebDetails(subURl: "\(TASKER_APPOINTMENTS_API)/\(tasker_id)", query: query) { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(UpcomingActivitiesResponse.self, from: data)
                    guard response.status_code == 200 else {
                        print("LAWYER CALENDAR status \(response.status_code ?? -1)")
                        self.render([])
                        return
                    }
                    self.render(response.appointments ?? [])
                } catch {
                    print("LAWYER CALENDAR decode error: \(error)")
                    self.render([])
                }
            case .failure(let error):
                print("LAWYER CALENDAR request error: \(error)")
                self.render([])
                self.showCalendarMessage(nil)
            }
        }
    }

    private func render(_ appointments: [UpcomingActivity]) {
        let active = appointments.filter { $0.status != "cancelled" }
        appointmentsByDay = Dictionary(grouping: active) { item in
            CalendarDates.parseISO(item.start_at).map(CalendarDates.dayKey) ?? ""
        }
        dayCollection.reloadData()
        reloadDay()
        if let index = days.firstIndex(of: selectedDay) {
            dayCollection.scrollToItem(at: IndexPath(item: index, section: 0), at: .centeredHorizontally, animated: false)
        }
    }

    private var currentAppointments: [UpcomingActivity] {
        return (appointmentsByDay[selectedDay] ?? []).sorted { ($0.start_at ?? "") < ($1.start_at ?? "") }
    }

    private func reloadDay() {
        dayTitleLbl.text = CalendarDates.longTitle(for: selectedDay)
        tableView.reloadData()
        emptyLbl.isHidden = !currentAppointments.isEmpty || loader.isAnimating
    }

    // MARK: Actions

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func scheduleTapped() {
        let settings = LawyerScheduleSettingsPage()
        settings.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(settings, animated: true)
    }

    private func showActions(for appointment: UpcomingActivity, sourceView: UIView) {
        guard let appointmentId = appointment.appointment_id, !isUpdating else { return }
        let sheet = UIAlertController(title: appointment.title, message: AppointmentCell.detailText(for: appointment), preferredStyle: .actionSheet)
        if appointment.status == "scheduled" || appointment.status == nil {
            sheet.addAction(UIAlertAction(title: Utility.shared.localized("calendar_mark_completed", fallback: "Marcar como realizada"), style: .default) { [weak self] _ in
                self?.update(appointmentId, path: "", body: ["status": "completed"])
            })
            sheet.addAction(UIAlertAction(title: Utility.shared.localized("calendar_mark_no_show", fallback: "El cliente no asistió"), style: .default) { [weak self] _ in
                self?.update(appointmentId, path: "", body: ["status": "no_show"])
            })
            sheet.addAction(UIAlertAction(title: Utility.shared.localized("calendar_cancel_appointment", fallback: "Cancelar cita"), style: .destructive) { [weak self] _ in
                self?.confirmCancel(appointmentId)
            })
        }
        if let clientId = appointment.client_id, !clientId.isEmpty, (appointment.case_id ?? "").isEmpty {
            sheet.addAction(UIAlertAction(title: Utility.shared.localized("calendar_create_case", fallback: "Crear caso"), style: .default) { [weak self] _ in
                self?.promptCreateCase(for: appointment, appointmentId: appointmentId)
            })
        }
        if let phone = appointment.client_phone, !phone.isEmpty,
           let url = URL(string: "tel://\(phone.filter { $0.isNumber || $0 == "+" })") {
            sheet.addAction(UIAlertAction(title: Utility.shared.localized("calendar_call_client", fallback: "Llamar al cliente"), style: .default) { _ in
                UIApplication.shared.open(url)
            })
        }
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("cancel", fallback: "Cancelar"), style: .cancel))
        sheet.popoverPresentationController?.sourceView = sourceView
        present(sheet, animated: true)
    }

    private func confirmCancel(_ appointmentId: String) {
        let alert = UIAlertController(title: Utility.shared.localized("calendar_cancel_appointment", fallback: "Cancelar cita"),
                                      message: Utility.shared.localized("calendar_cancel_confirm", fallback: "Se notificará al cliente. ¿Deseas continuar?"),
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: Utility.shared.localized("no", fallback: "No"), style: .cancel))
        alert.addAction(UIAlertAction(title: Utility.shared.localized("yes", fallback: "Sí"), style: .destructive) { [weak self] _ in
            self?.update(appointmentId, path: "/cancel", body: [:])
        })
        present(alert, animated: true)
    }

    private func promptCreateCase(for appointment: UpcomingActivity, appointmentId: String) {
        let alert = UIAlertController(title: Utility.shared.localized("calendar_create_case", fallback: "Crear caso"),
                                      message: Utility.shared.localized("calendar_create_case_hint", fallback: "El cliente verá el estado y avance del caso (no los documentos) en \"Mis casos\"."),
                                      preferredStyle: .alert)
        let dayPart = CalendarDates.parseISO(appointment.start_at).map(CalendarDates.dayKey)?.replacingOccurrences(of: "-", with: "") ?? ""
        let namePart = (appointment.client_name ?? "").split(separator: " ").first.map { String($0).uppercased() } ?? ""
        alert.addTextField { field in
            field.placeholder = Utility.shared.localized("calendar_case_reference", fallback: "Referencia del caso")
            field.text = "EXP-\(dayPart)-\(namePart)"
        }
        alert.addTextField { field in
            field.placeholder = Utility.shared.localized("calendar_case_description", fallback: "Descripción")
            field.text = appointment.notes
        }
        alert.addAction(UIAlertAction(title: Utility.shared.localized("cancel", fallback: "Cancelar"), style: .cancel))
        alert.addAction(UIAlertAction(title: Utility.shared.localized("calendar_create_case", fallback: "Crear caso"), style: .default) { [weak self, weak alert] _ in
            let reference = alert?.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let description = alert?.textFields?.last?.text ?? ""
            guard !reference.isEmpty else {
                self?.showCalendarMessage(Utility.shared.localized("calendar_case_reference_required", fallback: "Escribe una referencia para el caso"))
                return
            }
            self?.createCase(appointmentId: appointmentId, reference: reference, description: description)
        })
        present(alert, animated: true)
    }

    private func createCase(appointmentId: String, reference: String, description: String) {
        isUpdating = true
        let body: [String: Any] = ["tasker_id": tasker_id, "appointment_id": appointmentId, "reference_id": reference, "description": description]
        BaseAPI().postWebJSON(subURl: TASKER_CASES_API, body: body) { [weak self] result in
            guard let self = self else { return }
            self.isUpdating = false
            switch result {
            case .success(let data):
                let response = try? JSONDecoder().decode(CalendarStatusResponse.self, from: data)
                self.showCalendarMessage(response?.status_code == 200
                    ? Utility.shared.localized("calendar_case_created", fallback: "Caso creado. El cliente ya puede verlo en \"Mis casos\".")
                    : response?.message)
            case .failure(let error):
                print("LAWYER CALENDAR create case error: \(error)")
                self.showCalendarMessage(nil)
            }
            self.loadAppointments()
        }
    }

    private func update(_ appointmentId: String, path: String, body: [String: Any]) {
        var payload = body
        payload["tasker_id"] = tasker_id
        isUpdating = true
        BaseAPI().putWebJSON(subURl: "\(TASKER_APPOINTMENTS_API)/\(appointmentId)\(path)", body: payload) { [weak self] result in
            guard let self = self else { return }
            self.isUpdating = false
            switch result {
            case .success(let data):
                let response = try? JSONDecoder().decode(CalendarStatusResponse.self, from: data)
                if response?.status_code != 200 {
                    self.showCalendarMessage(response?.message)
                }
            case .failure(let error):
                print("LAWYER CALENDAR update error: \(error)")
                self.showCalendarMessage(nil)
            }
            self.loadAppointments()
        }
    }
}

struct CalendarStatusResponse: Decodable {
    let status_code: Int?
    let message: String?
}

// MARK: - Day strip

extension LawyerCalendarPage: UICollectionViewDataSource, UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return days.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: CalendarDayCell.reuseID, for: indexPath) as! CalendarDayCell
        let day = days[indexPath.item]
        let hasAppointments = !(appointmentsByDay[day] ?? []).isEmpty
        cell.configure(labels: CalendarDates.dayLabels(for: day), selected: day == selectedDay,
                       emphasized: true, marker: hasAppointments ? PRIMARY_COLOR : nil)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        selectedDay = days[indexPath.item]
        dayCollection.reloadData()
        reloadDay()
    }
}

// MARK: - Appointment list

extension LawyerCalendarPage: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return currentAppointments.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: AppointmentCell.reuseID, for: indexPath) as! AppointmentCell
        cell.configure(currentAppointments[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let cell = tableView.cellForRow(at: indexPath) else { return }
        showActions(for: currentAppointments[indexPath.row], sourceView: cell)
    }
}

private final class AppointmentCell: UITableViewCell {
    static let reuseID = "LawyerAppointmentCell"

    private let timeLbl = UILabel()
    private let titleLbl = UILabel()
    private let detailLbl = UILabel()
    private let statusLbl = UILabel()
    private let bar = UIView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .default
        bar.layer.cornerRadius = 2
        timeLbl.config(color: TEXT_BLACK_COLOR!, font: subBold, align: .left, text: "")
        titleLbl.config(color: TEXT_BLACK_COLOR!, font: subReg, align: .left, text: "")
        detailLbl.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .left, text: "")
        detailLbl.numberOfLines = 2
        statusLbl.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .right, text: "")

        let textStack = UIStackView(arrangedSubviews: [timeLbl, titleLbl, detailLbl])
        textStack.axis = .vertical
        textStack.spacing = 2
        for subview in [bar, textStack, statusLbl] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(subview)
        }
        statusLbl.setContentCompressionResistancePriority(.required, for: .horizontal)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            bar.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            bar.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10),
            bar.widthAnchor.constraint(equalToConstant: 4),
            textStack.leadingAnchor.constraint(equalTo: bar.trailingAnchor, constant: 12),
            textStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            textStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10),
            textStack.trailingAnchor.constraint(lessThanOrEqualTo: statusLbl.leadingAnchor, constant: -8),
            statusLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            statusLbl.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(_ appointment: UpcomingActivity) {
        let start = CalendarDates.parseISO(appointment.start_at)
        let end = CalendarDates.parseISO(appointment.end_at)
        timeLbl.text = [start, end].compactMap { $0 }.map(CalendarDates.timeString).joined(separator: " - ")
        let client = (appointment.client_name ?? "").isEmpty ? "" : " · \(appointment.client_name!)"
        titleLbl.text = "\(appointment.title ?? "")\(client)"
        detailLbl.text = AppointmentCell.detailText(for: appointment)
        let status = AppointmentCell.statusInfo(appointment.status)
        statusLbl.text = status.text
        statusLbl.textColor = status.color
        bar.backgroundColor = status.color
    }

    static func detailText(for appointment: UpcomingActivity) -> String {
        let type = appointment.type == "in-person"
            ? Utility.shared.localized("availability_in_person", fallback: "Presencial")
            : Utility.shared.localized("availability_online", fallback: "En línea")
        let extra = [appointment.location, appointment.link, appointment.client_phone]
            .compactMap { $0 }
            .first { !$0.isEmpty }
        return [type, extra].compactMap { $0 }.joined(separator: " · ")
    }

    static func statusInfo(_ status: String?) -> (text: String, color: UIColor) {
        switch status {
        case "completed":
            return (Utility.shared.localized("calendar_status_completed", fallback: "Realizada"), .systemGreen)
        case "no_show":
            return (Utility.shared.localized("calendar_status_no_show", fallback: "No asistió"), .systemOrange)
        default:
            return (Utility.shared.localized("calendar_status_scheduled", fallback: "Agendada"), PRIMARY_COLOR!)
        }
    }
}
