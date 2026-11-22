import SwiftUI

struct CalendarView: View {
    @State private var selectedDate: Date = Date()
    @State private var appointments: [Appointment] = MockSamples.appointments
    @State private var showAvailability = false

    var body: some View {
        List {
            Section {
                MonthGridView(selectedDate: $selectedDate, appointments: appointments)
            }
            Section("Citas para \(selectedDate.formatted(date: .abbreviated, time: .omitted))") {
                ForEach(appointmentsForSelectedDate()) { appt in
                    NavigationLink(destination: AppointmentDetailSheet(appointment: appt)) {
                        VStack(alignment: .leading) {
                            Text(appt.title)
                            Text(appt.date, style: .time).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Button("Editar Disponibilidad") { showAvailability = true }
        }
        .sheet(isPresented: $showAvailability) {
            NavigationStack { AvailabilityView() }
        }
        .navigationTitle("Calendario")
    }

    private func appointmentsForSelectedDate() -> [Appointment] {
        let cal = Calendar.current
        return appointments.filter { cal.isDate($0.date, inSameDayAs: selectedDate) }
    }
}

struct MonthGridView: View {
    @Binding var selectedDate: Date
    let appointments: [Appointment]

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Button(action: { shiftMonth(-1) }) { Image(systemName: "chevron.left") }
                Spacer()
                Text(monthTitle(for: selectedDate)).bold()
                Spacer()
                Button(action: { shiftMonth(1) }) { Image(systemName: "chevron.right") }
            }
            .padding(.bottom, 4)

            let weeks = weeksInMonth(for: selectedDate)
            VStack(spacing: 6) {
                ForEach(weeks, id: \.self) { week in
                    HStack(spacing: 6) {
                        ForEach(week, id: \.self) { day in
                            let has = day.map { hasAppointments(on: $0) } ?? false
                            Button(action: { if let d = day { selectedDate = d } }) {
                                VStack {
                                    Text(day.map { String(Calendar.current.component(.day, from: $0)) } ?? "")
                                        .frame(maxWidth: .infinity)
                                    if has { Circle().fill(.green).frame(width: 6, height: 6) }
                                }
                                .padding(6)
                                .frame(width: 40, height: 40)
                                .background(day.map { Calendar.current.isDate($0, inSameDayAs: selectedDate) } == true ? Color.blue.opacity(0.15) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .disabled(day == nil)
                        }
                    }
                }
            }
        }
    }

    private func hasAppointments(on date: Date) -> Bool {
        let cal = Calendar.current
        return appointments.contains { cal.isDate($0.date, inSameDayAs: date) }
    }

    private func shiftMonth(_ delta: Int) {
        if let newDate = Calendar.current.date(byAdding: .month, value: delta, to: selectedDate) {
            selectedDate = newDate
        }
    }

    private func monthTitle(for date: Date) -> String {
        let df = DateFormatter()
        df.locale = .current
        df.dateFormat = "LLLL yyyy"
        return df.string(from: date).capitalized
    }

    private func weeksInMonth(for date: Date) -> [[Date?]] {
        let cal = Calendar.current
        guard let monthInterval = cal.dateInterval(of: .month, for: date),
              let firstWeek = cal.dateInterval(of: .weekOfMonth, for: monthInterval.start),
              let lastWeek = cal.dateInterval(of: .weekOfMonth, for: monthInterval.end.addingTimeInterval(-1)) else {
            return []
        }
        var weeks: [[Date?]] = []
        var weekStart = firstWeek.start
        while weekStart <= lastWeek.start {
            var days: [Date?] = []
            for i in 0..<7 {
                let day = cal.date(byAdding: .day, value: i, to: weekStart)!
                if cal.isDate(day, equalTo: date, toGranularity: .month) {
                    days.append(day)
                } else {
                    days.append(nil)
                }
            }
            weeks.append(days)
            weekStart = cal.date(byAdding: .day, value: 7, to: weekStart)!
        }
        return weeks
    }
}

struct AppointmentDetailSheet: View {
    let appointment: Appointment

    var body: some View {
        Form {
            Section("Detalle") {
                LabeledContent("Título", value: appointment.title)
                LabeledContent("Fecha", value: DateFormatter.localizedString(from: appointment.date, dateStyle: .medium, timeStyle: .short))
                LabeledContent("Tipo", value: appointment.isOnline ? "Online" : "Presencial")
                LabeledContent(appointment.isOnline ? "Enlace" : "Ubicación", value: appointment.locationOrLink)
                if let notes = appointment.notes { LabeledContent("Notas", value: notes) }
            }
        }
        .navigationTitle("Cita")
    }
}

struct AvailabilityView: View {
    @State private var availability = MockSamples.availability

    private let availabilityService: any AvailabilityService = {
        if APIConfig.accessTokenProvider() != nil { return RealServices(taskerId: "tasker_demo") } else { return MockServices() }
    }()

    var body: some View {
        List {
            ForEach($availability.days) { $day in
                VStack(alignment: .leading) {
                    Toggle(weekdayName(day.weekday), isOn: $day.enabled)
                    if day.enabled {
                        HStack {
                            DatePicker("Inicio", selection: $day.start, displayedComponents: .hourAndMinute)
                            DatePicker("Fin", selection: $day.end, displayedComponents: .hourAndMinute)
                        }
                    }
                }
            }
            Button("Guardar") {
                Task {
                    try? await availabilityService.updateAvailability(taskerId: "tasker_demo", availability: availability)
                }
            }
        }
        .navigationTitle("Disponibilidad")
        .task {
            if APIConfig.accessTokenProvider() != nil {
                if let real = availabilityService as? RealServices {
                    if let fetched = try? await real.fetchAvailability(taskerId: "tasker_demo") {
                        availability = fetched
                    }
                }
            }
        }
    }

    private func weekdayName(_ weekday: Int) -> String { Calendar.current.weekdaySymbols[(weekday - 1 + 7) % 7] }
}

#Preview {
    NavigationStack { CalendarView() }
}
