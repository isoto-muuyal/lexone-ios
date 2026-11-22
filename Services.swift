import Foundation

protocol ClientsService {
    func fetchClients(taskerId: String) async throws -> [Client]
}

protocol CasesService {
    func fetchCases(taskerId: String) async throws -> [CaseItem]
}

protocol AppointmentsService {
    func fetchAppointments(taskerId: String) async throws -> [Appointment]
}

protocol AvailabilityService {
    func fetchAvailability(taskerId: String) async throws -> Availability
    func updateAvailability(taskerId: String, availability: Availability) async throws
}

protocol AISearchService {
    func startConversation() async throws
    func sendMessage(_ text: String) async throws -> String
}

struct LawyerSearchResponse: Decodable {
    let status_code: Int
    let lawyers: [LawyerDTO]
}
struct LawyerDTO: Decodable {
    let user_id: String
    let name: String
    let about: String?
    let rating: Double?
    let location: String?
    let user_image: String?
    let plan: String
}

struct CasesListResponse: Decodable {
    let status_code: Int
    let cases: [CaseDTO]?
}
struct CaseDTO: Decodable {
    let case_id: String
    let tasker_id: String
    let reference_id: String?
    let client_id: String?
    let client_name: String?
    let description: String?
    let status: String?
}

struct AvailabilityPUTResponse: Decodable {
    let status_code: Int
}

struct RealServices: ClientsService, CasesService, AppointmentsService, AvailabilityService, AISearchService {
    let client = APIClient.shared
    let taskerId: String
    init(taskerId: String) { self.taskerId = taskerId }

    func fetchClients(taskerId: String) async throws -> [Client] {
        // NOTE: Endpoint for clients is referenced in backlog: /tasker/clients/:tasker_id
        struct ClientsResponse: Decodable {
            let status_code: Int
            let clients: [ClientDTO]
        }
        struct ClientDTO: Decodable {
            let client_id: String
            let name: String
            let email: String
            let phone: String
            let address: String
            let chat_id: String?
            let case_ids: [String]
        }
        let resp: ClientsResponse = try await client.getJSON("/tasker/clients/\(taskerId)")
        return resp.clients.map {
            Client(client_id: $0.client_id,
                   name: $0.name,
                   email: $0.email,
                   phone: $0.phone,
                   address: $0.address,
                   chat_id: $0.chat_id,
                   case_ids: $0.case_ids)
        }
    }

    func fetchCases(taskerId: String) async throws -> [CaseItem] {
        // GET /tasker/cases/:tasker_id
        struct CasesResponse: Decodable {
            let status_code: Int
            let cases: [CaseDTO]
        }
        let resp: CasesResponse = try await client.getJSON("/tasker/cases/\(taskerId)")
        return resp.cases.map {
            CaseItem(case_id: $0.case_id,
                     clientName: $0.client_name ?? "",
                     title: $0.reference_id ?? "Caso",
                     description: $0.description ?? "",
                     status: $0.status ?? "",
                     activities: [])
        }
    }

    func fetchAppointments(taskerId: String) async throws -> [Appointment] {
        // Backlog points to /tasker/appointments/:tasker_id (not listed in Endpoints.md). Keep this call, and if 404, return empty list.
        struct ApptDTO: Decodable {
            let id: String
            let title: String
            let date: String
            let isOnline: Bool
            let locationOrLink: String
            let notes: String?
        }
        struct ApptResp: Decodable {
            let status_code: Int
            let appointments: [ApptDTO]
        }
        do {
            let resp: ApptResp = try await client.getJSON("/tasker/appointments/\(taskerId)")
            let df = ISO8601DateFormatter()
            return resp.appointments.compactMap { dto in
                Appointment(id: UUID(uuidString: dto.id) ?? UUID(),
                            title: dto.title,
                            date: df.date(from: dto.date) ?? Date(),
                            isOnline: dto.isOnline,
                            locationOrLink: dto.locationOrLink,
                            notes: dto.notes)
            }
        } catch APIError.http(let code) where code == 404 {
            return []
        } catch {
            throw error
        }
    }

    func fetchAvailability(taskerId: String) async throws -> Availability {
        // Not explicitly in Endpoints.md as GET; we will mirror PUT shape if backend provides GET. Fallback to empty.
        struct AvailResp: Decodable {
            let status_code: Int
            let days: [AvailDayDTO]
        }
        struct AvailDayDTO: Decodable {
            let weekday: Int
            let enabled: Bool
            let start: String
            let end: String
        }
        do {
            let resp: AvailResp = try await client.getJSON("/tasker/\(taskerId)/availability")
            let df = ISO8601DateFormatter()
            let days = resp.days.map {
                AvailabilityDay(weekday: $0.weekday,
                                enabled: $0.enabled,
                                start: df.date(from: $0.start) ?? Date(),
                                end: df.date(from: $0.end) ?? Date())
            }
            return Availability(days: days)
        } catch {
            // if not available, return empty Mon-Fri defaults
            return MockSamples.availability
        }
    }

    func updateAvailability(taskerId: String, availability: Availability) async throws {
        struct AvailDayOut: Encodable {
            let weekday: Int
            let enabled: Bool
            let start: String
            let end: String
        }
        let df = ISO8601DateFormatter()
        let payload = ["days": availability.days.map {
            AvailDayOut(weekday: $0.weekday,
                        enabled: $0.enabled,
                        start: df.string(from: $0.start),
                        end: df.string(from: $0.end))
        }]
        let _: AvailabilityPUTResponse = try await client.putJSON("/tasker/\(taskerId)/availability", bodyObject: payload)
    }

    func startConversation() async throws { /* no-op for now */ }

    func sendMessage(_ text: String) async throws -> String {
        // Use GET /lawyers/search?q=...
        let resp: LawyerSearchResponse = try await client.getJSON("/lawyers/search", query: [URLQueryItem(name: "q", value: text)], requiresAuth: false)
        if resp.lawyers.isEmpty { return "No se encontraron abogados para: \(text)" }
        let top = resp.lawyers.prefix(3).map { "• \($0.name) — \($0.location ?? "")" }.joined(separator: "\n")
        return "Encontré estos abogados:\n" + top
    }
}

struct MockServices: ClientsService, CasesService, AppointmentsService, AvailabilityService, AISearchService {
    func fetchClients(taskerId: String) async throws -> [Client] { MockSamples.clients }
    func fetchCases(taskerId: String) async throws -> [CaseItem] { MockSamples.cases }
    func fetchAppointments(taskerId: String) async throws -> [Appointment] { MockSamples.appointments }
    func fetchAvailability(taskerId: String) async throws -> Availability { MockSamples.availability }
    func updateAvailability(taskerId: String, availability: Availability) async throws { /* no-op mock */ }
    func startConversation() async throws { }
    func sendMessage(_ text: String) async throws -> String { "Respuesta simulada para: \(text)" }
}
