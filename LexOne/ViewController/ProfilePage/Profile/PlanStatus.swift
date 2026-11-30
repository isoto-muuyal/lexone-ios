//
//  PlanStatus.swift
//  LexOne
//
//  Read-only "Mi plan" line for lawyers, e.g. "Plan Pro · activo hasta 29/12/2026" or "Plan Basic".
//  Plans are bought on the web only; App Store rule 3.1.1 forbids purchase buttons or links to an
//  external checkout in the app, so this screen shows the status and nothing else.
//    GET subscription/me   (web API; see LexOneWeb-API/Endpoints.md "Subscriptions")
//

import Foundation

struct PlanSubscription: Decodable {
    let plan: String?
    let status: String?
    let current_period_end: String?
    let cancel_at_period_end: Bool?
}

struct PlanStatusResponse: Decodable {
    let status_code: Int?
    let subscription: PlanSubscription?
    let plan: String?
    let trial_ends_at: String?
}

enum PlanStatus {

    private static let displayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter
    }()

    static func planName(_ plan: String?) -> String {
        switch plan {
        case "pro", "despacho": return "Pro"
        case "basic": return "Basic"
        case "trial": return Utility.shared.localized("plan_trial", fallback: "Prueba gratuita")
        default: return "Basic"
        }
    }

    /// Text for the profile row. `now` is injectable for tests.
    static func text(for response: PlanStatusResponse, now: Date = Date()) -> String {
        let planWord = Utility.shared.localized("plan_word", fallback: "Plan")
        let activeUntil = Utility.shared.localized("plan_active_until", fallback: "activo hasta")

        if let sub = response.subscription, ["active", "trialing", "past_due"].contains(sub.status ?? "") {
            let name = "\(planWord) \(planName(sub.plan))"
            if let end = CalendarDates.parseISO(sub.current_period_end), end > now {
                return "\(name) · \(activeUntil) \(displayFormatter.string(from: end))"
            }
            return name
        }

        if response.plan == "trial" {
            let name = planName("trial")
            if let end = CalendarDates.parseISO(response.trial_ends_at), end > now {
                return "\(name) · \(activeUntil) \(displayFormatter.string(from: end))"
            }
            return name
        }
        return "\(planWord) \(planName(response.plan))"
    }
}
