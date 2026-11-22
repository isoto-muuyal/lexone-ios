import Foundation

struct Client: Identifiable, Codable, Hashable {
    var id: String { client_id }
    let client_id: String
    let name: String
    let email: String
    let phone: String
    let address: String
    let chat_id: String?
    let case_ids: [String]
}

struct Activity: Identifiable, Codable, Hashable {
    enum Status: String, Codable, CaseIterable, Hashable {
        case en_progreso, pausada, completada, cancelada
    }
    let id: UUID
    var description: String
    var dueDate: Date
    var status: Status
}

struct CaseItem: Identifiable, Codable, Hashable {
    var id: String { case_id }
    let case_id: String
    let clientName: String
    var title: String
    var description: String
    var status: String
    var activities: [Activity]
}

struct Appointment: Identifiable, Codable, Hashable {
    let id: UUID
    let title: String
    let date: Date
    let isOnline: Bool
    let locationOrLink: String
    let notes: String?
}

struct AvailabilityDay: Identifiable, Codable, Hashable {
    let id = UUID()
    let weekday: Int // 1=Sun ... 7=Sat (use Calendar)
    var enabled: Bool
    var start: Date
    var end: Date
}

struct Availability: Codable, Hashable {
    var days: [AvailabilityDay]
}

enum StatCard: String, CaseIterable, Identifiable {
    case totalTasks = "Total Tasks"
    case accepted = "Accepted"
    case earnings = "Earnings"
    case completed = "Completed"
    case pendingEarnings = "Pending Earnings"

    var id: String { rawValue }
}

enum MockSamples {
    static let clients: [Client] = [
        .init(client_id: "c1", name: "Ana Pérez", email: "ana@example.com", phone: "+52 55 1234 5678", address: "CDMX", chat_id: "chat_c1", case_ids: ["k1"]),
        .init(client_id: "c2", name: "Luis García", email: "luis@example.com", phone: "+52 33 9876 5432", address: "GDL", chat_id: nil, case_ids: ["k2", "k3"])
    ]

    static let cases: [CaseItem] = {
        let act1 = Activity(id: UUID(), description: "Revisar contrato", dueDate: Date().addingTimeInterval(86400), status: .en_progreso)
        let act2 = Activity(id: UUID(), description: "Enviar propuesta", dueDate: Date().addingTimeInterval(2 * 86400), status: .pausada)
        let a = CaseItem(case_id: "k1", clientName: "Ana Pérez", title: "Contrato de Arrendamiento", description: "Redacción y revisión", status: "abierto", activities: [act1, act2])
        let b = CaseItem(case_id: "k2", clientName: "Luis García", title: "Divorcio voluntario", description: "Asesoría y trámite", status: "en_proceso", activities: [])
        let c = CaseItem(case_id: "k3", clientName: "Luis García", title: "Amparo", description: "Demanda", status: "cerrado", activities: [])
        return [a, b, c]
    }()

    static let appointments: [Appointment] = [
        .init(id: UUID(), title: "Cita con Ana", date: Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: Date())!, isOnline: true, locationOrLink: "meet.link/ana", notes: "Revisar documentos"),
        .init(id: UUID(), title: "Cita con Luis", date: Calendar.current.date(byAdding: .day, value: 1, to: Date())!, isOnline: false, locationOrLink: "Oficina GDL", notes: nil)
    ]

    static let availability: Availability = {
        var days: [AvailabilityDay] = []
        for i in 2...6 { // Mon-Fri
            let start = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date())!
            let end = Calendar.current.date(bySettingHour: 17, minute: 0, second: 0, of: Date())!
            days.append(AvailabilityDay(weekday: i, enabled: true, start: start, end: end))
        }
        return Availability(days: days)
    }()
}
