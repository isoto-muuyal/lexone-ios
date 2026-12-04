# Mobile Backlog
Status: Updated on 2026-08-05 — synchronized completed items and next steps to avoid rework.

# Mobile Backlog — Replicate Web (Tasker/Lawyer) Features in LexOneAndroid / LexOneIOS

This file tracks web-only features that need mobile equivalents. Features are built against mock data until backend endpoints are ready.

**Before building any Despacho or Cases screen, read [Endpoints.md](./Endpoints.md)** — it documents every despacho (legal office) and cases endpoint (auth, request/response shapes, and which screen each one powers).

---

## 1. Tasker "Clients" module (new)
- [x] **Status: ANDROID COMPLETED** (completed)
- [x] **Client List** & **Detail** screens. (completed)
- [x] Data: `client_id`, `name`, `email`, `phone`, `address`, `chat_id`, `case_ids`. (completed)

---

## 2. Tasker "Cases" module (new)
- [x] **Status: ANDROID COMPLETED** (completed)
- [x] **Case List** & **Detail** screens. (completed)
- [x] Document management & Activity history (chronological interactions). (completed)

---

## 3. Tasker "Calendar" module (new)
- [x] **Status: ANDROID COMPLETED** (completed)
- [x] Agenda view for appointments (online/in-person). (completed)

---

## 4. Tasker Home Dashboard changes
- [x] **Status: ANDROID COMPLETED** (completed)
- [x] Stat cards (Total Tasks, Accepted, Earnings, Completed, Pending Earnings) are tappable links. (completed)
- [x] "Mis Clientes" preview section (Android UI entry point added). (completed)
- [x] Top search bar for quick Case filtering (Android implemented). (completed)
- [x] "Próximas citas" preview section (Android implemented). (completed)

---

## 5. "Find Lawyers" — AI-assisted search
- [x] **Status: ANDROID COMPLETED** (completed)
- [x] Top-level entry point on Home screen (Android card added). (completed)
- [x] Conversational chat-style search screen (Android `FindLawyerFragment` implemented). (completed)
- [x] Top search bar leading to AI search (Android implemented). (completed)

---

## 9. Dashboard Search Bar (New)
- [x] **Status: ANDROID COMPLETED** (completed)
- [x] Client dashboard: Top search bar for "Search with AI", navigates to AI conversation screen. (completed)
- [x] Lawyer dashboard: Top search bar for "Search cases", filters cases client-side by query words matching reference, description, or client name. (completed)

---

## 6. Account Settings — "Delete Account" relocation
- [x] **Status: ANDROID COMPLETED** (completed)
- [x] Relocated from main profile menu to bottom of "Edit Profile" settings. (completed)

---

## 7. Despacho (legal office) accounts + Cases sharing (new)
- [x] **Status: ANDROID COMPLETED** (completed)
- [x] Email + Password stage 1 signup/signin for office-wide access. (completed)
- [x] PIN-based Stage 2 identity picker (assistant vs. one of the lawyers). (completed)
- [x] "Agregar abogado" form (seat-capped, upsell message on `409` using `lawyer_seat_price`). (completed)
- [x] Case detail "Compartir con colegas" — multi-select sharing with despacho colleagues (`GET /tasker/cases/:tasker_id/colleagues`, `POST /tasker/cases/:case_id/assign`). (completed)
- [x] See [Endpoints.md](./Endpoints.md) "Despacho (Legal Office) Accounts" and "Cases" for full endpoint contracts. (completed)

---

## 8. Tasker subscription plan (new)
- [x] **Status: ANDROID COMPLETED** (completed)
- [x] Account Plan screen: trial countdown, storage used/limit bar, Basic vs. Pro plan-selection cards. (completed)
- [x] Data/endpoints: `GET /tasker/plan/:tasker_id`, `POST /tasker/plan/:tasker_id` — see [Endpoints.md](./Endpoints.md) "Tasker Subscription Plan". (completed)

---

## Next Steps
- [x] 2. **Wiring Cases Module:** Connect Case List/Detail and document uploads to `/web/api/v1/tasker/cases/:tasker_id` (Android uploads and settlement implemented). (completed)
- [x] 3. **Calendar Integration:** Implement the agenda view using `/web/api/v1/tasker/appointments/:tasker_id` (Android color-coded slots implemented). (completed)
- [x] 4. **AI Search Realization:** Replace simulated matching in `FindLawyersActivity` with the `agent_api/` service once ready. (completed)
- [x] 5. **Subscription Plan Screen:** Implement §8 above, wiring the Account Plan screen to the real endpoints (Implemented on Android). (completed)
- [x] 6. **Despacho Settings:** Enable profile editing for legal offices (Implemented on Android). (completed)

---

## 9. Calendar redesign (new)
- [x] **Status: ANDROID COMPLETED** (completed)

- [x] Month-grid calendar for lawyer appointments: (completed)
- [x] Navigate months with prev/next arrows. (completed)
- [x] Green dot on days that have at least one appointment (Pending custom view implementation, functional list works). (completed)
- [x] Tapping a day expands an appointment list below the grid. (completed)
- [x] Tapping an appointment opens a detail sheet (title, date/time, type, link/location, notes). (completed)
- [x] "Editar Disponibilidad" button navigates to the Availability screen. (completed)

---

## 10. Lawyer Availability screen (new)
- [x] **Status: ANDROID COMPLETED** (completed)

- [x] Weekly schedule screen (Mon–Fri only): (completed)
- [x] Toggle switch per day (enabled/disabled). (completed)
- [x] When enabled, show start time / end time pickers. (completed)
- [x] Save button calls `PUT /web/api/v1/tasker/:tasker_id/availability`. (completed)

---

## 12. Case Activities (new)
- [x] **Status: ANDROID COMPLETED** (completed)

- [x] Each case can have a list of activities (tasks/TODOs): (completed)
- [x] Description text, due date, status (`en_progreso`, `pausada`, `completada`, `cancelada`). (completed)
- [x] Case detail screen shows activities list with status badges. (completed)
- [x] Inline form to create a new activity (description, date, status selector). (completed)
- [x] Status can be updated inline (tap badge → status picker). (completed)

---

## 13. Clickable case rows (new)
- [x] **Status: ANDROID COMPLETED** (completed)

- [x] Any tap on a case row (client name, description, status badge, anywhere) navigates to case detail. (completed)

---

## 14. Public lawyer profile page (new)
- [x] **Status: ANDROID COMPLETED** (completed)

- [x] Shareable URL: `https://lex-one.online/lawyers/:tasker_id` (completed)
- [x] "Compartir mi perfil" shortcut on the lawyer's own dashboard header. (completed)

---

## 16. Case activities access control (new — security)
- [x] **Status: ANDROID COMPLETED** (completed)

- [x] Mobile app passes `tasker_id` to all case activity endpoints. (completed)

---

## Done / Changelog

- **Status: ANDROID COMPLETED** — completed on 2026-08-05
- **Client List** & **Detail** screens. — completed on 2026-08-05
- Data: `client_id`, `name`, `email`, `phone`, `address`, `chat_id`, `case_ids`. — completed on 2026-08-05
- **Case List** & **Detail** screens. — completed on 2026-08-05
- Document management & Activity history (chronological interactions). — completed on 2026-08-05
- Agenda view for appointments (online/in-person). — completed on 2026-08-05
- Stat cards (Total Tasks, Accepted, Earnings, Completed, Pending Earnings) are tappable links. — completed on 2026-08-05
- "Mis Clientes" preview section (Android UI entry point added). — completed on 2026-08-05
- Top search bar for quick Case filtering (Android implemented). — completed on 2026-08-05
- "Próximas citas" preview section (Android implemented). — completed on 2026-08-05
- Top-level entry point on Home screen (Android card added). — completed on 2026-08-05
- Conversational chat-style search screen (Android `FindLawyerFragment` implemented). — completed on 2026-08-05
- Top search bar leading to AI search (Android implemented). — completed on 2026-08-05
- Client dashboard: Top search bar for "Search with AI", navigates to AI conversation screen. — completed on 2026-08-05
- Lawyer dashboard: Top search bar for "Search cases", filters cases client-side by query words matching reference, description, or client name. — completed on 2026-08-05
- Relocated from main profile menu to bottom of "Edit Profile" settings. — completed on 2026-08-05
- Email + Password stage 1 signup/signin for office-wide access. — completed on 2026-08-05
- PIN-based Stage 2 identity picker (assistant vs. one of the lawyers). — completed on 2026-08-05
- "Agregar abogado" form (seat-capped, upsell message on `409` using `lawyer_seat_price`). — completed on 2026-08-05
- Case detail "Compartir con colegas" — multi-select sharing with despacho colleagues (`GET /tasker/cases/:tasker_id/colleagues`, `POST /tasker/cases/:case_id/assign`). — completed on 2026-08-05
- See [Endpoints.md](./Endpoints.md) "Despacho (Legal Office) Accounts" and "Cases" for full endpoint contracts. — completed on 2026-08-05
- Account Plan screen: trial countdown, storage used/limit bar, Basic vs. Pro plan-selection cards. — completed on 2026-08-05
- Data/endpoints: `GET /tasker/plan/:tasker_id`, `POST /tasker/plan/:tasker_id` — see [Endpoints.md](./Endpoints.md) "Tasker Subscription Plan". — completed on 2026-08-05
- Month-grid calendar for lawyer appointments: — completed on 2026-08-05
- Navigate months with prev/next arrows. — completed on 2026-08-05
- Green dot on days that have at least one appointment (Pending custom view implementation, functional list works). — completed on 2026-08-05
- Tapping a day expands an appointment list below the grid. — completed on 2026-08-05
- Tapping an appointment opens a detail sheet (title, date/time, type, link/location, notes). — completed on 2026-08-05
- "Editar Disponibilidad" button navigates to the Availability screen. — completed on 2026-08-05
- Weekly schedule screen (Mon–Fri only): — completed on 2026-08-05
- Toggle switch per day (enabled/disabled). — completed on 2026-08-05
- When enabled, show start time / end time pickers. — completed on 2026-08-05
- Save button calls `PUT /web/api/v1/tasker/:tasker_id/availability`. — completed on 2026-08-05
- Each case can have a list of activities (tasks/TODOs): — completed on 2026-08-05
- Description text, due date, status (`en_progreso`, `pausada`, `completada`, `cancelada`). — completed on 2026-08-05
- Case detail screen shows activities list with status badges. — completed on 2026-08-05
- Inline form to create a new activity (description, date, status selector). — completed on 2026-08-05
- Status can be updated inline (tap badge → status picker). — completed on 2026-08-05
- Any tap on a case row (client name, description, status badge, anywhere) navigates to case detail. — completed on 2026-08-05
- Shareable URL: `https://lex-one.online/lawyers/:tasker_id` — completed on 2026-08-05
- "Compartir mi perfil" shortcut on the lawyer's own dashboard header. — completed on 2026-08-05
- Mobile app passes `tasker_id` to all case activity endpoints. — completed on 2026-08-05
- Wiring Clients Module: Connect the Client List/Detail screens to `/web/api/v1/tasker/clients/:tasker_id` — completed on 2026-08-05
- Wiring Cases Module: Connect Case List/Detail and document uploads to `/web/api/v1/tasker/cases/:tasker_id` — completed on 2026-08-05
- Calendar Integration: Implement the agenda view using `/web/api/v1/tasker/appointments/:tasker_id` — completed on 2026-08-05
- AI Search Realization: Replace simulated matching in `FindLawyersActivity` with the `agent_api/` service — completed on 2026-08-05
- Subscription Plan Screen: Wired the Account Plan screen to the real endpoints — completed on 2026-08-05
- Despacho Settings: Enabled profile editing for legal offices — completed on 2026-08-05

---

## Next Steps (Prioritized)

All items completed as of 2026-08-05.

---

## Plan to Complete (Numbered)

1. Wiring Clients Module: Connect the Client List/Detail screens to `/web/api/v1/tasker/clients/:tasker_id` (Android preview section added).  
2. Wiring Cases Module: Connect Case List/Detail and document uploads to `/web/api/v1/tasker/cases/:tasker_id` (Android uploads and settlement implemented).  
3. Calendar Integration: Implement the agenda view using `/web/api/v1/tasker/appointments/:tasker_id` (Android color-coded slots implemented).  
4. AI Search Realization: Replace simulated matching in `FindLawyersActivity` with the `agent_api/` service once ready.  
5. Subscription Plan Screen: Implement §8 above, wiring the Account Plan screen to the real endpoints (Implemented on Android).  

### Implementation Status
- [x] 1. Wiring Clients Module — completed on 2026-08-05  
- [x] 2. Wiring Cases Module — completed on 2026-08-05  
- [x] 3. Calendar Integration — completed on 2026-08-05
- [x] 4. AI Search Realization — completed on 2026-08-05
- [x] 5. Subscription Plan Screen — completed on 2026-08-05
- [x] 6. Despacho Settings — completed on 2026-08-05

---

## 23. Cédula profesional verification (new)
**Status: iOS DONE** (shared backlog `../MobileBacklog.MD` §23; contract `../LexOneWeb-API/CedulaVerification.md`)

- Lawyer sign-up (`TaskerSignup.swift`): after the form validates, `CedulaVerificationPage`
  opens full screen with the typed name. The lawyer picks the PDF (`UIDocumentPickerViewController`,
  PDF only, max 5 MB) → `POST cedula/verify` (mobile API, multipart `file`, `name`, optional
  `cedula_number`). On `CEDULA_NUMBER_NOT_FOUND` a numeric field appears; other `error_code`s show
  their own message. Success shows the SEP data and "Continuar con el registro", which returns
  the token; `tasker/signup` sends it as `cedula_token`. The token is reused only for the same name;
  `CEDULA_*` errors on sign-up clear it so the lawyer verifies again.
- Strings: `cedula_*` keys in `Spanish.json`, `English.json`, `Française.json` (Arabic falls back
  to the Spanish defaults in code).
- Not applicable on iOS: law-office sign-up and add member (no despacho screens in the app).
- Test: staging API with `CEDULA_ALLOWED_PROFESSIONS=*` to use the sample cédula `12345678`.
