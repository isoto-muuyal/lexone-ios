//
//  ClientAppointmentsPage.swift
//  LexOne
//
//  Client "Mis citas": upcoming and past appointments with any lawyer.
//  Tap: join link, open the case, or cancel (only future scheduled ones; the lawyer is notified).
//    GET user/appointments
//    PUT user/appointments/{appointment_id}/cancel
//

import UIKit

final class ClientAppointmentsPage: UIViewController {

    private var tableView = UITableView()
    private var emptyLbl = UILabel()
    private var loader = UIActivityIndicatorView()
    private var upcoming: [ClientAppointment] = []
    private var past: [ClientAppointment] = []
    private var isUpdating = false

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        let parts = buildClientPortalList(title: Utility.shared.localized("my_appointments", fallback: "Mis citas"), backAction: #selector(backTapped))
        (tableView, emptyLbl, loader) = parts
        emptyLbl.text = Utility.shared.localized("client_no_appointments", fallback: "Aún no tienes citas. Busca un abogado y agenda desde su disponibilidad.")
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
        BaseAPI().getWebDetails(subURl: CLIENT_APPOINTMENTS_API) { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(ClientAppointmentsResponse.self, from: data)
                    guard response.status_code == 200 else {
                        self.render([])
                        self.showCalendarMessage(response.message)
                        return
                    }
                    self.render(response.appointments ?? [])
                } catch {
                    print("CLIENT APPOINTMENTS decode error: \(error)")
                    self.render([])
                }
            case .failure(let error):
                print("CLIENT APPOINTMENTS request error: \(error)")
                self.render([])
                self.showCalendarMessage(nil)
            }
        }
    }

    private func render(_ appointments: [ClientAppointment]) {
        let now = Date()
        upcoming = appointments.filter { $0.isUpcoming(now: now) }
            .sorted { ($0.startDate ?? .distantFuture) < ($1.startDate ?? .distantFuture) }
        past = appointments.filter { !$0.isUpcoming(now: now) }
            .sorted { ($0.startDate ?? .distantPast) > ($1.startDate ?? .distantPast) }
        tableView.reloadData()
        emptyLbl.isHidden = !(upcoming.isEmpty && past.isEmpty)
    }

    private func item(at indexPath: IndexPath) -> ClientAppointment {
        return indexPath.section == 0 ? upcoming[indexPath.row] : past[indexPath.row]
    }

    private func showActions(for appointment: ClientAppointment, sourceView: UIView) {
        let sheet = UIAlertController(title: appointment.title, message: appointment.lawyer_name, preferredStyle: .actionSheet)
        if appointment.type == "online", appointment.isUpcoming(), let link = appointment.link, let url = URL(string: link) {
            sheet.addAction(UIAlertAction(title: Utility.shared.localized("client_join_meeting", fallback: "Unirse a la reunión"), style: .default) { _ in
                UIApplication.shared.open(url)
            })
        }
        if let caseId = appointment.case_id, !caseId.isEmpty {
            sheet.addAction(UIAlertAction(title: Utility.shared.localized("client_view_case", fallback: "Ver caso"), style: .default) { [weak self] _ in
                let detail = ClientCaseDetailPage()
                detail.caseId = caseId
                detail.hidesBottomBarWhenPushed = true
                self?.navigationController?.pushViewController(detail, animated: true)
            })
        }
        if appointment.canCancel(), let appointmentId = appointment.appointment_id {
            sheet.addAction(UIAlertAction(title: Utility.shared.localized("calendar_cancel_appointment", fallback: "Cancelar cita"), style: .destructive) { [weak self] _ in
                self?.confirmCancel(appointmentId)
            })
        }
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("cancel", fallback: "Cancelar"), style: .cancel))
        sheet.popoverPresentationController?.sourceView = sourceView
        present(sheet, animated: true)
    }

    private func confirmCancel(_ appointmentId: String) {
        let alert = UIAlertController(title: Utility.shared.localized("calendar_cancel_appointment", fallback: "Cancelar cita"),
                                      message: Utility.shared.localized("client_cancel_confirm", fallback: "Se avisará al abogado. ¿Cancelar esta cita?"),
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: Utility.shared.localized("no", fallback: "No"), style: .cancel))
        alert.addAction(UIAlertAction(title: Utility.shared.localized("yes", fallback: "Sí"), style: .destructive) { [weak self] _ in
            self?.cancel(appointmentId)
        })
        present(alert, animated: true)
    }

    private func cancel(_ appointmentId: String) {
        guard !isUpdating else { return }
        isUpdating = true
        BaseAPI().putWebJSON(subURl: "\(CLIENT_APPOINTMENTS_API)/\(appointmentId)/cancel", body: [:]) { [weak self] result in
            guard let self = self else { return }
            self.isUpdating = false
            switch result {
            case .success(let data):
                let response = try? JSONDecoder().decode(CalendarStatusResponse.self, from: data)
                if response?.status_code != 200 { self.showCalendarMessage(response?.message) }
            case .failure(let error):
                print("CLIENT APPOINTMENTS cancel error: \(error)")
                self.showCalendarMessage(nil)
            }
            self.load()
        }
    }
}

extension ClientAppointmentsPage: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return section == 0 ? upcoming.count : past.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        if section == 0 { return upcoming.isEmpty ? nil : Utility.shared.localized("client_upcoming", fallback: "Próximas") }
        return past.isEmpty ? nil : Utility.shared.localized("client_past", fallback: "Anteriores")
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: ClientPortalCell.reuseID, for: indexPath) as! ClientPortalCell
        let appointment = item(at: indexPath)
        let when: String = {
            guard let start = appointment.startDate else { return "" }
            let day = CalendarDates.longTitle(for: CalendarDates.dayKey(start))
            return "\(day) · \(CalendarDates.timeString(start))"
        }()
        let type = appointment.type == "in-person"
            ? Utility.shared.localized("availability_in_person", fallback: "Presencial")
            : Utility.shared.localized("availability_online", fallback: "En línea")
        let place = appointment.type == "in-person" ? (appointment.location ?? "") : ""
        cell.configure(title: when,
                       subtitle: "\(appointment.lawyer_name ?? "") · \(type)",
                       detail: place,
                       status: ClientPortalText.appointmentStatus(appointment.status))
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let cell = tableView.cellForRow(at: indexPath) else { return }
        showActions(for: item(at: indexPath), sourceView: cell)
    }
}
