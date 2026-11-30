//
//  ClientPortalModels.swift
//  LexOne
//
//  Client portal ("Mis citas", "Mis casos"). Web API, client JWT.
//  See LexOneWeb-API/Endpoints.md "Client portal (Mis citas / Mis casos)".
//

import UIKit

struct ClientAppointment: Decodable {
    let appointment_id: String?
    let tasker_id: String?
    let lawyer_name: String?
    let title: String?
    let start_at: String?
    let end_at: String?
    let type: String?
    let link: String?
    let location: String?
    let notes: String?
    let status: String?
    let case_id: String?

    var startDate: Date? { CalendarDates.parseISO(start_at) }
    var endDate: Date? { CalendarDates.parseISO(end_at) ?? startDate }

    /// Upcoming = scheduled and not finished yet.
    func isUpcoming(now: Date = Date()) -> Bool {
        guard status == "scheduled", let end = endDate else { return false }
        return end >= now
    }

    /// The client may cancel only a scheduled appointment that has not started.
    func canCancel(now: Date = Date()) -> Bool {
        guard status == "scheduled", let start = startDate else { return false }
        return start > now
    }
}

struct ClientAppointmentsResponse: Decodable {
    let status_code: Int?
    let message: String?
    let appointments: [ClientAppointment]?
}

struct ClientCaseActivity: Decodable {
    let activity_id: String?
    let description: String?
    let date: String?
    let status: String?
}

struct ClientCase: Decodable {
    let case_id: String?
    let tasker_id: String?
    let lawyer_name: String?
    let reference_id: String?
    let description: String?
    let status: String?
    let created_date: String?
    let activities: [ClientCaseActivity]?
}

struct ClientCasesResponse: Decodable {
    let status_code: Int?
    let message: String?
    let cases: [ClientCase]?
}

struct ClientCaseResponse: Decodable {
    let status_code: Int?
    let message: String?
    let `case`: ClientCase?
}

enum ClientPortalText {
    static func caseStatus(_ status: String?) -> (text: String, color: UIColor) {
        switch status {
        case "settled":
            return (Utility.shared.localized("client_case_status_settled", fallback: "Resuelto por convenio"), .systemGreen)
        case "completed":
            return (Utility.shared.localized("client_case_status_completed", fallback: "Concluido"), .systemGreen)
        case "pending":
            return (Utility.shared.localized("client_case_status_pending", fallback: "Pendiente"), .systemOrange)
        case "accepted":
            return (Utility.shared.localized("client_case_status_accepted", fallback: "Aceptado"), PRIMARY_COLOR!)
        default:
            return (Utility.shared.localized("client_case_status_started", fallback: "Abierto"), PRIMARY_COLOR!)
        }
    }

    static func activityStatus(_ status: String?) -> (text: String, color: UIColor) {
        switch status {
        case "completada":
            return (Utility.shared.localized("client_activity_done", fallback: "Completada"), .systemGreen)
        case "pausada":
            return (Utility.shared.localized("client_activity_paused", fallback: "Pausada"), .systemOrange)
        default:
            return (Utility.shared.localized("client_activity_in_progress", fallback: "En progreso"), PRIMARY_COLOR!)
        }
    }

    static func appointmentStatus(_ status: String?) -> (text: String, color: UIColor) {
        switch status {
        case "completed":
            return (Utility.shared.localized("calendar_status_completed", fallback: "Realizada"), .systemGreen)
        case "no_show":
            return (Utility.shared.localized("calendar_status_no_show", fallback: "No asistió"), .systemOrange)
        case "cancelled":
            return (Utility.shared.localized("calendar_status_cancelled", fallback: "Cancelada"), TEXT_LITE_COLOR!)
        default:
            return (Utility.shared.localized("calendar_status_scheduled", fallback: "Agendada"), PRIMARY_COLOR!)
        }
    }
}

/// Two-line row with a colored status on the right; shared by the client screens.
final class ClientPortalCell: UITableViewCell {
    static let reuseID = "ClientPortalCell"

    private let titleLbl = UILabel()
    private let subtitleLbl = UILabel()
    private let detailLbl = UILabel()
    private let statusLbl = UILabel()
    private let bar = UIView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        bar.layer.cornerRadius = 2
        titleLbl.config(color: TEXT_BLACK_COLOR!, font: subBold, align: .left, text: "")
        subtitleLbl.config(color: TEXT_BLACK_COLOR!, font: subReg, align: .left, text: "")
        detailLbl.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .left, text: "")
        titleLbl.numberOfLines = 2
        detailLbl.numberOfLines = 3
        statusLbl.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .right, text: "")
        let stack = UIStackView(arrangedSubviews: [titleLbl, subtitleLbl, detailLbl])
        stack.axis = .vertical
        stack.spacing = 2
        for subview in [bar, stack, statusLbl] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(subview)
        }
        statusLbl.setContentCompressionResistancePriority(.required, for: .horizontal)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            bar.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            bar.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10),
            bar.widthAnchor.constraint(equalToConstant: 4),
            stack.leadingAnchor.constraint(equalTo: bar.trailingAnchor, constant: 12),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: statusLbl.leadingAnchor, constant: -8),
            statusLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            statusLbl.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(title: String, subtitle: String, detail: String, status: (text: String, color: UIColor)) {
        titleLbl.text = title
        subtitleLbl.text = subtitle
        subtitleLbl.isHidden = subtitle.isEmpty
        detailLbl.text = detail
        detailLbl.isHidden = detail.isEmpty
        statusLbl.text = status.text
        statusLbl.textColor = status.color
        bar.backgroundColor = status.color
    }
}

extension UIViewController {
    /// Table + empty label + loader under a calendar-style header. Returns (table, empty label, loader).
    func buildClientPortalList(title: String, backAction: Selector) -> (UITableView, UILabel, UIActivityIndicatorView) {
        view.backgroundColor = BACKGROUND_COLOR
        let header = addCalendarHeader(title: title, backAction: backAction)
        let table = UITableView(frame: .zero, style: .grouped)
        table.backgroundColor = .clear
        table.rowHeight = UITableView.automaticDimension
        table.estimatedRowHeight = 80
        table.register(ClientPortalCell.self, forCellReuseIdentifier: ClientPortalCell.reuseID)
        let empty = UILabel()
        empty.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center, text: "")
        empty.numberOfLines = 0
        empty.isHidden = true
        let loader = UIActivityIndicatorView(style: .medium)
        loader.hidesWhenStopped = true
        for subview in [table, empty, loader] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            table.topAnchor.constraint(equalTo: header.bottomAnchor),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            empty.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            empty.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            empty.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            loader.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
        return (table, empty, loader)
    }
}
