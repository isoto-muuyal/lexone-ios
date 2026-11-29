//
//  LawyerScheduleSettingsPage.swift
//  LexOne
//
//  Lawyer weekly availability: per weekday on/off + start/end time, slot length and
//  time zone. Clients see these hours as green slots in LawyerAvailabilityPage.
//
//  Backend (web API, commonJwt). See LexOneWeb-API/Endpoints.md "Lawyer calendar".
//    GET tasker/{tasker_id}/availability
//    PUT tasker/{tasker_id}/availability
//  Until the lawyer saves, the backend uses Mon-Fri 09:00-17:00 (`is_default: true`).
//  Disabled days are sent with `enabled: false` so an all-off week does not fall back
//  to the default schedule.
//

import UIKit

private struct AvailabilityWindow: Codable {
    let day_of_week: Int
    let start_time: String
    let end_time: String
    let enabled: Bool?
}

private struct LawyerAvailability: Decodable {
    let timezone: String?
    let slot_duration_minutes: Int?
    let buffer_minutes: Int?
    let min_notice_minutes: Int?
    let booking_window_days: Int?
    let weekly_windows: [AvailabilityWindow]?
    let is_default: Bool?
}

private struct LawyerAvailabilityResponse: Decodable {
    let status_code: Int?
    let message: String?
    let availability: LawyerAvailability?
}

final class LawyerScheduleSettingsPage: UIViewController {

    /// Display order Monday..Sunday; values are JS `getDay()` numbers (0 = Sunday).
    private static let WEEK_ORDER = [1, 2, 3, 4, 5, 6, 0]
    private static let SLOT_OPTIONS = [30, 45, 60, 90]

    private var tasker_id: String { LocalDefault.shared.userID() ?? "" }
    private var loaded: LawyerAvailability?
    private var timezone = TimeZone.current.identifier
    private var dayRows: [Int: DayScheduleRow] = [:]

    private var headerView = UIView()
    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let timezoneLbl = UILabel()
    private let defaultNoticeLbl = UILabel()
    private let slotControl = UISegmentedControl(items: LawyerScheduleSettingsPage.SLOT_OPTIONS.map { "\($0) min" })
    private let saveButton = UIButton(type: .system)
    private let loader = UIActivityIndicatorView(style: .medium)

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = BACKGROUND_COLOR
        buildLayout()
        load()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }

    // MARK: Layout

    private func buildLayout() {
        headerView = addCalendarHeader(title: Utility.shared.localized("calendar_my_hours", fallback: "Mi horario"),
                                       backAction: #selector(backTapped))

        stack.axis = .vertical
        stack.spacing = 14

        defaultNoticeLbl.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .left, text: "")
        defaultNoticeLbl.text = Utility.shared.localized("calendar_default_notice", fallback: "Aún no configuras tu horario. Por defecto apareces disponible de lunes a viernes, 9:00 a 17:00.")
        defaultNoticeLbl.numberOfLines = 0
        defaultNoticeLbl.isHidden = true

        timezoneLbl.config(color: TEXT_BLACK_COLOR!, font: smallReg, align: .left, text: "")
        timezoneLbl.numberOfLines = 0
        let deviceTzButton = UIButton(type: .system)
        deviceTzButton.setTitle(Utility.shared.localized("calendar_use_device_tz", fallback: "Usar la zona de este dispositivo"), for: .normal)
        deviceTzButton.titleLabel?.font = smallReg
        deviceTzButton.tintColor = PRIMARY_COLOR
        deviceTzButton.contentHorizontalAlignment = .leading
        deviceTzButton.addTarget(self, action: #selector(useDeviceTimezone), for: .touchUpInside)

        let slotTitle = sectionLabel(Utility.shared.localized("calendar_slot_length", fallback: "Duración de cada cita"))
        slotControl.selectedSegmentIndex = LawyerScheduleSettingsPage.SLOT_OPTIONS.firstIndex(of: 60) ?? 0
        slotControl.selectedSegmentTintColor = PRIMARY_COLOR
        slotControl.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        slotControl.setTitleTextAttributes([.foregroundColor: TEXT_BLACK_COLOR!], for: .normal)

        let daysTitle = sectionLabel(Utility.shared.localized("calendar_weekly_hours", fallback: "Horario semanal"))

        for view in [defaultNoticeLbl, timezoneLbl, deviceTzButton, slotTitle, slotControl, daysTitle] {
            stack.addArrangedSubview(view)
        }
        for day in LawyerScheduleSettingsPage.WEEK_ORDER {
            let row = DayScheduleRow(title: LawyerScheduleSettingsPage.weekdayName(day))
            dayRows[day] = row
            stack.addArrangedSubview(row)
        }

        saveButton.backgroundColor = PRIMARY_COLOR
        saveButton.setTitleColor(.white, for: .normal)
        saveButton.titleLabel?.font = subBold
        saveButton.setTitle(Utility.shared.localized("calendar_save_hours", fallback: "Guardar horario"), for: .normal)
        saveButton.layer.cornerRadius = 10
        saveButton.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        loader.color = TEXT_LITE_COLOR
        loader.hidesWhenStopped = true

        for subview in [scrollView, saveButton, loader] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: saveButton.topAnchor, constant: -8),

            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -16),

            saveButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            saveButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            saveButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            saveButton.heightAnchor.constraint(equalToConstant: 50),

            loader.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
        updateTimezoneLabel()
    }

    private func sectionLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.config(color: TEXT_BLACK_COLOR!, font: subBold, align: .left, text: "")
        label.text = text
        return label
    }

    private func updateTimezoneLabel() {
        let prefix = Utility.shared.localized("calendar_timezone", fallback: "Zona horaria")
        timezoneLbl.text = "\(prefix): \(timezone.replacingOccurrences(of: "_", with: " "))"
    }

    // MARK: Data

    private func load() {
        guard !tasker_id.isEmpty else { return }
        loader.startAnimating()
        saveButton.isEnabled = false
        BaseAPI().getWebDetails(subURl: "tasker/\(tasker_id)/availability") { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            self.saveButton.isEnabled = true
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(LawyerAvailabilityResponse.self, from: data)
                    guard response.status_code == 200, let availability = response.availability else {
                        self.showCalendarMessage(response.message)
                        return
                    }
                    self.apply(availability)
                } catch {
                    print("SCHEDULE decode error: \(error)")
                    self.showCalendarMessage(nil)
                }
            case .failure(let error):
                print("SCHEDULE request error: \(error)")
                self.showCalendarMessage(nil)
            }
        }
    }

    private func apply(_ availability: LawyerAvailability) {
        loaded = availability
        let isDefault = availability.is_default == true
        defaultNoticeLbl.isHidden = !isDefault
        // A lawyer who never saved gets the device time zone proposed instead of the server default.
        timezone = isDefault ? TimeZone.current.identifier : (availability.timezone ?? TimeZone.current.identifier)
        updateTimezoneLabel()
        if let minutes = availability.slot_duration_minutes,
           let index = LawyerScheduleSettingsPage.SLOT_OPTIONS.firstIndex(of: minutes) {
            slotControl.selectedSegmentIndex = index
        }
        let windows = availability.weekly_windows ?? []
        for (day, row) in dayRows {
            // One window per day in this UI; the first one wins if the web set several.
            if let window = windows.first(where: { $0.day_of_week == day }) {
                row.set(enabled: window.enabled != false, start: window.start_time, end: window.end_time)
            } else {
                row.set(enabled: false, start: "09:00", end: "17:00")
            }
        }
    }

    @objc private func useDeviceTimezone() {
        timezone = TimeZone.current.identifier
        updateTimezoneLabel()
    }

    @objc private func saveTapped() {
        var windows: [[String: Any]] = []
        for day in LawyerScheduleSettingsPage.WEEK_ORDER {
            guard let row = dayRows[day] else { continue }
            let value = row.value
            if value.enabled && value.start >= value.end {
                let message = Utility.shared.localized("calendar_invalid_range", fallback: "La hora de fin debe ser posterior a la de inicio")
                showCalendarMessage("\(LawyerScheduleSettingsPage.weekdayName(day)): \(message)")
                return
            }
            windows.append(["day_of_week": day, "start_time": value.start, "end_time": value.end, "enabled": value.enabled])
        }
        let slot = LawyerScheduleSettingsPage.SLOT_OPTIONS[max(0, slotControl.selectedSegmentIndex)]
        let body: [String: Any] = [
            "timezone": timezone,
            "slot_duration_minutes": slot,
            "buffer_minutes": loaded?.buffer_minutes ?? 0,
            "min_notice_minutes": loaded?.min_notice_minutes ?? 120,
            "booking_window_days": loaded?.booking_window_days ?? 60,
            "weekly_windows": windows,
        ]
        saveButton.isEnabled = false
        loader.startAnimating()
        BaseAPI().putWebJSON(subURl: "tasker/\(tasker_id)/availability", body: body) { [weak self] result in
            guard let self = self else { return }
            self.saveButton.isEnabled = true
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                let response = try? JSONDecoder().decode(LawyerAvailabilityResponse.self, from: data)
                if response?.status_code == 200 {
                    if let availability = response?.availability { self.apply(availability) }
                    self.defaultNoticeLbl.isHidden = true
                    self.showCalendarMessage(Utility.shared.localized("calendar_hours_saved", fallback: "Tu horario fue guardado."))
                } else {
                    self.showCalendarMessage(response?.message)
                }
            case .failure(let error):
                print("SCHEDULE save error: \(error)")
                self.showCalendarMessage(nil)
            }
        }
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    private static func weekdayName(_ day: Int) -> String {
        let formatter = DateFormatter()
        formatter.locale = CalendarDates.displayLocale
        let symbols = formatter.weekdaySymbols ?? []   // index 0 = Sunday, same as day_of_week
        return symbols.indices.contains(day) ? symbols[day].capitalized : "\(day)"
    }
}

// MARK: - Day row

private final class DayScheduleRow: UIView {

    private let toggle = UISwitch()
    private let titleLbl = UILabel()
    private let startPicker = UIDatePicker()
    private let endPicker = UIDatePicker()
    private let dashLbl = UILabel()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        formatter.timeZone = TimeZone(identifier: "UTC")   // same zone as the pickers
        return formatter
    }()

    init(title: String) {
        super.init(frame: .zero)
        titleLbl.config(color: TEXT_BLACK_COLOR!, font: subReg, align: .left, text: "")
        titleLbl.text = title
        toggle.onTintColor = PRIMARY_COLOR
        toggle.addTarget(self, action: #selector(toggleChanged), for: .valueChanged)
        dashLbl.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center, text: "")
        dashLbl.text = "–"
        for picker in [startPicker, endPicker] {
            picker.datePickerMode = .time
            picker.minuteInterval = 15
            picker.preferredDatePickerStyle = .compact
            picker.locale = Locale(identifier: "en_GB")   // 24h display, matches HH:mm sent to the API
            picker.timeZone = TimeZone(identifier: "UTC")
        }
        let timeStack = UIStackView(arrangedSubviews: [startPicker, dashLbl, endPicker])
        timeStack.spacing = 4
        timeStack.alignment = .center
        let topRow = UIStackView(arrangedSubviews: [titleLbl, toggle])
        topRow.alignment = .center
        let column = UIStackView(arrangedSubviews: [topRow, timeStack])
        column.axis = .vertical
        column.spacing = 6
        column.alignment = .fill
        timeStack.setContentHuggingPriority(.required, for: .horizontal)

        column.translatesAutoresizingMaskIntoConstraints = false
        addSubview(column)
        let line = UIView()
        line.backgroundColor = LINE_COLOR
        line.translatesAutoresizingMaskIntoConstraints = false
        addSubview(line)
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: topAnchor),
            column.leadingAnchor.constraint(equalTo: leadingAnchor),
            column.trailingAnchor.constraint(equalTo: trailingAnchor),
            line.topAnchor.constraint(equalTo: column.bottomAnchor, constant: 10),
            line.leadingAnchor.constraint(equalTo: leadingAnchor),
            line.trailingAnchor.constraint(equalTo: trailingAnchor),
            line.heightAnchor.constraint(equalToConstant: 1),
            line.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        set(enabled: false, start: "09:00", end: "17:00")
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func set(enabled: Bool, start: String, end: String) {
        toggle.isOn = enabled
        startPicker.date = DayScheduleRow.timeFormatter.date(from: start) ?? DayScheduleRow.timeFormatter.date(from: "09:00")!
        endPicker.date = DayScheduleRow.timeFormatter.date(from: end) ?? DayScheduleRow.timeFormatter.date(from: "17:00")!
        toggleChanged()
    }

    /// "HH:mm" strings compare correctly as text.
    var value: (enabled: Bool, start: String, end: String) {
        return (toggle.isOn,
                DayScheduleRow.timeFormatter.string(from: startPicker.date),
                DayScheduleRow.timeFormatter.string(from: endPicker.date))
    }

    @objc private func toggleChanged() {
        startPicker.isEnabled = toggle.isOn
        endPicker.isEnabled = toggle.isOn
        startPicker.alpha = toggle.isOn ? 1 : 0.4
        endPicker.alpha = toggle.isOn ? 1 : 0.4
        dashLbl.alpha = toggle.isOn ? 1 : 0.4
    }
}
