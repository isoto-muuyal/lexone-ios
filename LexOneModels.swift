//
//  LexOneModels.swift
//  LexOne
//
//  Codable models for all new lawyer-dashboard features.
//  Copyright © 2024 LexOne. All rights reserved.
//

import Foundation

// MARK: - Client

struct LexClient: Codable {
    let client_id: String
    let name: String
    let email: String?
    let phone: String?
    let address: String?
    let chat_id: String?
    let case_ids: [String]?
    let notes: String?
}

struct LexClientsResponse: Codable {
    let status_code: Int
    let clients: [LexClient]?
    let message: String?
}

// MARK: - Case

struct LexDocument: Codable {
    let doc_id: String?
    let type: String?
    let version: Int?
    let file_name: String?
    let file_url: String?
    let date: String?
}

struct LexCase: Codable {
    let case_id: String
    let reference_id: String?
    let client_id: String?
    let client_name: String?
    let description: String?
    let status: String?
    let created_date: String?
    let documents: [LexDocument]?
    var activities: [LexActivity]?
    var shared_with: [String]?
}

struct LexCasesResponse: Codable {
    let status_code: Int
    let cases: [LexCase]?
    let message: String?
}

struct LexCaseDetailResponse: Codable {
    let status_code: Int
    let case_detail: LexCase?
    let message: String?
}

// MARK: - Activity

struct LexActivity: Codable {
    let activity_id: String?
    let description: String
    let due_date: String?
    var status: String      // en_progreso | pausada | completada | cancelada
    let tasker_id: String?
    let case_id: String?
    let created_at: String?
}

struct LexActivitiesResponse: Codable {
    let status_code: Int
    let activities: [LexActivity]?
    let message: String?
}

// MARK: - Colleagues / Sharing

struct LexColleague: Codable {
    let tasker_id: String
    let name: String
    let email: String?
    let profile_image: String?
}

struct LexColleaguesResponse: Codable {
    let status_code: Int
    let colleagues: [LexColleague]?
    let message: String?
}

// MARK: - Appointments / Calendar

struct LexAppointment: Codable {
    let appointment_id: String
    let title: String?
    let client_id: String?
    let client_name: String?
    let case_id: String?
    let reference_id: String?
    let start_at: String
    let end_at: String
    let timezone: String?
    let type: String?           // online | in-person
    let link: String?
    let location: String?
    let notes: String?
    let status: String?         // scheduled | completed | cancelled | no_show
    let payment_method: String?
    let payment_status: String?
    let price_amount: Int?
    let currency: String?
    let paid_at: String?
}

struct LexAppointmentsResponse: Codable {
    let status_code: Int
    let appointments: [LexAppointment]?
    let message: String?
}

// MARK: - Availability

struct LexAvailabilityWindow: Codable {
    let day_of_week: Int
    let start_time: String
    let end_time: String
    let enabled: Bool
}

struct LexAvailability: Codable {
    let tasker_id: String?
    let timezone: String?
    let slot_duration_minutes: Int?
    var weekly_windows: [LexAvailabilityWindow]
}

struct LexAvailabilityResponse: Codable {
    let status_code: Int
    let availability: LexAvailability?
    let message: String?
}

// MARK: - Despacho

struct LexDespacho: Codable {
    let despacho_id: String
    let name: String
    let email: String?
    let plan: String?
    let lawyer_seat_price: Double?
}

struct LexRosterMember: Codable {
    let tasker_id: String?
    let role: String   // "assistant" | "lawyer"
    let name: String
    let email: String?
    let profile_image: String?
}

struct LexRosterResponse: Codable {
    let status_code: Int
    let despacho_id: String?
    let despacho_name: String?
    let members: [LexRosterMember]?
    let lawyer_seat_price: Double?
    let message: String?
}

struct LexDespachoAuthResponse: Codable {
    let status_code: Int
    let despacho_id: String?
    let access_token: String?
    let message: String?
}

struct LexLawyerPinResponse: Codable {
    let status_code: Int
    let user_id: String?
    let access_token: String?
    let message: String?
}

// MARK: - Subscription Plan

struct LexPlan: Codable {
    let plan: String           // "basic" | "pro"
    let trial_ends_at: String?
    let storage_used_mb: Double?
    let storage_limit_mb: Double?
    let basic_price: Double?
    let pro_price: Double?
    let currency: String?
}

struct LexPlanResponse: Codable {
    let status_code: Int
    let plan_info: LexPlan?
    let message: String?
}

// MARK: - Generic response
struct LexGenericResponse: Codable {
    let status_code: Int
    let message: String?
}
