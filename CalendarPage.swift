//
//  CalendarPage.swift
//  LexOne
//
//  MobileBacklog §3 — Tasker "Calendar" module (agenda view for appointments)
//  ios-pending → ios-done
//  Copyright © 2024 LexOne. All rights reserved.
//

import UIKit

// ─────────────────────────────────────────────
// MARK: - Models
// ─────────────────────────────────────────────

struct LexAppointment: Decodable {
    let appointment_id: String
    let title:          String?
    let client_name:    String?
    let date:           String         // ISO-8601 UTC
    let duration_min:   Int?
    let type:           String?        // "online" | "in_person"
    let status:         String?        // "scheduled" | "completed" | "cancelled"
    let notes:          String?
}

struct AppointmentsResponse: Decodable {
    let status_code:   Int
    let appointments:  [LexAppointment]?
    let message:       String?
}

// ─────────────────────────────────────────────
// MARK: - CalendarPage  (agenda view)
// ─────────────────────────────────────────────

class CalendarPage: UIViewController, UITableViewDataSource, UITableViewDelegate {

    // MARK: UI
    private let navigationView = UIView()
    private let titleLabel     = UILabel()
    private let segmentControl = UISegmentedControl(items: ["Upcoming", "Past"])
    private let tableView      = UITableView()
    private let emptyLabel     = UILabel()

    // MARK: Data
    private var allAppointments:  [LexAppointment] = []
    private var shown:            [LexAppointment] = []
    private var selectedSegment   = 0               // 0 = upcoming, 1 = past

    // MARK: Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        fetchAppointments()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateTheme()
        navigationController?.navigationBar.isHidden = true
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

        titleLabel.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "calendar")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        navigationView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: navigationView.centerXAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: navigationView.bottomAnchor, constant: -12)
        ])

        // Segment
        segmentControl.selectedSegmentIndex = 0
        segmentControl.selectedSegmentTintColor = PRIMARY_COLOR
        segmentControl.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        segmentControl.setTitleTextAttributes([.foregroundColor: TEXT_BLACK_COLOR ?? .label], for: .normal)
        segmentControl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        segmentControl.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(segmentControl)
        NSLayoutConstraint.activate([
            segmentControl.topAnchor.constraint(equalTo: navigationView.bottomAnchor, constant: 12),
            segmentControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            segmentControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            segmentControl.heightAnchor.constraint(equalToConstant: 36)
        ])

        // Table
        tableView.dataSource = self
        tableView.delegate   = self
        tableView.register(AppointmentCell.self, forCellReuseIdentifier: AppointmentCell.reuseID)
        tableView.backgroundColor = BACKGROUND_COLOR
        tableView.separatorInset  = UIEdgeInsets(top: 0, left: 76, bottom: 0, right: 0)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: segmentControl.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Empty state
        emptyLabel.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center,
                          text: "no_appointments_found")
        emptyLabel.isHidden = true
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyLabel)
        NSLayoutConstraint.activate([
            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        addLoader()
    }

    // MARK: Fetch
    // Uses getRawData (not the legacy getDetails) so JSONDecoder receives
    // the original UTF-8 bytes — avoids NSCocoaErrorDomain 3840.
    private func fetchAppointments() {
        guard let taskerID = LocalDefault.shared.userID() else { return }
        startLoading()
        BaseAPI().getRawData(subURl: "\(TASKER_APPOINTMENTS_API)/\(taskerID)") { [weak self] data in
            guard let self = self else { return }
            DispatchQueue.main.async { self.stopLoading() }
            guard
                let data   = data,
                let result = try? JSONDecoder().decode(AppointmentsResponse.self, from: data),
                result.status_code == 200,
                let list = result.appointments
            else {
                DispatchQueue.main.async { self.emptyLabel.isHidden = false }
                return
            }
            self.allAppointments = list.sorted { $0.date < $1.date }
            DispatchQueue.main.async { self.applyFilter() }
        } onFailure: { [weak self] _ in
            DispatchQueue.main.async { self?.emptyLabel.isHidden = false }
        }
    }

    // MARK: Filter
    private func applyFilter() {
        let now = Date()
        if selectedSegment == 0 {
            // Upcoming: scheduled status, date in future
            shown = allAppointments.filter { apt in
                let ts = Utility.shared.getTimeFromUTC(apt.date)
                return Date(timeIntervalSince1970: ts) >= now &&
                       apt.status != "cancelled"
            }
        } else {
            // Past: completed or date already passed
            shown = allAppointments.filter { apt in
                let ts = Utility.shared.getTimeFromUTC(apt.date)
                return Date(timeIntervalSince1970: ts) < now ||
                       apt.status == "completed" ||
                       apt.status == "cancelled"
            }
        }
        emptyLabel.isHidden = !shown.isEmpty
        tableView.reloadData()
    }

    @objc private func segmentChanged(_ sender: UISegmentedControl) {
        selectedSegment = sender.selectedSegmentIndex
        applyFilter()
    }

    // MARK: TableView — section headers (date grouping)
    private func sectionDates() -> [String] {
        var seen = [String]()
        for apt in shown {
            let day = Utility.shared.toLocal(dateStr: apt.date, format: "EEEE, d MMM yyyy") ?? apt.date
            if !seen.contains(day) { seen.append(day) }
        }
        return seen
    }

    private func appointments(for section: Int) -> [LexAppointment] {
        let days = sectionDates()
        guard section < days.count else { return [] }
        let day = days[section]
        return shown.filter {
            (Utility.shared.toLocal(dateStr: $0.date, format: "EEEE, d MMM yyyy") ?? $0.date) == day
        }
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        sectionDates().count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sectionDates()[safe: section]
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        appointments(for: section).count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: AppointmentCell.reuseID,
                                                  for: indexPath) as! AppointmentCell
        let apt = appointments(for: indexPath.section)[indexPath.row]
        cell.configure(with: apt)
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 80 }

    @objc private func backTapped() { navigationController?.popViewController(animated: true) }
}

// ─────────────────────────────────────────────
// MARK: - AppointmentCell
// ─────────────────────────────────────────────

private class AppointmentCell: UITableViewCell {
    static let reuseID = "AppointmentCell"

    private let timeBlock  = UIView()
    private let timeLbl    = UILabel()
    private let amPmLbl    = UILabel()
    private let titleLbl   = UILabel()
    private let clientLbl  = UILabel()
    private let typeBadge  = UILabel()
    private let durationLbl = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = BACKGROUND_COLOR
        selectionStyle  = .none

        // Time block (left column)
        timeBlock.backgroundColor = PRIMARY_COLOR?.withAlphaComponent(0.08)
        timeBlock.layer.cornerRadius = 8
        timeBlock.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(timeBlock)
        NSLayoutConstraint.activate([
            timeBlock.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            timeBlock.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            timeBlock.widthAnchor.constraint(equalToConstant: 50),
            timeBlock.heightAnchor.constraint(equalToConstant: 50)
        ])

        timeLbl.font = headBold; timeLbl.textColor = PRIMARY_COLOR; timeLbl.textAlignment = .center
        amPmLbl.font = UIFont(name: APP_FONT_REGULAR, size: 10)
        amPmLbl.textColor = PRIMARY_COLOR; amPmLbl.textAlignment = .center

        [timeLbl, amPmLbl].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            timeBlock.addSubview($0)
        }
        NSLayoutConstraint.activate([
            timeLbl.topAnchor.constraint(equalTo: timeBlock.topAnchor, constant: 8),
            timeLbl.centerXAnchor.constraint(equalTo: timeBlock.centerXAnchor),
            amPmLbl.topAnchor.constraint(equalTo: timeLbl.bottomAnchor, constant: 1),
            amPmLbl.centerXAnchor.constraint(equalTo: timeBlock.centerXAnchor)
        ])

        // Content (right column)
        titleLbl.font   = subBold;  titleLbl.textColor = TEXT_BLACK_COLOR
        clientLbl.font  = smallReg; clientLbl.textColor = TEXT_LITE_COLOR
        durationLbl.font = UIFont(name: APP_FONT_REGULAR, size: 11); durationLbl.textColor = TEXT_LITE_COLOR

        typeBadge.font = UIFont(name: APP_FONT_SEMIBOLD, size: 10)
        typeBadge.textColor = TEXT_WHITE_COLOR
        typeBadge.backgroundColor = SECONDARY_COLOR
        typeBadge.layer.cornerRadius = 7
        typeBadge.clipsToBounds = true
        typeBadge.textAlignment = .center

        [titleLbl, clientLbl, durationLbl, typeBadge].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }

        NSLayoutConstraint.activate([
            titleLbl.leadingAnchor.constraint(equalTo: timeBlock.trailingAnchor, constant: 12),
            titleLbl.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            titleLbl.trailingAnchor.constraint(equalTo: typeBadge.leadingAnchor, constant: -8),
            clientLbl.leadingAnchor.constraint(equalTo: titleLbl.leadingAnchor),
            clientLbl.topAnchor.constraint(equalTo: titleLbl.bottomAnchor, constant: 2),
            durationLbl.leadingAnchor.constraint(equalTo: titleLbl.leadingAnchor),
            durationLbl.topAnchor.constraint(equalTo: clientLbl.bottomAnchor, constant: 2),
            typeBadge.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            typeBadge.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            typeBadge.widthAnchor.constraint(greaterThanOrEqualToConstant: 60),
            typeBadge.heightAnchor.constraint(equalToConstant: 20)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with apt: LexAppointment) {
        timeLbl.text  = Utility.shared.toLocal(dateStr: apt.date, format: "h:mm") ?? ""
        amPmLbl.text  = Utility.shared.toLocal(dateStr: apt.date, format: "a") ?? ""
        titleLbl.text = apt.title ?? (Utility.shared.Json().value(forKey: "appointment") as? String ?? "Appointment")
        clientLbl.text = apt.client_name ?? ""
        durationLbl.text = apt.duration_min.map { "⏱ \($0) min" }
        typeBadge.text = "  \((apt.type ?? "online").capitalized)  "
        typeBadge.backgroundColor = apt.type == "in_person" ? PRIMARY_DARK_COLOR : SECONDARY_COLOR

        // Dim cancelled
        let isCancelled = apt.status == "cancelled"
        contentView.alpha = isCancelled ? 0.45 : 1.0
    }
}

// ─────────────────────────────────────────────
// MARK: - Safe subscript helper
// ─────────────────────────────────────────────

private extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
