

import Foundation

//MARK: APP NAME
let APP_NAME = "LexOne"
let APP_TENANT = "lawyers"

//MARK: LexOne placeholder address **************
// In LexOne the client never enters their own address — every request is
// anchored to the lawyer's office. Address fields are hidden in the UI but
// the backend still requires source_location / dest_location /
// source_lat / source_lon / dest_lat / dest_lon strings on the addneed and
// bookservice endpoints. These constants are sent for both so the request
// validates without changing the API.
//
// Coordinates are an approximation for Col. San Fernando, Chihuahua city.
// Replace with the real office geo when the production address is final.
let PLACEHOLDER_OFFICE_ADDRESS = "C. Priv. de Urquidi 905, San Fernando, 31060 Chihuahua, Chih., Mexico"
let PLACEHOLDER_OFFICE_LAT = "28.6164"
let PLACEHOLDER_OFFICE_LON = "-106.0820"

//MARK: Default Language **************
let DEFAULT_LANGUAGE = "Spanish" // default app language

//MARK: PUSH NOTIFICATION **************
let DEVICE_MODE = "1" //0-Development, 1-Production

//MARK: GIPHY key
let GIPHY_API_KEY = "or4yESJhLlDX0DHe65nAZxtYps4Ve5EM"

//MARK: GOOGLE
//let GOOGLE_CLIENT_ID = "610091747012-7jguv879crevv01burvrrolsns1tp4k3.apps.googleusercontent.com"
// Single source of truth: GIDClientID in LexAyuda-Info.plist (= CLIENT_ID from GoogleService-Info.plist).
let GOOGLE_CLIENT_ID: String = (Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String) ?? ""
let GOOGLE_API_KEY = "AIzaSyCzjAg3-EaZC9AUwmfn1uxJ2rptBHBYhIU"
let BANNER_ID = "ca-app-pub-7920879304162528~1162885652"
let ADD_ON = false
let ADD_ON1 = true

let SITE_URL = "https://lex-one.online"
let SOCKET_URL = "https://ws.lex-one.online"
let UPLOAD_BASE_URL = "https://api.lex-one.online/api/v1/"
let API_BASE_URL = "https://api.lex-one.online/api/v1/"
// Web API (calendar, clients, cases). Same JWT as the mobile API.
let WEB_API_BASE_URL = "https://api.lex-one.online/web/api/v1/"

//Sub api
let CATEGORIES_API = "categories"
let SUB_CATEGORIES_API = "subcategories"
let SERVICES_API = "services"
let CONTACT_US_API  = "contactus"
let SEARCH_CATEGORIES_API = "searchcategories"
let REVIEWS_LIST_API = "reviews"

let APPDEFAULT_API = "appdefaults"
//USER
let USER_SIGNUP_API = "user/signup"
let USER_SIGNIN_API = "user/signin"
let SOCIAL_SIGNIN_API = "user/socialsignin"
let USER_FORGOT_API = "user/forgotpassword"
let USER_PROFILE_API = "user/profile"
let USER_DEACTIVATE_API = "user/deactivateaccount"
let USER_LOGOUT_API = "user/signout"
let USER_HELP_API = "helps/user"
let USER_CONTACT_API = "user/contactus"
let USER_CHANGE_PASSWORD = "user/resetpassword"
let USER_PICTURE_UPLOAD = "user/profileupload"

let USER_HOME_API = "user/home"
let BOOK_SERVICE_API = "user/bookservice"
let HIRE_TASKER_API = "user/hiretaskers"
let BOOKING_DETAILS_API = "user/bookingdetails"
let PAY_BOOKING_API = "user/paybooking"
let USER_BOOKING_LIST_API = "user/bookings"
let VIEW_TASKER_API = "user/taskerprofile"
let PAY_REWARD_API = "user/payreward"
let POST_REVIEW_API = "user/postreview"
let USER_BOOKING_STATUS_API = "user/bookingstatus"
let ADD_NEED_API = "user/addneed"
let MY_NEEDS_API = "user/needs"
let USER_CHATS_API = "user/chats"
let USER_MESSAGE_API = "user/messages"
let USER_CHAT_UPLOAD_API = "user/chatupload"
let USER_NOTIFICATIONS_API = "user/notifications"
let USER_CHAT_INFO = "user/chatinfo"
let USER_CREATE_CHAT_ID = "user/createchat"
let USER_ADMIN_CHATS = "adminnotifications/user"
let USER_AUDIO_UPLOAD_API = "user/audioupload"

//TASKER
let TASKER_SIGNUP_API = "tasker/signup"
let TASKER_SIGNIN_API = "tasker/signin"
let TASKER_PROFILE_API = "tasker/profile" // profileupdate
let TASKER_FORGOT_API = "tasker/forgotpassword"
let TASKER_DEACTIVATE_API = "tasker/deactivateaccount"
let TASKER_LOGOUT_API = "tasker/signout"
let TASKER_HELP_API = "helps/tasker"
let TASKER_CONTACT_API = "tasker/contactus"
let TASKER_CHANGE_PASSWORD = "tasker/resetpassword"
let TASKER_PICTURE_UPLOAD = "tasker/profileupload"
let TASKER_DASHBOARD_API = "tasker/dashboard"
let TASKER_APPOINTMENTS_API = "tasker/appointments" // web API, see WEB_API_BASE_URL
let LAWYERS_AGENT_API = "lawyers/agent" // web API: AI lawyer-matching chat
let APP_CONFIG_API = "app-config" // web API (public): certification link set in Admin → Configuración
let BANNERS_API = "banners" // web API (public): home banners set in Admin → Banners
let CLIENT_DOCUMENTS_API = "user/documents" // web API: client "Mis documentos"
let CONSULTATIONS_API = "consultations" // web API: client ↔ lawyer written consultations
let NOTIFICATIONS_API = "notifications" // web API: bell feed (GET, POST /read)
let SUBSCRIPTION_ME_API = "subscription/me" // web API: current plan (read-only in the app)
let TASKER_CASES_API = "tasker/cases" // web API: lawyer cases (POST creates, appointment_id links the client)
let CLIENT_APPOINTMENTS_API = "user/appointments" // web API: client "Mis citas" (GET, PUT /:id/cancel)
let CLIENT_CASES_API = "user/cases" // web API: client "Mis casos" (GET, GET /:case_id)
let CRM_CLIENTS_API = "crm/clients" // web API: lawyer CRM clients (GET ?status=, GET /:crm_id)
let CRM_LEADS_API = "crm/leads" // web API: lawyer CRM leads (GET)
let CRM_CALENDAR_API = "crm/calendar" // web API: lawyer consolidated calendar (GET ?from&to)
let CRM_FEED_API = "crm/calendar/feed" // web API: calendar feed for Google Calendar (GET, POST, DELETE)
let MEDIA_UPLOAD_API = "tasker/mediaupload"
let GET_MEDIA_API = "tasker/media"
let DELETE_MEDIA_API = "tasker/deletemedia"
let ADD_SERVICES_API = "tasker/addservice"
let MY_SERVICES_API = "tasker/services"
let MY_SERVICE_CATEGORY_API = "tasker/servicecategories"
let DELETE_SERVICE_API = "tasker/deleteservice"
let TASKER_BOOKING_LIST_API = "tasker/bookings"
let TASKER_BOOKING_DETAILS_API = "tasker/bookingdetails"
let TASKER_BOOKING_STATUS_API = "tasker/bookingstatus"
let TASKER_BROWSE_NEEDS_API = "tasker/browseneeds"
let TASKER_CHATS_API = "tasker/chats"
let TASKER_MESSAGE_API = "tasker/messages"
let TASKER_CHAT_UPLOAD_API = "tasker/chatupload"
let TASKER_NOTIFICATIONS_API = "tasker/notifications"
let TASKER_CHAT_INFO = "tasker/chatinfo"
let TASKER_CREATE_CHAT_ID = "tasker/createchat"
let TASKER_ADMIN_CHATS = "adminnotifications/tasker"
let TASKER_AUDIO_UPLOAD_API = "tasker/audioupload"

let STRIPE_STATUS_API = "tasker/stripestatus"
let PAYMENT_DETAILS_API = "tasker/stripeurl"
let MAP_CONNECT_ACCOUNT_API = "tasker/mapconnectaccount"

let USER_DELETE_ACCOUNT_API = "user/deleteaccount"
let TASKER_DELETE_ACCOUNT_API = "tasker/deleteaccount"

let DELETED_STATUS_API = "user/deletestatus"

let STRIPE_URL = "https://connect.stripe.com/express/oauth/authorize?redirect_uri=\(SITE_URL)/&client_id=ca_NzmCjmEXICZPw99A8KsdHRvdsrN77dRo"


//let STRIPE_URL = "https://connect.stripe.com/express/oauth/authorize?redirect_uri=\(SITE_URL)/&client_id=ca_IYcy30gRJSRll7LpVNQQ4oXgoryQHUUA"
let BALLENCE_SHEET_URL = "user/createpaymentintent"

//AddONs
let MOBILE_LOGIN_URL = "user/mobilelogin"
let TASKER_MOBILE_LOGIN_URL = "tasker/mobilelogin"
