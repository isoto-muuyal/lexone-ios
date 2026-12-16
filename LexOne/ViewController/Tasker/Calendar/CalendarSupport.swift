//
//  CalendarSupport.swift
//  LexOne
//
//  Shared helpers for the calendar screens:
//    - LawyerAvailabilityPage (client books a lawyer)
//    - LawyerCalendarPage (lawyer agenda)
//    - LawyerScheduleSettingsPage (lawyer weekly hours)
//

import UIKit

enum CalendarDates {

    private static let dayKeyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let isoWithFraction: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let isoPlain = ISO8601DateFormatter()

    /// "yyyy-MM-dd" in the device time zone.
    static func dayKey(_ date: Date) -> String {
        return dayKeyFormatter.string(from: date)
    }

    static func date(fromDayKey key: String) -> Date? {
        return dayKeyFormatter.date(from: key)
    }

    /// Consecutive day keys starting `offset` days from today.
    static func days(count: Int, startingOffset offset: Int = 0) -> [String] {
        let today = Date()
        return (0..<count).compactMap { index in
            Calendar.current.date(byAdding: .day, value: offset + index, to: today).map { dayKey($0) }
        }
    }

    static func parseISO(_ value: String?) -> Date? {
        guard let value = value else { return nil }
        return isoWithFraction.date(from: value) ?? isoPlain.date(from: value)
    }

    static func isoString(_ date: Date) -> String {
        return isoPlain.string(from: date)
    }

    static var displayLocale: Locale {
        let code = Utility.shared.languageCode()
        return Locale(identifier: code == "es" ? "es_MX" : code)
    }

    static func timeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = displayLocale
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    /// Short weekday and day number for a day key, e.g. ("Lun", "27").
    static func dayLabels(for key: String) -> (weekday: String, number: String) {
        guard let date = date(fromDayKey: key) else { return ("", key) }
        let display = DateFormatter()
        display.locale = displayLocale
        display.dateFormat = "EEE"
        let number = Calendar.current.component(.day, from: date)
        return (display.string(from: date).capitalized, "\(number)")
    }

    /// Long title for a day key, e.g. "viernes, 27 de noviembre".
    static func longTitle(for key: String) -> String {
        guard let date = date(fromDayKey: key) else { return key }
        let formatter = DateFormatter()
        formatter.locale = displayLocale
        formatter.setLocalizedDateFormatFromTemplate("EEEEdMMMM")
        return formatter.string(from: date).capitalized
    }
}

/// Day pill used in the horizontal day strips.
final class CalendarDayCell: UICollectionViewCell {
    static let reuseID = "CalendarDayCell"
    static let size = CGSize(width: 58, height: 70)

    private let weekdayLbl = UILabel()
    private let numberLbl = UILabel()
    private let markerDot = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.layer.cornerRadius = 12
        contentView.layer.borderWidth = 1
        markerDot.layer.cornerRadius = 3
        markerDot.translatesAutoresizingMaskIntoConstraints = false
        markerDot.widthAnchor.constraint(equalToConstant: 6).isActive = true
        markerDot.heightAnchor.constraint(equalToConstant: 6).isActive = true
        let stack = UIStackView(arrangedSubviews: [weekdayLbl, numberLbl, markerDot])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
        ])
        weekdayLbl.font = smallReg
        numberLbl.font = headBold
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// `emphasized`: day has content (free slots / appointments). Others are dimmed.
    /// `marker`: optional dot color shown under the number.
    func configure(labels: (weekday: String, number: String), selected: Bool, emphasized: Bool, marker: UIColor? = nil) {
        weekdayLbl.text = labels.weekday
        numberLbl.text = labels.number
        contentView.backgroundColor = selected ? PRIMARY_COLOR : .clear
        contentView.layer.borderColor = (selected ? PRIMARY_COLOR! : LINE_COLOR!).cgColor
        let textColor: UIColor = selected ? .white : (emphasized ? TEXT_BLACK_COLOR! : TEXT_LITE_COLOR!)
        weekdayLbl.textColor = textColor
        numberLbl.textColor = textColor
        markerDot.backgroundColor = selected ? .white : (marker ?? .clear)
        markerDot.isHidden = marker == nil
        contentView.alpha = emphasized || selected ? 1 : 0.5
    }
}

/// Shared alert helper for the calendar screens.
extension UIViewController {
    func showCalendarMessage(_ message: String?) {
        let text = message ?? Utility.shared.localized("something_went_wrong", fallback: "Algo salió mal. Intenta nuevamente más tarde")
        let alert = UIAlertController(title: nil, message: text, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: Utility.shared.localized("ok", fallback: "OK"), style: .default))
        present(alert, animated: true)
    }

    /// Blue header with back button and title, pinned to the top. Returns the header view.
    @discardableResult
    func addCalendarHeader(title: String, backAction: Selector, rightButton: UIButton? = nil, showsBack: Bool = true) -> UIView {
        let headerView = UIView()
        headerView.backgroundColor = PRIMARY_COLOR
        let backButton = UIButton(type: .system)
        backButton.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        backButton.tintColor = .white
        backButton.addTarget(self, action: backAction, for: .touchUpInside)
        backButton.isHidden = !showsBack
        let titleLbl = UILabel()
        titleLbl.config(color: TEXT_WHITE_COLOR!, font: headBold, align: .center, text: "")
        titleLbl.text = title

        headerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerView)
        var subviews: [UIView] = [backButton, titleLbl]
        if let rightButton = rightButton { subviews.append(rightButton) }
        for subview in subviews {
            subview.translatesAutoresizingMaskIntoConstraints = false
            headerView.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 56),
            backButton.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 12),
            backButton.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -10),
            backButton.widthAnchor.constraint(equalToConstant: 36),
            backButton.heightAnchor.constraint(equalToConstant: 36),
            titleLbl.centerXAnchor.constraint(equalTo: headerView.centerXAnchor),
            titleLbl.centerYAnchor.constraint(equalTo: backButton.centerYAnchor),
            titleLbl.leadingAnchor.constraint(greaterThanOrEqualTo: backButton.trailingAnchor, constant: 8),
        ])
        if let rightButton = rightButton {
            rightButton.tintColor = .white
            NSLayoutConstraint.activate([
                rightButton.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -12),
                rightButton.centerYAnchor.constraint(equalTo: backButton.centerYAnchor),
                rightButton.heightAnchor.constraint(equalToConstant: 36),
                titleLbl.trailingAnchor.constraint(lessThanOrEqualTo: rightButton.leadingAnchor, constant: -8),
            ])
        }
        return headerView
    }
}
