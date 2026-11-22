//
//  AvailabilityViewController.swift
//  LexOne
//
//  Backlog §10 — Lawyer Availability screen.
//  Weekly schedule (Mon–Fri), toggle per day, start/end time pickers,
//  Save → PUT /web/api/v1/tasker/:tasker_id/availability.
//  iOS COMPLETED
//  Copyright © 2024 LexOne. All rights reserved.
//

import UIKit

class AvailabilityViewController: UIViewController {

    // MARK: - State

    // day_of_week: 1=Mon … 5=Fri (Mon-start for legal offices)
    private struct DayConfig {
        let dayOfWeek: Int
        let name: String
        var enabled: Bool
        var startTime: String   // "HH:MM"
        var endTime: String
    }

    private var days: [DayConfig] = [
        .init(dayOfWeek: 1, name: "Lunes",     enabled: true,  startTime: "09:00", endTime: "18:00"),
        .init(dayOfWeek: 2, name: "Martes",    enabled: true,  startTime: "09:00", endTime: "18:00"),
        .init(dayOfWeek: 3, name: "Miércoles", enabled: true,  startTime: "09:00", endTime: "18:00"),
        .init(dayOfWeek: 4, name: "Jueves",    enabled: true,  startTime: "09:00", endTime: "18:00"),
        .init(dayOfWeek: 5, name: "Viernes",   enabled: true,  startTime: "09:00", endTime: "17:00"),
    ]

    private let api = LexAPIService()

    // MARK: - UI

    private let tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.register(DayAvailabilityCell.self, forCellReuseIdentifier: DayAvailabilityCell.reuseID)
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    private let saveBtn: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("Guardar Disponibilidad", for: .normal)
        btn.backgroundColor = PRIMARY_COLOR
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        btn.layer.cornerRadius = 12
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: 50).isActive = true
        return btn
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Disponibilidad"
        view.backgroundColor = .systemGroupedBackground
        setupLayout()
        tableView.dataSource = self
        tableView.delegate = self
        saveBtn.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        fetchAvailability()
    }

    // MARK: - Layout

    private func setupLayout() {
        view.addSubview(tableView)
        view.addSubview(saveBtn)

        NSLayoutConstraint.activate([
            saveBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            saveBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            saveBtn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: saveBtn.topAnchor, constant: -8),
        ])
    }

    // MARK: - Fetch existing availability

    private func fetchAvailability() {
        guard let taskerID = LocalDefault.shared.userID() else { return }
        api.getAvailability(taskerID: taskerID) { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                if case .success(let avail) = result {
                    for window in avail.weekly_windows {
                        if let idx = self.days.firstIndex(where: { $0.dayOfWeek == window.day_of_week }) {
                            self.days[idx].enabled   = window.enabled
                            self.days[idx].startTime = window.start_time
                            self.days[idx].endTime   = window.end_time
                        }
                    }
                    self.tableView.reloadData()
                }
                // On failure / empty response, keep the default 9-to-5 Mon-Fri values.
            }
        }
    }

    // MARK: - Save

    @objc private func saveTapped() {
        guard let taskerID = LocalDefault.shared.userID() else { return }
        let windows = days.map { d in
            LexAvailabilityWindow(day_of_week: d.dayOfWeek,
                                  start_time: d.startTime,
                                  end_time: d.endTime,
                                  enabled: d.enabled)
        }
        let avail = LexAvailability(tasker_id: taskerID, timezone: nil,
                                    slot_duration_minutes: nil, weekly_windows: windows)
        api.saveAvailability(taskerID: taskerID, availability: avail) { [weak self] success in
            DispatchQueue.main.async {
                if success {
                    Utility.shared.customToast(msg: "Disponibilidad guardada")
                    self?.navigationController?.popViewController(animated: true)
                } else {
                    Utility.shared.customToast(msg: "Error al guardar")
                }
            }
        }
    }
}

// MARK: - TableView

extension AvailabilityViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { days.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: DayAvailabilityCell.reuseID, for: indexPath) as! DayAvailabilityCell
        let d = days[indexPath.row]
        cell.configure(name: d.name, enabled: d.enabled, startTime: d.startTime, endTime: d.endTime)
        cell.onToggle = { [weak self] enabled in
            self?.days[indexPath.row].enabled = enabled
            tableView.reloadRows(at: [indexPath], with: .automatic)
        }
        cell.onStartTimePicked = { [weak self] time in
            self?.days[indexPath.row].startTime = time
        }
        cell.onEndTimePicked = { [weak self] time in
            self?.days[indexPath.row].endTime = time
        }
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        days[indexPath.row].enabled ? 100 : 54
    }
}

// MARK: - DayAvailabilityCell

final class DayAvailabilityCell: UITableViewCell {

    static let reuseID = "DayAvailabilityCell"

    var onToggle: ((Bool) -> Void)?
    var onStartTimePicked: ((String) -> Void)?
    var onEndTimePicked: ((String) -> Void)?

    private let dayLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let toggle: UISwitch = {
        let sw = UISwitch()
        sw.onTintColor = PRIMARY_COLOR
        sw.translatesAutoresizingMaskIntoConstraints = false
        return sw
    }()

    private let startPicker: UIDatePicker = {
        let dp = UIDatePicker()
        dp.datePickerMode = .time
        dp.preferredDatePickerStyle = .compact
        dp.locale = Locale(identifier: "es_MX")
        dp.translatesAutoresizingMaskIntoConstraints = false
        return dp
    }()

    private let endPicker: UIDatePicker = {
        let dp = UIDatePicker()
        dp.datePickerMode = .time
        dp.preferredDatePickerStyle = .compact
        dp.locale = Locale(identifier: "es_MX")
        dp.translatesAutoresizingMaskIntoConstraints = false
        return dp
    }()

    private let timesStack: UIStackView = {
        let sv = UIStackView()
        sv.axis = .horizontal
        sv.spacing = 12
        sv.alignment = .center
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none

        let toLabel = UILabel()
        toLabel.text = "→"
        toLabel.textColor = .secondaryLabel
        toLabel.font = UIFont.systemFont(ofSize: 14)

        timesStack.addArrangedSubview(UILabel().also { $0.text = "De"; $0.font = UIFont.systemFont(ofSize: 13); $0.textColor = .secondaryLabel })
        timesStack.addArrangedSubview(startPicker)
        timesStack.addArrangedSubview(toLabel)
        timesStack.addArrangedSubview(endPicker)

        contentView.addSubview(dayLabel)
        contentView.addSubview(toggle)
        contentView.addSubview(timesStack)

        NSLayoutConstraint.activate([
            dayLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            dayLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 14),

            toggle.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            toggle.centerYAnchor.constraint(equalTo: dayLabel.centerYAnchor),

            timesStack.topAnchor.constraint(equalTo: dayLabel.bottomAnchor, constant: 10),
            timesStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            timesStack.trailingAnchor.constraint(lessThanOrEqualTo: contentView.trailingAnchor, constant: -16),
        ])

        toggle.addTarget(self, action: #selector(toggleChanged), for: .valueChanged)
        startPicker.addTarget(self, action: #selector(startPickerChanged), for: .valueChanged)
        endPicker.addTarget(self, action: #selector(endPickerChanged), for: .valueChanged)
    }

    required init?(coder: NSCoder) { fatalError() }

    // DayConfig is private to AvailabilityViewController so we accept a plain tuple.
    func configure(name: String, enabled: Bool, startTime: String, endTime: String) {
        dayLabel.text = name
        toggle.isOn = enabled
        timesStack.isHidden = !enabled
        startPicker.date = timeDate(startTime)
        endPicker.date = timeDate(endTime)
    }

    @objc private func toggleChanged() {
        timesStack.isHidden = !toggle.isOn
        onToggle?(toggle.isOn)
    }

    @objc private func startPickerChanged() {
        onStartTimePicked?(timeString(startPicker.date))
    }

    @objc private func endPickerChanged() {
        onEndTimePicked?(timeString(endPicker.date))
    }

    private func timeDate(_ str: String) -> Date {
        let parts = str.split(separator: ":").compactMap { Int($0) }
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = parts.first ?? 9
        comps.minute = parts.last ?? 0
        return Calendar.current.date(from: comps) ?? Date()
    }

    private func timeString(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df.string(from: date)
    }
}

// UILabel convenience
private extension UILabel {
    func also(_ block: (UILabel) -> Void) -> UILabel {
        block(self)
        return self
    }
}
