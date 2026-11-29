//
//  LawyerAvailabilityPage.swift
//  LexOne
//
//  Shows a lawyer's bookable calendar (next 14 days) and lets a client book a slot.
//  Backend (web API, commonJwt):
//    GET  lawyers/{tasker_id}/available-slots?from&to&include_booked=1
//    POST lawyers/{tasker_id}/appointments
//  Lawyers without configured availability get the backend default (Mon-Fri 09:00-17:00).
//  Colors: green = available, grey = booked, blue = selected.
//

import UIKit

// MARK: - Models

struct AvailabilitySlot: Decodable {
    let start_at: String
    let end_at: String
    let local_date: String
    let local_start_time: String
    let local_end_time: String
    let status: String?

    var isBooked: Bool { status == "booked" }
}

struct AvailabilityResponse: Decodable {
    let status_code: Int?
    let message: String?
    let timezone: String?
    let slots: [AvailabilitySlot]?
}

private struct BookingResponse: Decodable {
    let status_code: Int?
    let message: String?
}

// MARK: - Screen

final class LawyerAvailabilityPage: UIViewController {

    var tasker_id = String()
    var lawyerName: String?

    private static let DAYS_TO_SHOW = 14
    fileprivate static let AVAILABLE_COLOR = UIColor.systemGreen
    fileprivate static let BOOKED_COLOR = UIColor.systemGray4

    private var days: [String] = []                 // yyyy-MM-dd
    private var slotsByDay: [String: [AvailabilitySlot]] = [:]
    private var selectedDay: String?
    private var selectedSlot: AvailabilitySlot?
    private var isBooking = false

    private var headerView = UIView()
    private let legendStack = UIStackView()
    private let timezoneLbl = UILabel()
    private let emptyLbl = UILabel()
    private let bookButton = UIButton(type: .system)
    private let loader = UIActivityIndicatorView(style: .medium)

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

    private lazy var slotCollection: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.minimumLineSpacing = 10
        layout.minimumInteritemSpacing = 10
        layout.sectionInset = UIEdgeInsets(top: 8, left: 16, bottom: 16, right: 16)
        let collection = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collection.backgroundColor = .clear
        collection.register(SlotCell.self, forCellWithReuseIdentifier: SlotCell.reuseID)
        collection.dataSource = self
        collection.delegate = self
        return collection
    }()

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = BACKGROUND_COLOR
        days = CalendarDates.days(count: LawyerAvailabilityPage.DAYS_TO_SHOW)
        buildLayout()
        loadSlots()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }

    // MARK: Layout

    private func buildLayout() {
        headerView = addCalendarHeader(title: Utility.shared.localized("availability_title", fallback: "Disponibilidad"),
                                       backAction: #selector(backTapped))

        for item in [(LawyerAvailabilityPage.AVAILABLE_COLOR, "availability_available", "Disponible"),
                     (LawyerAvailabilityPage.BOOKED_COLOR, "availability_booked", "Ocupado"),
                     (PRIMARY_COLOR!, "availability_selected", "Seleccionado")] {
            legendStack.addArrangedSubview(legendItem(color: item.0, text: Utility.shared.localized(item.1, fallback: item.2)))
        }
        legendStack.axis = .horizontal
        legendStack.spacing = 16

        timezoneLbl.config(color: TEXT_LITE_COLOR!, font: smallReg, align: .left, text: "")
        emptyLbl.config(color: TEXT_LITE_COLOR!, font: subReg, align: .center, text: "")
        emptyLbl.text = Utility.shared.localized("availability_no_slots", fallback: "No hay horarios disponibles este día.")
        emptyLbl.numberOfLines = 0
        emptyLbl.isHidden = true

        bookButton.backgroundColor = PRIMARY_COLOR
        bookButton.setTitleColor(.white, for: .normal)
        bookButton.titleLabel?.font = subBold
        bookButton.setTitle(Utility.shared.localized("availability_book", fallback: "Agendar cita"), for: .normal)
        bookButton.layer.cornerRadius = 10
        bookButton.addTarget(self, action: #selector(bookTapped), for: .touchUpInside)
        loader.color = TEXT_LITE_COLOR
        loader.hidesWhenStopped = true

        for subview in [legendStack, timezoneLbl, dayCollection, slotCollection, emptyLbl, bookButton, loader] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            legendStack.topAnchor.constraint(equalTo: headerView.bottomAnchor, constant: 14),
            legendStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),

            timezoneLbl.topAnchor.constraint(equalTo: legendStack.bottomAnchor, constant: 8),
            timezoneLbl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            timezoneLbl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            dayCollection.topAnchor.constraint(equalTo: timezoneLbl.bottomAnchor, constant: 10),
            dayCollection.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dayCollection.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dayCollection.heightAnchor.constraint(equalToConstant: 74),

            slotCollection.topAnchor.constraint(equalTo: dayCollection.bottomAnchor, constant: 8),
            slotCollection.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            slotCollection.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            slotCollection.bottomAnchor.constraint(equalTo: bookButton.topAnchor, constant: -8),

            emptyLbl.centerYAnchor.constraint(equalTo: slotCollection.centerYAnchor),
            emptyLbl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            emptyLbl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            loader.centerXAnchor.constraint(equalTo: slotCollection.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: slotCollection.centerYAnchor),

            bookButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            bookButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            bookButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            bookButton.heightAnchor.constraint(equalToConstant: 50),
        ])
        updateBookButton()
    }

    private func legendItem(color: UIColor, text: String) -> UIView {
        let dot = UIView()
        dot.backgroundColor = color
        dot.layer.cornerRadius = 6
        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.widthAnchor.constraint(equalToConstant: 12).isActive = true
        dot.heightAnchor.constraint(equalToConstant: 12).isActive = true
        let label = UILabel()
        label.config(color: TEXT_BLACK_COLOR!, font: smallReg, align: .left, text: "")
        label.text = text
        let stack = UIStackView(arrangedSubviews: [dot, label])
        stack.spacing = 6
        stack.alignment = .center
        return stack
    }

    // MARK: Data

    private func loadSlots() {
        guard let from = days.first, let to = days.last else { return }
        loader.startAnimating()
        emptyLbl.isHidden = true
        let query = ["from": from, "to": to, "include_booked": "1"]
        BaseAPI().getWebDetails(subURl: "lawyers/\(tasker_id)/available-slots", query: query) { [weak self] result in
            guard let self = self else { return }
            self.loader.stopAnimating()
            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(AvailabilityResponse.self, from: data)
                    guard response.status_code == 200 else {
                        self.showMessage(response.message)
                        self.render(slots: [], timezone: nil)
                        return
                    }
                    self.render(slots: response.slots ?? [], timezone: response.timezone)
                } catch {
                    print("AVAILABILITY decode error: \(error)")
                    self.showMessage(nil)
                    self.render(slots: [], timezone: nil)
                }
            case .failure(let error):
                print("AVAILABILITY request error: \(error)")
                self.showMessage(nil)
                self.render(slots: [], timezone: nil)
            }
        }
    }

    private func render(slots: [AvailabilitySlot], timezone: String?) {
        slotsByDay = Dictionary(grouping: slots, by: { $0.local_date })
        selectedSlot = nil
        if let timezone = timezone {
            let prefix = Utility.shared.localized("availability_timezone", fallback: "Horario del abogado")
            timezoneLbl.text = "\(prefix): \(timezone.replacingOccurrences(of: "_", with: " "))"
        }
        // Keep the current day if it still exists, else the first day with free slots.
        if selectedDay == nil || slotsByDay[selectedDay!] == nil {
            selectedDay = days.first { day in (slotsByDay[day] ?? []).contains { !$0.isBooked } } ?? days.first
        }
        dayCollection.reloadData()
        reloadSlots()
        if let day = selectedDay, let index = days.firstIndex(of: day) {
            dayCollection.scrollToItem(at: IndexPath(item: index, section: 0), at: .centeredHorizontally, animated: false)
        }
    }

    private var currentSlots: [AvailabilitySlot] {
        guard let day = selectedDay else { return [] }
        return slotsByDay[day] ?? []
    }

    private func reloadSlots() {
        slotCollection.reloadData()
        emptyLbl.isHidden = !currentSlots.isEmpty || loader.isAnimating
        updateBookButton()
    }

    private func updateBookButton() {
        let enabled = selectedSlot != nil && !isBooking
        bookButton.isEnabled = enabled
        bookButton.alpha = enabled ? 1 : 0.5
    }

    // MARK: Booking

    @objc private func bookTapped() {
        guard let slot = selectedSlot else { return }
        let title = Utility.shared.localized("availability_type_title", fallback: "Tipo de cita")
        let sheet = UIAlertController(title: title, message: "\(slot.local_date)  \(slot.local_start_time) - \(slot.local_end_time)", preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("availability_online", fallback: "En línea"), style: .default) { [weak self] _ in
            self?.book(slot, type: "online")
        })
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("availability_in_person", fallback: "Presencial"), style: .default) { [weak self] _ in
            self?.book(slot, type: "in-person")
        })
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("cancel", fallback: "Cancelar"), style: .cancel))
        sheet.popoverPresentationController?.sourceView = bookButton
        present(sheet, animated: true)
    }

    private func book(_ slot: AvailabilitySlot, type: String) {
        var body: [String: Any] = [
            "start_at": slot.start_at,
            "end_at": slot.end_at,
            "type": type,
            "title": Utility.shared.localized("availability_consultation", fallback: "Consulta"),
        ]
        if let data = LocalDefault.shared.userInfo(),
           let profile = try? JSONDecoder().decode(ProfileModel.self, from: data) {
            body["client_id"] = profile.user_id ?? LocalDefault.shared.userID() ?? ""
            body["client_name"] = profile.name ?? ""
            body["client_email"] = profile.email ?? ""
            body["client_phone"] = profile.mobile ?? ""
        }
        isBooking = true
        updateBookButton()
        BaseAPI().postWebJSON(subURl: "lawyers/\(tasker_id)/appointments", body: body) { [weak self] result in
            guard let self = self else { return }
            self.isBooking = false
            self.updateBookButton()
            switch result {
            case .success(let data):
                let response = try? JSONDecoder().decode(BookingResponse.self, from: data)
                if response?.status_code == 200 {
                    let done = Utility.shared.localized("availability_booked_ok", fallback: "Tu cita fue agendada. El abogado recibirá una notificación.")
                    self.showMessage(done)
                } else {
                    // 409 = slot taken meanwhile; reload so it turns grey.
                    self.showMessage(response?.message)
                }
            case .failure(let error):
                print("BOOKING request error: \(error)")
                self.showMessage(nil)
            }
            self.loadSlots()
        }
    }

    private func showMessage(_ message: String?) {
        showCalendarMessage(message)
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }
}

// MARK: - Collections

extension LawyerAvailabilityPage: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return collectionView === dayCollection ? days.count : currentSlots.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if collectionView === dayCollection {
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: CalendarDayCell.reuseID, for: indexPath) as! CalendarDayCell
            let day = days[indexPath.item]
            let hasFree = (slotsByDay[day] ?? []).contains { !$0.isBooked }
            cell.configure(labels: CalendarDates.dayLabels(for: day), selected: day == selectedDay, emphasized: hasFree)
            return cell
        }
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: SlotCell.reuseID, for: indexPath) as! SlotCell
        let slot = currentSlots[indexPath.item]
        let state: SlotCell.State = slot.isBooked ? .booked : (slot.start_at == selectedSlot?.start_at ? .selected : .available)
        cell.configure(time: slot.local_start_time, state: state)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if collectionView === dayCollection {
            selectedDay = days[indexPath.item]
            selectedSlot = nil
            dayCollection.reloadData()
            reloadSlots()
            return
        }
        let slot = currentSlots[indexPath.item]
        guard !slot.isBooked else { return }
        selectedSlot = slot.start_at == selectedSlot?.start_at ? nil : slot
        reloadSlots()
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        if collectionView === dayCollection {
            return CalendarDayCell.size
        }
        let columns: CGFloat = 3
        let width = (collectionView.bounds.width - 32 - (columns - 1) * 10) / columns
        return CGSize(width: floor(width), height: 44)
    }
}

// MARK: - Cells

private final class SlotCell: UICollectionViewCell {
    enum State { case available, booked, selected }
    static let reuseID = "AvailabilitySlotCell"
    private let timeLbl = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.layer.cornerRadius = 10
        timeLbl.font = subBold
        timeLbl.textAlignment = .center
        timeLbl.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(timeLbl)
        NSLayoutConstraint.activate([
            timeLbl.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            timeLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            timeLbl.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(time: String, state: State) {
        timeLbl.text = time
        switch state {
        case .available:
            contentView.backgroundColor = LawyerAvailabilityPage.AVAILABLE_COLOR
            timeLbl.textColor = .white
        case .booked:
            contentView.backgroundColor = LawyerAvailabilityPage.BOOKED_COLOR
            timeLbl.textColor = UIColor.systemGray
        case .selected:
            contentView.backgroundColor = PRIMARY_COLOR
            timeLbl.textColor = .white
        }
    }
}
