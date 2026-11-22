//
//  LexCalendarViewController.swift
//  LexOne
//
//  Backlog §3 — Tasker "Calendar" module — agenda view for appointments.
//  Backlog §9 — Calendar redesign — month-grid with green dots, day expansion,
//               appointment detail sheet, "Editar Disponibilidad" button.
//  iOS COMPLETED
//  Copyright © 2024 LexOne. All rights reserved.
//

import UIKit

class LexCalendarViewController: UIViewController {

    // MARK: - State
    private var appointments: [LexAppointment] = []
    private var appointmentsByDate: [String: [LexAppointment]] = [:]
    private var selectedDateStr: String?
    private var currentMonth: Date = Date()
    private let cal = Calendar.current
    private let api = LexAPIService()

    // MARK: - UI

    // Month nav
    private let monthLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 17, weight: .bold)
        lbl.textAlignment = .center
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()
    private let prevBtn: UIButton = {
        let btn = UIButton(type: .system)
        btn.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()
    private let nextBtn: UIButton = {
        let btn = UIButton(type: .system)
        btn.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    // Week-day header
    private let weekHeaderStack: UIStackView = {
        let sv = UIStackView()
        sv.axis = .horizontal
        sv.distribution = .fillEqually
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()

    // Grid collection
    private lazy var gridCollection: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 0
        layout.minimumLineSpacing = 0
        let cv = UICollectionView(frame: .zero, collectionViewLayout: layout)
        cv.register(DayCell.self, forCellWithReuseIdentifier: DayCell.reuseID)
        cv.backgroundColor = .clear
        cv.isScrollEnabled = false
        cv.translatesAutoresizingMaskIntoConstraints = false
        return cv
    }()
    private var gridHeightConstraint: NSLayoutConstraint?

    // Appointment list below grid
    private let apptTableView: UITableView = {
        let tv = UITableView()
        tv.register(AppointmentCell.self, forCellReuseIdentifier: AppointmentCell.reuseID)
        tv.separatorStyle = .none
        tv.backgroundColor = BACKGROUND_COLOR
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    private let editAvailBtn: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("Editar Disponibilidad", for: .normal)
        btn.backgroundColor = PRIMARY_COLOR
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        btn.layer.cornerRadius = 10
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        return btn
    }()

    // Grid days data: (dayNumber or 0 for empty, dateStr)
    private var gridDays: [(day: Int, dateStr: String)] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Calendario"
        view.backgroundColor = BACKGROUND_COLOR
        setupLayout()
        gridCollection.dataSource = self
        gridCollection.delegate = self
        apptTableView.dataSource = self
        apptTableView.delegate = self
        prevBtn.addTarget(self, action: #selector(prevMonth), for: .touchUpInside)
        nextBtn.addTarget(self, action: #selector(nextMonth), for: .touchUpInside)
        editAvailBtn.addTarget(self, action: #selector(editAvailTapped), for: .touchUpInside)
        buildWeekHeader()
        reloadMonth()
        fetchAppointments()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: true)
    }

    // MARK: - Layout

    private func setupLayout() {
        let navRow = UIStackView(arrangedSubviews: [prevBtn, monthLabel, nextBtn])
        navRow.axis = .horizontal
        navRow.spacing = 12
        navRow.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(navRow)
        view.addSubview(weekHeaderStack)
        view.addSubview(gridCollection)
        view.addSubview(apptTableView)
        view.addSubview(editAvailBtn)

        let gc = gridCollection.heightAnchor.constraint(equalToConstant: 260)
        gc.isActive = true
        gridHeightConstraint = gc

        NSLayoutConstraint.activate([
            navRow.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            navRow.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            navRow.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            weekHeaderStack.topAnchor.constraint(equalTo: navRow.bottomAnchor, constant: 12),
            weekHeaderStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            weekHeaderStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            weekHeaderStack.heightAnchor.constraint(equalToConstant: 28),

            gridCollection.topAnchor.constraint(equalTo: weekHeaderStack.bottomAnchor, constant: 4),
            gridCollection.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            gridCollection.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),

            editAvailBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            editAvailBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            editAvailBtn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            apptTableView.topAnchor.constraint(equalTo: gridCollection.bottomAnchor, constant: 8),
            apptTableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            apptTableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            apptTableView.bottomAnchor.constraint(equalTo: editAvailBtn.topAnchor, constant: -8),
        ])
    }

    private func buildWeekHeader() {
        weekHeaderStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let days = ["Lu", "Ma", "Mi", "Ju", "Vi", "Sa", "Do"]
        for d in days {
            let lbl = UILabel()
            lbl.text = d
            lbl.textAlignment = .center
            lbl.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
            lbl.textColor = .secondaryLabel
            weekHeaderStack.addArrangedSubview(lbl)
        }
    }

    // MARK: - Month logic

    private func reloadMonth() {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        monthLabel.text = formatter.string(from: currentMonth)

        // Days in month + leading empties (Mon-start)
        var comps = cal.dateComponents([.year, .month], from: currentMonth)
        comps.day = 1
        let firstDay = cal.date(from: comps)!
        let weekday = cal.component(.weekday, from: firstDay) // 1=Sun
        // Convert to Mon-start: Mon=0…Sun=6
        let leadingEmpties = (weekday + 5) % 7
        let daysInMonth = cal.range(of: .day, in: .month, for: currentMonth)!.count

        gridDays = []
        for _ in 0..<leadingEmpties { gridDays.append((0, "")) }
        let yy = cal.component(.year, from: currentMonth)
        let mm = cal.component(.month, from: currentMonth)
        for d in 1...daysInMonth {
            let dateStr = String(format: "%04d-%02d-%02d", yy, mm, d)
            gridDays.append((d, dateStr))
        }

        // Adjust grid height to fit rows
        let rows = Int(ceil(Double(gridDays.count) / 7.0))
        gridHeightConstraint?.constant = CGFloat(rows * 44)
        gridCollection.reloadData()
    }

    // MARK: - Fetch

    private func fetchAppointments() {
        guard let taskerID = LocalDefault.shared.userID() else { return }
        api.getAppointments(taskerID: taskerID) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let appts):
                    self?.appointments = appts
                    self?.buildDateMap()
                    self?.gridCollection.reloadData()
                    self?.refreshApptList()
                case .failure:
                    break
                }
            }
        }
    }

    private func buildDateMap() {
        appointmentsByDate = [:]
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let dayFmt = DateFormatter()
        dayFmt.dateFormat = "yyyy-MM-dd"
        for appt in appointments {
            if let date = df.date(from: appt.start_at) {
                let key = dayFmt.string(from: date)
                appointmentsByDate[key, default: []].append(appt)
            }
        }
    }

    private func refreshApptList() {
        apptTableView.reloadData()
    }

    // MARK: - Actions

    @objc private func prevMonth() {
        currentMonth = cal.date(byAdding: .month, value: -1, to: currentMonth)!
        reloadMonth()
    }

    @objc private func nextMonth() {
        currentMonth = cal.date(byAdding: .month, value: 1, to: currentMonth)!
        reloadMonth()
    }

    @objc private func editAvailTapped() {
        let vc = AvailabilityViewController()
        navigationController?.pushViewController(vc, animated: true)
    }
}

// MARK: - Grid CollectionView

extension LexCalendarViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        gridDays.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: DayCell.reuseID, for: indexPath) as! DayCell
        let item = gridDays[indexPath.item]
        let hasAppt = !item.dateStr.isEmpty && (appointmentsByDate[item.dateStr]?.isEmpty == false)
        let isSelected = item.dateStr == selectedDateStr
        let isToday: Bool = {
            guard item.day > 0 else { return false }
            let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
            return item.dateStr == df.string(from: Date())
        }()
        cell.configure(day: item.day, hasAppointment: hasAppt, isSelected: isSelected, isToday: isToday)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let w = (collectionView.bounds.width) / 7
        return CGSize(width: w, height: 44)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let item = gridDays[indexPath.item]
        guard item.day > 0 else { return }
        selectedDateStr = item.dateStr
        collectionView.reloadData()
        refreshApptList()
    }
}

// MARK: - Appointment TableView

extension LexCalendarViewController: UITableViewDataSource, UITableViewDelegate {

    private var displayedAppointments: [LexAppointment] {
        guard let key = selectedDateStr else { return [] }
        return appointmentsByDate[key] ?? []
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        displayedAppointments.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: AppointmentCell.reuseID, for: indexPath) as! AppointmentCell
        cell.configure(with: displayedAppointments[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 72 }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let appt = displayedAppointments[indexPath.row]
        showAppointmentDetail(appt)
    }

    private func showAppointmentDetail(_ appt: LexAppointment) {
        let vc = AppointmentDetailViewController(appointment: appt)
        let nav = UINavigationController(rootViewController: vc)
        nav.modalPresentationStyle = .pageSheet
        if let sheet = nav.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
        }
        present(nav, animated: true)
    }
}

// MARK: - DayCell

private final class DayCell: UICollectionViewCell {
    static let reuseID = "DayCell"

    private let dayLabel: UILabel = {
        let lbl = UILabel()
        lbl.textAlignment = .center
        lbl.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let dotView: UIView = {
        let v = UIView()
        v.backgroundColor = .systemGreen
        v.layer.cornerRadius = 3
        v.isHidden = true
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let circleView: UIView = {
        let v = UIView()
        v.layer.cornerRadius = 16
        v.isHidden = true
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.addSubview(circleView)
        contentView.addSubview(dayLabel)
        contentView.addSubview(dotView)

        NSLayoutConstraint.activate([
            circleView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            circleView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor, constant: -4),
            circleView.widthAnchor.constraint(equalToConstant: 32),
            circleView.heightAnchor.constraint(equalToConstant: 32),

            dayLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            dayLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor, constant: -4),

            dotView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            dotView.topAnchor.constraint(equalTo: dayLabel.bottomAnchor, constant: 2),
            dotView.widthAnchor.constraint(equalToConstant: 6),
            dotView.heightAnchor.constraint(equalToConstant: 6),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(day: Int, hasAppointment: Bool, isSelected: Bool, isToday: Bool) {
        dayLabel.text = day > 0 ? "\(day)" : ""
        dotView.isHidden = !hasAppointment || day == 0
        circleView.isHidden = !(isSelected || isToday) || day == 0

        if isSelected {
            circleView.backgroundColor = PRIMARY_COLOR?.withAlphaComponent(0.85)
            dayLabel.textColor = .white
        } else if isToday {
            circleView.backgroundColor = .systemGray4
            dayLabel.textColor = .label
        } else {
            dayLabel.textColor = day > 0 ? .label : .clear
        }
        circleView.isHidden = circleView.backgroundColor == nil || day == 0
    }
}

// MARK: - AppointmentCell

final class AppointmentCell: UITableViewCell {
    static let reuseID = "AppointmentCell"

    private let timeLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
        lbl.textColor = PRIMARY_COLOR
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.widthAnchor.constraint(equalToConstant: 56).isActive = true
        return lbl
    }()

    private let titleLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let clientLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 12)
        lbl.textColor = .secondaryLabel
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let typeBadge: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 10, weight: .semibold)
        lbl.textColor = .white
        lbl.textAlignment = .center
        lbl.layer.cornerRadius = 6
        lbl.clipsToBounds = true
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = BACKGROUND_COLOR
        selectionStyle = .none

        let card = UIView()
        card.backgroundColor = .secondarySystemBackground
        card.layer.cornerRadius = 10
        card.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(card)

        let textStack = UIStackView(arrangedSubviews: [titleLabel, clientLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.translatesAutoresizingMaskIntoConstraints = false

        card.addSubview(timeLabel)
        card.addSubview(textStack)
        card.addSubview(typeBadge)

        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),

            timeLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            timeLabel.centerYAnchor.constraint(equalTo: card.centerYAnchor),

            textStack.leadingAnchor.constraint(equalTo: timeLabel.trailingAnchor, constant: 8),
            textStack.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            textStack.trailingAnchor.constraint(equalTo: typeBadge.leadingAnchor, constant: -8),

            typeBadge.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
            typeBadge.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            typeBadge.widthAnchor.constraint(greaterThanOrEqualToConstant: 60),
            typeBadge.heightAnchor.constraint(equalToConstant: 20),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with appt: LexAppointment) {
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = df.date(from: appt.start_at) {
            let timeFmt = DateFormatter()
            timeFmt.dateFormat = "HH:mm"
            timeLabel.text = timeFmt.string(from: date)
        } else {
            timeLabel.text = "—"
        }
        titleLabel.text = appt.title ?? "Cita"
        clientLabel.text = appt.client_name ?? ""
        let isOnline = appt.type == "online"
        typeBadge.text = "  \(isOnline ? "Online" : "Presencial")  "
        typeBadge.backgroundColor = isOnline ? .systemBlue : .systemGreen
    }
}

// MARK: - AppointmentDetailViewController

class AppointmentDetailViewController: UIViewController {

    private let appointment: LexAppointment

    init(appointment: LexAppointment) {
        self.appointment = appointment
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = appointment.title ?? "Cita"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .close,
                                                             target: self, action: #selector(closeTapped))
        buildUI()
    }

    private func buildUI() {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
        ])

        func row(_ icon: String, _ text: String) -> UIView {
            let s = UIStackView()
            s.axis = .horizontal; s.spacing = 10; s.alignment = .top
            let img = UIImageView(image: UIImage(systemName: icon))
            img.tintColor = PRIMARY_COLOR
            img.translatesAutoresizingMaskIntoConstraints = false
            img.widthAnchor.constraint(equalToConstant: 20).isActive = true
            let lbl = UILabel(); lbl.text = text; lbl.font = UIFont.systemFont(ofSize: 14)
            lbl.numberOfLines = 0
            s.addArrangedSubview(img); s.addArrangedSubview(lbl)
            return s
        }

        let df = ISO8601DateFormatter()
        df.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let displayFmt = DateFormatter()
        displayFmt.dateFormat = "EEE d MMM, HH:mm"
        let startStr = df.date(from: appointment.start_at).map { displayFmt.string(from: $0) } ?? appointment.start_at

        stack.addArrangedSubview(row("calendar", startStr))
        stack.addArrangedSubview(row("person.fill", appointment.client_name ?? "—"))
        stack.addArrangedSubview(row("video.fill", appointment.type == "online" ? (appointment.link ?? "Online") : (appointment.location ?? "Presencial")))
        if let notes = appointment.notes, !notes.isEmpty {
            stack.addArrangedSubview(row("note.text", notes))
        }
    }

    @objc private func closeTapped() { dismiss(animated: true) }
}
