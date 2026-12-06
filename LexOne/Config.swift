//
//  Config.swift
//  LexOne
//
//  Created for LexOne rebrand.
//  Copyright © 2024 LexOne. All rights reserved.
//
//  Central configuration file for all app-wide constants, colours, fonts,
//  API endpoints and feature flags.  Replace every placeholder value that is
//  marked  ⚠️ REPLACE  before submitting to App Store Connect.
//

import UIKit

// ─────────────────────────────────────────────
// MARK: - App Identity
// ─────────────────────────────────────────────

/// Human-readable brand name shown in alerts, payment sheets, etc.
let APP_NAME = "LexOne"

/// Default locale / language file to load on first launch.
let DEFAULT_LANGUAGE = "English"

/// Font family names used throughout the app.
let APP_FONT_REGULAR  = "Poppins-Regular"
let APP_FONT_BOLD     = "Poppins-Bold"
let APP_FONT_SEMIBOLD = "Poppins-SemiBold"

// ─────────────────────────────────────────────
// MARK: - LexOne Color Palette  (§0 MobileBacklog)
//
//  Primary        #0A214D  – LexOne navy (web $lexNavy)
//  Primary Dark   #050A14  – status bar / dark surfaces (web $lexDark)
//  Secondary      #C09B4B  – gold accent (web $accentClr)
//  Background     #FFFFFF  – white
//  Success        #228D27  – rating / completed green
//  Error          #C62828  – cancel / error red
//  Text black     #0D1A26  (body text #314659)
//  Text lite      #9CA4AB
//  Text white     #FFFFFF
//  Line/Separator #E8EBF0
// ─────────────────────────────────────────────

let PRIMARY_COLOR:      UIColor? = UIColor(hex: "#0A214D")   // LexOne navy
let PRIMARY_DARK_COLOR: UIColor? = UIColor(hex: "#050A14")   // nav bar / status bar
let SECONDARY_COLOR:    UIColor? = UIColor(hex: "#C09B4B")   // gold accent
let RATING_GREEN:       UIColor? = UIColor(hex: "#228D27")
let RED_COLOR:          UIColor? = UIColor(hex: "#C62828")

let BACKGROUND_COLOR: UIColor? = UIColor(hex: "#FFFFFF")

let TEXT_BLACK_COLOR: UIColor? = {
    if #available(iOS 13.0, *) {
        return UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(hex: "#F5F7FA")!
                : UIColor(hex: "#0D1A26")!
        }
    }
    return UIColor(hex: "#0D1A26")
}()

let TEXT_WHITE_COLOR: UIColor? = UIColor(hex: "#FFFFFF")
let TEXT_LITE_COLOR:  UIColor? = UIColor(hex: "#9CA4AB")
let LINE_COLOR:       UIColor? = UIColor(hex: "#E8EBF0")

// ─────────────────────────────────────────────
// MARK: - Typography helpers
// ─────────────────────────────────────────────

let liteReg:   UIFont? = UIFont(name: APP_FONT_REGULAR,  size: 10)
let smallReg:  UIFont? = UIFont(name: APP_FONT_REGULAR,  size: 12)
let smallBold: UIFont? = UIFont(name: APP_FONT_BOLD,     size: 12)
let normalReg: UIFont? = UIFont(name: APP_FONT_REGULAR,  size: 13)
let subReg:    UIFont? = UIFont(name: APP_FONT_REGULAR,  size: 14)
let subBold:   UIFont? = UIFont(name: APP_FONT_SEMIBOLD, size: 14)
let headReg:   UIFont? = UIFont(name: APP_FONT_REGULAR,  size: 16)
let headBold:  UIFont? = UIFont(name: APP_FONT_BOLD,     size: 16)
let highBold:  UIFont? = UIFont(name: APP_FONT_BOLD,     size: 20)

// ─────────────────────────────────────────────
// MARK: - Device
// ─────────────────────────────────────────────

let FULL_WIDTH:  CGFloat = UIScreen.main.bounds.width
let FULL_HEIGHT: CGFloat = UIScreen.main.bounds.height
let DEVICE_MODE = "ios"

// ─────────────────────────────────────────────
// MARK: - Google / Maps
// ─────────────────────────────────────────────

/// ⚠️ REPLACE with the API key from the LexOne Google Cloud project.
/// Ensure the key has Maps SDK for iOS, Places API and
/// Distance Matrix API enabled, and is restricted to this bundle ID.
let GOOGLE_API_KEY    = "YOUR_LEXONE_GOOGLE_API_KEY"      // ⚠️ REPLACE

/// ⚠️ REPLACE with the OAuth 2.0 client ID from GoogleService-Info.plist
let GOOGLE_CLIENT_ID  = "YOUR_LEXONE_GOOGLE_CLIENT_ID"    // ⚠️ REPLACE

// ─────────────────────────────────────────────
// MARK: - Backend API Base URL
// ─────────────────────────────────────────────

/// ⚠️ REPLACE with the LexOne production server URL.
let BASE_URL = "https://api.lex-one.online/api/v1"

/// Used directly by BaseAPI for POST/GET calls.
let API_BASE_URL    = ""          // BaseAPI prepends this to every subURL.
                                  // Leave empty — subURLs already include the full path via BASE_URL constants above.

/// Used by BaseAPI for multipart uploads.
let UPLOAD_BASE_URL = "https://api.lex-one.online/api/v1"

/// Socket.IO server — from INFRA.md ws.lex-one.online → port 4002
let SOCKET_URL      = "https://ws.lex-one.online"

// ─────────────────────────────────────────────
// MARK: - API Endpoints
// ─────────────────────────────────────────────

// Auth
let USER_SIGNIN_API         = "\(BASE_URL)/user/signin"
let TASKER_SIGNIN_API       = "\(BASE_URL)/tasker/signin"
let SOCIAL_SIGNIN_API       = "\(BASE_URL)/user/socialsignin"
let MOBILE_LOGIN_URL        = "\(BASE_URL)/user/mobilelogin"
let TASKER_MOBILE_LOGIN_URL = "\(BASE_URL)/tasker/mobilelogin"

// Profile
let USER_PROFILE_API        = "\(BASE_URL)/user/profile"
let TASKER_PROFILE_API      = "\(BASE_URL)/tasker/profile"
let USER_PICTURE_UPLOAD     = "\(BASE_URL)/user/uploadpicture"

// App defaults
let APPDEFAULT_API          = "\(BASE_URL)/appdefault"

// Booking
let BOOK_SERVICE_API        = "\(BASE_URL)/user/bookservice"
let BOOKING_DETAILS_API     = "\(BASE_URL)/user/bookingdetails"
let USER_BOOKING_STATUS_API = "\(BASE_URL)/user/bookingstatus"
let PAY_BOOKING_API         = "\(BASE_URL)/user/paybooking"
let ADD_NEED_API            = "\(BASE_URL)/user/addneed"

// Payment / Stripe
let BALLENCE_SHEET_URL      = "\(BASE_URL)/user/paymentsheet"
let PAYMENT_DETAILS_API     = "\(BASE_URL)/tasker/paymentdetails"
let STRIPE_STATUS_API       = "\(BASE_URL)/tasker/stripestatus"
let MAP_CONNECT_ACCOUNT_API = "\(BASE_URL)/tasker/mapconnectaccount"

// Chat
let USER_CHAT_INFO          = "\(BASE_URL)/user/chatinfo"
let USER_CREATE_CHAT_ID     = "\(BASE_URL)/user/createchat"

// Media / uploads (used by BaseAPI upload methods)
let USER_AUDIO_UPLOAD_API   = "\(BASE_URL)/user/uploadaudio"
let TASKER_AUDIO_UPLOAD_API = "\(BASE_URL)/tasker/uploadaudio"
let TASKER_PICTURE_UPLOAD   = "\(BASE_URL)/tasker/uploadpicture"
let MEDIA_UPLOAD_API        = "\(BASE_URL)/media/upload"

// ─────────────────────────────────────────────
// MARK: - Lawyer/Tasker Feature Endpoints
//         (MobileBacklog §1 Clients, §2 Cases, §3 Calendar)
// ─────────────────────────────────────────────

let WEB_BASE_URL = "https://api.lex-one.online/web/api/v1"  // ⚠️ REPLACE if different

// §1 — Clients
let TASKER_CLIENTS_API      = "\(WEB_BASE_URL)/tasker/clients"        // GET /:tasker_id
let TASKER_CLIENT_NOTES_API = "\(WEB_BASE_URL)/tasker/clients/notes"  // POST

// §2 — Cases
let TASKER_CASES_API        = "\(WEB_BASE_URL)/tasker/cases"          // GET /:tasker_id
let TASKER_CASE_DETAIL_API  = "\(WEB_BASE_URL)/tasker/cases"          // GET /:case_id/detail
let TASKER_DOCS_UPLOAD_API  = "\(WEB_BASE_URL)/tasker/cases/documents" // POST

// §3 — Calendar / Appointments
let TASKER_APPOINTMENTS_API = "\(WEB_BASE_URL)/tasker/appointments"   // GET /:tasker_id
let TASKER_SLOTS_API        = "\(WEB_BASE_URL)/tasker/calendar/slots" // GET

// ─────────────────────────────────────────────
// MARK: - Placeholder Office Location
//
//  LexOne is an office-based service — clients never enter a custom
//  address.  These constants are substituted wherever the
//  code required a source / destination address so the existing backend
//  endpoints continue to validate without any server-side changes.
//
//  ⚠️ REPLACE with the real LexOne office coordinates / address.
// ─────────────────────────────────────────────

let PLACEHOLDER_OFFICE_ADDRESS = "LexOne HQ, 123 Legal Ave, Suite 400" // ⚠️ REPLACE
let PLACEHOLDER_OFFICE_LAT     = 25.7617                                // ⚠️ REPLACE
let PLACEHOLDER_OFFICE_LON     = -80.1918                               // ⚠️ REPLACE

// ─────────────────────────────────────────────
// MARK: - Feature Flags / Add-ons
// ─────────────────────────────────────────────

/// Set `true` only if the Google Ads (AdMob) add-on is active for LexOne.
let ADD_ON1 = false

/// Ad unit IDs — only used when ADD_ON1 == true.
/// ⚠️ REPLACE with LexOne AdMob unit IDs if ads are ever enabled.
let BANNER_ID = "ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX"  // ⚠️ REPLACE

// ─────────────────────────────────────────────
// MARK: - UIColor hex initialiser
// ─────────────────────────────────────────────

extension UIColor {
    /// Initialise a `UIColor` from a CSS-style hex string, e.g. `"#1B3A6B"`.
    convenience init?(hex: String) {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        cleaned = cleaned.hasPrefix("#") ? String(cleaned.dropFirst()) : cleaned

        guard cleaned.count == 6 || cleaned.count == 8 else { return nil }

        var value: UInt64 = 0
        guard Scanner(string: cleaned).scanHexInt64(&value) else { return nil }

        let r, g, b, a: CGFloat
        if cleaned.count == 6 {
            r = CGFloat((value >> 16) & 0xFF) / 255
            g = CGFloat((value >>  8) & 0xFF) / 255
            b = CGFloat( value        & 0xFF) / 255
            a = 1.0
        } else {
            r = CGFloat((value >> 24) & 0xFF) / 255
            g = CGFloat((value >> 16) & 0xFF) / 255
            b = CGFloat((value >>  8) & 0xFF) / 255
            a = CGFloat( value        & 0xFF) / 255
        }
        self.init(red: r, green: g, blue: b, alpha: a)
    }
}
