//
//  LexOneAPI.swift
//  LexOne
//
//  API endpoint constants for all new lawyer-dashboard features.
//  Mirrors the contracts in Endpoints.md and APIBacklog 2.md.
//  Copyright © 2024 LexOne. All rights reserved.
//

import Foundation

// MARK: - Base
let LEX_BASE_URL = "https://lex-one.online/web/api/v1"

// MARK: - Clients
let LEX_CLIENTS_API         = "tasker/clients"           // GET  /tasker/clients/:tasker_id
let LEX_CLIENT_NOTES_API    = "tasker/clients"           // PUT  /tasker/clients/:client_id/notes

// MARK: - Cases
let LEX_CASES_API           = "tasker/cases"             // GET  /tasker/cases/:tasker_id
let LEX_CASE_DOCS_API       = "tasker/cases"             // POST /tasker/cases/:case_id/documents
let LEX_COLLEAGUES_API      = "tasker/cases"             // GET  /tasker/cases/:tasker_id/colleagues
let LEX_CASE_ASSIGN_API     = "tasker/cases"             // POST /tasker/cases/:case_id/assign

// MARK: - Activities
let LEX_ACTIVITIES_API      = "tasker/cases"             // GET/POST /tasker/cases/:case_id/activities/:tasker_id
let LEX_ACTIVITY_STATUS_API = "tasker/activities"        // PUT  /tasker/activities/:activity_id

// MARK: - Appointments / Calendar
let LEX_APPOINTMENTS_API    = "tasker/appointments"      // GET  /tasker/appointments/:tasker_id
let LEX_AVAILABILITY_API    = "tasker"                   // GET/PUT /tasker/:tasker_id/availability

// MARK: - Despacho (Legal Office)
let LEX_DESPACHO_SIGNUP_API  = "despacho/signup"         // POST
let LEX_DESPACHO_SIGNIN_API  = "despacho/signin"         // POST
let LEX_DESPACHO_ROSTER_API  = "despacho/roster"         // GET  /despacho/roster/:despacho_id
let LEX_DESPACHO_ADD_LAWYER  = "despacho/addlawyer"      // POST
let LEX_TASKER_PIN_SIGNIN    = "despacho/lawyersignin"   // POST (per-lawyer PIN)

// MARK: - Plan / Subscription
let LEX_TASKER_PLAN_API      = "tasker/plan"             // GET/POST /tasker/plan/:tasker_id

// MARK: - Find Lawyers (AI)
let LEX_FIND_LAWYERS_API     = "agent/chat"              // POST

// MARK: - Public profile
let LEX_PUBLIC_PROFILE_URL   = "https://lex-one.online/lawyers/"
