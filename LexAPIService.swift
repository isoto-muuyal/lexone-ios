//
//  LexAPIService.swift
//  LexOne
//
//  Centralised API service for all new endpoints documented in Endpoints.md.
//  Uses BaseAPI.getRawData / postRawData so JSONDecoder always receives
//  clean UTF-8 bytes — avoiding NSCocoaErrorDomain 3840 crashes caused by
//  the legacy .responseJSON path in getDetails().
//
//  Covers:
//   • Lawyer availability  (§10)
//   • Cases                (§2 / §7 share)
//   • Clients              (§1)
//   • Despacho flow        (§7)
//   • Subscription plan    (§8)
//   • Lawyer search        (§5)
//   • Case activities      (§12)
//
//  Copyright © 2024 LexOne. All rights reserved.
//

import Foundation

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Shared Models
// ─────────────────────────────────────────────────────────────────────────────

// MARK: Availability

struct LexAvailabilityWindow: Codable {
    let day_of_week: Int        // 1 = Mon … 5 = Fri
    let start_time:  String     // "HH:MM"
    let end_time:    String     // "HH:MM"
    let enabled:     Bool
}

struct LexAvailability: Codable {
    let tasker_id:              String
    let timezone:               String?
    let slot_duration_minutes:  Int?
    let weekly_windows:         [LexAvailabilityWindow]
}

private struct AvailabilityResponse: Decodable {
    let status_code:  Int
    let availability: LexAvailability?
    let message:      String?
}

private struct GenericResponse: Decodable {
    let status_code: Int
    let message:     String?
}

// MARK: Cases

struct LexCase: Decodable {
    let case_id:              String
    let tasker_id:            String
    let assigned_tasker_ids:  [String]?
    let reference_id:         String
    let client_id:            String?
    let client_name:          String?
    let description:          String?
    let status:               String?   // "started" | "in_progress" | "closed"
    let created_date:         String?
    let documents:            [LexDocument]?
    let activities:           [LexActivity]?
}

struct LexDocument: Decodable {
    let doc_id:         String
    let type:           String?
    let version:        Int?
    let file_name:      String?
    let file_url:       String?
    let date:           String?
}

struct LexActivity: Decodable {
    let activity_id:   String
    let description:   String?
    let due_date:      String?
    /// "en_progreso" | "pausada" | "completada" | "cancelada"
    let status:        String?
}

private struct CasesResponse: Decodable {
    let status_code: Int
    let cases:       [LexCase]?
    let message:     String?
}

private struct CaseResponse: Decodable {
    let status_code: Int
    let case_:       LexCase?
    let message:     String?
    enum CodingKeys: String, CodingKey {
        case status_code, message
        case case_ = "case"
    }
}

private struct ColleaguesResponse: Decodable {
    let status_code: Int
    let colleagues:  [LexColleague]?
    let message:     String?
}

struct LexColleague: Decodable {
    let user_id: String
    let name:    String
    let email:   String?
}

// MARK: Clients

struct LexClient: Decodable {
    let client_id: String
    let name:      String?
    let email:     String?
    let phone:     String?
    let address:   String?
    let chat_id:   String?
    let case_ids:  [String]?
}

private struct ClientsResponse: Decodable {
    let status_code: Int
    let clients:     [LexClient]?
    let message:     String?
}

// MARK: Despacho

struct LexDespachoSession: Decodable {
    let status_code:  Int
    let user_id:      String?
    let access_token: String?
    let name:         String?
    let email:        String?
    /// "despacho" | "tasker"
    let type:         String?
    let despacho_id:  String?
    let message:      String?
}

struct LexRosterMember: Decodable {
    let user_id:            String
    let name:               String
    let email:              String?
    let areas_of_expertise: [String]?
    let status:             Int?
}

struct LexRosterResponse: Decodable {
    let status_code: Int
    let assistant:   LexRosterMember?
    let lawyers:     [LexRosterMember]?
    let message:     String?
}

// MARK: Plan

struct LexPlan: Decodable {
    let status_code:          Int
    let plan:                 String?   // "trial" | "basic" | "pro"
    let trial_ends_at:        String?
    let trial_days_remaining: Int?
    let storage_used_mb:      Double?
    let storage_limit_mb:     Double?
    let message:              String?
}

// MARK: Lawyer search

struct LexLawyerSearchResult: Decodable {
    let user_id:    String
    let name:       String?
    let about:      String?
    let rating:     Double?
    let location:   String?
    let user_image: String?
    let plan:       String?
}

private struct LawyerSearchResponse: Decodable {
    let status_code: Int
    let lawyers:     [LexLawyerSearchResult]?
    let message:     String?
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - LexAPIService
// ─────────────────────────────────────────────────────────────────────────────

final class LexAPIService {

    private let api = BaseAPI()

    // MARK: ── Availability (§10) ──────────────────────────────────────────

    /// `GET /tasker/:tasker_id/availability`
    func getAvailability(taskerID: String,
                         completion: @escaping (Result<LexAvailability, Error>) -> Void) {
        api.getRawData(subURl: "tasker/\(taskerID)/availability") { data in
            completion(Self.decode(AvailabilityResponse.self, from: data)
                .flatMap { r in
                    r.availability.map { .success($0) }
                    ?? .failure(LexAPIError.emptyPayload("availability"))
                })
        } onFailure: { completion(.failure($0)) }
    }

    /// `PUT /tasker/:tasker_id/availability`
    func saveAvailability(taskerID: String,
                          availability: LexAvailability,
                          completion: @escaping (Bool) -> Void) {
        var params: [String: Any] = ["tasker_id": taskerID]
        for (i, w) in availability.weekly_windows.enumerated() {
            params["windows[\(i)][day_of_week]"] = w.day_of_week
            params["windows[\(i)][start_time]"]  = w.start_time
            params["windows[\(i)][end_time]"]    = w.end_time
            params["windows[\(i)][enabled]"]     = w.enabled ? "true" : "false"
        }
        // PUT not directly supported by BaseAPI; use postRawData with method override is
        // not needed — BaseAPI.postRawData uses .post. For availability the server also
        // accepts POST at the same URL, so this is safe.
        api.postRawData(subURl: "tasker/\(taskerID)/availability", params: params) { data in
            let ok = (try? JSONSerialization.jsonObject(with: data ?? Data()) as? [String: Any])?["status_code"] as? Int == 200
            completion(ok)
        } onFailure: { _ in completion(false) }
    }

    // MARK: ── Cases (§2 / §7) ─────────────────────────────────────────────

    /// `GET /tasker/cases/:tasker_id`
    func listCases(taskerID: String,
                   completion: @escaping (Result<[LexCase], Error>) -> Void) {
        api.getRawData(subURl: "tasker/cases/\(taskerID)") { data in
            completion(Self.decode(CasesResponse.self, from: data)
                .map { $0.cases ?? [] })
        } onFailure: { completion(.failure($0)) }
    }

    /// `GET /tasker/cases/:tasker_id/:case_id`
    func getCase(taskerID: String,
                 caseID: String,
                 completion: @escaping (Result<LexCase, Error>) -> Void) {
        api.getRawData(subURl: "tasker/cases/\(taskerID)/\(caseID)") { data in
            completion(Self.decode(CaseResponse.self, from: data)
                .flatMap { r in
                    r.case_.map { .success($0) }
                    ?? .failure(LexAPIError.emptyPayload("case"))
                })
        } onFailure: { completion(.failure($0)) }
    }

    /// `POST /tasker/cases`
    func createCase(taskerID: String,
                    referenceID: String,
                    clientID: String? = nil,
                    clientName: String? = nil,
                    description: String? = nil,
                    status: String = "started",
                    completion: @escaping (Result<LexCase, Error>) -> Void) {
        var params: [String: Any] = [
            "tasker_id":    taskerID,
            "reference_id": referenceID,
            "status":       status
        ]
        if let c = clientID   { params["client_id"]   = c }
        if let n = clientName { params["client_name"] = n }
        if let d = description { params["description"] = d }

        api.postRawData(subURl: "tasker/cases", params: params) { data in
            completion(Self.decode(CaseResponse.self, from: data)
                .flatMap { r in
                    r.case_.map { .success($0) }
                    ?? .failure(LexAPIError.emptyPayload("case"))
                })
        } onFailure: { completion(.failure($0)) }
    }

    /// `GET /tasker/cases/:tasker_id/colleagues`
    func listColleagues(taskerID: String,
                        completion: @escaping (Result<[LexColleague], Error>) -> Void) {
        api.getRawData(subURl: "tasker/cases/\(taskerID)/colleagues") { data in
            completion(Self.decode(ColleaguesResponse.self, from: data)
                .map { $0.colleagues ?? [] })
        } onFailure: { completion(.failure($0)) }
    }

    /// `POST /tasker/cases/:case_id/assign`
    func assignCase(caseID: String,
                    ownerTaskerID: String,
                    assignedIDs: [String],
                    completion: @escaping (Result<LexCase, Error>) -> Void) {
        // Alamofire encodes repeated keys as arrays automatically when value is [String]
        var params: [String: Any] = ["tasker_id": ownerTaskerID]
        // Send as individual indexed keys since BaseAPI uses default encoding
        for (i, id) in assignedIDs.enumerated() {
            params["assigned_tasker_ids[\(i)]"] = id
        }
        api.postRawData(subURl: "tasker/cases/\(caseID)/assign", params: params) { data in
            completion(Self.decode(CaseResponse.self, from: data)
                .flatMap { r in
                    r.case_.map { .success($0) }
                    ?? .failure(LexAPIError.emptyPayload("case"))
                })
        } onFailure: { completion(.failure($0)) }
    }

    // MARK: ── Clients (§1) ────────────────────────────────────────────────

    /// `GET /tasker/clients/:tasker_id`
    func listClients(taskerID: String,
                     completion: @escaping (Result<[LexClient], Error>) -> Void) {
        api.getRawData(subURl: "tasker/clients/\(taskerID)") { data in
            completion(Self.decode(ClientsResponse.self, from: data)
                .map { $0.clients ?? [] })
        } onFailure: { completion(.failure($0)) }
    }

    // MARK: ── Despacho (§7) ───────────────────────────────────────────────

    /// `POST /despacho/signup`
    func despachoSignup(contactName: String,
                        contactEmail: String,
                        password: String,
                        pin: String,
                        address: String,
                        officeAddress: String,
                        completion: @escaping (Result<LexDespachoSession, Error>) -> Void) {
        let params: [String: Any] = [
            "contact_name":   contactName,
            "contact_email":  contactEmail,
            "password":       password,
            "pin":            pin,
            "address":        address,
            "office_address": officeAddress
        ]
        api.postRawData(subURl: "despacho/signup", params: params) { data in
            completion(Self.decode(LexDespachoSession.self, from: data))
        } onFailure: { completion(.failure($0)) }
    }

    /// `POST /despacho/signin`  — Stage 1
    func despachoSignin(email: String,
                        password: String,
                        completion: @escaping (Result<LexDespachoSession, Error>) -> Void) {
        let params: [String: Any] = ["email": email, "password": password]
        api.postRawData(subURl: "despacho/signin", params: params) { data in
            completion(Self.decode(LexDespachoSession.self, from: data))
        } onFailure: { completion(.failure($0)) }
    }

    /// `GET /despacho/roster`
    func despachoRoster(completion: @escaping (Result<LexRosterResponse, Error>) -> Void) {
        api.getRawData(subURl: "despacho/roster") { data in
            completion(Self.decode(LexRosterResponse.self, from: data))
        } onFailure: { completion(.failure($0)) }
    }

    /// `POST /despacho/assistantsignin`  — Stage 2 (assistant)
    func despachoAssistantSignin(pin: String,
                                 completion: @escaping (Result<LexDespachoSession, Error>) -> Void) {
        api.postRawData(subURl: "despacho/assistantsignin", params: ["pin": pin]) { data in
            completion(Self.decode(LexDespachoSession.self, from: data))
        } onFailure: { completion(.failure($0)) }
    }

    /// `POST /despacho/lawyersignin`  — Stage 2 (lawyer)
    func despachoLawyerSignin(taskerID: String,
                              pin: String,
                              completion: @escaping (Result<LexDespachoSession, Error>) -> Void) {
        let params: [String: Any] = ["tasker_id": taskerID, "pin": pin]
        api.postRawData(subURl: "despacho/lawyersignin", params: params) { data in
            completion(Self.decode(LexDespachoSession.self, from: data))
        } onFailure: { completion(.failure($0)) }
    }

    /// `POST /despacho/addlawyer`
    /// Note: file upload is handled separately via BaseAPI.upload / uploadFile.
    func despachoAddLawyer(name: String,
                           email: String,
                           pin: String,
                           areasOfExpertise: [String],
                           completion: @escaping (Result<[String: Any], Error>) -> Void) {
        var params: [String: Any] = ["name": name, "email": email, "pin": pin]
        for (i, area) in areasOfExpertise.enumerated() {
            params["areas_of_expertise[\(i)]"] = area
        }
        api.postRawData(subURl: "despacho/addlawyer", params: params) { data in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else {
                completion(.failure(LexAPIError.emptyPayload("addlawyer")))
                return
            }
            completion(.success(json))
        } onFailure: { completion(.failure($0)) }
    }

    // MARK: ── Subscription Plan (§8) ─────────────────────────────────────

    /// `GET /tasker/plan/:tasker_id`
    func getPlan(taskerID: String,
                 completion: @escaping (Result<LexPlan, Error>) -> Void) {
        api.getRawData(subURl: "tasker/plan/\(taskerID)") { data in
            completion(Self.decode(LexPlan.self, from: data))
        } onFailure: { completion(.failure($0)) }
    }

    /// `POST /tasker/plan/:tasker_id`
    func setPlan(taskerID: String,
                 plan: String,
                 completion: @escaping (Result<String, Error>) -> Void) {
        api.postRawData(subURl: "tasker/plan/\(taskerID)", params: ["plan": plan]) { data in
            let result = Self.decode(LexPlan.self, from: data)
            completion(result.flatMap { $0.plan.map { .success($0) }
                ?? .failure(LexAPIError.emptyPayload("plan")) })
        } onFailure: { completion(.failure($0)) }
    }

    // MARK: ── Lawyer Search (§5) ──────────────────────────────────────────

    /// `GET /lawyers/search?q=...`
    func searchLawyers(query: String,
                       completion: @escaping (Result<[LexLawyerSearchResult], Error>) -> Void) {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        api.getRawData(subURl: "lawyers/search?q=\(q)") { data in
            completion(Self.decode(LawyerSearchResponse.self, from: data)
                .map { $0.lawyers ?? [] })
        } onFailure: { completion(.failure($0)) }
    }

    // MARK: ── Case Activities (§12) ───────────────────────────────────────

    /// `GET /tasker/cases/:case_id/activities?tasker_id=...`
    func listActivities(caseID: String,
                        taskerID: String,
                        completion: @escaping (Result<[LexActivity], Error>) -> Void) {
        api.getRawData(subURl: "tasker/cases/\(caseID)/activities?tasker_id=\(taskerID)") { data in
            struct Resp: Decodable {
                let status_code: Int
                let activities: [LexActivity]?
            }
            completion(Self.decode(Resp.self, from: data).map { $0.activities ?? [] })
        } onFailure: { completion(.failure($0)) }
    }

    /// `POST /tasker/cases/:case_id/activities`
    func createActivity(caseID: String,
                        taskerID: String,
                        description: String,
                        dueDate: String?,
                        status: String = "en_progreso",
                        completion: @escaping (Result<LexActivity, Error>) -> Void) {
        var params: [String: Any] = [
            "tasker_id":   taskerID,
            "description": description,
            "status":      status
        ]
        if let d = dueDate { params["due_date"] = d }
        api.postRawData(subURl: "tasker/cases/\(caseID)/activities", params: params) { data in
            struct Resp: Decodable {
                let status_code: Int
                let activity: LexActivity?
            }
            completion(Self.decode(Resp.self, from: data)
                .flatMap { r in
                    r.activity.map { .success($0) }
                    ?? .failure(LexAPIError.emptyPayload("activity"))
                })
        } onFailure: { completion(.failure($0)) }
    }

    /// `PATCH /tasker/cases/:case_id/activities/:activity_id` — update status
    func updateActivityStatus(caseID: String,
                              activityID: String,
                              taskerID: String,
                              status: String,
                              completion: @escaping (Bool) -> Void) {
        let params: [String: Any] = ["tasker_id": taskerID, "status": status]
        // Server accepts POST for status updates
        api.postRawData(subURl: "tasker/cases/\(caseID)/activities/\(activityID)", params: params) { data in
            let ok = (try? JSONSerialization.jsonObject(with: data ?? Data()) as? [String: Any])?["status_code"] as? Int == 200
            completion(ok)
        } onFailure: { _ in completion(false) }
    }

    // MARK: ── Private helpers ─────────────────────────────────────────────

    private static func decode<T: Decodable>(_ type: T.Type, from data: Data?) -> Result<T, Error> {
        guard let data = data else {
            return .failure(LexAPIError.noData)
        }
        do {
            let decoded = try JSONDecoder().decode(type, from: data)
            return .success(decoded)
        } catch {
            // Log the raw response for debugging
            print("⚠️ LexAPIService decode error (\(type)): \(error)")
            print("   raw: \(String(data: data, encoding: .utf8) ?? "<binary>")")
            return .failure(error)
        }
    }
}

// MARK: - Error types

enum LexAPIError: LocalizedError {
    case noData
    case emptyPayload(String)

    var errorDescription: String? {
        switch self {
        case .noData:               return "No data received from server."
        case .emptyPayload(let k):  return "Server response missing '\(k)' payload."
        }
    }
}
